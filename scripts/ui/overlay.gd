class_name Overlay
extends Node2D
## Every menu in the game, drawn with the pixel font on top of the live
## world: the title menu, rooms (name, join list, address, lobby, network
## check), pause, settings, the level card and the welcome-home card. Plus
## the dithered screen fades, and in rooms a tiny marker when the line to the
## room struggles. Keyboard, gamepad and mouse all work; a small axe marks the
## selection and confirming makes a soft chop.

signal solo_requested(fresh: bool)
signal chapter_requested(level: int)
signal start_requested(fresh: bool)
signal resume_requested
signal checkpoint_requested
signal title_requested
signal lobby_requested

enum Screen { NONE, TITLE, SOLO, NAME, JOIN, ADDRESS, CONNECTING, LOBBY, PAUSE, SETTINGS, CARD, HOME, CHECK, CHAPTERS }

const TEXT := Color("fff1cf")
const SELECT := Color("ffd76a")
const MUTED := Color("e9c48f")
const SHADOW := Color("4a2618")
const DIM := Color("2b1a17")
const PIP_OFF := Color("7a5a48")
const ALERT := Color("ff8a6a")
## Ticks in the network check and the lobby.
const GOOD := Color("8fd16a")
const ROW_H := 12
const LABEL_X := 100
const VALUE_R := 220
const PIP_W := 3
const PROFILE := "user://player.cfg"
const ADDRESS_LEN := 64
const RECENT_MAX := 3

static var instance: Overlay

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
## Addresses that got this player into a room, newest first (Up/Down picks).
var _recent: Array[String] = []
## The code this player's last room had on the room server.
var _saved_code := ""
var _recent_i := -1
var _typed_join := false
## Which address C copies next in the lobby (0 home, 1 online).
var _copy_next := 0
var _check: NetCheck


func _init() -> void:
	instance = self


func _exit_tree() -> void:
	if instance == self:
		instance = null


## A menu or card is up (it has the keys).
func is_open() -> bool:
	return screen != Screen.NONE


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
		if _typed_join:
			_remember(_address)
		if screen in [Screen.CONNECTING, Screen.JOIN]:
			open(Screen.LOBBY))
	Net.left.connect(func(reason: String) -> void:
		if screen in [Screen.CONNECTING, Screen.JOIN, Screen.LOBBY]:
			open(Screen.JOIN if screen != Screen.LOBBY or not _was_host() else Screen.TITLE)
			show_message(reason))
	Settings.device_changed.connect(queue_redraw)
	# A room's code is kept, so friends can type the same one next time.
	Net.room_status_changed.connect(func() -> void:
		if Net.room_code != "" and Net.room_code != _saved_code:
			_save_profile())


func open(s: Screen) -> void:
	if s == Screen.JOIN and screen != Screen.JOIN:
		_lan_ok = Net.listen(true) if not OS.has_feature("web") else false
	elif s != Screen.JOIN and screen == Screen.JOIN:
		Net.listen(false)
	if screen == Screen.CHECK and s != Screen.CHECK:
		_stop_check()
	screen = s
	_index = 0
	if s == Screen.CHECK:
		_start_check()
	_rebuild()


func _rebuild() -> void:
	var keep := _index
	_items.clear()
	match screen:
		Screen.TITLE:
			_items.append(_button("PLAY SOLO", _play_solo))
			if not OS.has_feature("web") or Net.relay_url() != "":
				# Browsers reach rooms through the room server only.
				_items.append(_button("CREATE ROOM", func() -> void: _ask_text("host")))
				_items.append(_button("JOIN ROOM", func() -> void: _ask_text("join")))
			_items.append(_button("SETTINGS", func() -> void: _open_settings(Screen.TITLE)))
			if not OS.has_feature("web"):
				_items.append(_button("QUIT", func() -> void: get_tree().quit()))
		Screen.SOLO:
			if Run.has_save():
				_items.append(_button("CONTINUE: " + _saved_title(), func() -> void: solo_requested.emit(false)))
			_items.append(_button("NEW CAMPAIGN", func() -> void: solo_requested.emit(true)))
			if Run.reached() > 1:
				_items.append(_button("CHAPTERS", func() -> void: open(Screen.CHAPTERS)))
			_items.append(_button("BACK", func() -> void: open(Screen.TITLE)))
		Screen.CHAPTERS:
			for n in range(1, Run.reached() + 1):
				_items.append(_button("%d  %s" % [n, Campaign.title_of(n)], func() -> void: chapter_requested.emit(n)))
			_items.append(_button("BACK", func() -> void: open(Screen.SOLO)))
		Screen.JOIN:
			_items.append(_button("TYPE A ROOM CODE", func() -> void: _ask_text("address")))
			var keys := Net.rooms.keys()
			keys.sort()
			for key: String in keys:
				var room: Dictionary = Net.rooms[key]
				var full: bool = int(room["players"]) >= int(room["max"])
				var where: String = room["code"] if room.get("code", "") != "" else room["ip"]
				_items.append(_button("%s  %d/%d" % [room["name"], room["players"], room["max"]], _join.bind(where, room["port"])))
				_items[-1]["dim"] = full
			if not OS.has_feature("web"):
				_items.append(_button("NETWORK CHECK", func() -> void: open(Screen.CHECK)))
			_items.append(_button("BACK", func() -> void: open(Screen.TITLE)))
		Screen.LOBBY:
			_build_lobby()
		Screen.CHECK:
			if _check and not _check.running:
				_items.append(_button("RUN AGAIN", func() -> void: open(Screen.CHECK)))
			_items.append(_button("BACK", func() -> void: open(Screen.JOIN)))
		Screen.PAUSE:
			_items.append(_button("RESUME", func() -> void: resume_requested.emit()))
			_items.append(_button("LAST CHECKPOINT", func() -> void: checkpoint_requested.emit()))
			_items.append(_button("SETTINGS", func() -> void: _open_settings(Screen.PAUSE)))
			_items.append(_button("LEAVE ROOM" if Net.online else "TITLE", func() -> void: title_requested.emit()))
		Screen.SETTINGS:
			_items.append({"label": "MUSIC", "kind": "slider", "key": "music"})
			_items.append({"label": "SOUNDS", "kind": "slider", "key": "sounds"})
			_items.append({"label": "VOICES", "kind": "slider", "key": "voices"})
			_items.append({"label": "NARRATOR", "kind": "slider", "key": "narrator"})
			_items.append({"label": "SUN RAYS", "kind": "toggle", "key": "sun_rays"})
			_items.append({"label": "AMBIENCE", "kind": "toggle", "key": "leaves"})
			_items.append({"label": "CINEMATIC", "kind": "toggle", "key": "cinematic"})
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
	if screen != Screen.NONE or Net.online:
		queue_redraw()


# --- actions ------------------------------------------------------------------

func _play_solo() -> void:
	if Run.has_save() or Run.reached() > 1:
		open(Screen.SOLO)
	else:
		solo_requested.emit(true)


func _saved_title() -> String:
	return Campaign.title_of(Run.saved_level() + 1)


func _ask_text(purpose: String) -> void:
	_text_for = purpose
	_text = _address if purpose == "address" else _name
	_recent_i = -1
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
			if Net.is_code(_text):
				_address = _text.strip_edges().replace(" ", "").to_upper()
				_save_profile()
				_join(_address, 0)
				_typed_join = true
				return
			var parsed := Net.parse_address(_text)
			if parsed.is_empty():
				show_message("THAT ADDRESS LOOKS WRONG")
				return
			_address = _text
			_save_profile()
			_join(parsed[0], parsed[1])
			_typed_join = true


func _cancel_text() -> void:
	open(Screen.JOIN if _text_for == "address" else Screen.TITLE)


func _join(ip: String, port: int) -> void:
	_typed_join = false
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
	var key := event as InputEventKey
	if screen == Screen.LOBBY and Net.is_host() and key and key.pressed and not key.echo and key.keycode == KEY_C:
		_consume()
		_copy_address(_copy_next == 1 and _far_address() != "")
		_copy_next = 1 - _copy_next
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
	var click := event as InputEventMouseButton
	if click and click.pressed and click.button_index == MOUSE_BUTTON_LEFT and _text_for == "address":
		var i := _recent_row_at(get_local_mouse_position())
		if i >= 0:
			_consume()
			_recent_i = i
			_text = _recent[i]
			Audio.play("tick")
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
		KEY_UP, KEY_DOWN:
			if _text_for == "address" and not _recent.is_empty():
				_recent_i = clampi(_recent_i + (1 if key.keycode == KEY_DOWN else -1), -1, _recent.size() - 1)
				_text = _recent[_recent_i] if _recent_i >= 0 else _address
				Audio.play("tick", -8.0)
		_:
			if key.keycode == KEY_V and key.is_command_or_control_pressed():
				_paste()
			else:
				var ch := String.chr(key.unicode).to_upper() if key.unicode > 0 else ""
				if _fits(ch):
					_text += ch
					Audio.play("tick", -8.0)
	queue_redraw()


## Whether `ch` may go into the field being typed in. Addresses take IPv4,
## [IPv6] and computer names; names take what the pixel font can draw.
func _fits(ch: String) -> bool:
	if ch.length() != 1:
		return false
	if _text_for == "address":
		return _text.length() < ADDRESS_LEN and (ch in "0123456789.:-[]" or (ch >= "A" and ch <= "Z"))
	return _text.length() < Net.NAME_LEN and PixelFont.GLYPHS.has(ch) and ch not in ["<", ">", "/"]


## Ctrl+V: whatever on the clipboard fits the field.
func _paste() -> void:
	if not DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD):
		return
	var added := false
	for ch in DisplayServer.clipboard_get().strip_edges().to_upper():
		if _fits(ch):
			_text += ch
			added = true
	if added:
		Audio.play("tick", -8.0)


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
	if screen == Screen.LOBBY and Net.is_host() and p.y >= 21.0 and p.y < 35.0:
		_copy_address(p.y >= 28.0)
		_consume()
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
				if item["key"] == "voices":
					if Narrator.reads("HOME AT LAST.", "BARNABY"):
						Narrator.preview_cast()
					else:
						ChipVoice.preview()
				elif item["key"] == "narrator":
					Narrator.preview()
				else:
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
		Screen.CHAPTERS:
			Audio.play("tick")
			open(Screen.SOLO)
		Screen.CONNECTING:
			Net.leave("")
			open(Screen.JOIN)
		Screen.CHECK:
			Audio.play("tick")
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
		_saved_code = str(cfg.get_value("player", "room_code", ""))
		Net.preferred_code = _saved_code
		var recent: Variant = cfg.get_value("player", "recent", [])
		if typeof(recent) == TYPE_ARRAY or typeof(recent) == TYPE_PACKED_STRING_ARRAY:
			for a: Variant in recent:
				if typeof(a) == TYPE_STRING and _recent.size() < RECENT_MAX:
					_recent.append(a)


func _save_profile() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("player", "name", _name)
	cfg.set_value("player", "address", _address)
	cfg.set_value("player", "recent", _recent)
	if Net.room_code != "":
		_saved_code = Net.room_code
	cfg.set_value("player", "room_code", _saved_code)
	cfg.save(PROFILE)


## An address that got this player into a room goes to the top of the list.
func _remember(address: String) -> void:
	address = address.strip_edges()
	if address == "":
		return
	_recent.erase(address)
	_recent.push_front(address)
	if _recent.size() > RECENT_MAX:
		_recent.resize(RECENT_MAX)
	_save_profile()


## Lobby: puts the room's code (or an address) on the clipboard.
func _copy_address(online: bool) -> void:
	var address := Net.room_code
	var what := "COPIED THE ROOM CODE: "
	if address == "":
		address = _far_address() if online else Net.room_address
		what = "COPIED THE ONLINE ADDRESS: " if online else "COPIED THE WI-FI ADDRESS: "
	if address == "" or not DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD):
		return
	DisplayServer.clipboard_set(address)
	Audio.play("tok", -6.0)
	show_message(what + address)


## The internet address the router gave, for a room on this computer.
func _far_address() -> String:
	return Net.public_room_address()


# --- the network check ----------------------------------------------------------

func _start_check() -> void:
	_stop_check()
	_check = NetCheck.new()
	add_child(_check)
	_check.finished.connect(func(ok: bool) -> void:
		if screen == Screen.CHECK:
			Audio.play("ok" if ok else "tok", -6.0)
			_rebuild())
	_check.run()


func _stop_check() -> void:
	if _check and is_instance_valid(_check):
		_check.cancel()
	_check = null


# --- layout -------------------------------------------------------------------

func _first_row_y() -> int:
	match screen:
		Screen.TITLE: return 90
		Screen.SOLO: return 96
		Screen.CHAPTERS: return 40
		Screen.PAUSE: return 82
		Screen.SETTINGS: return 52
		Screen.JOIN: return 54
		Screen.CONNECTING: return 120
		Screen.LOBBY: return 110
		Screen.CHECK: return 158
	return 0


func _centered() -> bool:
	return screen != Screen.SETTINGS


## The lobby packs its rows tighter (up to six under the stumps), and so does
## the network check under its readout; the settings a little, so all ten
## rows clear the hint along the bottom.
func _row_h() -> int:
	if screen == Screen.SETTINGS:
		return 11
	return 10 if screen in [Screen.LOBBY, Screen.CHECK] else ROW_H


func _row_at(p: Vector2) -> int:
	for i in _items.size():
		var y := _first_row_y() + i * _row_h()
		var rect := Rect2(80, y - 3, 160, _row_h() - 1) if _centered() else Rect2(LABEL_X - 10, y - 3, VALUE_R - LABEL_X + 14, _row_h() - 1)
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
			PixelFont.draw_wavy(self, "CHOP CHOP HOME", 160, 34, TEXT, 3, SHADOW, _t)
			PixelFont.draw_centered(self, sub, 160, 58, TEXT, 1, SHADOW)
			_draw_rows()
			if OS.has_feature("web") and Net.relay_url() == "":
				# Browsers cannot open sockets: say so where the rooms would be.
				var note_y := _first_row_y() + _items.size() * ROW_H + 6
				var note_w := PixelFont.width(Net.SAY_WEB)
				_panel(Rect2(160 - note_w / 2 - 5, note_y - 3, note_w + 10, 11), 0.6)
				PixelFont.draw_centered(self, Net.SAY_WEB, 160, note_y, MUTED, 1, SHADOW)
			PixelFont.draw_centered(self, Settings.fill("{MOVE} MOVE   {JUMP} JUMP   {CHOP} CHOP"), 160, 166, MUTED, 1, SHADOW)
		Screen.SOLO:
			_panel(View.rect())
			PixelFont.draw_centered(self, "PLAY SOLO", 160, 52, TEXT, 2, SHADOW)
			var where := "THE CREW MADE IT TO " + _saved_title() + " LAST TIME" if Run.has_save() else "THE WHOLE ROAD HOME, FROM THE RIVERBANK"
			PixelFont.draw_centered(self, where, 160, 74, MUTED, 1, SHADOW)
			_draw_rows()
		Screen.CHAPTERS:
			_panel(View.rect())
			PixelFont.draw_centered(self, "CHAPTERS", 160, 14, TEXT, 2, SHADOW)
			_draw_rows()
			PixelFont.draw_centered(self, "A CHAPTER PLAYS ON FROM THERE. YOUR CAMPAIGN SAVE IS KEPT.", 160, 166, MUTED, 1, SHADOW)
		Screen.NAME, Screen.ADDRESS:
			_draw_text_entry()
		Screen.JOIN:
			_panel(View.rect())
			PixelFont.draw_centered(self, "JOIN ROOM", 160, 20, TEXT, 2, SHADOW)
			var note := "ROOMS ON YOUR WI-FI SHOW UP BELOW" if _lan_ok else "TYPE THE CODE FROM YOUR FRIEND'S SCREEN"
			if Net.rooms.size() > 0:
				note = "ROOMS ON YOUR WI-FI"
			PixelFont.draw_centered(self, note, 160, 40, MUTED, 1, SHADOW)
			_draw_rows()
			PixelFont.draw_centered(self, "ASK YOUR FRIEND FOR THEIR 5-LETTER ROOM CODE", 160, 166, PIP_OFF, 1, SHADOW)
		Screen.CONNECTING:
			_panel(View.rect())
			var doing := "KNOCKING ON THE DOOR"
			match Net.join_stage:
				"looking":
					doing = "LOOKING UP THE ADDRESS"
				"greeting":
					doing = "SAYING HELLO"
				"entering":
					doing = "STEPPING INSIDE"
			PixelFont.draw_centered(self, doing + ".".repeat(int(_t * 3.0) % 4), 160, 80, TEXT, 1, SHADOW)
			PixelFont.draw_centered(self, Net.join_target.replace("[", "(").replace("]", ")"), 160, 92, MUTED, 1, SHADOW)
			_draw_rows()
		Screen.LOBBY:
			_draw_lobby()
		Screen.PAUSE:
			_panel(View.rect())
			PixelFont.draw_centered(self, "PAUSED", 160, 52, TEXT, 2, SHADOW)
			if Net.online:
				PixelFont.draw_centered(self, "THE ROOM KEEPS PLAYING. YOU ARE SAFE HERE", 160, 68, MUTED, 1, SHADOW)
			_draw_rows()
			PixelFont.draw_centered(self, Settings.fill("{CHECKPOINT} TAKES YOU BACK TO THE LAST CHECKPOINT ANY TIME"), 160, 166, MUTED, 1, SHADOW)
		Screen.SETTINGS:
			_panel(View.rect())
			PixelFont.draw_centered(self, "SETTINGS", 160, 28, TEXT, 2, SHADOW)
			_draw_rows()
			PixelFont.draw_centered(self, Settings.fill("< > ADJUST   {PAUSE} BACK"), 160, 166, MUTED, 1, SHADOW)
		Screen.CARD:
			_draw_card()
		Screen.HOME:
			_draw_home()
		Screen.CHECK:
			_draw_check()
		Screen.NONE:
			if Net.online and Net.in_run:
				_draw_line_quality()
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
	_panel(View.rect())
	var heading := "YOUR NAME"
	var hint := "TYPE, THEN ENTER"
	if _text_for == "address":
		heading = "ROOM CODE"
		hint = "THE 5 LETTERS ON YOUR FRIEND'S SCREEN"
	PixelFont.draw_centered(self, heading, 160, 56, TEXT, 2, SHADOW)
	PixelFont.draw_centered(self, hint, 160, 74, MUTED, 1, SHADOW)
	# The font has no square brackets: [IPv6]:port shows them round.
	var shown := _text.replace("[", "(").replace("]", ")")
	var scale := 2 if PixelFont.width(shown, 2) <= 280 else 1
	var w := maxi(PixelFont.width(shown, scale) + 16, 90)
	_panel(Rect2(160 - w / 2, 88, w, 20), 0.9)
	PixelFont.draw_centered(self, shown, 160, 93 if scale == 2 else 96, SELECT, scale, SHADOW)
	if fmod(_t, 0.8) < 0.5:
		draw_rect(Rect2(160 + PixelFont.width(shown, scale) / 2 + 2, 103, 3 * scale, 2), SELECT)
	if _text_for == "address":
		_draw_recent()
	PixelFont.draw_centered(self, Settings.fill("{CONFIRM} OK   CTRL+V PASTE   ESC BACK"), 160, 166, MUTED, 1, SHADOW)


## Rooms this player got into before: Up/Down or a click puts one in the field.
func _draw_recent() -> void:
	if _recent.is_empty():
		return
	PixelFont.draw_centered(self, "RECENT ROOMS (UP/DOWN)", 160, 116, MUTED, 1, SHADOW)
	for i in _recent.size():
		var shown := _recent[i].to_upper().replace("[", "(").replace("]", ")")
		PixelFont.draw_centered(self, shown, 160, 125 + i * 8, SELECT if i == _recent_i else MUTED, 1, SHADOW)


func _recent_row_at(p: Vector2) -> int:
	for i in _recent.size():
		if Rect2(60, 123 + i * 8, 200, 8).has_point(p):
			return i
	return -1


## Four stumps, a lumberjack waving from each one that's taken.
func _draw_lobby() -> void:
	_panel(View.rect(), 0.82)
	var host := Net.name_of(1) if Net.roster.has(1) else Net.room_name
	PixelFont.draw_centered(self, "%s'S ROOM" % host, 160, 8, TEXT, 2, SHADOW)
	if Net.is_host():
		match Net.relay_state:
			"opening":
				PixelFont.draw_centered(self, "OPENING THE ROOM" + ".".repeat(int(_t * 3.0) % 4), 160, 26, MUTED, 1, SHADOW)
			"open":
				PixelFont.draw_centered(self, "CODE  " + Net.room_code, 160, 22, SELECT, 2, SHADOW)
				_draw_room_check(35)
				PixelFont.draw_centered(self, "C COPY THE CODE", 160, 172, PIP_OFF, 1, SHADOW)
			_:
				var head := "NO ROOM SERVER. WI-FI ONLY: " if Net.relay_state == "failed" else "FRIENDS ON YOUR WI-FI: "
				PixelFont.draw_centered(self, head + Net.room_address, 160, 23, SELECT, 1, SHADOW)
				if Net.relay_state != "failed":
					PixelFont.draw_centered(self, _online_line(), 160, 30, MUTED, 1, SHADOW)
				_draw_room_check(37)
				PixelFont.draw_centered(self, "C COPY AN ADDRESS", 160, 172, PIP_OFF, 1, SHADOW)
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
		# Friends' round trip to the host rides on their crew name, dim unless slow.
		var crew_name := Crew.name_of(slot)
		var ping := " %d MS" % int(Net.pings[peer]) if peer != 1 and Net.pings.has(peer) else ""
		var x := cx - (PixelFont.width(crew_name + ping) + 1) / 2
		PixelFont.draw(self, crew_name, Vector2(x, ground + 16), c, 1, SHADOW)
		if ping != "":
			PixelFont.draw(self, ping, Vector2(x + PixelFont.width(crew_name + " "), ground + 16), ALERT if int(Net.pings[peer]) > 200 else PIP_OFF, 1, SHADOW)
		var status := "HOST" if peer == 1 else ("WAITING" if info.get("waiting", false) else ("READY" if info.get("ready", false) else "..."))
		PixelFont.draw_centered(self, status, cx, ground - h - 12, SELECT if status in ["READY", "HOST"] else MUTED, 1, SHADOW)
	_draw_rows()


## What friends far away need, as far as the router has said.
func _online_line() -> String:
	var forward := "FORWARD UDP %d ON YOUR ROUTER" % Net.PORT
	var online := Net.public_room_address()
	match Net.upnp:
		"asking":
			return "FRIENDS ONLINE: ASKING YOUR ROUTER" + ".".repeat(int(_t * 3.0) % 4)
		"opened":
			return "FRIENDS ONLINE: %s (PORT OPENED)" % online if online != "" else "FRIENDS ONLINE: PORT %d OPENED ON YOUR ROUTER" % Net.PORT
		"refused":
			return "FRIENDS ONLINE: %s - FORWARD UDP %d" % [online, Net.PORT] if online != "" else "FRIENDS ONLINE: " + forward
		"behind":
			return "FRIENDS ONLINE: YOUR ROUTER SITS BEHIND ANOTHER ONE"
	return "FRIENDS ONLINE: " + forward


## The room's knock on its own door, as it opens.
func _draw_room_check(y: int) -> void:
	var text := ""
	var status := ""
	var coded := Net.room_code != ""
	match Net.room_check:
		"checking":
			text = "CHECKING THE ROOM" + ".".repeat(int(_t * 3.0) % 4)
			status = NetCheck.RUN
		"ok":
			text = "FRIENDS PICK JOIN ROOM AND TYPE THIS CODE" if coded else "ROOM CHECKED"
			status = NetCheck.PASS
		"local":
			text = "ONLY THIS COMPUTER GETS IN. CHECK THE FIREWALL"
			status = NetCheck.WARN
		"fail":
			text = "THE ROOM DID NOT ANSWER. CLOSE IT AND TRY AGAIN" if coded else "THE ROOM DID NOT ANSWER ITS OWN KNOCK"
			status = NetCheck.FAIL
	if text == "":
		return
	var x := 160 - (PixelFont.width(text) + 8) / 2
	_draw_icon(status, Vector2(x, y))
	var col := GOOD if status == NetCheck.PASS else (MUTED if status == NetCheck.RUN else ALERT)
	PixelFont.draw(self, text, Vector2(x + 8, y), col, 1, SHADOW)


## The network check, live: a tick, a cross or a "!" for each test in two
## columns, a line on how it went, and a hint for anything that needs one.
func _draw_check() -> void:
	_panel(View.rect(), 0.86)
	PixelFont.draw_centered(self, "NETWORK CHECK", 160, 6, TEXT, 2, SHADOW)
	if _check == null:
		_draw_rows()
		return
	var n := _check.counts()
	var summary := "TRYING EVERY PART OF A ROOM ON THIS COMPUTER" + ".".repeat(int(_t * 3.0) % 4)
	var tone := MUTED
	if not _check.running:
		if not _check.ok:
			summary = "%d CHECK%s FAILED. SEE BELOW" % [n[NetCheck.FAIL], "" if n[NetCheck.FAIL] == 1 else "S"]
			tone = ALERT
		elif n[NetCheck.WARN] > 0:
			summary = "ROOMS WORK. %d THING%s TO KNOW:" % [n[NetCheck.WARN], "" if n[NetCheck.WARN] == 1 else "S"]
			tone = SELECT
		else:
			summary = "ALL GOOD! FRIENDS CAN JOIN YOUR ROOMS"
			tone = GOOD
	PixelFont.draw_centered(self, summary, 160, 21, tone, 1, SHADOW)
	var rows := _check.results
	var half := ceili(rows.size() / 2.0)
	var hints: Array[Dictionary] = []
	for i in rows.size():
		var r := rows[i]
		var x := 10 if i < half else 166
		var y := 31 + (i % half) * 9
		var status := str(r["status"])
		_draw_icon(status, Vector2(x, y))
		var label := str(r["label"])
		PixelFont.draw(self, label, Vector2(x + 8, y), PIP_OFF if status == NetCheck.WAIT else TEXT, 1, SHADOW)
		var detail := str(r["detail"])
		var room := 144 - 8 - PixelFont.width(label) - 5
		if detail != "" and PixelFont.width(detail) <= room:
			PixelFont.draw(self, detail, Vector2(x + 144 - PixelFont.width(detail), y), MUTED, 1, SHADOW)
		if status in [NetCheck.FAIL, NetCheck.WARN] and str(r["hint"]) != "" and not hints.any(func(h: Dictionary) -> bool: return h["hint"] == r["hint"]):
			if status == NetCheck.FAIL:
				hints.push_front(r)
			else:
				hints.append(r)
	for k in mini(hints.size(), 3):
		var h := hints[k]
		PixelFont.draw_centered(self, str(h["hint"]).left(76), 160, 133 + k * 7, ALERT if h["status"] == NetCheck.FAIL else SELECT, 1, SHADOW)
	_draw_rows()


## A 5x5 mark: tick (passed), cross (failed), "!" (a warning), a little
## spinning dot (running) or a quiet dot (waiting).
func _draw_icon(status: String, at: Vector2) -> void:
	var dots: Array = []
	var col := PIP_OFF
	match status:
		NetCheck.PASS:
			dots = [[4, 1], [3, 2], [0, 3], [2, 3], [1, 4]]
			col = GOOD
		NetCheck.FAIL:
			dots = [[0, 0], [4, 0], [1, 1], [3, 1], [2, 2], [1, 3], [3, 3], [0, 4], [4, 4]]
			col = ALERT
		NetCheck.WARN:
			PixelFont.draw(self, "!", at, SELECT, 1, SHADOW)
			return
		NetCheck.RUN:
			var ring := [[1, 1], [2, 1], [3, 1], [3, 2], [3, 3], [2, 3], [1, 3], [1, 2]]
			var k := int(_t * 12.0) % ring.size()
			dots = [ring[k], ring[(k + 7) % ring.size()]]
			col = TEXT
		_:
			dots = [[2, 2]]
	for d: Array in dots:
		draw_rect(Rect2(at + Vector2(d[0], d[1] + 1), Vector2.ONE), SHADOW)
	for d: Array in dots:
		draw_rect(Rect2(at + Vector2(d[0], d[1]), Vector2.ONE), col)


## Rooms: three tiny bars under the hearts, only while the line to the room
## struggles (two amber bars: slow; one red bar: struggling).
func _draw_line_quality() -> void:
	var q := Net.quality()
	if q == 0:
		return
	_panel(Rect2(5, 15, 9, 8), 0.6)  # legible on bright skies
	for k in 3:
		var h := 2 + k
		var lit := k < 3 - q
		draw_rect(Rect2(7 + k * 2, 21 - h, 1, h), (SELECT if q == 1 else ALERT) if lit else PIP_OFF)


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
	# A lighter panel than most: the northern lights through the window
	# behind it still show.
	_panel(Rect2(x0, 22, w, h), 0.6)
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
	draw_texture_rect(_dither[level], View.rect(), true, Color(DIM, alpha))
