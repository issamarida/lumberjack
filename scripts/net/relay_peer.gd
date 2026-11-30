class_name RelayPeer
extends MultiplayerPeerExtension
## A room on the room server (see relay/): every game packet goes up one
## WebSocket to the server, which passes it on to the right player. Nobody
## opens a port and no router gets in the way, so a friend in another country
## joins with a five-letter code. It runs in the browser build too.
##
## The host is peer 1 and sees every friend. A friend sees only the host, and
## SceneMultiplayer passes anything meant for another friend through the host
## (server relay), the same as with ENet.
##
## Packets wait in a small batch and go up together, 30 times a second, so a
## busy room sends few WebSocket messages. A WebSocket delivers everything in
## order, so every packet arrives, whatever transfer mode it asked for.
##
##   var peer := RelayPeer.new()
##   peer.create_host(url, "ABCDE")       # or create_client(url, "ABCDE")
##   multiplayer.multiplayer_peer = peer
##   peer.error                          # why it closed, see below

## Seconds between batches.
const FLUSH := 1.0 / 30.0
## A batch goes at once when it grows this big.
const BATCH := 32768
## The room server takes frames up to 256 KB; one packet stays well under it.
const MAX_PACKET := 240 * 1024
## Packets waiting to be read. Past this the oldest go (a flood, not a game).
const MAX_WAITING := 4096

## The room's code.
var code := ""
## Why the line closed, or "": "taken" (the code is in use), "no_room",
## "full", "id_taken", "bad", "closed" (the host left), "kicked", "time"
## (the room was open 12 hours), "unreachable" (no answer from the server,
## or too many tries in a minute) or "lost" (the line dropped).
var error := ""

var _ws := WebSocketPeer.new()
var _host := false
var _id := 0
var _status := MultiplayerPeer.CONNECTION_DISCONNECTED
## Host: the friends in the room.
var _peers := {}
## Incoming packets: [sender, channel, mode, payload].
var _in: Array = []
var _out := PackedByteArray()
var _sent_at := 0
var _target := 0
var _channel := 0
var _mode := MultiplayerPeer.TRANSFER_MODE_RELIABLE
var _refusing := false


## Opens room `room_code` as its host.
func create_host(url: String, room_code: String) -> Error:
	_host = true
	_id = 1
	return _open(url, room_code)


## Joins room `room_code` as a friend.
func create_client(url: String, room_code: String) -> Error:
	_host = false
	_id = randi_range(2, 0x7FFFFFFF)
	return _open(url, room_code)


## Sends whatever is waiting now, without waiting for the next batch.
func flush() -> void:
	_flush(true)


## After close(): true while the last batch and the goodbye are still going
## out (call it each frame until it says false).
func closing() -> bool:
	_ws.poll()
	return _ws.get_ready_state() != WebSocketPeer.STATE_CLOSED


func _open(url: String, room_code: String) -> Error:
	code = room_code
	error = ""
	_ws.inbound_buffer_size = 1 << 20
	_ws.outbound_buffer_size = 1 << 20
	_ws.max_queued_packets = 4096
	var full := "%s/room/%s?role=%s&id=%d" % [url.trim_suffix("/"), room_code, "host" if _host else "join", _id]
	var err := _ws.connect_to_url(full)
	if err != OK:
		error = "unreachable"
		return err
	_status = MultiplayerPeer.CONNECTION_CONNECTING
	return OK


func _poll() -> void:
	if _status == MultiplayerPeer.CONNECTION_DISCONNECTED:
		return
	_ws.poll()
	var state := _ws.get_ready_state()
	_drain()
	if state == WebSocketPeer.STATE_OPEN:
		_flush(false)
	elif state == WebSocketPeer.STATE_CLOSED:
		_lost()


## Reads everything the server sent.
func _drain() -> void:
	while _ws.get_available_packet_count() > 0:
		var data := _ws.get_packet()
		if _ws.was_string_packet():
			_note(data.get_string_from_utf8())
		else:
			_packets(data)


func _note(text: String) -> void:
	var note: Variant = JSON.parse_string(text)
	if typeof(note) != TYPE_DICTIONARY:
		return
	var id := int(note.get("id", 0)) if typeof(note.get("id")) in [TYPE_INT, TYPE_FLOAT] else 0
	match str(note.get("t", "")):
		"ready":
			if _status == MultiplayerPeer.CONNECTION_CONNECTING:
				_status = MultiplayerPeer.CONNECTION_CONNECTED
				if not _host:
					peer_connected.emit(1)
		"join":
			if _host and id > 1 and not _peers.has(id):
				if _refusing:
					_kick(id)
				else:
					_peers[id] = true
					peer_connected.emit(id)
		"leave":
			if _host and _peers.has(id):
				_peers.erase(id)
				peer_disconnected.emit(id)
		"error":
			error = str(note.get("why", "bad"))
		"closed":
			error = "closed"


## A frame of packets: [u8 channel][u8 mode][u32 length][payload] each. The
## host's frames start with the sender's id.
func _packets(data: PackedByteArray) -> void:
	var at := 0
	var sender := 1
	if _host:
		if data.size() < 4:
			return
		sender = data.decode_s32(0)
		at = 4
		if not _peers.has(sender):
			return
	while at + 6 <= data.size():
		var length := data.decode_u32(at + 2)
		if length > MAX_PACKET or at + 6 + length > data.size():
			return
		if _in.size() < MAX_WAITING:
			_in.append([sender, data[at], data[at + 1], data.slice(at + 6, at + 6 + length)])
		at += 6 + length


## The line closed: say goodbye to whoever was on the other end.
func _lost() -> void:
	var was := _status
	_status = MultiplayerPeer.CONNECTION_DISCONNECTED
	if error == "":
		var code_sent := _ws.get_close_code()
		error = "kicked" if code_sent == 4001 else ("closed" if code_sent == 4002 else ("lost" if was == MultiplayerPeer.CONNECTION_CONNECTED else "unreachable"))
	if was != MultiplayerPeer.CONNECTION_CONNECTED:
		return
	if _host:
		for id: int in _peers.keys():
			peer_disconnected.emit(id)
		_peers.clear()
	else:
		peer_disconnected.emit(1)


func _flush(now: bool) -> void:
	if _out.is_empty() or _ws.get_ready_state() != WebSocketPeer.STATE_OPEN:
		return
	var t := Time.get_ticks_usec()
	if not now and _out.size() < BATCH and t - _sent_at < int(FLUSH * 1000000.0):
		return
	# Never more than the room server takes in one frame.
	if _out.size() > MAX_PACKET + 16:
		_out = PackedByteArray()
		return
	_ws.send(_out, WebSocketPeer.WRITE_MODE_BINARY)
	_out = PackedByteArray()
	_sent_at = t


func _kick(id: int) -> void:
	_ws.send_text(JSON.stringify({"t": "kick", "id": id}))


# --- MultiplayerPeer ------------------------------------------------------------

func _put_packet_script(buffer: PackedByteArray) -> Error:
	if _status != MultiplayerPeer.CONNECTION_CONNECTED:
		return ERR_UNCONFIGURED
	if buffer.size() > MAX_PACKET:
		return ERR_OUT_OF_MEMORY
	var head := PackedByteArray()
	head.resize(10 if _host else 6)
	var at := 0
	if _host:
		head.encode_s32(0, _target)
		at = 4
	head[at] = _channel & 0xFF
	head[at + 1] = int(_mode) & 0xFF
	head.encode_u32(at + 2, buffer.size())
	if _out.size() + head.size() + buffer.size() > MAX_PACKET:
		_flush(true)
	_out.append_array(head)
	_out.append_array(buffer)
	if _out.size() >= BATCH:
		_flush(true)
	return OK


func _get_available_packet_count() -> int:
	return _in.size()


func _get_packet_script() -> PackedByteArray:
	if _in.is_empty():
		return PackedByteArray()
	return (_in.pop_front() as Array)[3]


func _get_packet_peer() -> int:
	return int(_in[0][0]) if not _in.is_empty() else 0


func _get_packet_channel() -> int:
	return int(_in[0][1]) if not _in.is_empty() else 0


func _get_packet_mode() -> MultiplayerPeer.TransferMode:
	return int(_in[0][2]) as MultiplayerPeer.TransferMode if not _in.is_empty() else MultiplayerPeer.TRANSFER_MODE_RELIABLE


func _get_max_packet_size() -> int:
	return MAX_PACKET


func _set_transfer_channel(channel: int) -> void:
	_channel = channel


func _get_transfer_channel() -> int:
	return _channel


func _set_transfer_mode(mode: MultiplayerPeer.TransferMode) -> void:
	_mode = mode


func _get_transfer_mode() -> MultiplayerPeer.TransferMode:
	return _mode


func _set_target_peer(peer: int) -> void:
	_target = peer


func _get_unique_id() -> int:
	return _id


func _is_server() -> bool:
	return _host


func _is_server_relay_supported() -> bool:
	return true


func _set_refuse_new_connections(enable: bool) -> void:
	_refusing = enable


func _is_refusing_new_connections() -> bool:
	return _refusing


func _get_connection_status() -> MultiplayerPeer.ConnectionStatus:
	return _status


func _disconnect_peer(peer: int, _force: bool) -> void:
	if _host and _peers.has(peer):
		_flush(true)
		_kick(peer)
		_peers.erase(peer)
		peer_disconnected.emit(peer)
	elif not _host and peer == 1:
		_close()


func _close() -> void:
	if _status == MultiplayerPeer.CONNECTION_DISCONNECTED:
		return
	_flush(true)
	_ws.close(1000, "bye")
	_status = MultiplayerPeer.CONNECTION_DISCONNECTED
	_peers.clear()
	_in.clear()
