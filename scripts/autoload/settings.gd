extends Node
## Persistent player settings and the input map.
##
## Every value here has exactly one row in the settings menu, and every row in
## the settings menu edits exactly one value here. Nothing hidden, nothing extra.

signal changed

const PATH := "user://settings.cfg"
const KEYS := ["music", "sounds", "sun_rays", "leaves", "shake", "fullscreen"]

var music := 7          ## 0..10
var sounds := 8         ## 0..10
var sun_rays := true    ## god rays + floating motes
var leaves := true      ## ambience: drifting leaves and dusk fireflies (landing bursts always play)
var shake := true       ## camera shake on hits and hard landings
var fullscreen := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_input()
	_load()
	apply()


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


func _setup_input() -> void:
	_bind("move_left", [KEY_LEFT, KEY_A], [JOY_BUTTON_DPAD_LEFT], JOY_AXIS_LEFT_X, -1.0)
	_bind("move_right", [KEY_RIGHT, KEY_D], [JOY_BUTTON_DPAD_RIGHT], JOY_AXIS_LEFT_X, 1.0)
	_bind("move_down", [KEY_DOWN, KEY_S], [JOY_BUTTON_DPAD_DOWN], JOY_AXIS_LEFT_Y, 1.0)
	_bind("jump", [KEY_Z, KEY_SPACE, KEY_UP, KEY_W, KEY_K], [JOY_BUTTON_A])
	_bind("chop", [KEY_X, KEY_J, KEY_C], [JOY_BUTTON_X, JOY_BUTTON_B])
	_bind("pause", [KEY_ESCAPE, KEY_P], [JOY_BUTTON_START])
	# Menus follow the same keys as the game.
	_add_keys("ui_up", [KEY_W])
	_add_keys("ui_down", [KEY_S])
	_add_keys("ui_left", [KEY_A])
	_add_keys("ui_right", [KEY_D])
	_add_keys("ui_accept", [KEY_Z])
	_add_keys("ui_cancel", [KEY_X])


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
