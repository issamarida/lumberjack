class_name Overlay
extends Node2D
## Every menu in the game, drawn with the pixel font on top of the live world:
## title, pause, settings and the welcome-home card. Plus the dithered
## screen fades. Keyboard, gamepad and mouse all work.

signal play_requested
signal resume_requested
signal title_requested

enum Screen { NONE, TITLE, PAUSE, SETTINGS, HOME }

const TEXT := Color("fff1cf")
const SELECT := Color("ffd76a")
const MUTED := Color("e9c48f")
const SHADOW := Color("4a2618")
const DIM := Color("2b1a17")
const PIP_OFF := Color("7a5a48")
const ROW_H := 12
const LABEL_X := 100
const VALUE_R := 220
const PIP_W := 3

var screen := Screen.NONE
var _items: Array[Dictionary] = []
var _index := 0
var _settings_from := Screen.TITLE
var _t := 0.0
var _fade := 0.0
var _stats := {}
var _dither: Array[Texture2D] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_dither = Sprites.dither_set()


func open(s: Screen) -> void:
	screen = s
	_index = 0
	_items.clear()
	match s:
		Screen.TITLE:
			_items.append(_button("PLAY", func() -> void: play_requested.emit()))
			_items.append(_button("SETTINGS", func() -> void: _open_settings(Screen.TITLE)))
			if not OS.has_feature("web"):
				_items.append(_button("QUIT", func() -> void: get_tree().quit()))
		Screen.PAUSE:
			_items.append(_button("RESUME", func() -> void: resume_requested.emit()))
			_items.append(_button("SETTINGS", func() -> void: _open_settings(Screen.PAUSE)))
			_items.append(_button("TITLE", func() -> void: title_requested.emit()))
		Screen.SETTINGS:
			_items.append({"label": "MUSIC", "kind": "slider", "key": "music"})
			_items.append({"label": "SOUNDS", "kind": "slider", "key": "sounds"})
			_items.append({"label": "SUN RAYS", "kind": "toggle", "key": "sun_rays"})
			_items.append({"label": "AMBIENCE", "kind": "toggle", "key": "leaves"})
			_items.append({"label": "SHAKE", "kind": "toggle", "key": "shake"})
			if not OS.has_feature("web"):
				_items.append({"label": "FULLSCREEN", "kind": "toggle", "key": "fullscreen"})
			_items.append(_button("BACK", _close_settings))
	queue_redraw()


func show_home(stats: Dictionary) -> void:
	_stats = stats
	open(Screen.HOME)


## Dithered fade to dark, run `mid`, fade back in. Keeps running while paused.
func curtain(mid: Callable) -> void:
	var tw := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_method(_set_fade, 0.0, 1.0, 0.3)
	tw.tween_callback(mid)
	tw.tween_method(_set_fade, 1.0, 0.0, 0.35)


func reveal() -> void:
	_fade = 1.0
	var tw := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_method(_set_fade, 1.0, 0.0, 0.7)


func _set_fade(v: float) -> void:
	_fade = v
	queue_redraw()


func _process(delta: float) -> void:
	_t += delta
	if screen != Screen.NONE:
		queue_redraw()


# --- input --------------------------------------------------------------------

func _input(event: InputEvent) -> void:
	if screen == Screen.NONE or _fade > 0.0:
		return
	if event is InputEventMouse:
		_mouse(event)
		return
	if event is InputEventJoypadMotion and not _stick_just_moved():
		return
	if screen == Screen.HOME:
		if event.is_action_pressed("confirm") or event.is_action_pressed("ui_accept"):
			_consume()
			Audio.play("ok")
			title_requested.emit()
		return
	if event.is_action_pressed("ui_up", true):
		_move(-1)
	elif event.is_action_pressed("ui_down", true):
		_move(1)
	elif event.is_action_pressed("ui_left", true):
		_adjust(-1)
	elif event.is_action_pressed("ui_right", true):
		_adjust(1)
	elif event.is_action_pressed("confirm") or event.is_action_pressed("ui_accept"):
		_activate()
	elif event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		_back()
	else:
		return
	_consume()


func _stick_just_moved() -> bool:
	for action: String in ["ui_up", "ui_down", "ui_left", "ui_right"]:
		if Input.is_action_just_pressed(action):
			return true
	return false


func _mouse(event: InputEventMouse) -> void:
	var p := get_local_mouse_position()
	var i := _row_at(p)
	if event is InputEventMouseMotion:
		if i >= 0 and i != _index:
			_index = i
			Audio.play("tick", -6.0)
		return
	var click := event as InputEventMouseButton
	if click == null or not click.pressed or click.button_index != MOUSE_BUTTON_LEFT:
		return
	if screen == Screen.HOME:
		title_requested.emit()
		return
	if i < 0:
		return
	_index = i
	var item := _items[i]
	if item["kind"] == "slider":
		var start := VALUE_R - 10 * PIP_W + 1
		var v := clampi(floori((p.x - start) / PIP_W) + 1, 0, 10)
		Settings.set_value(item["key"], v)
		Audio.play("tick")
	else:
		_activate()
	_consume()


func _move(d: int) -> void:
	if _items.is_empty():
		return
	_index = wrapi(_index + d, 0, _items.size())
	Audio.play("tick", -4.0)


func _adjust(d: int) -> void:
	var item := _items[_index]
	match item["kind"]:
		"slider":
			var v := clampi(int(Settings.get(item["key"])) + d, 0, 10)
			if v != int(Settings.get(item["key"])):
				Settings.set_value(item["key"], v)
				Audio.play("tick")
		"toggle":
			_activate()


func _activate() -> void:
	if _items.is_empty():
		return
	var item := _items[_index]
	match item["kind"]:
		"button":
			Audio.play("ok")
			(item["action"] as Callable).call()
		"toggle":
			Settings.set_value(item["key"], not bool(Settings.get(item["key"])))
			Audio.play("tick")


func _back() -> void:
	if screen == Screen.SETTINGS:
		Audio.play("tick")
		_close_settings()
	elif screen == Screen.PAUSE:
		resume_requested.emit()


func _open_settings(from: Screen) -> void:
	_settings_from = from
	open(Screen.SETTINGS)


func _close_settings() -> void:
	open(_settings_from)
	_index = 1


func _consume() -> void:
	get_viewport().set_input_as_handled()


func _button(label: String, action: Callable) -> Dictionary:
	return {"label": label, "kind": "button", "action": action}


# --- layout -------------------------------------------------------------------

func _first_row_y() -> int:
	match screen:
		Screen.TITLE: return 100
		Screen.PAUSE: return 82
		Screen.SETTINGS: return 56
	return 0


func _centered() -> bool:
	return screen != Screen.SETTINGS


func _row_at(p: Vector2) -> int:
	for i in _items.size():
		var y := _first_row_y() + i * ROW_H
		var rect := Rect2(110, y - 3, 100, ROW_H - 1) if _centered() else Rect2(LABEL_X - 10, y - 3, VALUE_R - LABEL_X + 14, ROW_H - 1)
		if rect.has_point(p):
			return i
	return -1


# --- drawing ------------------------------------------------------------------

func _draw() -> void:
	match screen:
		Screen.TITLE:
			var sub := "A LUMBERJACK'S LONG WAY HOME"
			_panel(Rect2(160 - PixelFont.width(sub) / 2 - 5, 55, PixelFont.width(sub) + 10, 11), 0.6)
			_panel(Rect2(120, _first_row_y() - 6, 80, _items.size() * ROW_H + 6), 0.6)
			PixelFont.draw_wavy(self, "HOMEWARD BOUGH", 160, 34, TEXT, 3, SHADOW, _t)
			PixelFont.draw_centered(self, sub, 160, 58, TEXT, 1, SHADOW)
			_draw_rows()
			PixelFont.draw_centered(self, "A D MOVE   W JUMP   SPACE CHOP", 160, 166, MUTED, 1, SHADOW)
		Screen.PAUSE:
			_panel(Rect2(0, 0, 320, 180))
			PixelFont.draw_centered(self, "PAUSED", 160, 52, TEXT, 2, SHADOW)
			_draw_rows()
		Screen.SETTINGS:
			_panel(Rect2(0, 0, 320, 180))
			PixelFont.draw_centered(self, "SETTINGS", 160, 28, TEXT, 2, SHADOW)
			_draw_rows()
			PixelFont.draw_centered(self, "< > ADJUST   ESC BACK", 160, 166, MUTED, 1, SHADOW)
		Screen.HOME:
			_panel(Rect2(0, 0, 320, 180), 0.55)
			PixelFont.draw_wavy(self, "HOME AT LAST", 160, 36, TEXT, 2, SHADOW, _t)
			PixelFont.draw_centered(self, "MOSS IS PURRING. THE KETTLE IS ON.", 160, 56, MUTED, 1, SHADOW)
			var lines := [
				["TIME", _stats.get("time", "")],
				["MANGOES", _stats.get("mangoes", "")],
				["COCONUTS CHOPPED", _stats.get("chopped", "")],
			]
			for i in lines.size():
				var y := 80 + i * ROW_H
				PixelFont.draw(self, lines[i][0], Vector2(96, y), MUTED, 1, SHADOW)
				var value: String = lines[i][1]
				PixelFont.draw(self, value, Vector2(224 - PixelFont.width(value), y), TEXT, 1, SHADOW)
			if fmod(_t, 1.2) < 0.8:
				PixelFont.draw_centered(self, "PRESS ENTER", 160, 140, SELECT, 1, SHADOW)
	if _fade > 0.0:
		_dim(clampi(roundi(_fade * 4.0), 0, 4), 1.0)


func _draw_rows() -> void:
	var sway := roundf(sin(_t * 4.0))
	for i in _items.size():
		var item := _items[i]
		var y := _first_row_y() + i * ROW_H
		var selected := i == _index
		var col := SELECT if selected else MUTED
		var label: String = item["label"]
		var x := LABEL_X
		if _centered():
			x = 160 - PixelFont.width(label) / 2
		PixelFont.draw(self, label, Vector2(x, y), col, 1, SHADOW)
		if selected:
			draw_texture(Sprites.tex("cursor"), Vector2(x - 8 + sway, y), SELECT)
		match item["kind"]:
			"slider":
				var v := int(Settings.get(item["key"]))
				var start := VALUE_R - 10 * PIP_W + 1
				for k in 10:
					var r := Rect2(start + k * PIP_W, y, PIP_W - 1, 5)
					draw_rect(r, (SELECT if selected else TEXT) if k < v else PIP_OFF)
			"toggle":
				var on := bool(Settings.get(item["key"]))
				var word := "ON" if on else "OFF"
				var tcol := (SELECT if selected else TEXT) if on else PIP_OFF
				PixelFont.draw(self, word, Vector2(VALUE_R - PixelFont.width(word), y), tcol, 1, SHADOW)


## A flat, translucent backing so small text stays crisp over the bright world.
func _panel(rect: Rect2, alpha := 0.72) -> void:
	draw_rect(rect, Color(DIM, alpha))


## Ordered-dither curtain (fades only): level 0..4 of a 4x4 Bayer pattern.
func _dim(level: int, alpha: float) -> void:
	if level <= 0:
		return
	draw_texture_rect(_dither[level], Rect2(0, 0, 320, 180), true, Color(DIM, alpha))
