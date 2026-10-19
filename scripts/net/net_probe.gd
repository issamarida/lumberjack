class_name NetProbe
extends Node
## The second copy of the game in NetCheck's two-process check. Started
## headless with `-- --net-probe=ADDRESS`, it joins that room through the real
## Net autoload as a player called PROBE, answers the host's test messages
## (an echo, quick messages, its clock), leaves when told, and quits.
## `--net-version=X` says another version in its hello instead, to watch a
## room refuse it from a separate process.
##
## Exit codes: 0 talked and left, 2 could not get in, 3 the room said no,
## 4 ran out of time, 5 no usable address.

const NET := preload("res://scripts/autoload/net.gd")
const LIMIT := 20.0
const REFUSALS := [NET.SAY_FULL, NET.SAY_OLDER, NET.SAY_NEWER, NET.SAY_VERSION, NET.SAY_KICKED, NET.SAY_SPAM]

var _address := ""
var _version := ""
var _t := 0.0
var _done := false


func _init(address: String, version := "") -> void:
	name = "NetProbe"
	_address = address
	_version = version


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var at := Net.parse_address(_address)
	if at.is_empty():
		_finish(5, NET.SAY_BAD_ADDRESS)
		return
	if _version != "":
		Net.hello_version = _version
	Net.joined.connect(_on_joined)
	Net.left.connect(_on_left)
	Net.message.connect(_on_message)
	var err := Net.join_room(at[0], at[1], "PROBE")
	if err != "":
		_finish(2, err)


func _process(delta: float) -> void:
	_t += delta
	if _t > LIMIT and not _done:
		_finish(4, "NO ANSWER IN %d SECONDS" % LIMIT)


func _on_joined() -> void:
	Net.to_host("nc_hi", [OS.get_process_id()])


func _on_message(kind: String, args: Array) -> void:
	match kind:
		"nc_echo":
			Net.to_host("nc_echo_back", args)
		"nc_fast":
			Net.broadcast_fast("nc_fast_back", args)
		"nc_time":
			Net.to_host("nc_time_back", [Net.clock(), Time.get_unix_time_from_system()])
		"nc_bye":
			Net.leave("")
			_finish(0, "")


func _on_left(reason: String) -> void:
	if not _done:
		_finish(3 if reason in REFUSALS else 2, reason)


func _finish(code: int, why: String) -> void:
	_done = true
	if code == 0:
		print("NET PROBE: JOINED, TALKED AND LEFT")
	else:
		printerr("NET PROBE: ", why)
	get_tree().quit(code)
