extends Node
## The pre-release check, run headless by tools/release.sh before anything is
## packaged:
##
##   godot --headless --path . res://tools/verify.tscn
##
## 1. Loads every script under res://scripts, so a parse error anywhere fails
##    the build instead of surfacing mid-game.
## 2. Plays every level of the campaign in turn, solo: loads it the way the
##    host does, skips its opening, hands over control, walks the lumberjack a
##    few steps and lets the world run for a moment. A level passes when it
##    reaches play with its own number, a controllable lumberjack, and no
##    lumberjack lost from the tree.
##
## Prints one line per check and quits with 0 if everything passed, 1 if not.
## (The release script also fails the run on any SCRIPT ERROR in the log.)
## Your own campaign save and settings are put back exactly as they were.

const MAIN := preload("res://scripts/main.gd")
const LOAD_TIMEOUT := 25.0
const RUN_FOR := 2.5

## Files the run may touch, restored when it ends: path -> bytes (or null
## if the file did not exist).
const KEEP := ["user://campaign.cfg", "user://settings.cfg"]  # Run.SAVE, Settings.PATH

var _main: Node
var _failures := 0
var _kept := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for path: String in KEEP:
		_kept[path] = FileAccess.get_file_as_bytes(path) if FileAccess.file_exists(path) else null
	_check_scripts("res://scripts")
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)
	_play_levels()


func _check_scripts(dir: String) -> void:
	for file in DirAccess.get_files_at(dir):
		if not file.ends_with(".gd"):
			continue
		var path := dir.path_join(file)
		var script: Script = load(path)
		if script == null or not script.can_instantiate():
			_fail("script %s does not compile" % path)
	for sub in DirAccess.get_directories_at(dir):
		_check_scripts(dir.path_join(sub))


func _play_levels() -> void:
	await _seconds(0.5)
	for n in range(1, Campaign.LEVELS + 1):
		await _play(n)
	print("VERIFY %s: %d failure(s)" % ["OK" if _failures == 0 else "FAILED", _failures])
	_put_back()
	get_tree().quit(0 if _failures == 0 else 1)


func _put_back() -> void:
	for path: String in _kept:
		var bytes: Variant = _kept[path]
		if bytes == null:
			if FileAccess.file_exists(path):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
		else:
			var f := FileAccess.open(path, FileAccess.WRITE)
			if f:
				f.store_buffer(bytes)


func _play(n: int) -> void:
	Run.reset()
	_main.call("_host_load", n, "")
	var waited := 0.0
	while _state() != _playing() and waited < LOAD_TIMEOUT:
		_skip_the_talking()
		await _seconds(0.25)
		waited += 0.25
	_press("confirm", false)
	var def: LevelDef = _main.get("def")
	var player: Lumberjack = _main.get("player")
	if _state() != _playing():
		_fail("level %d never reached play (state %d)" % [n, _state()])
		return
	if def == null or def.number != n:
		_fail("level %d loaded the wrong level" % n)
		return
	# Hand over control even if the level is still in its scripted opening.
	await _seconds(0.5)
	_skip_the_talking()
	player = _main.get("player")
	if player == null or not is_instance_valid(player):
		_fail("level %d has no lumberjack" % n)
		return
	player.pose = ""
	player.controllable = true
	_press("move_right", true)
	await _seconds(RUN_FOR)
	_press("move_right", false)
	_skip_the_talking()
	player = _main.get("player")
	if player == null or not is_instance_valid(player) or not player.is_inside_tree():
		_fail("level %d lost its lumberjack while playing" % n)
		return
	print("VERIFY level %d %s: played %.1f s, lumberjack at %s" % [n, def.title, RUN_FOR, player.global_position.round()])


## Conversations pause the world in some levels: move them on.
func _skip_the_talking() -> void:
	var box := DialogueBox.instance
	if box and box.is_open():
		box.dismiss()
	if _state() == _cutscene():
		_press("confirm", true)


func _state() -> int:
	return int(_main.get("state"))


func _playing() -> int:
	return MAIN.State.PLAYING


func _cutscene() -> int:
	return MAIN.State.CUTSCENE


func _press(action: String, on: bool) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = on
	Input.parse_input_event(ev)


func _seconds(s: float) -> Signal:
	return get_tree().create_timer(s, true, false, true).timeout


func _fail(why: String) -> void:
	_failures += 1
	print("VERIFY FAIL ", why)
