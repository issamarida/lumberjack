extends Node
## Rooms over the network: one player hosts, up to three friends join from
## their own computers, one lumberjack each (Godot's high-level multiplayer
## API over ENet).
##
## Solo play never opens a socket. `online` stays false, this machine is peer
## 1 and also the host, and every message below is delivered locally at once,
## so the same code runs one lumberjack or four.
##
## Game messages all travel through this autoload, whose path is the same on
## every machine, so level objects never need matching node paths: they are
## found by the id their level gave them (see Level.broadcast). Lumberjack
## positions are the exception: each one carries a MultiplayerSynchronizer.
##
## Ports: a room listens on UDP 7777 and announces itself to the local network
## once a second on UDP 7778.

signal roster_changed
signal rooms_changed
signal joined
signal left(reason: String)
signal peer_gone(peer: int, jack: int)
signal message(kind: String, args: Array)

const DEFAULT_PORT := 7777
const DEFAULT_DISCOVERY_PORT := 7778
const MAX_PLAYERS := 4
const VERSION := "homeward-2"
const TAG := "homeward-bough"
const NAME_LEN := 10
const JOIN_TIMEOUT := 6.0

## The room's port and the discovery port (HB_PORT overrides both, for
## running several test rooms on one machine: HB_PORT and HB_PORT + 1).
var PORT := DEFAULT_PORT
var DISCOVERY_PORT := DEFAULT_DISCOVERY_PORT
var online := false
## peer id -> {"name": String, "jack": int, "ready": bool, "waiting": bool}.
## Always holds this machine. "waiting" players joined mid-level and come in
## at the start of the next one.
var roster := {}
## "ip:port" -> {"name", "players", "max", "ip", "port", "seen"}
var rooms := {}
## The one line the host reads out to friends, e.g. 192.168.1.20:7777.
var room_address := ""
var room_name := ""
## Whoever sent the message being handled right now.
var sender := 1
## Bumps whenever someone joins or leaves. Each machine reports the roster it
## has built lumberjacks for, and positions only flow to machines that have
## them (see can_sync_to).
var roster_version := 0
var built := {}
## The host is playing a level; joiners wait in the lobby for the next one.
var in_run := false

var _beacon: PacketPeerUDP
## Where the beacon announces the room: everyone on the network, the home
## subnet's own broadcast address, and this computer (two copies of the game
## on one machine find each other even where a firewall drops broadcasts).
var _beacon_to: Array[String] = []
var _listener: PacketPeerUDP
var _beacon_t := 0.0
var _rooms_t := 0.0
var _clock_offset := 0.0
var _pings: Array = []  # [rtt, offset]
var _ping_t := 0.0
var _join_t := 0.0
var _joining := false
var _pending_name := ""
var _refusal := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var override := OS.get_environment("HB_PORT").to_int()
	if override > 0:
		PORT = override
		DISCOVERY_PORT = override + 1
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)
	_go_solo()


# --- who is here --------------------------------------------------------------

func my_id() -> int:
	return multiplayer.get_unique_id() if online else 1


func is_host() -> bool:
	return not online or multiplayer.is_server()


func jack_of(peer: int) -> int:
	return int(roster.get(peer, {}).get("jack", 0))


func name_of(peer: int) -> String:
	return str(roster.get(peer, {}).get("name", Crew.name_of(jack_of(peer))))


## Peers playing the current level, in crew order (Barnaby, Hilde, Pip, Otto).
func players() -> Array:
	var out: Array = []
	for peer: int in roster:
		if not roster[peer].get("waiting", false):
			out.append(peer)
	out.sort_custom(func(a: int, b: int) -> bool: return jack_of(a) < jack_of(b))
	return out


## Crew members (jack indices) in the run, in order.
func crew() -> Array:
	var out: Array = []
	for peer: int in players():
		out.append(jack_of(peer))
	return out


func is_solo() -> bool:
	return players().size() <= 1


func can_sync_to(peer: int, since_version: int) -> bool:
	return int(built.get(peer, -1)) >= since_version


# --- rooms --------------------------------------------------------------------

## Opens a room on this computer. Returns an error to show, or "".
func host_room(player_name: String) -> String:
	leave("")
	var peer := ENetMultiplayerPeer.new()
	# One connection more than the room holds, so a fifth knock can still be
	# answered with "ROOM IS FULL" instead of silence.
	if peer.create_server(PORT, MAX_PLAYERS) != OK:
		return "COULD NOT OPEN A ROOM ON PORT %d" % PORT
	multiplayer.multiplayer_peer = peer
	online = true
	in_run = false
	room_name = clean_name(player_name)
	roster = {1: {"name": room_name, "jack": Crew.BARNABY, "ready": true, "waiting": false}}
	_bump()
	room_address = "%s:%d" % [best_address(), PORT]
	_beacon = PacketPeerUDP.new()
	_beacon.set_broadcast_enabled(true)
	_beacon_to = ["255.255.255.255", "127.0.0.1"]
	var mine := best_address()
	if mine.count(".") == 3 and not mine.begins_with("127."):
		_beacon_to.append(mine.substr(0, mine.rfind(".")) + ".255")
	_beacon_t = 0.0
	roster_changed.emit()
	return ""


## Knocks on a room's door. Returns an error to show, or "" (then wait for
## `joined` or `left`).
func join_room(ip: String, port: int, player_name: String) -> String:
	leave("")
	var peer := ENetMultiplayerPeer.new()
	if peer.create_client(ip, port) != OK:
		return "COULD NOT REACH THAT ROOM"
	multiplayer.multiplayer_peer = peer
	online = true
	_joining = true
	_join_t = JOIN_TIMEOUT
	_pending_name = clean_name(player_name)
	_refusal = ""
	_pings.clear()
	_clock_offset = 0.0
	return ""


## Leaves (or closes) the room and goes back to being a solo game.
func leave(reason := "") -> void:
	var was_online := online
	if multiplayer.multiplayer_peer and not multiplayer.multiplayer_peer is OfflineMultiplayerPeer:
		multiplayer.multiplayer_peer.close()
	_go_solo()
	if was_online and reason != "":
		left.emit(reason)


## Room setup: a joining player picks who they play, then says they are ready.
func pick(jack: int) -> void:
	if not _connected():
		return
	if is_host():
		_apply_pick(my_id(), jack)
	else:
		_pick.rpc_id(1, jack)


func set_ready(ready: bool) -> void:
	if not _connected():
		return
	if is_host():
		_apply_ready(my_id(), ready)
	else:
		_ready_up.rpc_id(1, ready)


func kick(peer: int) -> void:
	if is_host() and peer != 1:
		_refuse(peer, "THE HOST REMOVED YOU FROM THE ROOM")


## Host: everyone in the lobby who has joined is ready (the host can always
## start alone).
func all_ready() -> bool:
	for peer: int in roster:
		if peer != 1 and not roster[peer].get("ready", false):
			return false
	return true


## Host: the run is starting or moving to the next level. Waiting players
## join in now.
func admit_waiting() -> void:
	if not is_host():
		return
	var changed := false
	for peer: int in roster:
		if roster[peer].get("waiting", false):
			roster[peer]["waiting"] = false
			changed = true
	if changed:
		_bump()
	_push_roster()


func set_in_run(running: bool) -> void:
	in_run = running
	if is_host() and online:
		_push_roster()


# --- messages -----------------------------------------------------------------

## Everyone, this machine included, gets `message(kind, args)`.
func broadcast(kind: String, args: Array = []) -> void:
	if online:
		_msg.rpc(kind, args)
	else:
		_deliver(kind, args, 1)


func to_host(kind: String, args: Array = []) -> void:
	if is_host():
		_deliver(kind, args, my_id())
	else:
		_msg.rpc_id(1, kind, args)


func to_peer(peer: int, kind: String, args: Array = []) -> void:
	if peer == my_id():
		_deliver(kind, args, peer)
	elif online:
		_msg.rpc_id(peer, kind, args)


## Unreliable, for frequent state that the next copy replaces (clock ticks).
func broadcast_fast(kind: String, args: Array = []) -> void:
	if online:
		_msg_fast.rpc(kind, args)


@rpc("any_peer", "call_local", "reliable")
func _msg(kind: String, args: Array) -> void:
	_deliver(kind, args, multiplayer.get_remote_sender_id())


@rpc("any_peer", "call_remote", "unreliable_ordered")
func _msg_fast(kind: String, args: Array) -> void:
	_deliver(kind, args, multiplayer.get_remote_sender_id())


func _deliver(kind: String, args: Array, from: int) -> void:
	if kind == "built":
		built[from] = int(args[0])
		return
	var before := sender
	sender = from if from != 0 else my_id()
	message.emit(kind, args)
	sender = before


## Tell everyone which roster this machine has lumberjacks for.
func report_built() -> void:
	built[my_id()] = roster_version
	broadcast("built", [roster_version])


# --- the shared clock -----------------------------------------------------------

## Seconds on the host's clock, on every machine (clients keep an estimate
## from the quickest recent pings).
func clock() -> float:
	return _local_clock() + _clock_offset


func _local_clock() -> float:
	return Time.get_ticks_usec() / 1000000.0


@rpc("any_peer", "call_remote", "unreliable")
func _ping(sent: float) -> void:
	_pong.rpc_id(multiplayer.get_remote_sender_id(), sent, _local_clock())


@rpc("authority", "call_remote", "unreliable")
func _pong(sent: float, host_time: float) -> void:
	var now := _local_clock()
	var rtt := now - sent
	_pings.append([rtt, host_time + rtt * 0.5 - now])
	if _pings.size() > 12:
		_pings.pop_front()
	var best: Array = _pings[0]
	for p: Array in _pings:
		if p[0] < best[0]:
			best = p
	_clock_offset = best[1]


# --- finding rooms on the local network -----------------------------------------

## Starts (or stops) listening for rooms on the local network. Returns false
## if another program already holds the discovery port.
func listen(on: bool) -> bool:
	if _listener:
		_listener.close()
		_listener = null
	rooms.clear()
	if not on:
		return true
	_listener = PacketPeerUDP.new()
	if _listener.bind(DISCOVERY_PORT) != OK:
		_listener = null
		return false
	return true


func _process(delta: float) -> void:
	if _beacon and online and multiplayer.is_server():
		_beacon_t -= delta
		if _beacon_t <= 0.0:
			_beacon_t = 1.0
			var note := {"game": TAG, "v": VERSION, "name": room_name, "players": roster.size(), "max": MAX_PLAYERS, "port": PORT}
			var data := JSON.stringify(note).to_utf8_buffer()
			for dest in _beacon_to:
				_beacon.set_dest_address(dest, DISCOVERY_PORT)
				_beacon.put_packet(data)
	if _listener:
		_poll_rooms(delta)
	if _joining:
		_join_t -= delta
		if _join_t <= 0.0:
			_joining = false
			leave("COULD NOT REACH THAT ROOM")
	if online and not multiplayer.is_server() and not _joining:
		_ping_t -= delta
		if _ping_t <= 0.0:
			_ping_t = 0.25 if _pings.size() < 6 else 1.0
			_ping.rpc_id(1, _local_clock())


func _poll_rooms(delta: float) -> void:
	var now := _local_clock()
	while _listener.get_available_packet_count() > 0:
		var data := _listener.get_packet()
		var ip := _listener.get_packet_ip()
		var note: Variant = JSON.parse_string(data.get_string_from_utf8())
		if typeof(note) != TYPE_DICTIONARY or note.get("game") != TAG or note.get("v") != VERSION:
			continue
		var port := int(note.get("port", PORT))
		rooms["%s:%d" % [ip, port]] = {
			"name": clean_name(str(note.get("name", "ROOM"))), "players": int(note.get("players", 1)),
			"max": int(note.get("max", MAX_PLAYERS)), "ip": ip, "port": port, "seen": now,
		}
	_rooms_t -= delta
	if _rooms_t <= 0.0:
		_rooms_t = 1.0
		for key: String in rooms.keys():
			if now - float(rooms[key]["seen"]) > 3.0:
				rooms.erase(key)
		rooms_changed.emit()


## One address to read out, even on a machine with several network cards:
## home networks first, then other private ranges, never loopback.
static func best_address() -> String:
	var best := "127.0.0.1"
	var score := -1
	for a: String in IP.get_local_addresses():
		if a.contains(":"):
			continue
		var s := 1
		if a.begins_with("192.168."):
			s = 5
		elif a.begins_with("10."):
			s = 4
		elif a.begins_with("172."):
			var second := a.get_slice(".", 1).to_int()
			s = 3 if second >= 16 and second <= 31 and second != 17 else 2
		elif a.begins_with("127.") or a.begins_with("169.254."):
			s = 0
		if s > score:
			best = a
			score = s
	return best


## Names show in the pixel font: capitals, digits and a little punctuation.
static func clean_name(raw: String) -> String:
	var out := ""
	for ch in raw.to_upper():
		if out.length() >= NAME_LEN:
			break
		if PixelFont.GLYPHS.has(ch) and ch not in ["<", ">", "/"]:
			out += ch
	out = out.strip_edges()
	return out if out != "" else "LUMBERJACK"


## Splits "192.168.1.20:7777" (port optional).
func parse_address(text: String) -> Array:
	text = text.strip_edges()
	var port := PORT
	var colon := text.rfind(":")
	if colon > 0 and text.count(":") == 1:
		port = text.substr(colon + 1).to_int()
		text = text.substr(0, colon)
	if text == "":
		return []
	if port <= 0 or port > 65535:
		return []
	return [text, port]


# --- the handshake ------------------------------------------------------------

func _on_connected() -> void:
	_hello.rpc_id(1, _pending_name, VERSION)


func _on_connection_failed() -> void:
	_joining = false
	leave("COULD NOT REACH THAT ROOM")


func _on_server_disconnected() -> void:
	var reason := _refusal if _refusal != "" else "THE HOST LEFT THE ROOM"
	_joining = false
	leave(reason)


func _on_peer_disconnected(peer: int) -> void:
	if not multiplayer.is_server() or not roster.has(peer):
		return
	var jack := jack_of(peer)
	roster.erase(peer)
	built.erase(peer)
	_bump()
	_push_roster()
	peer_gone.emit(peer, jack)


@rpc("any_peer", "call_remote", "reliable")
func _hello(player_name: String, version: String) -> void:
	if not multiplayer.is_server():
		return
	var peer := multiplayer.get_remote_sender_id()
	if version != VERSION:
		_refuse(peer, "THAT ROOM RUNS ANOTHER VERSION")
		return
	if roster.size() >= MAX_PLAYERS:
		_refuse(peer, "ROOM IS FULL")
		return
	roster[peer] = {"name": clean_name(player_name), "jack": _free_jack(), "ready": false, "waiting": in_run}
	_bump()
	_welcome.rpc_id(peer, Run.snapshot())
	_push_roster()


@rpc("authority", "call_remote", "reliable")
func _welcome(state: Dictionary) -> void:
	_joining = false
	Run.apply_snapshot(state)
	joined.emit()


@rpc("authority", "call_remote", "reliable")
func _refused(reason: String) -> void:
	_refusal = reason


func _refuse(peer: int, reason: String) -> void:
	_refused.rpc_id(peer, reason)
	get_tree().create_timer(0.4, true, false, true).timeout.connect(func() -> void:
		if online and multiplayer.is_server():
			multiplayer.multiplayer_peer.disconnect_peer(peer))


@rpc("authority", "call_local", "reliable")
func _roster(data: Dictionary, version: int, running: bool) -> void:
	if multiplayer.is_server() and online:
		roster_changed.emit()
		return
	for peer: int in roster:
		if not data.has(peer) and peer != my_id():
			peer_gone.emit(peer, jack_of(peer))
	roster = data
	roster_version = version
	in_run = running
	roster_changed.emit()


@rpc("any_peer", "call_remote", "reliable")
func _pick(jack: int) -> void:
	_apply_pick(multiplayer.get_remote_sender_id(), jack)


@rpc("any_peer", "call_remote", "reliable")
func _ready_up(ready: bool) -> void:
	_apply_ready(multiplayer.get_remote_sender_id(), ready)


func _apply_pick(peer: int, jack: int) -> void:
	if not roster.has(peer) or peer == 1 or jack < Crew.HILDE or jack > Crew.OTTO:
		return
	for other: int in roster:
		if other != peer and jack_of(other) == jack:
			return
	roster[peer]["jack"] = jack
	roster[peer]["ready"] = false
	_push_roster()


func _apply_ready(peer: int, ready: bool) -> void:
	if roster.has(peer):
		roster[peer]["ready"] = ready
		_push_roster()


func _free_jack() -> int:
	for jack in [Crew.HILDE, Crew.PIP, Crew.OTTO]:
		var taken := false
		for peer: int in roster:
			taken = taken or jack_of(peer) == jack
		if not taken:
			return jack
	return Crew.OTTO


func _push_roster() -> void:
	if online and multiplayer.is_server():
		_roster.rpc(roster, roster_version, in_run)
	else:
		roster_changed.emit()


func _bump() -> void:
	roster_version += 1


## Solo, or actually in the room (not still knocking on the door).
func _connected() -> bool:
	if not online:
		return true
	return multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED and not _joining


func _go_solo() -> void:
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	online = false
	_joining = false
	in_run = false
	_beacon = null
	room_address = ""
	roster = {1: {"name": "BARNABY", "jack": Crew.BARNABY, "ready": true, "waiting": false}}
	built = {1: roster_version}
	_clock_offset = 0.0
	_pings.clear()
