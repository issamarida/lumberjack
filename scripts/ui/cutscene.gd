class_name Cutscene
extends CanvasLayer
## The game's little films, with typewriter text in a cinema letterbox.
##
## INTRO: four scenes painted with the game's own backdrop shader (the last
## shot dissolves straight into play). ENDING: one scene by the fire, which
## holds on its last frame while the end card is shown. Other stories (a
## level's opening) live in scripts/story/scenes/<name>.gd: a script with
## static scenes() -> Array, build(cutscene, scene) and animate(cutscene, delta).
##
## Every line is a Story spec, so the text fits the crew actually in the run,
## and only the lumberjacks present are staged.
##
## The narration types out to a soft typewriter purr (ChipVoice), waiting a
## beat at commas and full stops, with a soft caret where the next letter
## will land.
##
## Enter: the whole line at once if it is still typing (the narrator reads
## on), otherwise the next line.  Hold Enter (or press Esc): skip.
## In a room the host runs the film: anyone's tap moves everyone on, and
## anyone's hold skips it for everyone.
##
## The film is framed on the 320x180 design, centred; on a window of another
## shape the letterbox (and pillars at the sides) reach the screen's edges.

signal finished

const BACKDROP := preload("res://shaders/backdrop.gdshader")
const GOD_RAYS := preload("res://shaders/god_rays.gdshader")
const BAR := 24
const HOLD := 1.8
## Seconds after the narrator finishes a line before the next one.
const NARRATED_HOLD := 0.9
const SKIP_HOLD := 0.9
const TEXT_W := 304
const INK := Color("120c0b")
const TEXT := Color("fff1cf")
const MUTED := Color("a8876a")

const INTRO := [
	{
		"name": "lake", "tod": 0.1, "canopy": 0.0, "lake": 1.0, "storm": 0.0, "pan": [0.0, 40.0],
		"lines": [
			"FOR FORTY YEARS, BARNABY HAD FELLED TIMBER BY THE LAKE.",
			{"only": "crew", "text": "{OTHERS} NEVER LET THE WOODPILE GET LOW."},
			"MOSS THE CAT MINDED THE KETTLE.",
		],
	},
	{
		"name": "raft", "tod": 0.22, "canopy": 0.0, "lake": 1.0, "storm": 0.0, "pan": [300.0, 900.0],
		"lines": [
			{"solo": "EVERY AUTUMN HE RAFTED SOUTH TO TRADE HIS CARVINGS AT THE SOUTHERN MARKET.",
				"crew": "EVERY AUTUMN THEY RAFTED SOUTH TO TRADE CARVINGS AT THE SOUTHERN MARKET."},
		],
	},
	{
		"name": "storm", "tod": 0.35, "canopy": 0.5, "lake": 1.0, "storm": 1.0, "pan": [1400.0, 2600.0],
		"lines": [
			"BUT THIS YEAR, THE OLD SQUALL CAME EARLY.",
			"THE GREAT AUTUMN STORM CAME DOWN OFF THE NORTHERN MOUNTAINS, FURIOUS.",
			{"solo": "IT CHASED HIM SOUTH AND BROKE HIS RAFT ON THE RAPIDS.", "crew": "IT CHASED THEM SOUTH AND BROKE THEIR RAFT ON THE RAPIDS."},
		],
	},
	{
		"name": "riverbank", "tod": 0.02, "canopy": 0.0, "lake": 1.0, "storm": 0.0, "hills": 1.0, "pan": [0.0, 24.0],
		"lines": [
			{"solo": "HE WOKE ON A RIVERBANK FAR FROM HOME, HIS CARVINGS SCATTERED IN THE MUD.",
				"crew": "THEY WOKE ON A RIVERBANK FAR FROM HOME, THE CARVINGS SCATTERED IN THE MUD."},
			# Everyone gets up on this line (see _animate).
			{"solo": "ONE AXE, AND THE OLD PATH NORTH: THE ONLY WAY BACK TO MOSS AND THE KETTLE.",
				"crew": "AN AXE EACH, AND THE PATH NORTH: THE ONLY WAY BACK TO MOSS AND THE KETTLE."},
		],
	},
]

## The last line is held under the end card. The Squall gets the last word.
const ENDING := [
	{
		"name": "hearth", "tod": 1.0, "canopy": 0.0, "lake": 0.0, "storm": 0.0, "pan": [0.0, 0.0],
		"lines": [
			"HOME AT LAST.",
			{"solo": "THE FIRE CRACKLED, AND MOSS CURLED UP IN HIS LAP.", "crew": "THE FIRE CRACKLED, AND MOSS CURLED UP IN BARNABY'S LAP."},
			{"solo": "THE HOT CHOCOLATE WAS JUST RIGHT.", "crew": "THERE WAS HOT CHOCOLATE ALL ROUND, AND IT WAS JUST RIGHT."},
			"OUTSIDE, THE NORTHERN LIGHTS CAME OUT OVER THE LAKE, JUST FOR THEM.",
			"AS FOR THE OLD SQUALL, IT RAINED ITSELF OUT OVER THE LAKE, SOFT AND WARM.",
			"AND WHEN IT CAME BY NEXT AUTUMN, IT CAME BY GENTLE.",
		],
	},
]

var story := "intro"
## Each scene's spec, with its lines resolved for this crew.
var scenes: Array = []
## The stage everything is drawn on, and named things on it.
var stage: Node2D
var actors := {}
## Seconds into the current scene, and which line is showing.
var st := 0.0
var line := 0
var _backdrop_rect: CanvasItem
var _rays_rect: CanvasItem
## The ending holds on its final frame instead of fading out.
var _hold_last := false
var _done := false
var _backdrop: ShaderMaterial
var _rays: ShaderMaterial
var _grade: FilmGrade
var _ui: Node2D
var _scene := -1
var _target := 0
var _chars := 0.0
## The narration being typed out, and which (scene, line) it is for.
var _say: ChipVoice.Line
var _say_for := Vector2i(-1, -1)
var _hold := 0.0
var _fade := 1.0
var _leaving := false
var _flash := 0.0
var _thunder_in := 1.2
var _skipping := false
var _skip_hold := 0.0
## Enter is held since a press made during the film (a hold skips it; a key
## still held from the menu that started it does not).
var _holding := false
var _dither: Array[Texture2D] = []
var _script: Script


func _exit_tree() -> void:
	Audio.stop_loop()
	if Settings.view_changed.is_connected(_fit):
		Settings.view_changed.disconnect(_fit)
	if Net.message.is_connected(_on_message):
		Net.message.disconnect(_on_message)


func _init(story_name := "intro") -> void:
	story = story_name
	var raw: Array = INTRO
	match story:
		"intro":
			raw = INTRO
		"ending":
			raw = ENDING
			_hold_last = true
		_:
			var path := "res://scripts/story/scenes/%s.gd" % story
			if ResourceLoader.exists(path):
				_script = load(path)
				raw = _script.call("scenes")
				_hold_last = bool(_script.get("HOLD_LAST")) if "HOLD_LAST" in _script else false
	for sc: Dictionary in raw:
		var copy := sc.duplicate()
		copy["lines"] = Story.lines(sc["lines"]).map(func(l: Dictionary) -> String: return l["text"])
		if (copy["lines"] as Array).is_empty():
			copy["lines"] = [""]
		scenes.append(copy)


func _ready() -> void:
	layer = 8
	process_mode = Node.PROCESS_MODE_ALWAYS
	Settings.view_changed.connect(_fit)
	_dither = Sprites.dither_set()
	_backdrop = _fullscreen(BACKDROP, false)
	_backdrop_rect = get_child(get_child_count() - 1)
	stage = Node2D.new()
	add_child(stage)
	_rays = _fullscreen(GOD_RAYS, true)
	_rays_rect = get_child(get_child_count() - 1)
	# The same film look as play, over the picture and under the letterbox.
	_grade = FilmGrade.new()
	add_child(_grade)
	_ui = Node2D.new()
	_ui.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_ui.draw.connect(_draw_ui)
	add_child(_ui)
	Net.message.connect(_on_message)
	_fit()
	_next_scene()


func _fit() -> void:
	View.refresh(get_tree())
	offset = View.margin
	for mat: ShaderMaterial in [_backdrop, _rays]:
		if mat:
			mat.set_shader_parameter("margin", View.margin)


func _fullscreen(shader: Shader, additive: bool) -> ShaderMaterial:
	var rect := ColorRect.new()
	rect.size = Vector2(320, 180)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = shader
	rect.material = mat
	add_child(rect)
	if additive:
		mat.set_shader_parameter("strength", 0.38)
	return mat


## The lumberjacks in this run, in crew order (only they appear on stage).
func cast() -> Array:
	return Story.crew()


# --- flow ---------------------------------------------------------------------

func _process(delta: float) -> void:
	st += delta
	if _holding and not _skipping and not _done:
		if Input.is_action_pressed("confirm"):
			_skip_hold += delta
			if _skip_hold >= SKIP_HOLD:
				_holding = false
				_ask_skip()
		else:
			_holding = false
			_skip_hold = 0.0
	var sc: Dictionary = scenes[_scene]
	var lines: Array = sc["lines"]
	var pan: Array = sc["pan"]
	var cam_x := lerpf(pan[0], pan[1], clampf(st / 9.0, 0.0, 1.0))
	_backdrop.set_shader_parameter("cam", Vector2(cam_x, 0))
	_rays.set_shader_parameter("cam_x", cam_x)
	if sc["name"] != "hearth" and not sc.has("fixed"):
		stage.position.x = -roundf((cam_x - float(pan[0])) * (1.0 if sc["name"] in ["lake", "riverbank"] else 0.0))

	if not _leaving and _fade <= 0.0 and not _done:
		var text: String = lines[line]
		if _chars < text.length():
			_chars = _narration(text).step(delta)
		elif Net.is_host():
			# Read aloud: on once he has finished it, after a breath.
			_hold += delta
			if _say and _say.speaking():
				_hold = 0.0
			elif _hold >= (NARRATED_HOLD if _say and _say.narrated else HOLD + text.length() * 0.012):
				_advance()

	if _leaving:
		_fade = minf(_fade + delta * 2.6, 1.0)
		if _fade >= 1.0:
			_leaving = false
			if _scene + 1 < scenes.size() and not _skipping and _scene + 1 <= _target:
				_next_scene()
			elif Net.is_host() or _skipping:
				Audio.stop_loop()
				finished.emit()
				set_process(false)
				return
	elif _fade > 0.0:
		_fade = maxf(_fade - delta * 1.6, 0.0)

	_animate(delta)
	_ui.queue_redraw()


## Host: on to the next line, or the next scene (and tell the room).
func _advance() -> void:
	var lines: Array = scenes[_scene]["lines"]
	_hold = 0.0
	if line + 1 < lines.size():
		_show(_scene, line + 1)
	elif _hold_last and _scene + 1 >= scenes.size():
		_finish_holding()
		_tell("cut_done", [])
		return
	else:
		_target = _scene + 1
		_leaving = true
	_tell("cut", [_target if _leaving else _scene, line])


func _show(scene_i: int, line_i: int) -> void:
	if scene_i != _scene:
		_target = scene_i
		_leaving = true
		return
	line = line_i
	_chars = 0.0
	_hold = 0.0


func _finish_holding() -> void:
	var lines: Array = scenes[_scene]["lines"]
	line = lines.size() - 1
	_chars = (lines[line] as String).length()
	if not _done:
		_done = true
		finished.emit()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		if not _done:
			_ask_skip()
		get_viewport().set_input_as_handled()
	elif _done:
		return
	elif event.is_action_pressed("confirm") and not event.is_echo():
		# A press shows the rest of a line still typing (he reads on); once
		# it is all there, a press stops him and moves on. Keep holding to
		# skip.
		_holding = true
		_skip_hold = 0.0
		var lines: Array = scenes[_scene]["lines"] if _scene >= 0 else []
		if not _leaving and _fade <= 0.0 and not _done and line < lines.size() and _chars < str(lines[line]).length():
			_chars = _narration(str(lines[line])).skip()
			get_viewport().set_input_as_handled()
			return
		if _say:
			_say.hush()
		if not _leaving and _fade < 1.0:
			if Net.is_host():
				_advance()
			else:
				Net.to_host("cut_tap", [story, _scene, line])
		get_viewport().set_input_as_handled()
	elif event.is_action_released("confirm"):
		_holding = false
		_skip_hold = 0.0
		get_viewport().set_input_as_handled()


## Skips the film (in a room, asks the host to skip it for everyone).
func _ask_skip() -> void:
	if Net.is_host():
		_skip()
	else:
		Net.to_host("cut_skip_ask", [story])


## The current line in the narrator's voice (made fresh for each new line).
func _narration(text: String) -> ChipVoice.Line:
	var at := Vector2i(_scene, line)
	if _say == null or _say_for != at:
		_say = ChipVoice.line(text, ChipVoice.NARRATOR)
		_say_for = at
	return _say


func _skip() -> void:
	if _say:
		_say.hush()
	_tell("cut_skip", [])
	if _hold_last:
		_finish_holding()
		return
	_skipping = true
	_leaving = true


## Host: keep every machine on the same line.
func _tell(kind: String, args: Array) -> void:
	if Net.online and Net.is_host():
		Net.broadcast(kind, [story] + args)


func _on_message(kind: String, args: Array) -> void:
	if Net.sender == Net.my_id() or args.is_empty() or str(args[0]) != story:
		return
	match kind:
		"cut":
			_show(int(args[1]), int(args[2]))
			if int(args[1]) == _scene:
				line = int(args[2])
		"cut_tap":
			if Net.is_host() and int(args[1]) == _scene and int(args[2]) == line and not _leaving:
				_advance()
		"cut_skip_ask":
			if Net.is_host() and not _skipping and not _done:
				_skip()
		"cut_skip":
			if _say:
				_say.hush()
			if _hold_last:
				_finish_holding()
			else:
				_skipping = true
				_leaving = true
		"cut_done":
			_finish_holding()


func _next_scene() -> void:
	_scene += 1
	_target = _scene
	line = 0
	_chars = 0.0
	_hold = 0.0
	st = 0.0
	_fade = 1.0
	for child in stage.get_children():
		child.queue_free()
	stage.scale = Vector2.ONE
	stage.position = Vector2.ZERO
	actors.clear()
	var sc: Dictionary = scenes[_scene]
	var outdoors: bool = sc["name"] != "hearth" and not sc.get("indoors", false)
	_backdrop_rect.visible = outdoors
	_rays_rect.visible = outdoors and Settings.sun_rays
	if sc.has("shader"):
		(_backdrop_rect.material as ShaderMaterial).shader = load(sc["shader"])
	Daylight.apply(_backdrop, _rays, sc["tod"], sc["canopy"], sc["lake"])
	_backdrop.set_shader_parameter("storm", sc["storm"])
	_backdrop.set_shader_parameter("flash", 0.0)
	_backdrop.set_shader_parameter("hills", sc.get("hills", 0.0))
	_backdrop.set_shader_parameter("front", 0.0)
	# Open plains have nothing to cut the light into shafts: just a touch there.
	_rays.set_shader_parameter("strength", 0.0 if sc["storm"] > 0.0 else (0.1 if sc.get("hills", 0.0) > 0.0 else 0.22))
	_grade.set_grade([sc.get("grade", FilmGrade.SCENES.get(sc["name"], "film"))], 0.0, true)
	match sc["name"]:
		"lake": _build_lake()
		"raft": _build_raft(false)
		"storm": _build_raft(true)
		"riverbank": _build_riverbank()
		"hearth": _build_hearth()
		_:
			if _script:
				_script.call("build", self, sc)


# --- scenes -------------------------------------------------------------------

func _build_lake() -> void:
	sprite("shore", _bake_shore(), Vector2(40, 112))
	var cabin_x := 120.0
	sprite("cabin", Cabin.bake(), Vector2(cabin_x, 120 - Cabin.H))
	var smoke := ChimneySmoke.new()
	smoke.color = Color("e8dccb")
	smoke.height = 90.0
	smoke.position = Vector2(cabin_x + Cabin.W / 2.0, 120) + Cabin.SMOKE
	stage.add_child(smoke)
	var cat_at := Vector2(cabin_x + Cabin.W / 2.0, 120) + Cabin.CAT_SPOT + Vector2(-6, -10)
	sprite("cat", Sprites.tex("cat_a"), cat_at).flip_h = true
	sprite("stump", _bake_stump(), Vector2(88, 112))
	lumberjack(Vector2(105, 120), -1, Crew.BARNABY)
	# The crew, if they're here: Pip on the dock, Hilde on the steps with a
	# log on her shoulder, Otto whittling on the porch.
	var spots := {Crew.HILDE: [Vector2(80, 127), 1], Crew.PIP: [Vector2(56, 132), -1], Crew.OTTO: [Vector2(160, 116), -1]}
	for jack: int in cast():
		if spots.has(jack):
			lumberjack(spots[jack][0], spots[jack][1], jack, "crew%d" % jack)
	sprite("pine", _bake_pine(), Vector2(-22, -14))


func _build_raft(stormy: bool) -> void:
	var raft := Node2D.new()
	raft.position = Vector2(150, 133)
	stage.add_child(raft)
	actors["raft"] = raft
	var deck := Sprite2D.new()
	deck.texture = _bake_raft()
	deck.centered = false
	deck.offset = Vector2(-26, -14)
	raft.add_child(deck)
	var pole := Line2D.new()
	pole.points = PackedVector2Array([Vector2(16, -14), Vector2(-6, 14)])
	pole.width = 1.0
	pole.default_color = Color("a8703a")
	raft.add_child(pole)
	# Everyone aboard: Barnaby at the pole, the crew along the deck.
	var spots := {Crew.BARNABY: 10, Crew.HILDE: -18, Crew.PIP: -6, Crew.OTTO: 22}
	for jack: int in cast():
		var j := Sprite2D.new()
		j.texture = Sprites.lumberjack_frames(jack)["fall" if stormy else "idle0"]
		j.centered = false
		j.offset = Vector2(-7, -Sprites.height(jack))
		j.position = Vector2(spots[jack], -2)
		j.flip_h = jack == Crew.OTTO
		raft.add_child(j)
		actors["jack_raft%d" % jack] = j
	if stormy:
		var rain := CPUParticles2D.new()
		rain.texture = Sprites.tex("streak")
		rain.particle_flag_align_y = true
		rain.amount = 140
		rain.lifetime = 0.7
		rain.preprocess = 1.0
		rain.position = Vector2(180, -10)
		rain.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		rain.emission_rect_extents = Vector2(220, 2)
		rain.direction = Vector2(-0.3, 1)
		rain.spread = 3.0
		rain.initial_velocity_min = 260.0
		rain.initial_velocity_max = 320.0
		rain.gravity = Vector2.ZERO
		rain.color = Color(0.72, 0.78, 0.9, 0.7)
		stage.add_child(rain)
		Audio.start_loop("rain", -6.0)


## Waking in the mud beside the wreck, the plains rolling away north.
func _build_riverbank() -> void:
	sprite("bank", Ledge.bake(260, 60, 5, false, [], "plains"), Vector2(30 - Ledge.LIP, 122 - Ledge.TUFT))
	sprite("wreck", Wreck.bake(), Vector2(70, 122 - Wreck.H + 4))
	var xs := [150, 118, 196, 226]
	for i in cast().size():
		var jack: int = cast()[i]
		var rig := lumberjack(Vector2(xs[i], 122), 1 if i % 2 == 0 else -1, jack, "jack%d" % jack)
		rig.rotation = -PI / 2.0 * rig.scale.x
		rig.position += Vector2(4 * rig.scale.x, -7)
	var bubble := Node2D.new()
	bubble.position = Vector2(150, 96)
	bubble.visible = false
	bubble.draw.connect(func() -> void:
		bubble.draw_rect(Rect2(-4, -9, 9, 11), INK)
		bubble.draw_rect(Rect2(-3, -8, 7, 9), TEXT)
		PixelFont.draw(bubble, "!", Vector2(-1, -6), INK))
	stage.add_child(bubble)
	actors["bubble"] = bubble
	var leaves := CPUParticles2D.new()
	leaves.texture = Sprites.tex("leaf")
	leaves.amount = 14
	leaves.lifetime = 9.0
	leaves.preprocess = 9.0
	leaves.position = Vector2(160, -6)
	leaves.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	leaves.emission_rect_extents = Vector2(170, 2)
	leaves.direction = Vector2(0.3, 1)
	leaves.initial_velocity_min = 8.0
	leaves.initial_velocity_max = 16.0
	leaves.gravity = Vector2(2, 6)
	leaves.angle_max = 360.0
	leaves.angular_velocity_min = -90.0
	leaves.angular_velocity_max = 90.0
	leaves.color_initial_ramp = Fx.palette_ramp(Fx.LEAVES)
	stage.add_child(leaves)
	var fly := Butterfly.new(3)
	fly.position = Vector2(210, 90)
	stage.add_child(fly)


func _animate(delta: float) -> void:
	match scenes[_scene]["name"]:
		"lake":
			# Barnaby splits a log every couple of seconds; Moss blinks.
			var axe: Sprite2D = actors["axe"]
			var k := fmod(st, 1.6)
			if k < 0.5:
				axe.rotation = lerpf(-0.35, -2.2, ease(k / 0.5, 0.6))
			elif k < 0.62:
				axe.rotation = lerpf(-2.2, 1.9, (k - 0.5) / 0.12)
			elif k < 1.1:
				axe.rotation = 1.9
			else:
				axe.rotation = lerpf(1.9, -0.35, minf((k - 1.1) / 0.3, 1.0))
			if k >= 0.62 and k - delta < 0.62:
				Fx.chips(stage, Vector2(92, 111), Vector2(3, 1))
				Audio.play("tok", -10.0)
			var cat: Sprite2D = actors["cat"]
			cat.texture = Sprites.tex("cat_blink" if fmod(st, 3.7) < 0.2 else ("cat_a" if fmod(st, 2.4) < 1.2 else "cat_b"))
			for jack in [Crew.HILDE, Crew.PIP, Crew.OTTO]:
				if actors.has("crew%d" % jack):
					var body: Sprite2D = actors["crew%d_body" % jack]
					body.texture = Sprites.lumberjack_frames(jack)["idle1" if fmod(st + jack * 0.5, 1.4) > 0.7 else "idle0"]
		"raft", "storm":
			var stormy: bool = scenes[_scene]["storm"] > 0.0
			var raft: Node2D = actors["raft"]
			var amp := 4.0 if stormy else 1.0
			raft.position.y = 133.0 + roundf(sin(st * (3.0 if stormy else 1.4)) * amp)
			raft.rotation = sin(st * (2.3 if stormy else 1.1)) * (0.2 if stormy else 0.03)
			if stormy:
				_thunder_in -= delta
				if _thunder_in <= 0.0:
					_thunder_in = randf_range(1.6, 3.0)
					_flash = 1.0
					Audio.play("thunder", -2.0, 0.1)
				_flash = maxf(_flash - delta * 3.5, 0.0)
				_backdrop.set_shader_parameter("flash", roundf(_flash * 3.0) / 3.0)
				if fmod(st, 1.3) < delta:
					Fx.puff(stage, raft.position + Vector2(randf_range(-26, 26), 0), 6)
		"hearth":
			_animate_hearth(delta)
		"riverbank":
			# Second line: one by one, in crew order, they sit up and stand.
			var order := cast()
			for i in order.size():
				var jack: int = order[i]
				var rig: Node2D = actors["jack%d" % jack]
				var up_at := 0.6 + i * 0.7
				if line >= 1 and rig.rotation != 0.0 and _line_time() > up_at:
					var feet_x: int = [150, 118, 196, 226][i]
					rig.rotation = 0.0
					rig.position = Vector2(feet_x, 122)
					Fx.leaf_burst(stage, Vector2(feet_x, 121), 4)
					Audio.play("jump", -10.0)
					if jack == Crew.BARNABY:
						(actors["bubble"] as Node2D).visible = true
			if line >= 1 and _line_time() > 2.2 + order.size() * 0.7:
				(actors["bubble"] as Node2D).visible = false
				for jack: int in order:
					var rig: Node2D = actors["jack%d" % jack]
					if rig.rotation == 0.0:
						rig.scale.x = 1 if fmod(st + jack * 0.3, 1.4) < 1.0 else -1
		_:
			if _script:
				_script.call("animate", self, delta)


var _line_started := 0.0
var _line_seen := -1


## Seconds since the current line appeared.
func _line_time() -> float:
	if _line_seen != line:
		_line_seen = line
		_line_started = st
	return st - _line_started


func sprite(id: String, tex: Texture2D, at: Vector2) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tex
	s.centered = false
	s.position = at
	stage.add_child(s)
	actors[id] = s
	return s


## A lumberjack standing at `feet`, axe at rest. `id` names him in actors
## (his body sprite is id + "_body", his axe "axe" for Barnaby).
func lumberjack(feet: Vector2, facing: int, jack := Crew.BARNABY, id := "jack") -> Node2D:
	var rig := Node2D.new()
	rig.position = feet
	rig.scale.x = facing
	stage.add_child(rig)
	var axe := Sprite2D.new()
	axe.texture = Sprites.axe(jack)
	axe.centered = false
	axe.offset = Vector2(-2, -10 if jack != Crew.PIP else -12)
	axe.position = Vector2(4, -7 if jack != Crew.PIP else -6)
	axe.rotation = -0.35
	rig.add_child(axe)
	var body := Sprite2D.new()
	body.texture = Sprites.lumberjack_frames(jack)["idle0"]
	body.centered = false
	body.offset = Vector2(-7, -Sprites.height(jack))
	rig.add_child(body)
	actors[id] = rig
	actors[id + "_body"] = body
	if jack == Crew.BARNABY:
		actors["axe"] = axe
	return rig


# --- letterbox ----------------------------------------------------------------

func _draw_ui() -> void:
	# The letterbox runs to the screen's edges; on a wide window, pillars too.
	var screen := View.rect()
	_ui.draw_rect(Rect2(screen.position.x, screen.position.y, screen.size.x, BAR - screen.position.y), INK)
	_ui.draw_rect(Rect2(screen.position.x, 180 - BAR, screen.size.x, screen.end.y - (180 - BAR)), INK)
	if screen.position.x < 0.0:
		_ui.draw_rect(Rect2(screen.position.x, 0, -screen.position.x, 180), INK)
		_ui.draw_rect(Rect2(320, 0, screen.end.x - 320, 180), INK)
	var hint := ""
	if not _done:
		hint = Settings.fill("{CONFIRM} NEXT   HOLD TO SKIP")
	var hx := 320 - 6 - PixelFont.width(hint)
	PixelFont.draw(_ui, hint, Vector2(hx, 8), MUTED)
	if _skip_hold > 0.1 and _holding:
		_ui.draw_rect(Rect2(hx, 15, PixelFont.width(hint) * clampf(_skip_hold / SKIP_HOLD, 0.0, 1.0), 1), TEXT)
	if _scene >= 0 and _fade < 1.0:
		var text: String = (scenes[_scene]["lines"] as Array)[line]
		var rows := Story.wrap(text, TEXT_W)
		var left := int(_chars)
		var y := 180 - BAR + (10 if rows.size() == 1 else 6)
		var last_x := 0.0
		var caret := Vector2(-1, -1)
		for r in rows:
			var x := floorf(160 - PixelFont.width(r) / 2.0)
			var shown := r.substr(0, clampi(left, 0, r.length()))
			PixelFont.draw_tinted(_ui, shown, Vector2(x, y), TEXT, Story.tints(r))
			if caret.x < 0.0 and left >= 0 and left <= r.length():
				caret = Vector2(x + PixelFont.width(shown) + (2 if shown != "" else 0), y)
			left -= r.length() + 1
			last_x = x + PixelFont.width(r)
			y += 7
		if _chars >= text.length():
			if fmod(st, 0.8) < 0.5:
				_ui.draw_rect(Rect2(last_x + 3, y - 4, 3, 2), TEXT)
		elif caret.x >= 0.0:
			# A soft underscore where the next letter lands, brightening with each
			# tick (a bar beside the last letter would read as an I or a !).
			var glow := clampf(1.0 - _say.since_beat() / 0.3, 0.0, 1.0) if _say else 0.0
			_ui.draw_rect(Rect2(caret.x - 1, caret.y + 4, 3, 1), Color(TEXT, 0.3 + 0.35 * glow))
	var level := clampi(roundi(_fade * 4.0), 0, 4)
	if level > 0:
		_ui.draw_texture_rect(_dither[level], View.rect(), true, INK)


# --- painted props ------------------------------------------------------------

func _bake_shore() -> ImageTexture:
	# Grassy bank from the water's edge up to the cabin, rocks, a little dock.
	var w := 300
	var img := Image.create_empty(w, 30, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	var grass := Color("6f8f2e")
	var grass_hi := Color("a7c04a")
	var soil := Color("4a3a22")
	var soil_dk := Color("2e2416")
	for x in w:
		var top := 8 if x >= 52 else int(lerpf(24.0, 8.0, smoothstep(10.0, 52.0, x)))
		var bottom := 25 + int(roundf(sin(x * 0.4) + sin(x * 0.13) * 1.5))
		for y in range(top, bottom):
			var c := soil if (x + y) % 5 != 0 else soil_dk
			if y < top + 3:
				c = grass_hi if y == top else grass
			Branch.put(img, x, y, c)
		if rng.randf() < 0.3:
			Branch.put(img, x, top - 1, grass)
		if rng.randf() < 0.05:
			Branch.put(img, x, top - 1, [Color("f6c13d"), Color("e8534a"), Color("fff1cf")][rng.randi() % 3])
	# Rocks at the waterline.
	for i in 22:
		var rx := rng.randi_range(0, w)
		var ry := rng.randi_range(22, 26)
		var r := rng.randi_range(2, 4)
		for y in range(-r, r + 1):
			for x in range(-r - 1, r + 2):
				if Vector2(x * 0.8, y).length() <= r:
					Branch.put(img, rx + x, ry + y, Color("c2b8a8") if y < -r / 2 else (Color("8b8378") if y < r / 2 else Color("5c564e")))
	# A plank dock reaching into the lake.
	img.fill_rect(Rect2i(0, 20, 30, 2), Color("b77a43"))
	img.fill_rect(Rect2i(0, 22, 30, 1), Color("5e3a22"))
	for x in [3, 15, 27]:
		img.fill_rect(Rect2i(x, 23, 2, 8), Color("5e3a22"))
	# Steps up the bank to the porch.
	for i in 5:
		img.fill_rect(Rect2i(30 + i * 5, 19 - i * 2, 6, 2), Color("8a5a34"))
		img.fill_rect(Rect2i(30 + i * 5, 19 - i * 2, 6, 1), Color("c48a4f"))
	return ImageTexture.create_from_image(img)


func _bake_pine() -> ImageTexture:
	# A big framing pine, rim-lit by the morning sun.
	var img := Image.create_empty(48, 140, false, Image.FORMAT_RGBA8)
	var body := Color("2f4a2c")
	var lit := Color("6f8f3a")
	img.fill_rect(Rect2i(22, 100, 4, 40), Color("4a2c1a"))
	for y in range(4, 116):
		var half := int((y - 4) * 0.2) + 2 - (y % 12) / 3
		half = maxi(half, 1)
		for x in range(24 - half, 24 + half + 1):
			Branch.put(img, x, y, lit if x == 24 - half else body)
	return ImageTexture.create_from_image(img)


func _bake_stump() -> ImageTexture:
	var img := Image.create_empty(10, 10, false, Image.FORMAT_RGBA8)
	img.fill_rect(Rect2i(1, 2, 8, 8), Color("8a5a34"))
	img.fill_rect(Rect2i(1, 1, 8, 2), Color("d9a36a"))
	img.fill_rect(Rect2i(3, 1, 4, 1), Color("b07a42"))
	img.fill_rect(Rect2i(2, 0, 3, 1), Color("d9a36a"))  # the log waiting to be split
	return ImageTexture.create_from_image(img)


func _bake_raft() -> ImageTexture:
	# Logs seen end-on, lashed together, two crates of carvings and a little bear.
	var img := Image.create_empty(52, 18, false, Image.FORMAT_RGBA8)
	for i in 13:
		var x := i * 4
		img.fill_rect(Rect2i(x, 12, 4, 4), Color("d9a36a"))
		Branch.put(img, x, 12, Color("5e3a22"))
		Branch.put(img, x + 3, 15, Color("5e3a22"))
		Branch.put(img, x + 1, 13, Color("b07a42"))
	img.fill_rect(Rect2i(0, 16, 52, 1), Color("3e2618"))
	for x in [8, 26, 44]:
		img.fill_rect(Rect2i(x, 12, 1, 4), Color("2b1a17"))
	for cx in [2, 13]:
		img.fill_rect(Rect2i(cx, 3, 10, 9), Color("2b1a17"))
		img.fill_rect(Rect2i(cx + 1, 4, 8, 7), Color("b77a43"))
		img.fill_rect(Rect2i(cx + 1, 7, 8, 1), Color("8a5a34"))
		for k in 7:
			Branch.put(img, cx + 1 + k, 4 + k, Color("8a5a34"))
	img.fill_rect(Rect2i(16, 0, 4, 3), Color("74471f"))  # carved bear
	Branch.put(img, 16, 0, Color("2b1a17"))
	Branch.put(img, 19, 0, Color("2b1a17"))
	return ImageTexture.create_from_image(img)


# --- the ending: by the fire ----------------------------------------------------

const FIRE := Vector2(248, 132)


## The ending is framed as a 2x close-up of the armchair and the hearth.
const HEARTH_VIEW := Vector2(120, 66)
## The window in the wall behind his chair (its glass, in room pixels).
const HEARTH_GLASS := Rect2i(137, 81, 48, 24)


func _build_hearth() -> void:
	# A word said on the walk to the door doesn't follow them in.
	if DialogueBox.instance:
		DialogueBox.instance.dismiss()
	Audio.start_loop("crackle", -4.0)
	stage.scale = Vector2(2, 2)
	stage.position = -HEARTH_VIEW * 2.0
	# Otto's stool stands where the axe would lean, so then it stays out of sight.
	sprite("room", _bake_room(not cast().has(Crew.OTTO)), Vector2.ZERO)
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	for g: Array in [[FIRE + Vector2(0, -6), 34, Color("ffb050")], [FIRE + Vector2(-60, -20), 70, Color("ff9a40")]]:
		var glow := Sprite2D.new()
		glow.texture = Sprites.glow(g[1], g[2])
		glow.material = add
		glow.position = g[0]
		stage.add_child(glow)
		actors["glow%d" % g[1]] = glow
	# The northern lights through the window behind his chair (over the
	# firelight glow, with the window's bars laid back on top). They come
	# right out when the story says so.
	var night := AuroraWindow.new(HEARTH_GLASS)
	night.set_frame(_room_img)
	stage.add_child(night)
	actors["night"] = night

	var fire := CPUParticles2D.new()
	fire.texture = Sprites.tex("puff")
	fire.amount = 44
	fire.lifetime = 0.7
	fire.preprocess = 1.0
	fire.position = FIRE
	fire.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	fire.emission_rect_extents = Vector2(13, 1)
	fire.direction = Vector2.UP
	fire.spread = 14.0
	fire.initial_velocity_min = 14.0
	fire.initial_velocity_max = 30.0
	fire.gravity = Vector2(0, -16)
	fire.scale_amount_min = 1.0
	fire.scale_amount_max = 2.5
	var ramp := Gradient.new()
	ramp.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	ramp.offsets = PackedFloat32Array([0.0, 0.25, 0.55, 0.8])
	ramp.colors = PackedColorArray([Color("fff2b0"), Color("ffc23d"), Color("ef6a2f"), Color(0.75, 0.2, 0.15, 0.6)])
	fire.color_ramp = ramp
	stage.add_child(fire)
	var sparks := CPUParticles2D.new()
	sparks.texture = Sprites.tex("dot")
	sparks.amount = 8
	sparks.lifetime = 1.4
	sparks.position = FIRE + Vector2(0, -6)
	sparks.direction = Vector2.UP
	sparks.spread = 30.0
	sparks.initial_velocity_min = 25.0
	sparks.initial_velocity_max = 55.0
	sparks.gravity = Vector2(0, 10)
	sparks.color_ramp = ramp
	stage.add_child(sparks)

	var warm := Color(1.0, 0.86, 0.72)
	sprite("chair_back", _bake_chair(false), Vector2(150, 106)).modulate = warm
	sprite("barnaby", Sprites.seated(), Vector2(158, 116)).modulate = warm
	sprite("chair_arm", _bake_chair(true), Vector2(150, 106)).modulate = warm
	var cat := sprite("cat", Sprites.tex("cat_curl"), Vector2(163, 124))
	cat.modulate = warm
	var hand := Node2D.new()
	hand.draw.connect(func() -> void: hand.draw_rect(Rect2(0, 0, 3, 2), Color("f4c08f").darkened(0.1)))
	stage.add_child(hand)
	actors["hand"] = hand
	var mug := Node2D.new()
	mug.draw.connect(func() -> void:
		mug.draw_rect(Rect2(-1, -1, 6, 6), INK)
		mug.draw_rect(Rect2(0, 0, 4, 4), Color("f6efdc"))
		mug.draw_rect(Rect2(0, 0, 4, 1), Color("6b3f22"))
		mug.draw_rect(Rect2(0, 2, 4, 1), Color("d0463b"))
		mug.draw_rect(Rect2(4, 1, 2, 2), INK)
		mug.draw_rect(Rect2(-2, 2, 2, 2), Color("f4c08f").darkened(0.1)))
	stage.add_child(mug)
	actors["mug"] = mug
	var steam := CPUParticles2D.new()
	steam.texture = Sprites.tex("dot")
	steam.amount = 6
	steam.lifetime = 1.4
	steam.direction = Vector2.UP
	steam.spread = 15.0
	steam.initial_velocity_min = 5.0
	steam.initial_velocity_max = 9.0
	steam.gravity = Vector2(1, -2)
	steam.local_coords = false
	steam.color = Color(1, 1, 1, 0.55)
	stage.add_child(steam)
	actors["steam"] = steam
	_seat_crew(warm)
	_carvings_on_mantel(warm)


## Where each crewmate sits by the fire: [top-left of the seated sprite,
## seat kind]. Hilde on a stool at Barnaby's left, Otto on one nearer the
## fire, Pip down front on a log round.
const SEATS := {
	Crew.HILDE: [Vector2(121, 115), "stool"],
	Crew.OTTO: [Vector2(205, 116), "stool"],
	Crew.PIP: [Vector2(184, 131), "log"],
}


func _seat_crew(warm: Color) -> void:
	for jack: int in cast():
		if not SEATS.has(jack):
			continue
		var at: Vector2 = SEATS[jack][0]
		var h := (Sprites.UPPERS[jack] as Array).size()
		var seat_y := at.y + h + 1
		var floor_y := at.y + h + 12
		var seat := Node2D.new()
		var log_seat: bool = SEATS[jack][1] == "log"
		seat.draw.connect(func() -> void:
			if log_seat:
				seat.draw_rect(Rect2(at.x + 3, seat_y, 12, floor_y - seat_y), Color("6b3f22"))
				seat.draw_rect(Rect2(at.x + 3, seat_y, 12, 2), Color("d9a36a"))
				seat.draw_rect(Rect2(at.x + 6, seat_y, 6, 1), Color("b07a42"))
			else:
				seat.draw_rect(Rect2(at.x + 3, seat_y, 12, 2), Color("8a5a34"))
				seat.draw_rect(Rect2(at.x + 3, seat_y, 12, 1), Color("b07a42"))
				for lx: float in [at.x + 4, at.x + 13]:
					seat.draw_rect(Rect2(lx, seat_y + 2, 1, floor_y - seat_y - 2), Color("5e3a22")))
		seat.modulate = warm
		stage.add_child(seat)
		sprite("seated%d" % jack, Sprites.seated(jack), at).modulate = warm
		var mug := Node2D.new()
		mug.draw.connect(func() -> void:
			mug.draw_rect(Rect2(-1, -1, 6, 6), INK)
			mug.draw_rect(Rect2(0, 0, 4, 4), Color("f6efdc"))
			mug.draw_rect(Rect2(0, 0, 4, 1), Color("6b3f22"))
			mug.draw_rect(Rect2(0, 2, 4, 1), Crew.color_of(jack))
			mug.draw_rect(Rect2(4, 1, 2, 2), INK))
		mug.modulate = warm
		stage.add_child(mug)
		actors["mug%d" % jack] = mug
		actors["mug%d_home" % jack] = at + Vector2(17, h - 4)


## Every carving the crew found, in a row along the mantel in the order
## they were found along the road, and the rest on a little plank on the
## chimney breast when the mantel runs out. Once the end card is up, the
## empty letterbox above names them one at a time, and the one being named
## catches the firelight.
const MANTEL_NAME_EVERY := 2.6
var _mantel: Array = []
## Seconds the end card has been up.
var _mantel_t := 0.0


func _carvings_on_mantel(warm: Color) -> void:
	_mantel = CarvingLore.on_mantel()
	if _mantel.is_empty():
		return
	const SHAPES := {
		"carving_bear": ["#.#", "###", "###", "###", "#.#"],
		"carving_owl": ["#.#", "###", "#.#", "###", "###"],
		"carving_fish": [".#.", "###", "###", "###", ".#."],
		"carving_cat": ["#.#", "###", ".##", ".##", "###"],
	}
	var spots: Array[Vector2] = []
	for x in range(223, 278, 4):
		spots.append(Vector2(x, 83))
	# Nine levels of three, less the one the chief kept: 26 at most.
	for x in range(200, 248, 4):
		spots.append(Vector2(x, 99))
	_mantel.resize(mini(_mantel.size(), spots.size()))
	var count := _mantel.size()
	var shelf := Node2D.new()
	shelf.draw.connect(func() -> void:
		if count > 14:
			shelf.draw_rect(Rect2(198, 104, 50, 2), Color("8a5a34"))
			shelf.draw_rect(Rect2(198, 104, 50, 1), Color("b07a42"))
		var lit := _mantel_lit()
		for i in count:
			var shape: Array = SHAPES[CarvingLore.look(_mantel[i][0], _mantel[i][1])]
			var wood := Color("ffd9a0") if i == lit else Color("b07a42")
			var top := Color("fff1cf") if i == lit else Color("d9a36a")
			for y in shape.size():
				for x in 3:
					if (shape[y] as String)[x] == "#":
						shelf.draw_rect(Rect2(spots[i] + Vector2(x, y), Vector2.ONE), top if y == 0 else wood))
	shelf.modulate = warm
	stage.add_child(shelf)
	actors["shelf"] = shelf
	# The caption sits above the letterbox bars, so it is added after them.
	var caption := Node2D.new()
	caption.draw.connect(func() -> void:
		var i := _mantel_lit()
		if i < 0:
			return
		var label := "ON THE MANTEL: " + CarvingLore.name_of(_mantel[i][0], _mantel[i][1])
		PixelFont.draw(caption, label, Vector2(6, 8), MUTED))
	add_child(caption)
	actors["caption"] = caption


## Which carving on the mantel is being named (-1 until the end card is up).
func _mantel_lit() -> int:
	if not _done or _mantel.is_empty():
		return -1
	return int(_mantel_t / MANTEL_NAME_EVERY) % _mantel.size()


func _animate_hearth(delta: float) -> void:
	var flick := 0.85 + roundf(sin(st * 9.0) + sin(st * 23.0) * 0.6) * 0.07
	if actors.has("night") and not (actors["night"] as AuroraWindow).bloom:
		var lines: Array = scenes[_scene].get("lines", []) if _scene >= 0 else []
		if line < lines.size() and str(lines[line]).contains("NORTHERN LIGHTS"):
			(actors["night"] as AuroraWindow).bloom = true
	if actors.has("shelf"):
		_mantel_t += delta if _done else 0.0
		(actors["shelf"] as CanvasItem).queue_redraw()
		(actors["caption"] as CanvasItem).queue_redraw()
	(actors["glow34"] as CanvasItem).modulate.a = flick
	(actors["glow70"] as CanvasItem).modulate.a = flick * 0.8
	# A slow sip every few seconds; the rest of the time, the mug warms his hand.
	var cycle := fmod(st, 5.0)
	var sip := clampf(minf((cycle - 3.0) / 0.4, (4.6 - cycle) / 0.4), 0.0, 1.0)
	var mug: Node2D = actors["mug"]
	mug.position = Vector2(175, 125).lerp(Vector2(170, 119), sip).round()
	(actors["steam"] as Node2D).position = mug.position + Vector2(2, -2)
	# Everyone else sips on their own rhythm.
	for jack: int in [Crew.HILDE, Crew.PIP, Crew.OTTO]:
		if actors.has("mug%d" % jack):
			var c := fmod(st + jack * 1.7, 6.0)
			var their_sip := clampf(minf((c - 4.0) / 0.4, (5.6 - c) / 0.4), 0.0, 1.0)
			var home: Vector2 = actors["mug%d_home" % jack]
			(actors["mug%d" % jack] as Node2D).position = home.lerp(home + Vector2(-5, -6), their_sip).round()
	# The other hand strokes Moss, back and forth.
	var hand: Node2D = actors["hand"]
	hand.position = Vector2(164 + roundf((sin(st * 2.2) * 0.5 + 0.5) * 5.0), 124)
	var cat: Sprite2D = actors["cat"]
	var frame := "cat_curl"
	if fmod(st, 2.8) < 0.5:
		frame = "cat_curl_flick"
	if fmod(st, 7.0) > 6.2:
		frame = "cat_curl_peek"
	cat.texture = Sprites.tex(frame)
	# Purring, with a heart floating up every so often.
	if fmod(st, 4.0) < delta:
		Audio.play("purr", -6.0, 0.05)
		var heart := Sprite2D.new()
		heart.texture = Sprites.tex("heart_small")
		heart.modulate = Color("ff8a80")
		heart.position = Vector2(170, 118)
		stage.add_child(heart)
		var tw := heart.create_tween()
		tw.tween_property(heart, "position:y", 98.0, 1.8)
		tw.parallel().tween_property(heart, "modulate:a", 0.0, 1.8).set_delay(0.8)
		tw.tween_callback(heart.queue_free)


## The window behind the armchair: a deep frame of dark oak, a cross of
## glazing bars, a sill with a little pot of heather, short plaid curtains
## tied back. The glass is left clear for the night (AuroraWindow).
func _paint_window(img: Image) -> void:
	var g := HEARTH_GLASS
	var frame := Color("3a2416")
	var frame_hi := Color("6b4a33")
	img.fill_rect(g.grow(4), Color("21150f"))
	img.fill_rect(g.grow(3), frame)
	img.fill_rect(Rect2i(g.position.x - 3, g.position.y - 3, g.size.x + 6, 1), frame_hi)
	img.fill_rect(Rect2i(g.position.x - 3, g.position.y - 3, 1, g.size.y + 6), frame_hi)
	img.fill_rect(g, Color(0, 0, 0, 0))
	var mx := g.position.x + g.size.x / 2
	var my := g.position.y + g.size.y / 2
	img.fill_rect(Rect2i(mx - 1, g.position.y, 2, g.size.y), frame)
	img.fill_rect(Rect2i(g.position.x, my - 1, g.size.x, 2), frame)
	img.fill_rect(Rect2i(mx - 1, g.position.y, 1, g.size.y), frame_hi)
	img.fill_rect(Rect2i(g.position.x, my - 1, g.size.x, 1), frame_hi)
	# The sill, and a pot of heather on it.
	img.fill_rect(Rect2i(g.position.x - 6, g.end.y + 3, g.size.x + 12, 3), Color("6b4a33"))
	img.fill_rect(Rect2i(g.position.x - 6, g.end.y + 3, g.size.x + 12, 1), Color("8a6446"))
	img.fill_rect(Rect2i(g.position.x - 6, g.end.y + 6, g.size.x + 12, 1), Color("21150f"))
	var pot := Vector2i(g.end.x - 8, g.end.y)
	img.fill_rect(Rect2i(pot.x, pot.y, 6, 3), Color("b0603a"))
	img.fill_rect(Rect2i(pot.x, pot.y, 6, 1), Color("d0805a"))
	for k in 8:
		Branch.put(img, pot.x + k % 6, pot.y - 1 - k / 6 - (k % 3) % 2, Color("b48ae0") if k % 2 else Color("6f8f2e"))
	# A curtain rod, and plaid curtains tied back either side.
	img.fill_rect(Rect2i(g.position.x - 9, g.position.y - 6, g.size.x + 18, 2), Color("21150f"))
	for side: int in [-1, 1]:
		var x0 := g.position.x - 9 if side < 0 else g.end.x + 2
		for y in range(g.position.y - 4, g.end.y + 2):
			# Gathered at the tie: narrower at the middle, full at the top and hem.
			var k := float(y - g.position.y) / g.size.y
			var wide := int(roundf(7.0 - 3.0 * sin(clampf(k, 0.0, 1.0) * PI)))
			for x in wide:
				var px := x0 + (x if side < 0 else 7 - x)
				var check := ((px / 2) + (y / 2)) % 2 == 0
				var c := Color("a83a2e") if check else Color("7a2620")
				if (px % 4 == 0) or (y % 4 == 0):
					c = Color("e8d8b0") if check else c.lightened(0.15)
				Branch.put(img, px, y, c)
		var tie_y := g.position.y + g.size.y / 2
		img.fill_rect(Rect2i(x0 + (3 if side < 0 else 2), tie_y, 3, 2), Color("e8b04a"))


func _bake_chair(arm_only: bool) -> ImageTexture:
	# A tufted leather wingback, side-on. The near arm is a separate layer so
	# it can sit in front of Barnaby.
	var img := Image.create_empty(34, 37, false, Image.FORMAT_RGBA8)
	var leather := Color("7a3b22")
	var hi := Color("a0522d")
	var dk := Color("4a2214")
	if arm_only:
		img.fill_rect(Rect2i(4, 22, 26, 6), leather)
		img.fill_rect(Rect2i(4, 22, 26, 1), hi)
		img.fill_rect(Rect2i(28, 21, 4, 8), hi)
		img.fill_rect(Rect2i(29, 22, 2, 6), leather)
		img.fill_rect(Rect2i(4, 27, 26, 1), dk)
		for x in range(7, 28, 5):
			Branch.put(img, x, 24, dk)
		return ImageTexture.create_from_image(img)
	img.fill_rect(Rect2i(0, 2, 11, 30), leather)
	img.fill_rect(Rect2i(1, 0, 9, 2), leather)
	img.fill_rect(Rect2i(1, 0, 9, 1), hi)
	img.fill_rect(Rect2i(0, 2, 1, 30), dk)
	img.fill_rect(Rect2i(2, 3, 1, 26), hi)
	for y in range(5, 28, 5):
		for x in range(4, 10, 4):
			Branch.put(img, x + (y / 5) % 2 * 2, y, dk)
	img.fill_rect(Rect2i(0, 25, 30, 6), leather)
	img.fill_rect(Rect2i(0, 25, 30, 1), hi)
	img.fill_rect(Rect2i(0, 30, 30, 2), dk)
	for x: int in [2, 25]:
		img.fill_rect(Rect2i(x, 32, 3, 5), Color("3e2618"))
	return ImageTexture.create_from_image(img)


## The last room painting baked (the window takes its bars from it).
var _room_img: Image


func _bake_room(axe_by_hearth := true) -> ImageTexture:
	var img := Image.create_empty(320, 180, false, Image.FORMAT_RGBA8)
	_room_img = img
	var rng := RandomNumberGenerator.new()
	rng.seed = 2024
	# Log walls of dark oak, the same as outside, warm in the firelight.
	for y in range(0, 142):
		var row := y % 6
		var c := Color("5a3a26") if row < 4 else (Color("2a1a11") if row == 5 else Color("472d1d"))
		if row == 0:
			c = Color("7a5238")
		img.fill_rect(Rect2i(0, y, 320, 1), c)
	for i in 160:
		Branch.put(img, rng.randi_range(0, 319), rng.randi_range(0, 140), Color("2a1a11"))
	img.fill_rect(Rect2i(0, 24, 320, 6), Color("2a1a11"))
	img.fill_rect(Rect2i(0, 24, 320, 1), Color("5a3a26"))
	_paint_window(img)
	# Shelf of jars and books.
	img.fill_rect(Rect2i(92, 74, 26, 2), Color("8a5a34"))
	var cols := [Color("d0463b"), Color("4a6a94"), Color("4f6d3a"), Color("e8a33d"), Color("9a6234")]
	for i in 6:
		var bh := rng.randi_range(5, 8)
		img.fill_rect(Rect2i(94 + i * 4, 74 - bh, 3, bh), cols[i % cols.size()])
	# The stone chimney breast and the hearth.
	for y in range(30, 142):
		for x in range(196, 302):
			var course := y / 5
			var c := Color("8b8378") if (x / 7 + course) % 2 == 0 else Color("7d766c")
			if y % 5 == 0 or (x + (course % 2) * 4) % 8 == 0:
				c = Color("4a443c")
			img.set_pixel(x, y, c)
	for y in range(98, 142):
		for x in range(220, 277):
			var d := Vector2((x - 248) / 28.0, (y - 142) / 44.0).length()
			if d < 1.0:
				img.set_pixel(x, y, Color("120c0b") if d < 0.86 else Color("5c564e"))
	img.fill_rect(Rect2i(228, 135, 40, 4), Color("5e3a22"))
	img.fill_rect(Rect2i(232, 132, 32, 3), Color("8a5a34"))
	img.fill_rect(Rect2i(214, 139, 70, 3), Color("6b645c"))
	# The kettle hangs over the flames.
	img.fill_rect(Rect2i(248, 98, 1, 14), Color("2b2622"))
	img.fill_rect(Rect2i(243, 112, 11, 8), Color("2b2622"))
	img.fill_rect(Rect2i(244, 112, 9, 1), Color("4a443c"))
	img.fill_rect(Rect2i(254, 114, 3, 1), Color("2b2622"))
	# Mantle with candles, a carved bear, a clock; the axe resting above.
	img.fill_rect(Rect2i(190, 88, 116, 6), Color("6b3f22"))
	img.fill_rect(Rect2i(190, 88, 116, 1), Color("9a6234"))
	for cx: int in [200, 296]:
		img.fill_rect(Rect2i(cx, 80, 3, 8), Color("f6efdc"))
		img.fill_rect(Rect2i(cx + 1, 77, 1, 2), Color("ffd76a"))
	img.fill_rect(Rect2i(214, 82, 7, 6), Color("74471f"))
	img.fill_rect(Rect2i(214, 81, 2, 1), Color("74471f"))
	img.fill_rect(Rect2i(219, 81, 2, 1), Color("74471f"))
	for y in range(-4, 5):
		for x in range(-4, 5):
			if Vector2(x, y).length() < 4.3:
				Branch.put(img, 280 + x, 83 + y, Color("2b1a17") if Vector2(x, y).length() > 3.2 else Color("f6efdc"))
	img.fill_rect(Rect2i(280, 80, 1, 3), Color("2b1a17"))
	img.fill_rect(Rect2i(280, 83, 2, 1), Color("2b1a17"))
	if axe_by_hearth:
		for k in 30:  # the trusty axe, resting against the hearth at last
			Branch.put(img, 212 - k / 4, 141 - k, Color("a8703a"))
			Branch.put(img, 213 - k / 4, 141 - k, Color("74471f"))
		img.fill_rect(Rect2i(205, 109, 7, 6), Color("e3e4ea"))
		img.fill_rect(Rect2i(205, 113, 7, 2), Color("8b8fa3"))
		img.fill_rect(Rect2i(204, 109, 1, 6), Color("2b1a17"))
	# Floorboards, a red rug, and a side table with cookies.
	for y in range(142, 180):
		img.fill_rect(Rect2i(0, y, 320, 1), Color("5e3a22") if y % 4 else Color("3e2618"))
	for y in range(-6, 7):
		for x in range(-80, 81):
			var e := Vector2(x / 80.0, y / 6.5).length()
			if e < 1.0:
				var c := Color("8a3326")
				if e > 0.86:
					c = Color("c8743a")
				elif int(abs(x) / 8 + abs(y)) % 3 == 0:
					c = Color("a8442e")
				Branch.put(img, 168 + x, 150 + y, c)
	img.fill_rect(Rect2i(128, 124, 18, 2), Color("8a5a34"))
	img.fill_rect(Rect2i(128, 124, 18, 1), Color("b07a42"))
	img.fill_rect(Rect2i(130, 126, 2, 16), Color("5e3a22"))
	img.fill_rect(Rect2i(142, 126, 2, 16), Color("5e3a22"))
	img.fill_rect(Rect2i(131, 122, 9, 2), Color("f6efdc"))
	for cx: int in [132, 136]:
		img.fill_rect(Rect2i(cx, 120, 3, 2), Color("c48a4f"))
		Branch.put(img, cx + 1, 120, Color("4a2a16"))
	img.fill_rect(Rect2i(141, 117, 3, 7), Color("e8a33d"))  # a candle in a jar
	img.fill_rect(Rect2i(142, 115, 1, 2), Color("fff2b0"))
	# Firelight: everything brightens toward the hearth, in dithered steps.
	for y in 180:
		for x in 320:
			var d := Vector2(x, y).distance_to(FIRE)
			var l := clampf(1.15 - d / 260.0, 0.45, 1.0)
			var q := floorf(l * 6.0 + Sprites.bayer(x, y)) / 6.0
			var c := img.get_pixel(x, y)
			img.set_pixel(x, y, Color(c.r * q, c.g * q * 0.95, c.b * q * 0.85, c.a))
	return ImageTexture.create_from_image(img)
