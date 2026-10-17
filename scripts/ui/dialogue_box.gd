class_name DialogueBox
extends CanvasLayer
## Conversations in the world: a villager asking for help, a crewmate's
## quip at the top of a cliff. Same ink, colours and typewriter as the
## cutscenes, but only a bar along the bottom with the speaker's face and
## name, so the level stays in view.
##
##   DialogueBox.instance.start("elder", [specs...], {"pause": true})
##
## Lines are Story specs, fitted to the crew in the run. A villager speaks
## with {"npc": "ELDER", "text": "..."}; pass faces in opts["faces"]
## ({"ELDER": Texture2D}). With "pause" the world stops on every machine
## until the last line closes. In a room the host shows the same lines on
## every screen and anyone can move them on; `closed(key)` fires everywhere.

signal closed(key: String)

const INK := Color("120c0b")
const TEXT := Color("fff1cf")
const MUTED := Color("a8876a")
const CPS := 36.0
const BAR := 30
const TEXT_X := 34
const TEXT_W := 280

static var instance: DialogueBox

var key := ""
var _lines: Array = []   # [{"who": jack or -1, "name": String, "text": String}]
var _faces := {}
var _pause := false
var _i := 0
var _chars := 0.0
var _t := 0.0
var _open := false
var _hold := 0.0
var _ui: Node2D


func _init() -> void:
	instance = self
	layer = 9
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	_ui = Node2D.new()
	_ui.draw.connect(_draw_ui)
	add_child(_ui)
	visible = false
	Net.message.connect(_on_message)


func _exit_tree() -> void:
	if instance == self:
		instance = null


func is_open() -> bool:
	return _open


## Faces for people who are not in the crew, known on this machine. Faces
## cannot travel with the lines over the network, so a level calls this on
## every machine (from its build()) for everyone who will speak.
func add_faces(faces: Dictionary) -> void:
	_faces.merge(faces, true)


## Opens a conversation for the whole crew (asks the host in a room).
func start(conversation: String, specs: Array, opts := {}) -> void:
	var faces: Dictionary = opts.get("faces", {})
	if not faces.is_empty():
		_faces.merge(faces, true)
	var plain := opts.duplicate()
	plain.erase("faces")
	if Net.is_host():
		Net.broadcast("dlg_open", [conversation, specs, plain, Net.my_id()])
	else:
		Net.to_host("dlg_ask", [conversation, specs, plain])


func _on_message(kind: String, args: Array) -> void:
	match kind:
		"dlg_ask":
			if Net.is_host() and not _open:
				Net.broadcast("dlg_open", [args[0], args[1], args[2], Net.sender])
		"dlg_open":
			_open_lines(args[0], args[1], args[2], int(args[3]))
		"dlg_tap":
			if Net.is_host() and _open and str(args[0]) == key and int(args[1]) == _i:
				_next_for_all()
		"dlg_line":
			if str(args[0]) == key:
				_i = int(args[1])
				_chars = 0.0
		"dlg_close":
			if str(args[0]) == key:
				_close()


func _open_lines(conversation: String, specs: Array, opts: Dictionary, opener: int) -> void:
	key = conversation
	_lines.clear()
	var finder := Net.jack_of(opener)
	for spec: Variant in specs:
		var npc := ""
		if typeof(spec) == TYPE_DICTIONARY and (spec as Dictionary).has("npc"):
			npc = str(spec["npc"])
		var l := Story.resolve(spec, finder)
		if l.is_empty() or str(l["text"]) == "":
			continue
		l["name"] = npc if npc != "" else (Crew.name_of(int(l["who"])) if int(l["who"]) >= 0 else "")
		_lines.append(l)
	if _lines.is_empty():
		closed.emit(key)
		return
	_i = 0
	_chars = 0.0
	_open = true
	_pause = bool(opts.get("pause", false))
	visible = true
	if _pause:
		get_tree().paused = true
	Audio.play("talk", -4.0)


func _process(delta: float) -> void:
	if not _open:
		return
	_t += delta
	var text: String = _lines[_i]["text"]
	if _chars < text.length():
		var before := int(_chars)
		_chars = minf(_chars + CPS * delta, text.length())
		_hold = 0.0
		if int(_chars) / 2 != before / 2 and text[mini(int(_chars), text.length() - 1)] != " ":
			Audio.play("talk", -14.0, 0.2)
	elif not _pause and Net.is_host():
		# Lines said on the move carry on by themselves.
		_hold += delta
		if _hold > 1.6 + text.length() * 0.03:
			_hold = 0.0
			_next_for_all()
	_ui.queue_redraw()


## Closes it at once on this machine (level change, back to the title).
func dismiss() -> void:
	_pause = _pause and get_tree().paused
	_close()


func _input(event: InputEvent) -> void:
	if not _open:
		return
	var advance := event.is_action_pressed("confirm")
	if _pause:
		advance = advance or event.is_action_pressed("jump") or event.is_action_pressed("chop")
	if advance:
		get_viewport().set_input_as_handled()
		var text: String = _lines[_i]["text"]
		if _chars < text.length():
			_chars = text.length()
		elif Net.is_host():
			_next_for_all()
		else:
			Net.to_host("dlg_tap", [key, _i])


func _next_for_all() -> void:
	if _i + 1 < _lines.size():
		_i += 1
		_chars = 0.0
		if Net.online:
			Net.broadcast("dlg_line", [key, _i])
	elif Net.online:
		Net.broadcast("dlg_close", [key])
	else:
		_close()


func _close() -> void:
	if not _open:
		return
	_open = false
	visible = false
	if _pause:
		get_tree().paused = false
	closed.emit(key)


func _draw_ui() -> void:
	if not _open:
		return
	var l: Dictionary = _lines[_i]
	var top := 180 - BAR
	_ui.draw_rect(Rect2(0, top, 320, BAR), INK)
	_ui.draw_rect(Rect2(0, top - 1, 320, 1), Color(INK, 0.6))
	# The speaker's face in a little frame.
	var who := int(l["who"])
	var face: Texture2D = Sprites.portrait(who) if who >= 0 else _faces.get(l["name"])
	_ui.draw_rect(Rect2(5, top + 4, 22, 22), Color("2b1a17"))
	_ui.draw_rect(Rect2(6, top + 5, 20, 20), Color("4a3226") if who < 0 else Crew.color_of(who).darkened(0.55))
	if face:
		var fs := face.get_size()
		_ui.draw_texture(face, (Vector2(16, top + 15) - fs / 2.0).floor())
	var name_col := Crew.color_of(who) if who >= 0 else Color("e9c48f")
	PixelFont.draw(_ui, str(l["name"]), Vector2(TEXT_X, top + 4), name_col)
	var rows := Story.wrap(str(l["text"]), TEXT_W)
	var left := int(_chars)
	var y := top + 12
	for r in rows:
		PixelFont.draw(_ui, r.substr(0, clampi(left, 0, r.length())), Vector2(TEXT_X, y), TEXT)
		left -= r.length() + 1
		y += 7
	if _chars >= str(l["text"]).length() and fmod(_t, 0.8) < 0.5:
		_ui.draw_rect(Rect2(314, 174, 3, 2), TEXT)
