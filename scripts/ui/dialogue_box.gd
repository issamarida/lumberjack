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
##
## Everyone speaks in their own recorded voice (Narrator: the storyteller
## for narration, each speaker's own for what they say), at their own pace
## while the text types out quickly ahead, and a line stays up until it has
## been said; a line with no recording is spoken in the speaker's chiptune
## voice (ChipVoice), syllable by syllable as the letters appear. The face
## bobs and its jaw drops a pixel with each syllable, the name plate
## brightens, and the story's key words show in colour (Story.tints).
##
## Enter while a line is typing shows all of it at once (the voice goes on);
## the next Enter stops it and moves on to the next line. Holding Enter skips
## the rest of the conversation (in a room, for everyone, as any tap does).
## In a conversation that stops play, jump and chop do the same as Enter,
## the top letterbox bar closes in and the music steps back a little. With
## "film" the world carries on (a scene in motion: the level keeps the crew
## still itself), but the letterbox closes in and the music steps back the
## same way.

signal closed(key: String)
## A line marked {"cue": NAME} has just begun, on every machine (a horn on
## the word, a door on the knock).
signal cued(key: String, cue: String)

const INK := Color("120c0b")
const TEXT := Color("fff1cf")
const MUTED := Color("a8876a")
const BAR := 30
const TEXT_X := 34
const TEXT_W := 280
## Holding Enter this long skips the whole conversation.
const SKIP_HOLD := 0.8

static var instance: DialogueBox

var key := ""
var _lines: Array = []   # [{"who": jack or -1, "name": String, "text": String}]
var _faces := {}
var _pause := false
## A scene in motion (opts "film"): letterboxed, but the world carries on.
var _film := false
var _i := 0
var _chars := 0.0
var _t := 0.0
var _open := false
var _hold := 0.0
## Enter held since a press made while this was open (a hold skips).
var _holding := false
var _held := 0.0
var _ui: Node2D
## The line being typed out, in its speaker's voice.
var _say: ChipVoice.Line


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
	# Laid out on the 320x180 design frame, centred; the bar itself reaches
	# the screen's edges (View).
	Settings.view_changed.connect(_fit)
	_fit()


func _fit() -> void:
	View.refresh(get_tree())
	offset = View.margin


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
		"dlg_skip":
			if Net.is_host() and _open and str(args[0]) == key:
				_skip_for_all()
		"dlg_line":
			if str(args[0]) == key:
				_i = int(args[1])
				_begin_line()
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
		if typeof(spec) == TYPE_DICTIONARY and (spec as Dictionary).has("cue"):
			l["cue"] = str(spec["cue"])
		_lines.append(l)
	if _lines.is_empty():
		closed.emit(key)
		return
	_i = 0
	_begin_line()
	_open = true
	_holding = false
	_held = 0.0
	# The film frame gives up the bottom of the screen this very frame (it
	# may have drawn already, with the level's name in its bottom bar).
	if Cinema.instance:
		Cinema.instance.queue_redraw()
	_pause = bool(opts.get("pause", false))
	_film = bool(opts.get("film", false)) and not _pause
	visible = true
	if _pause:
		get_tree().paused = true
	if _pause or _film:
		if Cinema.instance:
			Cinema.instance.talk(true)
		Audio.duck(-4.0, 0.5)
	Audio.play("talk", -4.0)


func _process(delta: float) -> void:
	if not _open:
		return
	_t += delta
	if _holding:
		if Input.is_action_pressed("confirm"):
			_held += delta
			if _held >= SKIP_HOLD:
				_holding = false
				if Net.is_host():
					_skip_for_all()
				else:
					Net.to_host("dlg_skip", [key])
		else:
			_holding = false
			_held = 0.0
	var text: String = _lines[_i]["text"]
	if _chars < text.length():
		_chars = _say.step(delta)
		_hold = 0.0
	elif not _pause and Net.is_host():
		# Lines said on the move carry on by themselves (once he has read
		# them, then a breath).
		_hold += delta
		if _say.speaking():
			_hold = minf(_hold, 0.0)
		elif _hold > (0.7 if _say.narrated else 1.6 + text.length() * 0.03):
			_hold = 0.0
			_next_for_all()
	_ui.queue_redraw()


## Closes it at once on this machine (level change, back to the title).
func dismiss() -> void:
	_pause = _pause and get_tree().paused
	_close()


func _input(event: InputEvent) -> void:
	if not _open or (Overlay.instance and Overlay.instance.is_open()):
		return
	if event.is_action_pressed("confirm") and not event.is_echo():
		# Enter: the whole line at once, or (once it is all there) the next
		# line. Held: the rest is skipped.
		get_viewport().set_input_as_handled()
		_holding = true
		_held = 0.0
		_finish_or_tap()
		return
	if event.is_action_released("confirm"):
		_holding = false
		_held = 0.0
		return
	if _pause and (event.is_action_pressed("jump") or event.is_action_pressed("chop")):
		get_viewport().set_input_as_handled()
		_finish_or_tap()


## Shows the rest of the line at once (he reads on at his own pace), or, if
## it is all there already, moves on.
func _finish_or_tap() -> void:
	var text: String = _lines[_i]["text"]
	if _chars < text.length():
		_chars = _say.skip()
	else:
		_tap()


## On to the next line for everyone (in a room, the host decides). Whatever
## he was reading stops here at once.
func _tap() -> void:
	if _say:
		_say.hush()
	if Net.is_host():
		_next_for_all()
	else:
		Net.to_host("dlg_tap", [key, _i])


## Host: the rest of the conversation is skipped on every screen.
func _skip_for_all() -> void:
	if Net.online:
		Net.broadcast("dlg_close", [key])
	else:
		_close()


func _next_for_all() -> void:
	if _i + 1 < _lines.size():
		_i += 1
		_begin_line()
		if Net.online:
			Net.broadcast("dlg_line", [key, _i])
	elif Net.online:
		Net.broadcast("dlg_close", [key])
	else:
		_close()


## The current line starts typing out, in its speaker's voice ("" narrates).
func _begin_line() -> void:
	_chars = 0.0
	_hold = 0.0
	if _say:
		_say.hush()
	_say = ChipVoice.line(str(_lines[_i]["text"]), str(_lines[_i]["name"]))
	if _lines[_i].has("cue"):
		cued.emit(key, str(_lines[_i]["cue"]))


func _close() -> void:
	if not _open:
		return
	_open = false
	visible = false
	_holding = false
	if _say:
		_say.hush()
	if Cinema.instance:
		Cinema.instance.queue_redraw()
	if _pause:
		get_tree().paused = false
	if _pause or _film:
		if Cinema.instance:
			Cinema.instance.talk(false)
		Audio.duck(0.0, 0.8)
	_film = false
	closed.emit(key)


func _draw_ui() -> void:
	if not _open:
		return
	var l: Dictionary = _lines[_i]
	var screen := View.rect()
	# The bar sits on the bottom edge of the screen; its contents keep to the
	# design frame above it.
	var top := int(screen.end.y) - BAR
	_ui.draw_rect(Rect2(screen.position.x, top, screen.size.x, BAR), INK)
	_ui.draw_rect(Rect2(screen.position.x, top - 1, screen.size.x, 1), Color(INK, 0.6))
	if _holding and _held > 0.12:
		var w := roundf(screen.size.x * clampf(_held / SKIP_HOLD, 0.0, 1.0))
		_ui.draw_rect(Rect2(screen.position.x, top - 1, w, 1), TEXT)
	# The speaker's face in a little frame, moving with each syllable.
	var who := int(l["who"])
	var face: Texture2D = Sprites.portrait(who) if who >= 0 else _faces.get(l["name"])
	var beat := _say.since_beat() if _say else INF
	_ui.draw_rect(Rect2(5, top + 4, 22, 22), Color("2b1a17"))
	_ui.draw_rect(Rect2(6, top + 5, 20, 20), Color("4a3226") if who < 0 else Crew.color_of(who).darkened(0.55))
	if face:
		var fs := face.get_size()
		var at := (Vector2(16, top + 15) - fs / 2.0).floor()
		if beat < 0.07:
			at.y -= 1.0
		_draw_face(face, at, _say != null and beat < _say.beat_len() * 0.6)
	var name_col := Crew.color_of(who) if who >= 0 else Color("e9c48f")
	name_col = name_col.lerp(Color.WHITE, 0.35 * clampf(1.0 - beat / 0.14, 0.0, 1.0))
	PixelFont.draw(_ui, str(l["name"]), Vector2(TEXT_X, top + 4), name_col)
	var rows := Story.wrap(str(l["text"]), TEXT_W)
	var left := int(_chars)
	var y := top + 12
	for r in rows:
		PixelFont.draw_tinted(_ui, r.substr(0, clampi(left, 0, r.length())), Vector2(TEXT_X, y), TEXT, Story.tints(r))
		left -= r.length() + 1
		y += 7
	if _chars >= str(l["text"]).length() and fmod(_t, 0.8) < 0.5:
		_ui.draw_rect(Rect2(314, top + 24, 3, 2), TEXT)


## A face, its jaw dropped a pixel while a syllable sounds: the lower front
## of a little side-on head, or the lower middle of a big close-up.
func _draw_face(face: Texture2D, at: Vector2, open: bool) -> void:
	if not open:
		_ui.draw_texture(face, at)
		return
	var fs := face.get_size()
	var split := roundf(fs.y * 0.62)
	var x0 := roundf(fs.x * (0.5 if fs.x <= 14 else 0.3))
	var x1 := roundf(fs.x * (1.0 if fs.x <= 14 else 0.7))
	var low := fs.y - split
	_ui.draw_texture_rect_region(face, Rect2(at, Vector2(fs.x, split)), Rect2(0, 0, fs.x, split))
	if x0 > 0:
		_ui.draw_texture_rect_region(face, Rect2(at + Vector2(0, split), Vector2(x0, low)), Rect2(0, split, x0, low))
	if x1 < fs.x:
		_ui.draw_texture_rect_region(face, Rect2(at + Vector2(x1, split), Vector2(fs.x - x1, low)), Rect2(x1, split, fs.x - x1, low))
	_ui.draw_texture_rect_region(face, Rect2(at + Vector2(x0, split + 1), Vector2(x1 - x0, low)), Rect2(x0, split, x1 - x0, low))
