class_name Cutscene
extends CanvasLayer
## The opening story, in four little scenes. Each is painted with the same
## backdrop shader as the game (so the last shot dissolves straight into
## play), with sprites on top and typewriter text in a cinema letterbox.
##
## Enter: finish the line / next line.  Hold Enter (or Esc): skip.

signal finished

const BACKDROP := preload("res://shaders/backdrop.gdshader")
const GOD_RAYS := preload("res://shaders/god_rays.gdshader")
const BAR := 24
const CPS := 32.0
const HOLD := 1.8
const INK := Color("120c0b")
const TEXT := Color("fff1cf")
const MUTED := Color("a8876a")

const SCENES := [
	{
		"name": "lake", "tod": 0.1, "canopy": 0.0, "lake": 1.0, "storm": 0.0, "pan": [0.0, 40.0],
		"lines": ["BARNABY HAD CHOPPED WOOD BY THE LAKE FOR FORTY YEARS.", "MOSS THE CAT MINDED THE KETTLE."],
	},
	{
		"name": "raft", "tod": 0.22, "canopy": 0.0, "lake": 1.0, "storm": 0.0, "pan": [300.0, 900.0],
		"lines": ["EACH AUTUMN HE RAFTED SOUTH TO TRADE HIS CARVINGS."],
	},
	{
		"name": "storm", "tod": 0.35, "canopy": 0.5, "lake": 1.0, "storm": 1.0, "pan": [1400.0, 2600.0],
		"lines": ["THIS YEAR, THE RIVER HAD OTHER PLANS."],
	},
	{
		"name": "canopy", "tod": 0.0, "canopy": 1.0, "lake": 0.94, "storm": 0.0, "pan": [0.0, 24.0],
		"lines": [
			"HE WOKE HIGH IN A STRANGE JUNGLE, THE FLOOD FAR BELOW.",
			"BUT THE OLD BRANCHES RUN NORTH, ALL THE WAY HOME.",
			"AND THE SUN WAS ALREADY SINKING.",
		],
	},
]

var _backdrop: ShaderMaterial
var _rays: ShaderMaterial
var _stage: Node2D
var _ui: Node2D
var _scene := -1
var _line := 0
var _chars := 0.0
var _hold := 0.0
var _st := 0.0
var _fade := 1.0
var _leaving := false
var _flash := 0.0
var _thunder_in := 1.2
var _actors := {}
var _skipping := false
var _skip_hold := 0.0
var _dither: Array[Texture2D] = []


func _ready() -> void:
	layer = 8
	process_mode = Node.PROCESS_MODE_ALWAYS
	_dither = Sprites.dither_set()
	_backdrop = _fullscreen(BACKDROP, false)
	_stage = Node2D.new()
	add_child(_stage)
	_rays = _fullscreen(GOD_RAYS, true)
	(get_child(get_child_count() - 1) as CanvasItem).visible = Settings.sun_rays
	_ui = Node2D.new()
	_ui.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_ui.draw.connect(_draw_ui)
	add_child(_ui)
	_next_scene()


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


# --- flow ---------------------------------------------------------------------

func _process(delta: float) -> void:
	_st += delta
	if Input.is_action_pressed("confirm") and not _skipping:
		_skip_hold += delta
		if _skip_hold >= SKIP_HOLD:
			_skip()
	var sc: Dictionary = SCENES[_scene]
	var lines: Array = sc["lines"]
	var pan: Array = sc["pan"]
	var cam_x := lerpf(pan[0], pan[1], clampf(_st / 9.0, 0.0, 1.0))
	_backdrop.set_shader_parameter("cam", Vector2(cam_x, 0))
	_rays.set_shader_parameter("cam_x", cam_x)
	_stage.position.x = -roundf((cam_x - float(pan[0])) * (1.0 if sc["name"] in ["lake", "canopy"] else 0.0))

	if not _leaving and _fade <= 0.0:
		var line: String = lines[_line]
		if _chars < line.length():
			var before := int(_chars)
			_chars = minf(_chars + CPS * delta, line.length())
			if int(_chars) / 3 != before / 3 and line[mini(int(_chars), line.length() - 1)] != " ":
				Audio.play("tick", -16.0, 0.15)
		else:
			_hold += delta
			if _hold >= HOLD + line.length() * 0.012:
				_advance()

	if _leaving:
		_fade = minf(_fade + delta * 2.6, 1.0)
		if _fade >= 1.0:
			_leaving = false
			if _scene + 1 < SCENES.size() and not _skipping:
				_next_scene()
			else:
				Audio.stop_loop()
				finished.emit()
				set_process(false)
				return
	elif _fade > 0.0:
		_fade = maxf(_fade - delta * 1.6, 0.0)

	_animate(delta)
	_ui.queue_redraw()


func _advance() -> void:
	var lines: Array = SCENES[_scene]["lines"]
	_hold = 0.0
	if _line + 1 < lines.size():
		_line += 1
		_chars = 0.0
	else:
		_leaving = true


const SKIP_HOLD := 0.9


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		_skip()
		get_viewport().set_input_as_handled()
	elif event.is_action_released("confirm"):
		# A tap continues; a long hold is handled in _process as a skip.
		if _skip_hold < 0.35 and not _leaving:
			var line: String = SCENES[_scene]["lines"][_line]
			if _chars < line.length():
				_chars = line.length()
			else:
				_advance()
		_skip_hold = 0.0
		get_viewport().set_input_as_handled()


func _skip() -> void:
	_skipping = true
	_leaving = true


func _next_scene() -> void:
	_scene += 1
	_line = 0
	_chars = 0.0
	_hold = 0.0
	_st = 0.0
	_fade = 1.0
	for child in _stage.get_children():
		child.queue_free()
	_actors.clear()
	var sc: Dictionary = SCENES[_scene]
	Daylight.apply(_backdrop, _rays, sc["tod"], sc["canopy"], sc["lake"])
	_backdrop.set_shader_parameter("storm", sc["storm"])
	_backdrop.set_shader_parameter("flash", 0.0)
	_rays.set_shader_parameter("strength", 0.0 if sc["storm"] > 0.0 else 0.38)
	match sc["name"]:
		"lake": _build_lake()
		"raft": _build_raft(false)
		"storm": _build_raft(true)
		"canopy": _build_canopy()


# --- scenes -------------------------------------------------------------------

func _build_lake() -> void:
	_sprite("shore", _bake_shore(), Vector2(40, 112))
	var cabin_x := 120.0
	_sprite("cabin", Cabin.bake(), Vector2(cabin_x, 120 - Cabin.H))
	var smoke := Cabin.chimney_smoke()
	smoke.position = Vector2(cabin_x + Cabin.W / 2.0 + 77, 120 - 141)
	_stage.add_child(smoke)
	var cat_at := Vector2(cabin_x + Cabin.W / 2.0, 120) + Cabin.CAT_SPOT + Vector2(-6, -10)
	_sprite("cat", Sprites.tex("cat_a"), cat_at).flip_h = true
	_sprite("stump", _bake_stump(), Vector2(88, 112))
	_lumberjack(Vector2(105, 120), -1)
	_sprite("pine", _bake_pine(), Vector2(-22, -14))


func _build_raft(stormy: bool) -> void:
	var raft := Node2D.new()
	raft.position = Vector2(150, 133)
	_stage.add_child(raft)
	_actors["raft"] = raft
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
	var jack := Sprite2D.new()
	jack.texture = Sprites.lumberjack_frames()["fall" if stormy else "idle0"]
	jack.centered = false
	jack.offset = Vector2(-7, -18)
	jack.position = Vector2(10, -2)
	raft.add_child(jack)
	_actors["jack_raft"] = jack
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
		_stage.add_child(rain)
		Audio.start_loop("rain", -6.0)


func _build_canopy() -> void:
	var branch := Branch.bake(240, 5, false)
	_sprite("branch", branch, Vector2(40 - Branch.MARGIN, 122 - Branch.MARGIN))
	var jack := _lumberjack(Vector2(150, 122), 1)
	jack.rotation = -PI / 2.0
	jack.position += Vector2(4, -7)
	var bubble := Node2D.new()
	bubble.position = Vector2(150, 96)
	bubble.visible = false
	bubble.draw.connect(func() -> void:
		bubble.draw_rect(Rect2(-4, -9, 9, 11), INK)
		bubble.draw_rect(Rect2(-3, -8, 7, 9), TEXT)
		PixelFont.draw(bubble, "!", Vector2(-1, -6), INK))
	_stage.add_child(bubble)
	_actors["bubble"] = bubble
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
	_stage.add_child(leaves)
	var fly := Butterfly.new(3)
	fly.position = Vector2(210, 90)
	_stage.add_child(fly)


func _animate(delta: float) -> void:
	match SCENES[_scene]["name"]:
		"lake":
			# Barnaby splits a log every couple of seconds; Moss blinks.
			var axe: Sprite2D = _actors["axe"]
			var k := fmod(_st, 1.6)
			if k < 0.5:
				axe.rotation = lerpf(-0.35, -2.2, ease(k / 0.5, 0.6))
			elif k < 0.62:
				axe.rotation = lerpf(-2.2, 1.9, (k - 0.5) / 0.12)
			elif k < 1.1:
				axe.rotation = 1.9
			else:
				axe.rotation = lerpf(1.9, -0.35, minf((k - 1.1) / 0.3, 1.0))
			if k >= 0.62 and k - delta < 0.62:
				Fx.chips(_stage, Vector2(92, 111), Vector2(3, 1))
				Audio.play("tok", -10.0)
			var cat: Sprite2D = _actors["cat"]
			cat.texture = Sprites.tex("cat_blink" if fmod(_st, 3.7) < 0.2 else ("cat_a" if fmod(_st, 2.4) < 1.2 else "cat_b"))
		"raft", "storm":
			var stormy: bool = SCENES[_scene]["storm"] > 0.0
			var raft: Node2D = _actors["raft"]
			var amp := 4.0 if stormy else 1.0
			raft.position.y = 133.0 + roundf(sin(_st * (3.0 if stormy else 1.4)) * amp)
			raft.rotation = sin(_st * (2.3 if stormy else 1.1)) * (0.2 if stormy else 0.03)
			if stormy:
				_thunder_in -= delta
				if _thunder_in <= 0.0:
					_thunder_in = randf_range(1.6, 3.0)
					_flash = 1.0
					Audio.play("thunder", -2.0, 0.1)
				_flash = maxf(_flash - delta * 3.5, 0.0)
				_backdrop.set_shader_parameter("flash", roundf(_flash * 3.0) / 3.0)
				if fmod(_st, 1.3) < delta:
					Fx.puff(_stage, raft.position + Vector2(randf_range(-26, 26), 0), 6)
		"canopy":
			var jack: Node2D = _actors["jack"]
			if _line >= 1 and jack.rotation != 0.0:
				jack.rotation = 0.0
				jack.position = Vector2(150, 122)
				(_actors["bubble"] as Node2D).visible = true
				Fx.leaf_burst(_stage, Vector2(150, 121), 6)
				Audio.play("jump", -8.0)
			if _line >= 2:
				(_actors["bubble"] as Node2D).visible = false
				jack.scale.x = 1 if fmod(_st, 1.2) < 0.9 else -1


func _sprite(id: String, tex: Texture2D, at: Vector2) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tex
	s.centered = false
	s.position = at
	_stage.add_child(s)
	_actors[id] = s
	return s


func _lumberjack(feet: Vector2, facing: int) -> Node2D:
	var rig := Node2D.new()
	rig.position = feet
	rig.scale.x = facing
	_stage.add_child(rig)
	var axe := Sprite2D.new()
	axe.texture = Sprites.tex("axe")
	axe.centered = false
	axe.offset = Vector2(-2, -10)
	axe.position = Vector2(4, -7)
	axe.rotation = -0.35
	rig.add_child(axe)
	var body := Sprite2D.new()
	body.texture = Sprites.lumberjack_frames()["idle0"]
	body.centered = false
	body.offset = Vector2(-7, -18)
	rig.add_child(body)
	_actors["jack"] = rig
	_actors["axe"] = axe
	return rig


# --- letterbox ----------------------------------------------------------------

func _draw_ui() -> void:
	_ui.draw_rect(Rect2(0, 0, 320, BAR), INK)
	_ui.draw_rect(Rect2(0, 180 - BAR, 320, BAR), INK)
	var hint := "HOLD ENTER TO SKIP"
	var hx := 320 - 6 - PixelFont.width(hint)
	PixelFont.draw(_ui, hint, Vector2(hx, 8), MUTED)
	if _skip_hold > 0.1:
		_ui.draw_rect(Rect2(hx, 15, PixelFont.width(hint) * clampf(_skip_hold / SKIP_HOLD, 0.0, 1.0), 1), TEXT)
	if _scene >= 0 and _fade < 1.0:
		var line: String = SCENES[_scene]["lines"][_line]
		var shown := line.substr(0, int(_chars))
		var x := floorf(160 - PixelFont.width(line) / 2.0)
		PixelFont.draw(_ui, shown, Vector2(x, 180 - BAR + 10), TEXT)
		if _chars >= line.length() and fmod(_st, 0.8) < 0.5:
			_ui.draw_rect(Rect2(x + PixelFont.width(line) + 3, 180 - BAR + 13, 3, 2), TEXT)
	var level := clampi(roundi(_fade * 4.0), 0, 4)
	if level > 0:
		_ui.draw_texture_rect(_dither[level], Rect2(0, 0, 320, 180), true, INK)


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
