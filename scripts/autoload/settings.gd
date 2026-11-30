extends Node
## Persistent player settings and the input map.
##
## Every value here has exactly one row in the settings menu, and every row in
## the settings menu edits exactly one value here. Nothing hidden, nothing extra.

signal changed
## The last button pressed came from a different kind of device.
signal device_changed
## The window changed shape or size, and the game's pixel grid with it (View).
signal view_changed

const PATH := "user://settings.cfg"
const KEYS := ["music", "sounds", "voices", "narrator", "sun_rays", "leaves", "cinematic", "shake", "fullscreen"]

var music := 7          ## 0..10
var sounds := 8         ## 0..10
var voices := 8         ## 0..10: everyone in the story speaking in their own voice (chiptune for a line with no recording)
var narrator := 8       ## 0..10: the storyteller reading the narration aloud (0: chiptune purr)
var sun_rays := true    ## god rays + floating motes
var leaves := true      ## ambience: drifting leaves and dusk fireflies (landing bursts always play)
var cinematic := true   ## the film look: colour grade, vignette, a little grain (FilmGrade)
var shake := true       ## camera shake on hits and hard landings
var fullscreen := false
## Not a setting: whether the last input came from a gamepad, so signs and
## hints can show each player their own buttons.
var pad := false

const KEY_LABELS := {"JUMP": "W", "CHOP": "SPACE", "CONFIRM": "ENTER", "PAUSE": "ESC", "MOVE": "A D", "DOWN": "S", "CHECKPOINT": "R"}
const PAD_LABELS := {"JUMP": "A", "CHOP": "X", "CONFIRM": "A", "PAUSE": "START", "MOVE": "STICK", "DOWN": "DOWN", "CHECKPOINT": "SELECT"}
## Where saves lived under the game's earlier names, newest first (Godot
## keeps each project's files in a folder named after it).
const OLD_NAMES := ["Lumber Journey", "Homeward Bough"]
const OLD_FILES := ["settings.cfg", "campaign.cfg", "player.cfg"]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_carry_over_saves()
	_setup_input()
	_load()
	apply()


## The game was called Homeward Bough, then Lumber Journey, and its saves sit
## in folders of those names. The first time Chop Chop Home runs, it copies
## them across (the campaign, the settings, the player's name and rooms),
## from the newest name that has each file, so nobody loses a journey to a
## new name. The old folders are left as they were.
func _carry_over_saves() -> void:
	if OS.has_feature("web") or ProjectSettings.get_setting("application/config/use_custom_user_dir", false):
		return  # the browser keeps one store for the page; a custom folder is its own
	var here := OS.get_user_data_dir()
	for old_name: String in OLD_NAMES:
		var old := here.get_base_dir().path_join(old_name)
		if old == here or not DirAccess.dir_exists_absolute(old):
			continue
		for file: String in OLD_FILES:
			var from := old.path_join(file)
			var to := here.path_join(file)
			if FileAccess.file_exists(from) and not FileAccess.file_exists(to):
				DirAccess.make_dir_recursive_absolute(here)
				DirAccess.copy_absolute(from, to)


## The window is checked every frame (a resize, fullscreen on or off).
func _process(_delta: float) -> void:
	if View.refresh(get_tree()):
		view_changed.emit()


func _input(event: InputEvent) -> void:
	var from_pad := event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.5)
	var from_keys := event is InputEventKey or event is InputEventMouseButton
	if (from_pad and not pad) or (from_keys and pad):
		pad = from_pad
		device_changed.emit()


## The key or button for an action, as the player would press it.
func label(action: String) -> String:
	return (PAD_LABELS if pad else KEY_LABELS).get(action.to_upper(), action.to_upper())


## Fills {JUMP}, {CHOP}, {CONFIRM}, {PAUSE}, {MOVE}, {DOWN} with this player's buttons.
func fill(text: String) -> String:
	for key: String in KEY_LABELS:
		text = text.replace("{%s}" % key, label(key))
	return text


func set_value(key: String, value: Variant) -> void:
	set(key, value)
	apply()
	save()


func apply() -> void:
	if not OS.has_feature("web"):
		var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
		if DisplayServer.window_get_mode() != mode:
			DisplayServer.window_set_mode(mode)
	changed.emit()


func save() -> void:
	var cfg := ConfigFile.new()
	for key: String in KEYS:
		cfg.set_value("settings", key, get(key))
	cfg.save(PATH)


func _load() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) != OK:
		return
	for key: String in KEYS:
		var value: Variant = cfg.get_value("settings", key, get(key))
		if typeof(value) == typeof(get(key)):
			set(key, value)
	music = clampi(music, 0, 10)
	sounds = clampi(sounds, 0, 10)
	voices = clampi(voices, 0, 10)
	narrator = clampi(narrator, 0, 10)


func _setup_input() -> void:
	_bind("move_left", [KEY_LEFT, KEY_A], [JOY_BUTTON_DPAD_LEFT], JOY_AXIS_LEFT_X, -1.0)
	_bind("move_right", [KEY_RIGHT, KEY_D], [JOY_BUTTON_DPAD_RIGHT], JOY_AXIS_LEFT_X, 1.0)
	_bind("move_down", [KEY_DOWN, KEY_S], [JOY_BUTTON_DPAD_DOWN], JOY_AXIS_LEFT_Y, 1.0)
	_bind("jump", [KEY_W, KEY_UP], [JOY_BUTTON_A])
	_bind("chop", [KEY_SPACE], [JOY_BUTTON_X, JOY_BUTTON_B])
	_bind("confirm", [KEY_ENTER, KEY_KP_ENTER], [JOY_BUTTON_A])
	_bind("pause", [KEY_ESCAPE, KEY_P], [JOY_BUTTON_START])
	# Back to the last checkpoint, any time (also in the pause menu).
	_bind("checkpoint", [KEY_R], [JOY_BUTTON_BACK])
	# Developer tool (debug builds only): fly anywhere. See Lumberjack.fly.
	_bind("dev_fly", [KEY_V], [])
	# Menus follow the same keys as the game.
	_add_keys("ui_up", [KEY_W])
	_add_keys("ui_down", [KEY_S])
	_add_keys("ui_left", [KEY_A])
	_add_keys("ui_right", [KEY_D])


func _bind(action: String, keys: Array, buttons: Array, axis := -1, axis_dir := 0.0) -> void:
	if InputMap.has_action(action):
		InputMap.erase_action(action)
	InputMap.add_action(action, 0.35)
	_add_keys(action, keys)
	for button: int in buttons:
		var ev := InputEventJoypadButton.new()
		ev.button_index = button
		InputMap.action_add_event(action, ev)
	if axis >= 0:
		var motion := InputEventJoypadMotion.new()
		motion.axis = axis
		motion.axis_value = axis_dir
		InputMap.action_add_event(action, motion)


func _add_keys(action: String, keys: Array) -> void:
	for key: int in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = key
		InputMap.action_add_event(action, ev)
