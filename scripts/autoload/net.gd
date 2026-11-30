extends Node
## Rooms over the network: one player hosts, up to three friends join from
## their own computers, one lumberjack each, over Godot's high-level
## multiplayer API.
##
## A room lives on the room server (relay/, see RelayPeer) under a five-letter
## code. The host reads the code out, and friends type it in. No ports, no
## router settings, no other programs. If the server can't be reached, the
## room opens on this computer instead (ENet, port 7777), for friends on the
## same Wi-Fi. Friends can also knock on a typed address, or on a room found
## on the local network.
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
## Knocking on the door. A newcomer is not a player until the handshake is
## done (SceneMultiplayer's authentication step, before any game message can
## pass): it sends a small JSON hello with the game, its version and a name,
## and the host answers "come in" or says why not (full, another version).
## Port scanners and strangers never reach the game, and since the hello is
## plain JSON, any later version can still tell this one what it runs. A
## "probe" hello is answered and sent away without taking a seat: a new room
## knocks on its own door that way (room_check), and NetCheck uses it too.
##
## Every message from another machine is checked before the game sees it
## (_admit): its shape and size, that only the host sends the host's
## messages, and how fast each player sends. Bad ones are dropped and
## counted; a player who keeps sending them is sent away.
##
## Opening a room also asks the router, in a background thread, to open the
## room's port and tell us the internet address (UPnP), so the lobby can read
## out one address for friends at home and one for friends far away. The port
## is handed back when the room closes or the game quits.
##
##
## Ports: a room listens on UDP 7777 and announces itself to the local network
## once a second on UDP 7778. HB_PORT moves both (HB_PORT and HB_PORT + 1) for
## running test rooms side by side; HB_NO_UPNP=1 leaves the router alone.

signal roster_changed
signal rooms_changed
signal joined
signal left(reason: String)
signal peer_gone(peer: int, jack: int)
signal message(kind: String, args: Array)
## The room's internet address, its port or its self-check moved on.
signal room_status_changed
## A probe knock (probe_room) got its answer, or none.
signal probed(ok: bool, detail: String)

const DEFAULT_PORT := 7777
const DEFAULT_DISCOVERY_PORT := 7778
const MAX_PLAYERS := 4
## Bump whenever what travels between machines changes.
const VERSION := "homeward-5"
const TAG := "homeward-bough"
const NAME_LEN := 10
## Seconds from typing an address to standing in the lobby.
const JOIN_TIMEOUT := 8.0
## Seconds a knock has to say hello before the host stops listening to it.
const HELLO_TIMEOUT := 5.0
## ENet drops a peer whose packets go unanswered: never before TIMEOUT_MIN ms,
## always by TIMEOUT_MAX ms. A host that vanished is noticed in a few seconds;
## a slow line that still answers now and then is never dropped.
const TIMEOUT_LIMIT := 32
const TIMEOUT_MIN := 3000
const TIMEOUT_MAX := 6000
## Seconds the router keeps the room's port open (renewed while it is open).
const LEASE := 7200
## Seconds a closed room lingers so its goodbye reaches everyone.
const CLOSE_LINGER := 1.0

## The room server. HB_RELAY overrides it (a test server, e.g.
## ws://127.0.0.1:8787 from `npx wrangler dev` in relay/), and HB_RELAY=off
## leaves it out (rooms open on this computer only).
const RELAY_URL := "wss://chop-chop-home-relay.chop-chop-home-relay.workers.dev"
## Room codes: five of these letters (no I or O, they look like 1 and 0).
const CODE_LETTERS := "ABCDEFGHJKLMNPQRSTUVWXYZ"
const CODE_LENGTH := 5
## Seconds the room server has to open a room before the host gives up on it.
const RELAY_TIMEOUT := 8.0

## What players are told, in the pixel font's glyphs.
const SAY_WEB := "ROOMS NEED THE DOWNLOAD VERSION"
const SAY_NO_RELAY := "CANNOT REACH THE ROOM SERVER. CHECK YOUR INTERNET, OR WAIT A MINUTE"
const SAY_NO_ROOM := "NO ROOM WITH THE CODE %s"
const SAY_RELAY_LOST := "LOST THE ROOM SERVER. CHECK YOUR INTERNET"
const SAY_ROOM_TIME := "THE ROOM WAS OPEN 12 HOURS AND CLOSED. OPEN A NEW ONE"
const SAY_BAD_ADDRESS := "THAT ADDRESS LOOKS WRONG"
const SAY_NO_NAME := "CANNOT FIND %s. CHECK THE SPELLING"
const SAY_NO_ANSWER := "NO ANSWER FROM %s. IS THE ROOM OPEN?"
const SAY_STRANGER := "%s ANSWERED, BUT NOT LIKE A ROOM. AN OLD VERSION?"
const SAY_FULL := "ROOM IS FULL"
const SAY_OLDER := "THAT ROOM RUNS AN OLDER VERSION. THE HOST NEEDS TO UPDATE"
const SAY_NEWER := "THAT ROOM RUNS A NEWER VERSION. UPDATE THE GAME TO JOIN"
const SAY_VERSION := "THAT ROOM RUNS ANOTHER VERSION"
const SAY_CLOSED := "THE HOST CLOSED THE ROOM"
const SAY_LOST := "LOST THE ROOM. THE HOST STOPPED ANSWERING"
const SAY_KICKED := "THE HOST REMOVED YOU FROM THE ROOM"
const SAY_SPAM := "THE ROOM SENT YOU AWAY: TOO MANY BAD MESSAGES"
const SAY_BUSY := "PORT %d IS BUSY. IS ANOTHER ROOM OPEN?"

## Message kinds only the host sends: the campaign's flow, the level clock,
## dialogue and cutscenes. From anyone else they are dropped.
const HOST_ONLY := ["load", "go", "finish", "regroup", "to_lobby", "lt", "dlg_open", "dlg_line", "dlg_close", "cut", "cut_skip", "cut_done"]
## The most a player's message may carry: values counted all the way down,
## nesting, letters in one string, letters in its kind.
const MAX_ITEMS := 2048
const MAX_DEPTH := 8
const MAX_TEXT := 1024
const MAX_KIND := 24
## Messages a second a player may send (the host is not limited), with room
## for a burst. A player refused STRIKES times is sent away.
const RATE := 120.0
const BURST := 480.0
const STRIKES := 400
## The Join list: rooms in all, and rooms one computer may announce.
const MAX_ROOMS := 12
const ROOMS_PER_ADDRESS := 3
## Level events (kind "e") call a method by name on every machine. Only the
## game's own methods may be called that way: anything these engine classes
## already have (free, set, call, add_child...) is refused.
const ENGINE_BASES := ["CharacterBody2D", "AnimatableBody2D", "RigidBody2D", "Area2D", "Sprite2D", "CPUParticles2D", "Line2D", "Polygon2D", "Control", "CanvasLayer", "Timer"]
const VIRTUALS := ["_init", "_ready", "_enter_tree", "_exit_tree", "_process", "_physics_process", "_input", "_unhandled_input", "_unhandled_key_input", "_draw", "_notification", "_set", "_get", "_to_string"]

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
## The one line the host reads out to friends at home, e.g. 192.168.1.20:7777.
var room_address := ""
## The room's code on the room server, e.g. "KXQPA" ("" until it opens).
var room_code := ""
## The room server, for the host: "opening", "open", "failed" (the room opened
## on this computer instead) or "" (no room, or not asked).
var relay_state := ""
## The code this player's rooms try first, so friends can keep the same one.
var preferred_code := ""
## Host: each friend's round trip in ms, measured by the host (room server
## rooms have no ENet statistics).
var _rtts := {}
var _hping_t := 0.0
var _relay_t := 0.0
var _relay_tries := 0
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

## A private copy for NetCheck or a room's self-check (several side by side
## in one game, each under its own SceneMultiplayer): it leaves the campaign
## (Run), the router and self-checks alone, and its beacon is marked so real
## Join lists skip it.
var isolated := false
## The version this machine says in its hello (NetCheck says another one to
## hear the refusal).
var hello_version := VERSION
## Messages from other machines that _admit dropped, and why the last one was.
var rejected := 0
var last_rejection := ""
## peer -> round trip to the host in milliseconds (the host shares them).
var pings := {}
## Where a join has got to: "looking" (up a computer's name), "knocking",
## "greeting" (the door opened, hello sent), "entering", or "".
var join_stage := ""
## The address being joined, as a player reads it.
var join_target := ""
## The room's internet side, from the router: the address ("" if unknown), and
## whether its port is open: "asking", "opened", "refused", "behind" (another
## router stands in front of this one), "none" (no router answered) or "off".
var public_address := ""
var upnp := ""
## The host's knock on its own door: "checking", "ok", "local" (it answers on
## this computer but not on its network address) or "fail".
var room_check := ""
## Addresses beacons were heard from (NetCheck tells loopback copies apart
## from real broadcasts).
var heard_from := {}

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
var _table_t := 0.0
## Client: when the host was last heard from (pongs, ping tables, welcome).
var _heard_t := 0.0
var _join_t := 0.0
var _joining := false
var _join_port := 0
var _join_host := ""
var _resolving := -1
var _pending_name := ""
## Client: the host's last word before it sent us away, and whether the line
## has just been lost (the leaving waits for the multiplayer's poll to end).
var _farewell := ""
var _losing := false
var _probe := false
var _hosting := false
var _my_id := 1
## A room just closed, kept alive a moment so its goodbyes arrive.
var _closing: MultiplayerPeer
var _closing_until := 0.0
## Host: knocks let in but not yet arrived (peer -> name), knocks answered
## (peer -> true), peers to drop once their answer is on its way (peer -> time).
var _arriving := {}
var _answered := {}
var _send_off := {}
## Host and clients: peer -> [tokens, time] for each sender's message rate.
var _buckets := {}
var _strikes := {}
## The router: one background job at a time, the next one waiting, and the
## gateway a port is open on.
var _router: Thread
var _router_next := Callable()
var _router_upnp: UPNP
var _router_port := 0
var _router_renew := 0.0
var _self_check: Node
static var _engine_methods := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var override := OS.get_environment("HB_PORT").to_int()
	if override > 0:
		PORT = override
		DISCOVERY_PORT = override + 1
	var api := multiplayer as SceneMultiplayer
	api.auth_callback = _on_auth
	api.auth_timeout = HELLO_TIMEOUT
	multiplayer.peer_authenticating.connect(_on_knock)
	multiplayer.peer_authentication_failed.connect(_on_knock_failed)
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connection_failed.connect(_on_host_lost)
	multiplayer.server_disconnected.connect(_on_host_lost)
	_go_solo()


func _exit_tree() -> void:
	# A private copy never touches the real room, whatever its branch became.
	if isolated and multiplayer == get_tree().get_multiplayer():
		return
	# Quitting with a room open: say goodbye, and give the router its port back.
	if online:
		leave("")
	_finish_closing(0.3, true)
	_router_finish()


# --- who is here --------------------------------------------------------------

func my_id() -> int:
	return _my_id if online else 1


func is_host() -> bool:
	return not online or _hosting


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


## How the line to the room feels: 0 fine, 1 slow, 2 struggling (a small
## marker shows while playing).
func quality() -> int:
	if not online or _joining:
		return 0
	var worst := 0
	if _hosting:
		for peer: int in pings:
			worst = maxi(worst, int(pings[peer]))
	else:
		if _local_clock() - _heard_t > 2.5:
			return 2
		worst = int(pings.get(my_id(), 0))
	return 2 if worst > 300 else (1 if worst > 150 else 0)


## The address friends far away type, once the router has told us ("" if not).
func public_room_address() -> String:
	return "%s:%d" % [public_address, PORT] if public_address != "" else ""


# --- rooms --------------------------------------------------------------------

## Opens a room: on the room server if it answers, else on this computer.
## Returns an error to show, or "" (the lobby opens at once; relay_state and
## room_code follow as the server answers).
func host_room(player_name: String) -> String:
	leave("")
	room_name = clean_name(player_name)
	if relay_url() != "" and not isolated:
		_relay_tries = 0
		_open_relay_room(preferred_code if is_code(preferred_code) else new_code())
		return ""
	return _open_direct_room()


## The room server's address, or "" if rooms stay on this computer.
static func relay_url() -> String:
	var env := OS.get_environment("HB_RELAY")
	if env == "off":
		return ""
	return env if env != "" else RELAY_URL


## Five random code letters.
static func new_code() -> String:
	var out := ""
	for i in CODE_LENGTH:
		out += CODE_LETTERS[randi() % CODE_LETTERS.length()]
	return out


## Whether a player typed a room code (any case, spaces ignored).
static func is_code(text: String) -> bool:
	var t := text.strip_edges().replace(" ", "").to_upper()
	if t.length() != CODE_LENGTH:
		return false
	for ch in t:
		if not CODE_LETTERS.contains(ch):
			return false
	return true


func _open_relay_room(code: String) -> void:
	var peer := RelayPeer.new()
	peer.create_host(relay_url(), code)
	multiplayer.multiplayer_peer = peer
	online = true
	_hosting = true
	_my_id = 1
	in_run = false
	room_code = ""
	relay_state = "opening"
	_relay_t = RELAY_TIMEOUT
	if roster.size() != 1 or not roster.has(1) or roster[1].get("name") != room_name:
		roster = {1: {"name": room_name, "jack": Crew.BARNABY, "ready": true, "waiting": false}}
		pings = {}
		_bump()
	roster_changed.emit()
	room_status_changed.emit()


## The room server opened the room, refused the code, or never answered.
func _watch_relay(delta: float) -> void:
	var peer := multiplayer.multiplayer_peer as RelayPeer
	if peer == null:
		return
	var status := peer.get_connection_status()
	if relay_state == "opening":
		_relay_t -= delta
		if status == MultiplayerPeer.CONNECTION_CONNECTED:
			relay_state = "open"
			room_code = peer.code
			preferred_code = peer.code
			_start_beacon()
			_check_own_room()
			room_status_changed.emit()
		elif status == MultiplayerPeer.CONNECTION_DISCONNECTED and peer.error == "taken" and _relay_tries < 5:
			_relay_tries += 1
			_open_relay_room(new_code())
		elif status == MultiplayerPeer.CONNECTION_DISCONNECTED or _relay_t <= 0.0:
			peer.close()
			_relay_fallback()
	elif relay_state == "open" and status == MultiplayerPeer.CONNECTION_DISCONNECTED:
		var why := SAY_ROOM_TIME if peer.error == "time" else SAY_RELAY_LOST
		leave("")
		left.emit(why)


## The room server is out of reach: open the room on this computer for
## friends on the same Wi-Fi (the browser build cannot, and gives up).
func _relay_fallback() -> void:
	# Wi-Fi only: the router is not asked to open a port to the internet.
	var err := _open_direct_room(false) if not OS.has_feature("web") else SAY_NO_RELAY
	if err != "":
		leave("")
		left.emit(err if err != SAY_WEB else SAY_NO_RELAY)
		return
	relay_state = "failed"
	room_status_changed.emit()


## Opens the room on this computer (ENet on PORT). Returns an error, or "".
## `ask_router`: also ask the router to open the port to the internet (UPnP).
func _open_direct_room(ask_router := true) -> String:
	if OS.has_feature("web"):
		return SAY_WEB
	if not port_free(PORT):
		return SAY_BUSY % PORT
	var peer := ENetMultiplayerPeer.new()
	# Connections to spare beyond the three friends the room seats, so a
	# fifth knock (or a probe) can still be answered instead of met by silence.
	if peer.create_server(PORT, MAX_PLAYERS + 1) != OK:
		return SAY_BUSY % PORT
	multiplayer.multiplayer_peer = peer
	online = true
	_hosting = true
	_my_id = 1
	in_run = false
	if roster.size() != 1 or not roster.has(1) or roster[1].get("name") != room_name:
		roster = {1: {"name": room_name, "jack": Crew.BARNABY, "ready": true, "waiting": false}}
		pings = {}
		_bump()
	room_address = "%s:%d" % [best_address(), PORT]
	_start_beacon()
	if not isolated:
		if ask_router:
			_open_router()
		_check_own_room()
	roster_changed.emit()
	return ""


## Announces the room on the local network once a second (with its code, for
## a room on the room server).
func _start_beacon() -> void:
	if OS.has_feature("web"):
		return
	_beacon = PacketPeerUDP.new()
	_beacon.set_broadcast_enabled(true)
	_beacon_to = ["255.255.255.255", "127.0.0.1"]
	var mine := best_address()
	if mine.count(".") == 3 and not mine.begins_with("127."):
		_beacon_to.append(mine.substr(0, mine.rfind(".")) + ".255")
	_beacon_t = 0.0


## Knocks on a room's door: an IP address (v4 or v6) or a computer's name,
## looked up in the background. Returns an error to show, or "" (then wait
## for `joined` or `left`).
func join_room(address: String, port: int, player_name: String) -> String:
	leave("")
	if is_code(address) and relay_url() != "":
		return _join_code(address.strip_edges().replace(" ", "").to_upper(), player_name)
	if OS.has_feature("web"):
		return SAY_WEB
	address = address.strip_edges().trim_prefix("[").trim_suffix("]")
	if address == "" or port <= 0 or port > 65535:
		return SAY_BAD_ADDRESS
	online = true
	_joining = true
	_join_t = JOIN_TIMEOUT
	_join_port = port
	_pending_name = clean_name(player_name)
	_farewell = ""
	join_target = readable(address, port)
	_join_host = address.to_upper().left(30)
	if address.is_valid_ip_address():
		var err := _knock(address)
		if err != "":
			_go_solo()
		return err
	join_stage = "looking"
	_resolving = IP.resolve_hostname_queue_item(address, IP.TYPE_ANY)
	return ""


## Knocks on a room on the room server by its code.
func _join_code(code: String, player_name: String) -> String:
	var peer := RelayPeer.new()
	if peer.create_client(relay_url(), code) != OK:
		return SAY_NO_RELAY
	multiplayer.multiplayer_peer = peer
	online = true
	_joining = true
	_join_t = JOIN_TIMEOUT
	_pending_name = clean_name(player_name)
	_farewell = ""
	join_target = "ROOM " + code
	_join_host = code
	_my_id = peer.get_unique_id()
	join_stage = "knocking"
	return ""


## Why a room server line closed, in words for the player ("" if unknown).
func _relay_reason(peer: RelayPeer) -> String:
	match peer.error:
		"no_room":
			return SAY_NO_ROOM % peer.code
		"full":
			return SAY_FULL
		"closed":
			return SAY_CLOSED
		"kicked":
			return SAY_KICKED
		"unreachable":
			return SAY_NO_RELAY
		"lost":
			return SAY_RELAY_LOST if join_stage == "" else SAY_NO_RELAY
		"time":
			return SAY_ROOM_TIME
	return ""


## Knocks on a room only to hear it answer, without taking a seat (a new
## room's self-check, NetCheck). Ends with `probed(ok, detail)`.
func probe_room(address: String, port: int) -> void:
	var err := join_room(address, port, "PROBE")
	if err != "":
		probed.emit(false, err)
	else:
		_probe = true


## Leaves (or closes) the room and goes back to being a solo game. A host
## tells everyone first, so friends read "THE HOST CLOSED THE ROOM" at once
## instead of waiting for the line to go quiet.
func leave(reason := "") -> void:
	var was_online := online
	_finish_closing(0.0)
	var relay := multiplayer.multiplayer_peer as RelayPeer
	if relay:
		if _hosting and relay.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED and not multiplayer.get_peers().is_empty():
			_goodbye.rpc(SAY_CLOSED)
		# The last batch and the goodbye go out while the socket closes.
		relay.close()
		_closing = relay
		_closing_until = _local_clock() + CLOSE_LINGER
	var peer := multiplayer.multiplayer_peer as ENetMultiplayerPeer
	if peer:
		if _hosting and peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED and not multiplayer.get_peers().is_empty():
			_goodbye.rpc(SAY_CLOSED)
			peer.host.flush()
			# ENet drops whatever is still unread when a disconnect lands, so the
			# goodbye gets a moment to arrive before the door shuts.
			_closing = peer
			_closing_until = _local_clock() + CLOSE_LINGER
		else:
			peer.close()
	_close_extras()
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
	if online and is_host() and peer != 1 and roster.has(peer):
		_goodbye.rpc_id(peer, SAY_KICKED)
		_send_away(peer)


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
	if not online:
		_deliver(kind, args, 1)
	elif not _losing:
		_msg.rpc(kind, args)


func to_host(kind: String, args: Array = []) -> void:
	if is_host():
		_deliver(kind, args, my_id())
	elif not _losing:
		_msg.rpc_id(1, kind, args)


func to_peer(peer: int, kind: String, args: Array = []) -> void:
	if peer == my_id():
		_deliver(kind, args, peer)
	elif online and not _losing:
		_msg.rpc_id(peer, kind, args)


## Unreliable, for frequent state that the next copy replaces (clock ticks).
func broadcast_fast(kind: String, args: Array = []) -> void:
	if online and not _losing:
		_msg_fast.rpc(kind, args)


## NetCheck: sends a message exactly as given, unchecked, to prove that the
## other side checks it.
func send_raw(peer: int, kind: Variant, args: Variant) -> void:
	if online:
		_msg.rpc_id(peer, kind, args)


@rpc("any_peer", "call_local", "reliable")
func _msg(kind: Variant, args: Variant) -> void:
	var from := multiplayer.get_remote_sender_id()
	if _admit(from, kind, args):
		_deliver(String(kind), args, from)


@rpc("any_peer", "call_remote", "unreliable_ordered")
func _msg_fast(kind: Variant, args: Variant) -> void:
	var from := multiplayer.get_remote_sender_id()
	if _admit(from, kind, args):
		_deliver(String(kind), args, from)


func _deliver(kind: String, args: Array, from: int) -> void:
	if kind == "built":
		if args.size() == 1 and typeof(args[0]) == TYPE_INT:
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


# --- checking what arrives ------------------------------------------------------

## Every message from another machine passes through here first. Returns
## false (and counts it) if the game must not see it.
func _admit(from: int, kind: Variant, args: Variant) -> bool:
	var why := _judge(from, kind, args)
	if why == "":
		return true
	rejected += 1
	last_rejection = why
	if online and _hosting and from != 1:
		var strikes := int(_strikes.get(from, 0)) + 1
		_strikes[from] = strikes
		if strikes == STRIKES and roster.has(from):
			_goodbye.rpc_id(from, SAY_SPAM)
			_send_away(from)
	return false


## Why a message must be dropped, or "" if it may pass.
func _judge(from: int, kind: Variant, args: Variant) -> String:
	if from == my_id() or from == 0:
		return ""  # our own, through call_local
	if typeof(kind) != TYPE_STRING and typeof(kind) != TYPE_STRING_NAME:
		return "its kind is not a word"
	if typeof(args) != TYPE_ARRAY:
		return "it carries no list"
	var k := String(kind)
	if k.is_empty() or k.length() > MAX_KIND:
		return "its kind is too long"
	if from == 1:
		return ""  # the host runs the room
	if k in HOST_ONLY:
		return "only the host sends " + k
	if online and _hosting and not roster.has(from):
		return "the sender is not in the room"
	if not _spend(from):
		return "too many messages"
	if _weight(args, 0) > MAX_ITEMS:
		return "it is too big"
	if k == "e" and not _fair_call(args):
		return "it calls something it must not"
	return ""


## One message from `from`, if its rate allows (a refilling bucket of BURST).
func _spend(from: int) -> bool:
	var now := _local_clock()
	var bucket: Array = _buckets.get(from, [BURST, now])
	var tokens := minf(BURST, float(bucket[0]) + (now - float(bucket[1])) * RATE)
	var ok := tokens >= 1.0
	_buckets[from] = [tokens - 1.0 if ok else tokens, now]
	return ok


## How many values a message carries, counted all the way down; too deep or
## too long counts as too many (and counting stops once past the limit).
func _weight(v: Variant, depth: int) -> int:
	if depth > MAX_DEPTH:
		return MAX_ITEMS + 1
	match typeof(v):
		TYPE_ARRAY:
			var n := 1
			for item: Variant in v:
				n += _weight(item, depth + 1)
				if n > MAX_ITEMS:
					break
			return n
		TYPE_DICTIONARY:
			var n := 1
			for key: Variant in v:
				n += _weight(key, depth + 1) + _weight(v[key], depth + 1)
				if n > MAX_ITEMS:
					break
			return n
		TYPE_STRING, TYPE_STRING_NAME, TYPE_NODE_PATH:
			var length := str(v).length()
			return MAX_ITEMS + 1 if length > MAX_TEXT else 1 + length / 64
		TYPE_PACKED_BYTE_ARRAY:
			return 1 + (v as PackedByteArray).size() / 64
		TYPE_PACKED_INT32_ARRAY, TYPE_PACKED_INT64_ARRAY, TYPE_PACKED_FLOAT32_ARRAY, TYPE_PACKED_FLOAT64_ARRAY, TYPE_PACKED_STRING_ARRAY, TYPE_PACKED_VECTOR2_ARRAY, TYPE_PACKED_VECTOR3_ARRAY, TYPE_PACKED_COLOR_ARRAY, TYPE_PACKED_VECTOR4_ARRAY:
			return 1 + v.size()
	return 1


## A level event: [serial, entity id, method, args], naming a game method.
func _fair_call(args: Array) -> bool:
	if args.size() != 4 or typeof(args[3]) != TYPE_ARRAY:
		return false
	if typeof(args[2]) != TYPE_STRING and typeof(args[2]) != TYPE_STRING_NAME:
		return false
	return not engine_method(String(args[2]))


## Whether `method` belongs to the engine rather than the game's own scripts.
static func engine_method(method: String) -> bool:
	if _engine_methods.has(method):
		return _engine_methods[method]
	var engine := method in VIRTUALS or method.is_empty()
	for cls: String in ENGINE_BASES:
		engine = engine or ClassDB.class_has_method(cls, method)
	if _engine_methods.size() > 512:
		_engine_methods.clear()
	_engine_methods[method] = engine
	return engine


# --- the shared clock -----------------------------------------------------------

## Seconds on the host's clock, on every machine (clients keep an estimate
## from the quickest recent pings).
func clock() -> float:
	return _local_clock() + _clock_offset


## How many pings the clock estimate rests on (NetCheck waits for a few).
func clock_samples() -> int:
	return _pings.size()


## The quickest recent round trip to the host, in seconds: the clock estimate
## is never further off than half of it.
func best_round_trip() -> float:
	var best := 0.0
	for p: Array in _pings:
		best = p[0] if best == 0.0 else minf(best, p[0])
	return best


func _local_clock() -> float:
	return Time.get_ticks_usec() / 1000000.0


@rpc("any_peer", "call_remote", "unreliable")
func _ping(sent: Variant) -> void:
	var from := multiplayer.get_remote_sender_id()
	if not _hosting or typeof(sent) != TYPE_FLOAT or not roster.has(from) or not _spend(from):
		return
	_pong.rpc_id(from, sent, _local_clock())


@rpc("authority", "call_remote", "unreliable")
func _pong(sent: Variant, host_time: Variant) -> void:
	if typeof(sent) != TYPE_FLOAT or typeof(host_time) != TYPE_FLOAT:
		return
	var now := _local_clock()
	var rtt := now - float(sent)
	if rtt < 0.0 or rtt > 10.0:
		return
	_heard_t = now
	_pings.append([rtt, float(host_time) + rtt * 0.5 - now])
	if _pings.size() > 12:
		_pings.pop_front()
	var best: Array = _pings[0]
	for p: Array in _pings:
		if p[0] < best[0]:
			best = p
	_clock_offset = best[1]


## Host, once a second on a room server room: a ping each friend sends
## straight back, so the host knows everyone's round trip.
@rpc("authority", "call_remote", "unreliable")
func _hping(sent: Variant) -> void:
	if typeof(sent) == TYPE_FLOAT:
		_hpong.rpc_id(1, sent)


@rpc("any_peer", "call_remote", "unreliable")
func _hpong(sent: Variant) -> void:
	var from := multiplayer.get_remote_sender_id()
	if not _hosting or typeof(sent) != TYPE_FLOAT or not roster.has(from) or not _spend(from):
		return
	var rtt := _local_clock() - float(sent)
	if rtt >= 0.0 and rtt < 10.0:
		_rtts[from] = rtt * 1000.0


## Host, once a second: everyone's round trip, for the lobby.
@rpc("authority", "call_remote", "unreliable")
func _ping_table(table: Variant) -> void:
	if typeof(table) != TYPE_DICTIONARY or (table as Dictionary).size() > MAX_PLAYERS + 2:
		return
	_heard_t = _local_clock()
	pings.clear()
	for peer: Variant in table:
		if typeof(peer) == TYPE_INT and typeof(table[peer]) == TYPE_INT:
			pings[peer] = table[peer]


# --- finding rooms on the local network -----------------------------------------

## Starts (or stops) listening for rooms on the local network. Returns false
## if another program already holds the discovery port.
func listen(on: bool) -> bool:
	if _listener:
		_listener.close()
		_listener = null
	rooms.clear()
	heard_from.clear()
	if not on:
		return true
	if OS.has_feature("web"):
		return false
	_listener = PacketPeerUDP.new()
	# A roomy receive buffer: one huge junk datagram must not crowd out beacons.
	if _listener.bind(DISCOVERY_PORT, "*", 1 << 20) != OK:
		_listener = null
		return false
	return true


func _process(delta: float) -> void:
	if online and _hosting:
		_watch_relay(delta)
	if online and _hosting:
		_host_tick(delta)
	if _closing:
		_finish_closing(_closing_until - _local_clock())
	if _listener:
		_poll_rooms(delta)
	if _losing:
		pass  # on the way out (see _on_host_lost)
	elif _joining:
		_join_tick(delta)
	elif online and not _hosting:
		_ping_t -= delta
		if _ping_t <= 0.0:
			_ping_t = 0.25 if _pings.size() < 6 else 1.0
			_ping.rpc_id(1, _local_clock())
	if _router and not _router.is_alive():
		_router_done(_router.wait_to_finish())


## Host: the beacon, knocks waiting to be sent off, the ping table, the router.
func _host_tick(delta: float) -> void:
	var now := _local_clock()
	if _beacon:
		_beacon_t -= delta
		if _beacon_t <= 0.0:
			_beacon_t = 1.0
			var note := {"game": TAG, "v": VERSION, "name": room_name, "players": roster.size(), "max": MAX_PLAYERS, "port": PORT}
			if room_code != "":
				note["code"] = room_code
			if isolated:
				note["check"] = true
			var data := JSON.stringify(note).to_utf8_buffer()
			for dest in _beacon_to:
				_beacon.set_dest_address(dest, DISCOVERY_PORT)
				_beacon.put_packet(data)
	for peer: int in _send_off.keys():
		if now >= float(_send_off[peer]):
			_send_off.erase(peer)
			(multiplayer as SceneMultiplayer).disconnect_peer(peer)
	var enet := multiplayer.multiplayer_peer as ENetMultiplayerPeer
	var relay := multiplayer.multiplayer_peer as RelayPeer
	if relay and relay.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
		_hping_t -= delta
		if _hping_t <= 0.0:
			_hping_t = 1.0
			_hping.rpc(_local_clock())
	_table_t -= delta
	if _table_t <= 0.0 and (enet or relay):
		_table_t = 1.0
		pings = {}
		for peer: int in multiplayer.get_peers():
			if roster.has(peer):
				if enet:
					pings[peer] = int(enet.get_peer(peer).get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME))
				elif _rtts.has(peer):
					pings[peer] = int(_rtts[peer])
		if not pings.is_empty():
			_ping_table.rpc(pings)
	if upnp == "opened":
		_router_renew -= delta
		if _router_renew <= 0.0:
			_router_renew = LEASE / 2.0
			_router_job(_router_open.bind(PORT, LEASE))


func _rooms_from(ip: String) -> int:
	var n := 0
	for key: String in rooms:
		n += 1 if rooms[key]["ip"] == ip else 0
	return n


func _poll_rooms(delta: float) -> void:
	var now := _local_clock()
	var n := 0
	while _listener.get_available_packet_count() > 0 and n < 256:
		n += 1
		var data := _listener.get_packet()
		var ip := _listener.get_packet_ip()
		var note := _read_note(data)
		if note.get("game") != TAG or note.get("v") != VERSION:
			continue
		if note.get("check", false) and not isolated:
			continue  # a NetCheck room, not one to join
		var port := _num(note.get("port"))
		var key := "%s:%d" % [ip, port]
		if port <= 0 or port > 65535:
			continue
		if heard_from.size() < 64:
			heard_from[ip] = true
		if not rooms.has(key) and (rooms.size() >= MAX_ROOMS or _rooms_from(ip) >= ROOMS_PER_ADDRESS):
			continue  # a list kept short, and one noisy computer cannot fill it
		rooms[key] = {
			"name": clean_name(str(note.get("name", "ROOM"))), "players": clampi(_num(note.get("players")), 1, MAX_PLAYERS),
			"max": MAX_PLAYERS, "ip": ip, "port": port, "seen": now,
			"code": str(note.get("code", "")) if is_code(str(note.get("code", ""))) else "",
		}
	_rooms_t -= delta
	if _rooms_t <= 0.0:
		_rooms_t = 1.0
		for key: String in rooms.keys():
			if now - float(rooms[key]["seen"]) > 3.0:
				rooms.erase(key)
		rooms_changed.emit()


# --- addresses ------------------------------------------------------------------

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


## Whether an IPv4 address belongs to a private network (home, office, or a
## provider's shared range), so nobody on the internet can reach it directly.
static func is_private(ip: String) -> bool:
	if ip.count(".") != 3:
		return false
	var a := ip.get_slice(".", 0).to_int()
	var b := ip.get_slice(".", 1).to_int()
	return a == 10 or a == 127 or (a == 192 and b == 168) or (a == 172 and b >= 16 and b <= 31) or (a == 100 and b >= 64 and b <= 127) or (a == 169 and b == 254)


## Whether a room could open on `port` (nothing on this computer holds it).
static func port_free(port: int) -> bool:
	var udp := PacketPeerUDP.new()
	var ok := udp.bind(port) == OK
	udp.close()
	return ok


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


## An address as players read it in messages: capitals, IPv6 without a port.
static func readable(address: String, port: int) -> String:
	var text := address.to_upper() if address.contains(":") else "%s:%d" % [address.to_upper(), port]
	return text if text.length() <= 30 else text.substr(0, 27) + "..."


## Splits "192.168.1.20:7777" (port optional).
func parse_address(text: String) -> Array:
	return split_address(text, PORT)


## What a player typed, as [host, port]: "192.168.1.20", "192.168.1.20:7777",
## "myhouse.example.net:7777", "[2001:db8::1]:7777" or a bare IPv6 address.
## Returns [] if it cannot be an address.
static func split_address(text: String, default_port: int) -> Array:
	text = text.strip_edges()
	var host := text
	var port_text := ""
	if text.begins_with("["):
		var close := text.find("]")
		if close < 0:
			return []
		host = text.substr(1, close - 1)
		var rest := text.substr(close + 1)
		if rest != "":
			if not rest.begins_with(":"):
				return []
			port_text = rest.substr(1)
			if port_text == "":
				return []
		if not host.is_valid_ip_address() or not host.contains(":"):
			return []
	elif text.count(":") == 1:
		host = text.get_slice(":", 0)
		port_text = text.get_slice(":", 1)
		if port_text == "":
			return []
	elif text.count(":") > 1:
		if not text.is_valid_ip_address():
			return []
	var port := default_port
	if port_text != "":
		if not port_text.is_valid_int() or port_text.begins_with("+") or port_text.begins_with("-"):
			return []
		port = port_text.to_int()
	if port <= 0 or port > 65535 or host == "":
		return []
	if not host.is_valid_ip_address():
		# A number with dots that is not an IP address is a typo, not a name.
		if host.replace(".", "").is_valid_int() or not _is_hostname(host):
			return []
	return [host.to_lower(), port]


## Letters, digits and hyphens in dot-separated labels, like a computer's name.
static func _is_hostname(host: String) -> bool:
	if host.length() > 253 or host.ends_with("."):
		return false
	for label in host.split("."):
		if label.is_empty() or label.length() > 63 or label.begins_with("-") or label.ends_with("-"):
			return false
		for ch in label:
			if not (ch >= "a" and ch <= "z") and not (ch >= "A" and ch <= "Z") and not (ch >= "0" and ch <= "9") and ch != "-":
				return false
	return true


# --- the handshake ------------------------------------------------------------

## Joiner: start the knock itself, now that we have an IP address.
func _knock(ip: String) -> String:
	var peer := ENetMultiplayerPeer.new()
	if peer.create_client(ip, _join_port) != OK:
		return SAY_NO_ANSWER % join_target
	_tune(peer.get_peer(1))
	multiplayer.multiplayer_peer = peer
	_my_id = peer.get_unique_id()
	join_stage = "knocking"
	return ""


## Joiner: a computer's name being looked up, and the clock on the whole join.
func _join_tick(delta: float) -> void:
	if join_stage == "looking":
		match IP.get_resolve_item_status(_resolving):
			IP.RESOLVER_STATUS_DONE:
				var ip := _pick_address(IP.get_resolve_item_addresses(_resolving))
				_forget_lookup()
				var err := _knock(ip) if ip != "" else SAY_NO_NAME % _join_host
				if err != "":
					_fail(err)
					return
			IP.RESOLVER_STATUS_ERROR, IP.RESOLVER_STATUS_NONE:
				_forget_lookup()
				_fail(SAY_NO_NAME % _join_host)
				return
	_join_t -= delta
	if _join_t <= 0.0:
		match join_stage:
			"looking":
				_fail(SAY_NO_NAME % _join_host)
			"greeting":
				_fail(SAY_STRANGER % join_target)
			_:
				_fail(SAY_NO_ANSWER % join_target)


## IPv4 first (what most home routers forward), then IPv6.
func _pick_address(found: Array) -> String:
	for a: String in found:
		if a.is_valid_ip_address() and not a.contains(":"):
			return a
	for a: String in found:
		if a.is_valid_ip_address():
			return a
	return ""


func _forget_lookup() -> void:
	if _resolving >= 0:
		IP.erase_resolve_item(_resolving)
		_resolving = -1


## A slow line is fine; a silent one is let go within TIMEOUT_MAX.
func _tune(peer: ENetPacketPeer) -> void:
	if peer:
		peer.set_timeout(TIMEOUT_LIMIT, TIMEOUT_MIN, TIMEOUT_MAX)


## A new connection, before it may say anything else (peer_authenticating).
func _on_knock(peer: int) -> void:
	var enet := multiplayer.multiplayer_peer as ENetMultiplayerPeer
	if enet:
		_tune(enet.get_peer(peer))
	if _hosting:
		return  # its hello comes next, or HELLO_TIMEOUT sends it away
	join_stage = "greeting"
	_send_note(1, {"game": TAG, "v": hello_version, "name": _pending_name, "kind": "probe" if _probe else "player"})


func _on_auth(peer: int, data: PackedByteArray) -> void:
	var note := _read_note(data)
	if _hosting:
		_on_hello(peer, note)
	elif peer == 1:
		_on_answer(note)


## Host: a knock said hello. Let it in, or say why not.
func _on_hello(peer: int, hello: Dictionary) -> void:
	if _answered.has(peer) or hello.get("game") != TAG:
		_answered[peer] = true
		_send_away(peer, 0.0)  # not one of ours: no answer at all
		return
	_answered[peer] = true
	if hello.get("kind") == "probe":
		_send_note(peer, {"game": TAG, "v": VERSION, "probe": true, "room": room_name, "players": roster.size()})
		_send_away(peer)
	elif hello.get("v") != VERSION:
		_send_note(peer, {"game": TAG, "v": VERSION, "no": "version"})
		_send_away(peer)
	elif roster.size() + _arriving.size() >= MAX_PLAYERS:
		_send_note(peer, {"game": TAG, "v": VERSION, "no": "full"})
		_send_away(peer)
	else:
		_arriving[peer] = clean_name(str(hello.get("name", "")))
		_send_note(peer, {"game": TAG, "v": VERSION, "ok": true})
		(multiplayer as SceneMultiplayer).complete_auth(peer)


## Joiner: the host's answer to our hello.
func _on_answer(answer: Dictionary) -> void:
	if not _joining or answer.get("game") != TAG:
		return  # a stranger: the join runs out of time as one
	if _probe and answer.get("probe") == true:
		var detail := "%s'S ROOM, %d/%d" % [clean_name(str(answer.get("room", ""))), _num(answer.get("players")), MAX_PLAYERS]
		_losing = true
		_probe_done.call_deferred(detail)  # not from inside the multiplayer's poll
		return
	if answer.get("ok") == true:
		join_stage = "entering"
		(multiplayer as SceneMultiplayer).complete_auth(1)
		return
	if answer.get("no") == "full":
		_farewell = SAY_FULL
	elif answer.get("no") == "version":
		_farewell = _version_note(str(answer.get("v", "")))
	else:
		_farewell = SAY_STRANGER % join_target
	# Turned away: go now, with the reason, rather than wait to be shown out.
	_losing = true
	_fail_if_still_lost.call_deferred(_farewell)


func _probe_done(detail: String) -> void:
	leave("")
	probed.emit(true, detail)


## "homeward-2" against ours: tell the player which side needs updating.
func _version_note(theirs: String) -> String:
	if not theirs.begins_with("homeward-"):
		return SAY_VERSION
	var a := theirs.trim_prefix("homeward-").to_int()
	var b := hello_version.trim_prefix("homeward-").to_int()
	return SAY_OLDER if a < b else (SAY_NEWER if a > b else SAY_VERSION)


func _send_note(peer: int, note: Dictionary) -> void:
	(multiplayer as SceneMultiplayer).send_auth(peer, JSON.stringify(note).to_utf8_buffer())


## A small JSON object (a hello, an answer, a beacon), or {} if it is not one.
## Ours are plain ASCII (names are cleaned to the pixel font), so junk is read
## as ASCII too: decoding it as UTF-8 would print an error per bad packet.
static func _read_note(data: PackedByteArray) -> Dictionary:
	if data.size() < 2 or data.size() > 1024 or data[0] != 0x7B:  # "{"
		return {}
	var json := JSON.new()
	if json.parse(data.get_string_from_ascii()) != OK or typeof(json.data) != TYPE_DICTIONARY:
		return {}
	return json.data


static func _num(v: Variant) -> int:
	return int(v) if typeof(v) == TYPE_INT or typeof(v) == TYPE_FLOAT else 0


## Host: drop a peer once the answer just sent is on its way.
func _send_away(peer: int, after := 0.3) -> void:
	_send_off[peer] = _local_clock() + after


func _on_knock_failed(peer: int) -> void:
	_forget_peer(peer)
	if not _hosting and peer == 1:
		_on_host_lost()


## Host: a knock that was let in has arrived. It takes a stump.
func _on_peer_connected(peer: int) -> void:
	if not _hosting:
		if peer == 1:
			_heard_t = _local_clock()
		return
	var who: String = _arriving.get(peer, "")
	_arriving.erase(peer)
	if who == "":
		_send_away(peer, 0.0)
		return
	roster[peer] = {"name": who, "jack": _free_jack(), "ready": false, "waiting": in_run}
	_bump()
	_welcome.rpc_id(peer, {} if isolated else Run.snapshot())
	_push_roster()


func _on_peer_disconnected(peer: int) -> void:
	_forget_peer(peer)
	if not _hosting or not roster.has(peer):
		return
	var jack := jack_of(peer)
	roster.erase(peer)
	built.erase(peer)
	pings.erase(peer)
	_bump()
	_push_roster()
	peer_gone.emit(peer, jack)


func _forget_peer(peer: int) -> void:
	_arriving.erase(peer)
	_answered.erase(peer)
	_send_off.erase(peer)
	_buckets.erase(peer)
	_strikes.erase(peer)


## Joiner or player: the line to the host closed, failed or went quiet. This
## arrives from inside the multiplayer's own poll, so the peer is swapped out
## a moment later, once the poll is done with it.
func _on_host_lost() -> void:
	if not online or _hosting or _losing:
		return
	var reason := _farewell
	var relay := multiplayer.multiplayer_peer as RelayPeer
	if reason == "" and relay:
		reason = _relay_reason(relay)
	if reason == "":
		match join_stage:
			"greeting":
				reason = SAY_STRANGER % join_target
			"knocking", "entering":
				reason = SAY_NO_ANSWER % join_target
			_:
				reason = SAY_LOST
	_losing = true
	_fail_if_still_lost.call_deferred(reason)


func _fail_if_still_lost(reason: String) -> void:
	if _losing:
		_fail(reason)


## Gives up joining (or loses the room) with a reason for the player.
func _fail(reason: String) -> void:
	var probing := _probe
	leave("")
	if probing:
		probed.emit(false, reason)
	left.emit(reason)


@rpc("authority", "call_remote", "reliable")
func _welcome(state: Variant) -> void:
	if not _joining:
		return
	_joining = false
	join_stage = ""
	_heard_t = _local_clock()
	if not isolated and typeof(state) == TYPE_DICTIONARY:
		Run.apply_snapshot(state)
	joined.emit()


## The host's last word before it sends this machine away (removed from the
## room, the room closing, too many bad messages).
@rpc("authority", "call_remote", "reliable")
func _goodbye(reason: Variant) -> void:
	var said := ""
	if typeof(reason) == TYPE_STRING:
		for ch in (reason as String).to_upper().left(70):
			if PixelFont.GLYPHS.has(ch):
				said += ch
	_farewell = said if said != "" else SAY_LOST
	# Go now, rather than wait for the host to shut the door.
	if online and not _hosting and not _losing:
		_losing = true
		_fail_if_still_lost.call_deferred(_farewell)


@rpc("authority", "call_local", "reliable")
func _roster(data: Variant, version: Variant, running: Variant) -> void:
	if _hosting and online:
		roster_changed.emit()
		return
	var clean := _clean_roster(data)
	if clean.is_empty() or typeof(version) != TYPE_INT:
		return
	for peer: int in roster:
		if not clean.has(peer) and peer != my_id():
			peer_gone.emit(peer, jack_of(peer))
	roster = clean
	roster_version = version
	in_run = running == true
	roster_changed.emit()


## The host's roster, with every field the type the game expects.
func _clean_roster(data: Variant) -> Dictionary:
	if typeof(data) != TYPE_DICTIONARY or (data as Dictionary).size() > MAX_PLAYERS:
		return {}
	var out := {}
	for peer: Variant in data:
		var info: Variant = data[peer]
		if typeof(peer) != TYPE_INT or typeof(info) != TYPE_DICTIONARY:
			return {}
		out[peer] = {
			"name": clean_name(str(info.get("name", ""))), "jack": clampi(_num(info.get("jack")), Crew.BARNABY, Crew.OTTO),
			"ready": info.get("ready") == true, "waiting": info.get("waiting") == true,
		}
	return out


@rpc("any_peer", "call_remote", "reliable")
func _pick(jack: Variant) -> void:
	var from := multiplayer.get_remote_sender_id()
	if typeof(jack) == TYPE_INT and _spend(from):
		_apply_pick(from, jack)


@rpc("any_peer", "call_remote", "reliable")
func _ready_up(ready: Variant) -> void:
	var from := multiplayer.get_remote_sender_id()
	if typeof(ready) == TYPE_BOOL and _spend(from):
		_apply_ready(from, ready)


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
	if online and _hosting:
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
	_hosting = false
	_my_id = 1
	_joining = false
	_losing = false
	_probe = false
	join_stage = ""
	in_run = false
	_beacon = null
	room_address = ""
	room_code = ""
	relay_state = ""
	_rtts.clear()
	roster = {1: {"name": "BARNABY", "jack": Crew.BARNABY, "ready": true, "waiting": false}}
	built = {1: roster_version}
	pings = {}
	_clock_offset = 0.0
	_pings.clear()
	_arriving.clear()
	_answered.clear()
	_send_off.clear()
	_buckets.clear()
	_strikes.clear()
	_forget_lookup()


## A closed room's goodbyes: keep its socket serviced until every friend has
## gone or `wait` seconds pass, then shut it. Called each frame while it
## lingers; `block` waits right here instead (quitting has no next frame).
func _finish_closing(wait: float, block := false) -> void:
	if _closing == null:
		return
	var until := _local_clock() + maxf(wait, 0.0)
	while true:
		var anyone := false
		var relay := _closing as RelayPeer
		if relay:
			anyone = relay.closing()
		else:
			var enet := _closing as ENetMultiplayerPeer
			enet.poll()
			for p: ENetPacketPeer in enet.host.get_peers():
				anyone = anyone or p.get_state() == ENetPacketPeer.STATE_CONNECTED
		if not anyone or _local_clock() >= until:
			break
		if not block:
			return
		OS.delay_msec(10)
	_closing.close()
	_closing = null


## Closing a room: the router gets its port back, the self-check stops.
func _close_extras() -> void:
	if _self_check:
		_end_self_check()
	_hand_back_port()
	upnp = ""
	public_address = ""
	room_check = ""


func _hand_back_port() -> void:
	if _router_upnp:
		_router_job(_router_close.bind(_router_upnp, _router_port))
		_router_upnp = null


# --- the room's knock on its own door -------------------------------------------

## Host: a private copy of this script knocks on the new room through its
## network address, as a friend at home would, and reports back in the lobby.
func _check_own_room() -> void:
	room_check = "checking"
	_self_check = _probe_from_branch(room_code if room_code != "" else best_address())
	room_status_changed.emit()


func _probe_from_branch(address: String) -> Node:
	var branch := Node.new()
	branch.name = "SelfCheck"
	add_child(branch)
	get_tree().set_multiplayer(SceneMultiplayer.new(), branch.get_path())
	var probe: Node = (get_script() as GDScript).new()
	probe.name = "Net"
	probe.set("isolated", true)
	branch.add_child(probe)
	probe.connect("probed", _on_own_knock.bind(address), CONNECT_ONE_SHOT | CONNECT_DEFERRED)
	probe.call("probe_room", address, PORT)
	return branch


## The knock's answer. If the network address stays silent, a second knock on
## 127.0.0.1 tells "only this computer gets in" (a firewall) from "nobody does".
func _on_own_knock(ok: bool, _detail: String, address: String) -> void:
	if room_check != "checking":
		return
	_end_self_check()
	var loopback := address == "127.0.0.1"
	if not ok and not loopback and not is_code(address):
		_self_check = _probe_from_branch("127.0.0.1")
		return
	if not ok:
		room_check = "fail"
	elif loopback and best_address() != "127.0.0.1":
		room_check = "local"
	else:
		room_check = "ok"
	room_status_changed.emit()


## The probe's branch goes first, then its private multiplayer (in that order,
## so the probe never sees the real room's multiplayer).
func _end_self_check() -> void:
	var branch := _self_check
	_self_check = null
	if branch == null or not is_instance_valid(branch):
		return
	if not branch.is_inside_tree():
		branch.queue_free()  # quitting: the tree is coming down anyway
		return
	var path := branch.get_path()
	branch.free()
	get_tree().set_multiplayer(null, path)


# --- the router (UPnP) ----------------------------------------------------------

func _open_router() -> void:
	if OS.get_environment("HB_NO_UPNP") == "1" or not ClassDB.class_exists("UPNP"):
		upnp = "off"
		return
	upnp = "asking"
	_router_renew = LEASE / 2.0
	_router_job(_router_open.bind(PORT, LEASE))
	room_status_changed.emit()


## One router job at a time in a background thread (UPnP waits on the network
## for seconds); a job asked for meanwhile runs next.
func _router_job(job: Callable) -> void:
	if _router:
		_router_next = job
		return
	_router = Thread.new()
	_router.start(job)


func _router_done(result: Dictionary) -> void:
	_router = null
	if result.get("job") == "open":
		var port := int(result.get("port", 0))
		var room_open := online and _hosting and port == PORT
		var state := str(result.get("state", "none"))
		if state == "opened":
			_router_upnp = result.get("upnp")
			_router_port = port
			if not room_open:
				_hand_back_port()  # the room closed while the router thought
		if room_open:
			public_address = str(result.get("ip", ""))
			upnp = "behind" if is_private(public_address) else state
			room_status_changed.emit()
	if _router_next.is_valid():
		var next := _router_next
		_router_next = Callable()
		_router_job(next)


## Quitting: wait for the router's jobs, and hand the port back right now.
func _router_finish() -> void:
	while _router:
		_router_done(_router.wait_to_finish())
	if _router_upnp:
		_router_upnp.delete_port_mapping(_router_port, "UDP")
		_router_upnp = null


## In the router thread: find the router, ask it to open `port` (UDP) to this
## computer, and read its internet address. Touches nothing in the game.
static func _router_open(port: int, lease: int) -> Dictionary:
	var out := {"job": "open", "port": port, "state": "none", "ip": ""}
	var u := UPNP.new()
	if u.discover(1500, 2, "InternetGatewayDevice") != UPNP.UPNP_RESULT_SUCCESS or u.get_device_count() == 0:
		return out
	var gateway := u.get_gateway()
	if gateway == null or not gateway.is_valid_gateway():
		return out
	out["ip"] = u.query_external_address()
	var err := u.add_port_mapping(port, port, "Homeward Bough", "UDP", lease)
	if err != UPNP.UPNP_RESULT_SUCCESS:
		err = u.add_port_mapping(port, port, "Homeward Bough", "UDP", 0)
	out["state"] = "opened" if err == UPNP.UPNP_RESULT_SUCCESS else "refused"
	out["upnp"] = u
	return out


static func _router_close(u: UPNP, port: int) -> Dictionary:
	u.delete_port_mapping(port, "UDP")
	return {"job": "close", "port": port}
