class_name Overlay
extends Node2D
## Every menu in the game, drawn with the pixel font on top of the live
## world: the title menu, rooms (name, join list, lobby), pause, settings,
## the level card and the welcome-home card. Plus the dithered screen fades.
## Keyboard, gamepad and mouse all work; a small axe marks the selection
## and confirming makes a soft chop.

signal solo_requested(fresh: bool)
signal start_requested(fresh: bool)
signal resume_requested
signal title_requested
signal lobby_requested

enum Screen { NONE, TITLE, SOLO, NAME, JOIN, ADDRESS, CONNECTING, LOBBY, PAUSE, SETTINGS, CARD, HOME }

const TEXT := Color("fff1cf")
const SELECT := Color("ffd76a")
const MUTED := Color("e9c48f")
const SHADOW := Color("4a2618")
const DIM := Color("2b1a17")
const PIP_OFF := Color("7a5a48")
const ALERT := Color("ff8a6a")
const ROW_H := 12
const LABEL_X := 100
const VALUE_R := 220
const PIP_W := 3
const PROFILE := "user://player.cfg"

var screen := Screen.NONE
var _items: Array[Dictionary] = []
var _index := 0
var _settings_from := Screen.TITLE
var _t := 0.0
var _fade := 0.0
var _stats := {}
var _card := {}
var _dither: Array[Texture2D] = []
var _message := ""
var _message_t := 0.0
## Typing a name or an address.
var _text := ""
var _text_for := ""   # "host", "join", "address"
var _name := "BARNABY"
var _address := ""
var _lan_ok := true


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_dither = Sprites.dither_set()
	_load_profile()
	Net.roster_changed.connect(func() -> void:
		if screen == Screen.LOBBY:
			_rebuild())
	Net.rooms_changed.connect(func() -> void:
		if screen == Screen.JOIN:
			_rebuild())
	Net.joined.connect(func() -> void:
		if screen in [Screen.CONNECTING, Screen.JOIN]:
			open(Screen.LOBBY))
	Net.left.connect(func(reason: String) -> void:
		if screen in [Screen.CONNECTING, Screen.JOIN, Screen.LOBBY]:
			open(Screen.JOIN if screen != Screen.LOBBY or not _was_host() else Screen.TITLE)
			show_message(reason))
	Settings.device_changed.connect(queue_redraw)


func open(s: Screen) -> void:
	if s == Screen.JOIN and screen != Screen.JOIN:
		_lan_ok = Net.listen(true)
	elif s != Screen.JOIN and screen == Screen.JOIN:
		Net.listen(false)
	screen = s
	_index = 0
	_rebuild()


func _rebuild() -> void:
	var keep := _index
	_items.clear()
	match screen:
		Screen.TITLE:
			_items.append(_button("PLAY SOLO", _play_solo))
			if not OS.has_feature("web"):
				# Browsers cannot host or join an ENet room.
				_items.append(_button("CREATE ROOM", func() -> void: _ask_text("host")))
				_items.append(_button("JOIN ROOM", func() -> void: _ask_text("join")))
			_items.append(_button("SETTINGS", func() -> void: _open_settings(Screen.TITLE)))
			if not OS.has_feature("web"):
				_items.append(_button("QUIT", func() -> void: get_tree().quit()))
		Screen.SOLO:
			_items.append(_button("CONTINUE: " + _saved_title(), func() -> void: solo_requested.emit(false)))
			_items.append(_button("NEW CAMPAIGN", func() -> void: solo_requested.emit(true)))
			_items.append(_button("BACK", func() -> void: open(Screen.TITLE)))
		Screen.JOIN:
			var keys := Net.rooms.keys()
			keys.sort()
			for key: String in keys:
				var room: Dictionary = Net.rooms[key]
				var full: bool = int(room["players"]) >= int(room["max"])
				_items.append(_button("%s  %d/%d" % [room["name"], room["players"], room["max"]], _join.bind(room["ip"], room["port"])))
				_items[-1]["dim"] = full
			_items.append(_button("TYPE AN ADDRESS", func() -> void: _ask_text("address")))
			_items.append(_button("BACK", func() -> void: open(Screen.TITLE)))
		Screen.LOBBY:
			_build_lobby()
		Screen.PAUSE:
			_items.append(_button("RESUME", func() -> void: resume_requested.emit()))
			_items.append(_button("SETTINGS", func() -> void: _open_settings(Screen.PAUSE)))
			_items.append(_button("LEAVE ROOM" if Net.online else "TITLE", func() -> void: title_requested.emit()))
		Screen.SETTINGS:
			_items.append({"label": "MUSIC", "kind": "slider", "key": "music"})
			_items.append({"label": "SOUNDS", "kind": "slider", "key": "sounds"})
			_items.append({"label": "SUN RAYS", "kind": "toggle", "key": "sun_rays"})
			_items.append({"label": "AMBIENCE", "kind": "toggle", "key": "leaves"})
			_items.append({"label": "SHAKE", "kind": "toggle", "key": "shake"})
			if not OS.has_feature("web"):
				_items.append({"label": "FULLSCREEN", "kind": "toggle", "key": "fullscreen"})
			_items.append(_button("BACK", _close_settings))
	_index = clampi(keep, 0, maxi(_items.size() - 1, 0))
	queue_redraw()


func _build_lobby() -> void:
	if Net.is_host():
		var ready := Net.all_ready()
		if Run.has_save():
			_items.append(_button("CONTINUE: " + _saved_title(), func() -> void: _start(false)))
		_items.append(_button("START NEW CAMPAIGN" if Run.has_save() else "START", func() -> void: _start(true)))
		if not ready:
			for item in _items:
				item["dim"] = true
		for peer: int in Net.roster:
			if peer != 1:
				_items.append(_button("REMOVE " + Net.name_of(peer), Net.kick.bind(peer)))
		_items.append(_button("CLOSE ROOM", _leave_room))
	else:
		var me: Dictionary = Net.roster.get(Net.my_id(), {})
		if not me.get("waiting", false):
			_items.append({"label": "PLAY AS", "kind": "choice", "value": Crew.name_of(int(me.get("jack", 1))), "action": _cycle_jack})
			_items.append({"label": "READY", "kind": "check", "on": bool(me.get("ready", false)), "action": func() -> void: Net.set_ready(not bool(me.get("ready", false)))})
		_items.append(_button("LEAVE ROOM", _leave_room))


func show_home(stats: Dictionary) -> void:
	_stats = stats
	open(Screen.HOME)


func show_card(card: Dictionary) -> void:
	_card = card
	open(Screen.CARD)


## A one-line note in the pixel font, e.g. "ROOM IS FULL".
func show_message(text: String) -> void:
	if text == "":
		return
	_message = text
	_message_t = 4.0
	queue_redraw()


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
	if _message_t > 0.0:
		_message_t -= delta
		if _message_t <= 0.0:
			_message = ""
		queue_redraw()
	if screen != Screen.NONE:
		queue_redraw()


# --- actions ------------------------------------------------------------------

func _play_solo() -> void:
	if Run.has_save():
		open(Screen.SOLO)
	else:
		solo_requested.emit(true)


func _saved_title() -> String:
	var n := Run.saved_level() + 1
	return "LEVEL %d" % n


func _ask_text(purpose: String) -> void:
	_text_for = purpose
	_text = _address if purpose == "address" else _name
	screen = Screen.ADDRESS if purpose == "address" else Screen.NAME
	_items.clear()
	queue_redraw()


func _confirm_text() -> void:
	match _text_for:
		"host":
			_name = Net.clean_name(_text)
			_save_profile()
			var err := Net.host_room(_name)
			if err != "":
				open(Screen.TITLE)
				show_message(err)
			else:
				open(Screen.LOBBY)
		"join":
			_name = Net.clean_name(_text)
			_save_profile()
			open(Screen.JOIN)
		"address":
			var parsed := Net.parse_address(_text)
			if parsed.is_empty():
				show_message("THAT ADDRESS LOOKS WRONG")
				return
			_address = _text
			_save_profile()
			_join(parsed[0], parsed[1])


func _cancel_text() -> void:
	open(Screen.JOIN if _text_for == "address" else Screen.TITLE)


func _join(ip: String, port: int) -> void:
	var err := Net.join_room(ip, port, _name)
	if err != "":
		show_message(err)
		return
	screen = Screen.CONNECTING
	_items.clear()
	_items.append(_button("CANCEL", func() -> void:
		Net.leave("")
		open(Screen.JOIN)))
	_index = 0


func _start(fresh: bool) -> void:
	if not Net.all_ready():
		show_message("WAITING FOR EVERYONE TO BE READY")
		return
	start_requested.emit(fresh)


func _leave_room() -> void:
	Net.leave("")
	open(Screen.TITLE)


func _cycle_jack(d := 1) -> void:
	var me := Net.jack_of(Net.my_id())
	var taken := {}
	for peer: int in Net.roster:
		if peer != Net.my_id():
			taken[Net.jack_of(peer)] = true
	var j := me
	for i in 3:
		j = wrapi(j + d, Crew.HILDE, Crew.OTTO + 1)
		if not taken.has(j):
			Net.pick(j)
			return


func _was_host() -> bool:
	return Net.is_host()


# --- input --------------------------------------------------------------------

func _input(event: InputEvent) -> void:
	if screen == Screen.NONE or _fade > 0.0:
		return
	if screen in [Screen.NAME, Screen.ADDRESS]:
		_type(event)
		return
	if screen == Screen.CARD:
		return
	if event is InputEventMouse:
		_mouse(event)
		return
	if event is InputEventJoypadMotion and not _stick_just_moved():
		return
	if screen == Screen.HOME:
		if event.is_action_pressed("confirm") or event.is_action_pressed("ui_accept"):
			_consume()
			_leave_home()
		elif event.is_action_pressed("pause") and Net.online and not Net.is_host():
			_consume()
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


func _leave_home() -> void:
	Audio.play("tok", -6.0)
	if not Net.online:
		title_requested.emit()
	elif Net.is_host():
		lobby_requested.emit()
	else:
		show_message("WAITING FOR THE HOST. ESC TO LEAVE")


## Typing a name or an address, with a blinking caret.
func _type(event: InputEvent) -> void:
	if event is InputEventJoypadButton and event.pressed:
		if event.is_action_pressed("confirm"):
			_consume()
			_confirm_text()
		elif event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
			_consume()
			_cancel_text()
		return
	var key := event as InputEventKey
	if key == null or not key.pressed:
		return
	_consume()
	match key.keycode:
		KEY_ENTER, KEY_KP_ENTER:
			Audio.play("tok", -6.0)
			_confirm_text()
		KEY_ESCAPE:
			_cancel_text()
		KEY_BACKSPACE:
			_text = _text.substr(0, maxi(_text.length() - 1, 0))
			Audio.play("tick", -8.0)
		_:
			var ch := String.chr(key.unicode).to_upper() if key.unicode > 0 else ""
			var ok := false
			if _text_for == "address":
				ok = ch != "" and (ch in "0123456789.:-" or (ch >= "A" and ch <= "Z")) and _text.length() < 40
			else:
				ok = ch != "" and PixelFont.GLYPHS.has(ch) and ch not in ["<", ">", "/"] and _text.length() < Net.NAME_LEN
			if ok:
				_text += ch
				Audio.play("tick", -8.0)
	queue_redraw()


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
		_leave_home()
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
	if _items.is_empty():
		return
	var item := _items[_index]
	match item["kind"]:
		"slider":
			var v := clampi(int(Settings.get(item["key"])) + d, 0, 10)
			if v != int(Settings.get(item["key"])):
				Settings.set_value(item["key"], v)
				Audio.play("tick")
		"toggle", "check":
			_activate()
		"choice":
			_cycle_jack(d)
			Audio.play("tick")


func _activate() -> void:
	if _items.is_empty():
		return
	var item := _items[_index]
	match item["kind"]:
		"button":
			Audio.play("tok", -4.0)
			Audio.play("ok", -8.0)
			(item["action"] as Callable).call()
		"choice":
			_cycle_jack(1)
			Audio.play("tick")
		"check":
			Audio.play("tok", -4.0)
			(item["action"] as Callable).call()
		"toggle":
			Settings.set_value(item["key"], not bool(Settings.get(item["key"])))
			Audio.play("tick")


func _back() -> void:
	match screen:
		Screen.SETTINGS:
			Audio.play("tick")
			_close_settings()
		Screen.PAUSE:
			resume_requested.emit()
		Screen.SOLO, Screen.JOIN:
			Audio.play("tick")
			open(Screen.TITLE)
		Screen.CONNECTING:
			Net.leave("")
			open(Screen.JOIN)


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


func _load_profile() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PROFILE) == OK:
		_name = Net.clean_name(str(cfg.get_value("player", "name", _name)))
		_address = str(cfg.get_value("player", "address", ""))


func _save_profile() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("player", "name", _name)
	cfg.set_value("player", "address", _address)
	cfg.save(PROFILE)


# --- layout -------------------------------------------------------------------

func _first_row_y() -> int:
	match screen:
		Screen.TITLE: return 90
		Screen.SOLO: return 96
		Screen.PAUSE: return 82
		Screen.SETTINGS: return 56
		Screen.JOIN: return 54
		Screen.CONNECTING: return 120
		Screen.LOBBY: return 110
	return 0


func _centered() -> bool:
	return screen != Screen.SETTINGS


## The lobby packs its rows tighter (up to six under the stumps).
func _row_h() -> int:
	return 10 if screen == Screen.LOBBY else ROW_H


func _row_at(p: Vector2) -> int:
	for i in _items.size():
		var y := _first_row_y() + i * _row_h()
		var rect := Rect2(80, y - 3, 160, ROW_H - 1) if _centered() else Rect2(LABEL_X - 10, y - 3, VALUE_R - LABEL_X + 14, ROW_H - 1)
		if rect.has_point(p):
			return i
	return -1


# --- drawing ------------------------------------------------------------------

func _draw() -> void:
	match screen:
		Screen.TITLE:
			var sub := "A LUMBERJACK'S LONG WAY HOME"
			_panel(Rect2(160 - PixelFont.width(sub) / 2 - 5, 55, PixelFont.width(sub) + 10, 11), 0.6)
			_panel(Rect2(108, _first_row_y() - 6, 104, _items.size() * ROW_H + 6), 0.6)
			PixelFont.draw_wavy(self, "HOMEWARD BOUGH", 160, 34, TEXT, 3, SHADOW, _t)
			PixelFont.draw_centered(self, sub, 160, 58, TEXT, 1, SHADOW)
			_draw_rows()
			PixelFont.draw_centered(self, Settings.fill("{MOVE} MOVE   {JUMP} JUMP   {CHOP} CHOP"), 160, 166, MUTED, 1, SHADOW)
		Screen.SOLO:
			_panel(Rect2(0, 0, 320, 180))
			PixelFont.draw_centered(self, "PLAY SOLO", 160, 52, TEXT, 2, SHADOW)
			PixelFont.draw_centered(self, "THE CREW MADE IT TO " + _saved_title() + " LAST TIME", 160, 74, MUTED, 1, SHADOW)
			_draw_rows()
		Screen.NAME, Screen.ADDRESS:
			_draw_text_entry()
		Screen.JOIN:
			_panel(Rect2(0, 0, 320, 180))
			PixelFont.draw_centered(self, "JOIN ROOM", 160, 20, TEXT, 2, SHADOW)
			var note := "ROOMS ON YOUR NETWORK" if Net.rooms.size() > 0 else ("LOOKING FOR ROOMS NEARBY" + ".".repeat(int(_t * 2.0) % 4) if _lan_ok else "CANNOT LISTEN FOR ROOMS. TYPE AN ADDRESS")
			PixelFont.draw_centered(self, note, 160, 40, MUTED, 1, SHADOW)
			_draw_rows()
			PixelFont.draw_centered(self, "A ROOM ON THE INTERNET NEEDS ITS HOST TO FORWARD PORT %d" % Net.PORT, 160, 166, PIP_OFF, 1, SHADOW)
		Screen.CONNECTING:
			_panel(Rect2(0, 0, 320, 180))
			PixelFont.draw_centered(self, "KNOCKING ON THE DOOR" + ".".repeat(int(_t * 3.0) % 4), 160, 80, TEXT, 1, SHADOW)
			_draw_rows()
		Screen.LOBBY:
			_draw_lobby()
		Screen.PAUSE:
			_panel(Rect2(0, 0, 320, 180))
			PixelFont.draw_centered(self, "PAUSED", 160, 52, TEXT, 2, SHADOW)
			if Net.online:
				PixelFont.draw_centered(self, "THE ROOM KEEPS PLAYING. YOU ARE SAFE HERE", 160, 68, MUTED, 1, SHADOW)
			_draw_rows()
		Screen.SETTINGS:
			_panel(Rect2(0, 0, 320, 180))
			PixelFont.draw_centered(self, "SETTINGS", 160, 28, TEXT, 2, SHADOW)
			_draw_rows()
			PixelFont.draw_centered(self, Settings.fill("< > ADJUST   {PAUSE} BACK"), 160, 166, MUTED, 1, SHADOW)
		Screen.CARD:
			_draw_card()
		Screen.HOME:
			_draw_home()
	if _message != "":
		var w := PixelFont.width(_message) + 12
		_panel(Rect2(160 - w / 2, 150, w, 13), 0.85)
		PixelFont.draw_centered(self, _message, 160, 154, ALERT, 1, SHADOW)
	if _fade > 0.0:
		_dim(clampi(roundi(_fade * 4.0), 0, 4), 1.0)


func _draw_rows() -> void:
	var sway := roundf(sin(_t * 4.0))
	for i in _items.size():
		var item := _items[i]
		var y := _first_row_y() + i * _row_h()
		var selected := i == _index
		var dim: bool = item.get("dim", false)
		var col := SELECT if selected else MUTED
		if dim:
			col = PIP_OFF if not selected else MUTED
		var label: String = item["label"]
		match item["kind"]:
			"choice":
				label = "%s  < %s >" % [label, item["value"]]
			"check":
				label = "%s  %s" % [label, "YES" if item["on"] else "NO"]
		var x := LABEL_X
		if _centered():
			x = 160 - PixelFont.width(label) / 2
		PixelFont.draw(self, label, Vector2(x, y), col, 1, SHADOW)
		if selected:
			draw_texture(Sprites.tex("cursor"), Vector2(x - 9 + sway, y), SELECT)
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


func _draw_text_entry() -> void:
	_panel(Rect2(0, 0, 320, 180))
	var heading := "YOUR NAME"
	var hint := "TYPE, THEN ENTER"
	if _text_for == "address":
		heading = "ROOM ADDRESS"
		hint = "LIKE 192.168.1.20:%d" % Net.PORT
	PixelFont.draw_centered(self, heading, 160, 56, TEXT, 2, SHADOW)
	PixelFont.draw_centered(self, hint, 160, 74, MUTED, 1, SHADOW)
	var w := maxi(PixelFont.width(_text, 2) + 16, 90)
	_panel(Rect2(160 - w / 2, 88, w, 20), 0.9)
	PixelFont.draw_centered(self, _text, 160, 93, SELECT, 2, SHADOW)
	if fmod(_t, 0.8) < 0.5:
		draw_rect(Rect2(160 + PixelFont.width(_text, 2) / 2 + 2, 103, 6, 2), SELECT)
	PixelFont.draw_centered(self, Settings.fill("{CONFIRM} OK   ESC BACK"), 160, 166, MUTED, 1, SHADOW)


## Four stumps, a lumberjack waving from each one that's taken.
func _draw_lobby() -> void:
	_panel(Rect2(0, 0, 320, 180), 0.82)
	var host := Net.name_of(1) if Net.roster.has(1) else Net.room_name
	PixelFont.draw_centered(self, "%s'S ROOM" % host, 160, 8, TEXT, 2, SHADOW)
	if Net.is_host():
		PixelFont.draw_centered(self, "FRIENDS JOIN AT " + Net.room_address, 160, 24, SELECT, 1, SHADOW)
	else:
		var me: Dictionary = Net.roster.get(Net.my_id(), {})
		var note := "THE CREW IS ON THE ROAD. YOU JOIN AT THE NEXT LEVEL" if me.get("waiting", false) else "PICK WHO YOU PLAY, THEN SAY YOU'RE READY"
		PixelFont.draw_centered(self, note, 160, 24, MUTED, 1, SHADOW)
	var by_jack := {}
	for peer: int in Net.roster:
		by_jack[Net.jack_of(peer)] = peer
	for slot in 4:
		var cx := 46 + slot * 76
		var ground := 80
		_draw_stump(cx, ground)
		if not by_jack.has(slot):
			PixelFont.draw_centered(self, "OPEN", cx, ground + 8, PIP_OFF, 1, SHADOW)
			continue
		var peer: int = by_jack[slot]
		var info: Dictionary = Net.roster[peer]
		var frames := Sprites.lumberjack_frames(slot)
		var h := Sprites.height(slot)
		var wave := sin(_t * 6.0 + slot) * 0.5
		var feet := Vector2(cx, ground - 3)
		draw_set_transform(feet + Vector2(4, -7 if slot != Crew.PIP else -6), -1.9 + wave)
		draw_texture(Sprites.axe(slot, Run.sharp_axe), Vector2(-2, -10 if slot != Crew.PIP else -12))
		draw_set_transform(Vector2.ZERO)
		draw_texture(frames["idle0" if fmod(_t + slot * 0.3, 1.4) < 0.7 else "idle1"], feet + Vector2(-7, -h))
		var c := Crew.color_of(slot)
		PixelFont.draw_centered(self, str(info.get("name", "")), cx, ground + 8, TEXT, 1, SHADOW)
		PixelFont.draw_centered(self, Crew.name_of(slot), cx, ground + 16, c, 1, SHADOW)
		var status := "HOST" if peer == 1 else ("WAITING" if info.get("waiting", false) else ("READY" if info.get("ready", false) else "..."))
		PixelFont.draw_centered(self, status, cx, ground - h - 12, SELECT if status in ["READY", "HOST"] else MUTED, 1, SHADOW)
	_draw_rows()


func _draw_stump(cx: int, ground: int) -> void:
	draw_rect(Rect2(cx - 10, ground - 3, 20, 6), Color("8a5a34"))
	draw_rect(Rect2(cx - 10, ground - 4, 20, 2), Color("d9a36a"))
	draw_rect(Rect2(cx - 6, ground - 4, 12, 1), Color("b07a42"))
	draw_rect(Rect2(cx - 11, ground + 2, 22, 1), Color("5e3a22"))


## Between levels: what the crew found, and where the road goes next.
func _draw_card() -> void:
	_panel(Rect2(60, 52, 200, 76), 0.82)
	var n: int = _card.get("number", 1)
	PixelFont.draw_centered(self, "LEVEL %d COMPLETE" % n, 160, 58, MUTED, 1, SHADOW)
	PixelFont.draw_wavy(self, str(_card.get("title", "")), 160, 69, TEXT, 2, SHADOW, _t)
	PixelFont.draw(self, "CARVINGS", Vector2(76, 90), MUTED, 1, SHADOW)
	var cv := str(_card.get("carvings", ""))
	PixelFont.draw(self, cv, Vector2(244 - PixelFont.width(cv), 90), TEXT, 1, SHADOW)
	PixelFont.draw(self, "MANGOES", Vector2(76, 99), MUTED, 1, SHADOW)
	var mg := str(_card.get("mangoes", ""))
	PixelFont.draw(self, mg, Vector2(244 - PixelFont.width(mg), 99), TEXT, 1, SHADOW)
	var nxt: String = _card.get("next", "")
	if nxt != "":
		PixelFont.draw_centered(self, "NEXT: " + nxt, 160, 115, SELECT, 1, SHADOW)


## The welcome-home card: a column per lumberjack, and in a crew, a title
## each (late joiners get theirs too).
func _draw_home() -> void:
	var rows: Array = _stats.get("players", [])
	var cols := maxi(rows.size(), 1)
	var col_w := 52
	var w := 82 + cols * col_w
	var x0 := 10
	var h := 70 if cols == 1 else 84
	_panel(Rect2(x0, 22, w, h), 0.74)
	PixelFont.draw_wavy(self, "HOME AT LAST", x0 + w / 2.0, 27, TEXT, 2, SHADOW, _t)
	var labels := ["MANGOES", "CHOPPED", "CARVINGS", "BEST CHAIN"]
	var keys := ["mangoes", "chopped", "carvings", "chain"]
	var top := 52
	if cols > 1:
		for i in rows.size():
			var r: Dictionary = rows[i]
			var cx := x0 + 82 + i * col_w + col_w / 2
			PixelFont.draw_centered(self, str(r["name"]), cx, top - 9, Crew.color_of(int(r["jack"])), 1, SHADOW)
	for k in labels.size():
		var y := top + k * 8
		PixelFont.draw(self, labels[k], Vector2(x0 + 8, y), MUTED, 1, SHADOW)
		for i in rows.size():
			var r: Dictionary = rows[i]
			var v := str(r[keys[k]]) if keys[k] != "chain" else ("X%d" % int(r["chain"]) if int(r["chain"]) > 0 else "-")
			var cx := x0 + 82 + i * col_w + col_w / 2
			PixelFont.draw_centered(self, v, cx, y, TEXT, 1, SHADOW)
	var foot := top + labels.size() * 8 + 2
	PixelFont.draw(self, "TIME " + str(_stats.get("time", "")), Vector2(x0 + 8, foot), MUTED, 1, SHADOW)
	if cols > 1:
		var titles := EndTitles.pick(rows)
		for i in rows.size():
			var cx := x0 + 82 + i * col_w + col_w / 2
			for line_i in (titles[i] as PackedStringArray).size():
				PixelFont.draw_centered(self, titles[i][line_i], cx, foot + line_i * 7, SELECT, 1, SHADOW)
	if fmod(_t, 1.2) < 0.8:
		var prompt := Settings.fill("PRESS {CONFIRM}") if not Net.online or Net.is_host() else "WAITING FOR THE HOST"
		PixelFont.draw(self, prompt, Vector2(314 - PixelFont.width(prompt), 9), SELECT)


## A flat, translucent backing so small text stays crisp over the bright world.
func _panel(rect: Rect2, alpha := 0.72) -> void:
	draw_rect(rect, Color(DIM, alpha))


## Ordered-dither curtain (fades only): level 0..4 of a 4x4 Bayer pattern.
func _dim(level: int, alpha: float) -> void:
	if level <= 0:
		return
	draw_texture_rect(_dither[level], Rect2(0, 0, 320, 180), true, Color(DIM, alpha))
