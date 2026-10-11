class_name Cabin
extends Node2D
## Home. A log cabin with a shingled gable roof, a deep front porch, a tall
## stone chimney, lamplit windows, and Moss the cat keeping watch from the
## railing. Painted once at load; origin is the middle of the porch floor.

signal entered(door_x: float)

const W := 120
const H := 86
const DOOR_X := 4.0          ## door centre, relative to origin
const CAT_SPOT := Vector2(31, -13)  ## where Moss sits on the porch rail (paws)

var _tex: Texture2D
var _glows: Array[Sprite2D] = []
var _door_glow: Sprite2D
var _smoke: CPUParticles2D
var _cat: Sprite2D
var _t := 0.0
var _home := false
var _welcomed := false


func _ready() -> void:
	z_index = -1
	_tex = Cabin.bake()

	# Lamplight: two windows, the attic, and the porch lantern.
	for spot: Vector2 in [Vector2(-18, -20), Vector2(30, -20), Vector2(4, -56), Vector2(-5, -22)]:
		_glows.append(_glow(spot, 16, Color("ffb85a")))
	_door_glow = _glow(Vector2(DOOR_X, -12), 24, Color("ffcf6b"))
	_door_glow.visible = false

	_smoke = Cabin.chimney_smoke()
	_smoke.position = Vector2(45, -82)
	add_child(_smoke)

	_cat = Sprite2D.new()
	_cat.texture = Sprites.tex("cat_a")
	_cat.centered = false
	_cat.flip_h = true  # watching the path the lumberjack comes in on
	_cat.position = CAT_SPOT + Vector2(-6, -10)
	add_child(_cat)

	var door := Area2D.new()
	door.collision_layer = 0
	door.collision_mask = 2
	door.monitorable = false
	var shape := RectangleShape2D.new()
	shape.size = Vector2(12, 20)
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = Vector2(DOOR_X, -10)
	door.add_child(col)
	door.body_entered.connect(_on_door)
	add_child(door)


func _process(delta: float) -> void:
	_t += delta
	var flick := 0.8 + roundf(sin(_t * 7.0) + sin(_t * 17.0) * 0.5) * 0.08
	for g in _glows:
		g.modulate.a = flick
	# Moss swishes her tail now and then, and blinks slowly (cat for "I love you").
	var frame := "cat_a" if fmod(_t, 3.0) < 1.6 else "cat_b"
	if fmod(_t, 4.3) < 0.18:
		frame = "cat_blink"
	_cat.texture = Sprites.tex(frame)


func _on_door(body: Node2D) -> void:
	if _home or not body is Lumberjack:
		return
	_home = true
	entered.emit(global_position.x + DOOR_X)


## The door swings open, the lamps brighten, and Moss says hello.
func welcome() -> void:
	if _welcomed:
		return
	_welcomed = true
	_door_glow.visible = true
	for g in _glows:
		g.scale = Vector2(1.35, 1.35)
	_smoke.amount = 18
	Audio.play("meow")
	var heart := Sprite2D.new()
	heart.texture = Sprites.tex("heart_small")
	heart.modulate = Color("ff8a80")
	heart.position = CAT_SPOT + Vector2(0, -16)
	add_child(heart)
	var tw := create_tween()
	tw.tween_property(heart, "position:y", heart.position.y - 10, 1.6)
	tw.parallel().tween_property(heart, "modulate:a", 0.0, 1.6).set_delay(0.6)
	tw.tween_callback(heart.queue_free)
	queue_redraw()


func _glow(at: Vector2, radius: int, color: Color) -> Sprite2D:
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	var s := Sprite2D.new()
	s.texture = Sprites.glow(radius, color)
	s.material = mat
	s.position = at
	add_child(s)
	return s


func _draw() -> void:
	draw_texture(_tex, Vector2(-W / 2.0, -H))
	if _door_glow.visible:
		draw_rect(Rect2(DOOR_X - 6, -22, 13, 18), Color("ffd76a"))
		draw_rect(Rect2(DOOR_X - 6, -22, 3, 18), Color("6b3f22"))


static func chimney_smoke() -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.texture = Sprites.tex("puff")
	p.amount = 12
	p.lifetime = 4.0
	p.preprocess = 4.0
	p.direction = Vector2(0.3, -1)
	p.spread = 12.0
	p.initial_velocity_min = 6.0
	p.initial_velocity_max = 11.0
	p.gravity = Vector2(4, -2)
	p.scale_amount_min = 1.0
	p.scale_amount_max = 2.0
	p.color_initial_ramp = Fx.palette_ramp(["fff1cf", "e9d8bd", "d9c3a5"])
	var fade := Gradient.new()
	fade.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	fade.offsets = PackedFloat32Array([0.0, 0.45, 0.75])
	fade.colors = PackedColorArray([Color(1, 1, 1, 0.9), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0.22)])
	p.color_ramp = fade
	return p


static func bake() -> ImageTexture:
	var img := Image.create_empty(W, H, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1977
	var ink := Color("2b1a17")
	var log_hi := Color("c48a4f")
	var log := Color("9a6234")
	var log_dk := Color("5e3a22")
	var end_c := Color("d9a36a")
	var shingle := Color("b07a42")
	var shingle_b := Color("9a6834")
	var shingle_hi := Color("d8a35e")
	var shingle_dk := Color("6b4424")
	var trim := Color("e0b27a")
	var moss := Color("8fae3c")
	var moss_dk := Color("5d7f2a")
	var stone := Color("9b9286")
	var stone_hi := Color("c2b8a8")
	var stone_dk := Color("6b645c")
	var glass := Color("ffd76a")
	var glass_hi := Color("fff2b0")
	var shutter := Color("4f6d3a")
	var floor_y := H - 4
	var cx := 64

	# Log walls: courses with rounded, ringed ends poking out at the corners.
	for y in range(46, floor_y, 4):
		img.fill_rect(Rect2i(30, y, 69, 1), log_hi)
		img.fill_rect(Rect2i(30, y + 1, 69, 2), log)
		img.fill_rect(Rect2i(30, y + 3, 69, 1), log_dk)
		for x: int in [26, 98]:
			img.fill_rect(Rect2i(x, y, 4, 4), end_c)
			Branch.put(img, x + 1, y + 1, log_dk)
			Branch.put(img, x + 2, y + 2, log)
		for i in 3:
			Branch.put(img, rng.randi_range(32, 96), y + 2, log_dk)

	# Gable end: vertical boards above the walls.
	for y in range(14, 46):
		var half := int((y - 4) * 1.1) - 7
		for x in range(cx - half, cx + half + 1):
			Branch.put(img, x, y, log_dk if (x - cx) % 4 == 0 else log)

	# Roof: two thick shingled slopes meeting at the ridge, deep eaves.
	for y in range(4, 48):
		var outer := int((y - 4) * 1.1) + 4
		var inner := outer - 10
		for side: int in [-1, 1]:
			for k in range(maxi(inner, 0), outer + 1):
				var x := cx + side * k
				var row := y / 3
				var c := shingle if row % 2 == 0 else shingle_b
				if (x + row * 3) % 6 == 0:
					c = shingle_dk
				if y % 3 == 2:
					c = shingle_hi
				if k == outer:
					c = ink
				elif k == inner or k == inner + 1:
					c = trim
				Branch.put(img, x, y, c)
	img.fill_rect(Rect2i(cx - 3, 2, 7, 3), shingle_dk)  # ridge cap
	img.fill_rect(Rect2i(cx - 2, 2, 5, 1), shingle_hi)
	for i in 26:  # moss creeping over the shingles
		var y := rng.randi_range(14, 46)
		var outer := int((y - 4) * 1.1) + 4
		var x := cx + (1 if rng.randf() < 0.5 else -1) * rng.randi_range(maxi(outer - 9, 0), outer - 1)
		Branch.put(img, x, y, moss)
		Branch.put(img, x + 1, y, moss_dk)
		Branch.put(img, x, y + 1, moss_dk)

	# Round attic window.
	for y in range(-5, 6):
		for x in range(-5, 6):
			var d := Vector2(x, y).length()
			if d < 5.5:
				Branch.put(img, cx + x, 30 + y, ink if d > 4.2 else (glass_hi if x + y < -2 else glass))
	img.fill_rect(Rect2i(cx, 26, 1, 9), ink)
	img.fill_rect(Rect2i(cx - 4, 30, 9, 1), ink)

	# Tall stone chimney up the right side, ivy climbing it.
	for y in range(8, floor_y):
		for x in range(101, 111):
			var course := y / 3
			var c := stone
			if y % 3 == 0 or (x + (course % 2) * 3) % 6 == 0:
				c = stone_dk
			elif (x + y) % 7 == 0:
				c = stone_hi
			Branch.put(img, x, y, c)
		Branch.put(img, 100, y, ink)
		Branch.put(img, 111, y, ink)
	img.fill_rect(Rect2i(99, 5, 14, 3), stone_dk)
	img.fill_rect(Rect2i(99, 5, 14, 1), stone_hi)
	for y in range(40, floor_y):
		if rng.randf() < 0.55:
			Branch.put(img, 101 + int(roundf(sin(y * 0.4) * 1.5)) + 1, y, moss if rng.randf() < 0.6 else moss_dk)

	# Windows with shutters and flower boxes.
	for wx: int in [36, 84]:
		img.fill_rect(Rect2i(wx - 1, 60, 14, 12), ink)
		img.fill_rect(Rect2i(wx, 61, 12, 10), glass)
		img.fill_rect(Rect2i(wx + 1, 62, 3, 2), glass_hi)
		img.fill_rect(Rect2i(wx + 5, 61, 1, 10), ink)
		img.fill_rect(Rect2i(wx, 65, 12, 1), ink)
		img.fill_rect(Rect2i(wx - 4, 60, 3, 12), shutter)
		img.fill_rect(Rect2i(wx + 13, 60, 3, 12), shutter)
		img.fill_rect(Rect2i(wx - 1, 72, 14, 3), Color("8a5a34"))
		for i in 7:
			Branch.put(img, wx + i * 2, 71, [Color("e8534a"), Color("f6c13d"), Color("fff1cf"), Color("ef7b2f")][i % 4])
			Branch.put(img, wx + i * 2 + 1, 71, moss)

	# Front door, arched, with a brass knob.
	img.fill_rect(Rect2i(cx - 7, 62, 15, floor_y - 62), ink)
	img.fill_rect(Rect2i(cx - 6, 64, 13, floor_y - 64), Color("6b3f22"))
	img.fill_rect(Rect2i(cx - 4, 63, 9, 1), Color("6b3f22"))
	for x: int in [cx - 3, cx + 1, cx + 4]:
		img.fill_rect(Rect2i(x, 64, 1, floor_y - 64), Color("4a2a16"))
	Branch.put(img, cx + 4, 72, glass)

	# Porch roof across the front, on four posts.
	img.fill_rect(Rect2i(18, 54, 86, 1), ink)
	for y in range(55, 59):
		for x in range(18, 104):
			Branch.put(img, x, y, shingle_hi if y == 55 else (shingle_dk if (x + y * 2) % 5 == 0 else shingle))
	img.fill_rect(Rect2i(18, 59, 86, 1), log_dk)
	for post: int in [20, 48, 79, 101]:
		img.fill_rect(Rect2i(post, 60, 2, floor_y - 60), Color("8a5a34"))
		Branch.put(img, post, 60, log_hi)
		img.fill_rect(Rect2i(post, 60, 1, floor_y - 60), log_hi)
	# Railings either side of the steps.
	for seg: Vector2i in [Vector2i(22, 48), Vector2i(81, 101)]:
		img.fill_rect(Rect2i(seg.x, 73, seg.y - seg.x, 2), Color("8a5a34"))
		img.fill_rect(Rect2i(seg.x, 73, seg.y - seg.x, 1), log_hi)
		for x in range(seg.x + 1, seg.y, 3):
			img.fill_rect(Rect2i(x, 75, 1, floor_y - 75), log_dk)
	# Lantern hanging from the porch beam.
	img.fill_rect(Rect2i(55, 60, 1, 2), ink)
	img.fill_rect(Rect2i(53, 62, 5, 6), ink)
	img.fill_rect(Rect2i(54, 63, 3, 4), glass)

	# Porch floor.
	img.fill_rect(Rect2i(0, floor_y, W, 4), log)
	img.fill_rect(Rect2i(0, floor_y, W, 1), log_hi)
	img.fill_rect(Rect2i(0, H - 1, W, 1), Color("3e2618"))
	for x in range(3, W, 7):
		Branch.put(img, x, floor_y + 1, log_dk)
		Branch.put(img, x, floor_y + 2, log_dk)

	# Firewood stacked under the left eave.
	for row in 4:
		for i in 4 - row % 2:
			var lx := 3 + i * 4 + (row % 2) * 2
			var ly := floor_y - 4 - row * 4
			img.fill_rect(Rect2i(lx, ly, 4, 4), end_c)
			Branch.put(img, lx, ly, log_dk)
			Branch.put(img, lx + 3, ly + 3, log_dk)
			Branch.put(img, lx + 1, ly + 1, Color("b07a42"))
	# A chopping stump with the spare axe sunk in it.
	img.fill_rect(Rect2i(112, floor_y - 6, 7, 6), Color("8a5a34"))
	img.fill_rect(Rect2i(112, floor_y - 7, 7, 1), end_c)
	img.fill_rect(Rect2i(115, floor_y - 13, 1, 7), Color("a8703a"))
	img.fill_rect(Rect2i(113, floor_y - 9, 3, 2), Color("8b8fa3"))

	# Ferns and flowers spilling over the porch ends.
	for end_x: int in [1, W - 3]:
		for i in 10:
			Branch.leaf(img, end_x + rng.randi_range(-2, 2), floor_y - rng.randi_range(0, 5), moss if rng.randf() < 0.6 else moss_dk)
	return ImageTexture.create_from_image(img)
