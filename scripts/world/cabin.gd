class_name Cabin
extends Node2D
## Home: a grand log cabin in three-quarter view. A front gable with a deep
## porch, the long side wall receding into the trees, a great shingled roof
## with two lamplit dormers, and a towering stone chimney wrapped in ivy.
## Moss the cat keeps watch from the porch rail.
##
## Painted once at load; origin is the middle of the porch floor.

signal entered(door_x: float)

const W := 210
const H := 140
const FLOOR := H - 4               ## porch floor top, image space
const DOOR_X := -47.0              ## door centre, relative to origin
const CAT_SPOT := Vector2(-21, -24)
const SLANT := 0.1                 ## how much the side wall rises per pixel of depth
const GLOWS := [
	Vector2(-76, -37), Vector2(-20, -37),                     # porch windows
	Vector2(6, -50), Vector2(30, -52), Vector2(53, -54),      # side windows
	Vector2(2, -102), Vector2(31, -105),                      # dormers
	Vector2(-47, -96), Vector2(-59, -44),                     # attic, porch lantern
]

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
	for spot: Vector2 in GLOWS:
		_glows.append(_glow(spot, 14, Color("ffb85a")))
	_door_glow = _glow(Vector2(DOOR_X, -20), 26, Color("ffcf6b"))
	_door_glow.visible = false

	_smoke = Cabin.chimney_smoke()
	_smoke.position = Vector2(77, -141)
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
	shape.size = Vector2(14, 24)
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = Vector2(DOOR_X, -12)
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
	var p := body as Lumberjack
	if _home or p == null or not p.is_local:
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
		draw_rect(Rect2(DOOR_X - 6, -38, 13, 34), Color("ffd76a"))
		draw_rect(Rect2(DOOR_X - 6, -38, 3, 34), Color("6b3f22"))


static func chimney_smoke() -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.texture = Sprites.tex("puff")
	p.amount = 14
	p.lifetime = 4.5
	p.preprocess = 4.5
	p.direction = Vector2(0.3, -1)
	p.spread = 12.0
	p.initial_velocity_min = 6.0
	p.initial_velocity_max = 11.0
	p.gravity = Vector2(4, -2)
	p.scale_amount_min = 1.0
	p.scale_amount_max = 2.5
	p.color_initial_ramp = Fx.palette_ramp(["fff1cf", "e9d8bd", "d9c3a5"])
	var fade := Gradient.new()
	fade.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	fade.offsets = PackedFloat32Array([0.0, 0.45, 0.75])
	fade.colors = PackedColorArray([Color(1, 1, 1, 0.9), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0.22)])
	p.color_ramp = fade
	return p


# --- painting -------------------------------------------------------------------

const INK := Color("2b1a17")
const LOG_HI := Color("c48a4f")
const LOG := Color("9a6234")
const LOG_MID := Color("845230")
const LOG_DK := Color("5e3a22")
const END_C := Color("d9a36a")
const SHINGLE := [Color("b07a42"), Color("9a6834"), Color("a57038")]
const SHINGLE_HI := Color("d8a35e")
const SHINGLE_DK := Color("6b4424")
const TRIM := Color("e0b27a")
const MOSS := Color("8fae3c")
const MOSS_DK := Color("5d7f2a")
const STONE := [Color("9b9286"), Color("8b8378"), Color("a8a090")]
const STONE_HI := Color("c2b8a8")
const STONE_DK := Color("6b645c")
const GLASS := Color("ffd76a")
const GLASS_HI := Color("fff2b0")
const SHUTTER := Color("4f6d3a")
const FLOWERS := [Color("e8534a"), Color("f6c13d"), Color("fff1cf"), Color("ef7b2f"), Color("c58cf0")]

## Front face spans x 20..96; the side wall recedes from x 96 to 176.
const FRONT_L := 20
const CORNER := 96
const BACK := 176
const WALL_TOP := 66
const APEX := Vector2(58, 12)
const EAVE_R := Vector2(106, 74)
const EAVE_L := Vector2(10, 74)
const DEPTH := Vector2(80, -8)


static func _s(x: float) -> int:
	return int((x - CORNER) * SLANT)


static func bake() -> ImageTexture:
	var img := Image.create_empty(W, H, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1977

	_paint_side_wall(img, rng)
	_paint_roof(img, rng)
	_paint_chimney(img, rng)
	_paint_front(img, rng)
	_paint_porch(img, rng)
	_paint_dormers(img)
	_paint_details(img, rng)
	return ImageTexture.create_from_image(img)


static func _paint_side_wall(img: Image, rng: RandomNumberGenerator) -> void:
	# Stone plinth under the receding wall, then log courses following the slant.
	for x in range(CORNER, BACK):
		var s := _s(x)
		for y in range(FLOOR - s - 6, FLOOR + 4):
			var c: Color = STONE[(x / 5 + y / 3) % 3]
			if y % 3 == 0 or (x + (y / 3) * 2) % 6 == 0:
				c = STONE_DK
			Branch.put(img, x, y, c)
		for y in range(WALL_TOP - s, FLOOR - s - 6):
			var row := (y + s - WALL_TOP) % 4
			var c := LOG_HI if row == 0 else (LOG_DK if row == 3 else LOG_MID)
			Branch.put(img, x, y, c)
		if rng.randf() < 0.08:
			Branch.put(img, x, rng.randi_range(WALL_TOP - s + 2, FLOOR - s - 8), LOG_DK)
	# Side windows with shutters and flower boxes.
	for wx: int in [104, 128, 152]:
		var top := 84 - _s(wx)
		img.fill_rect(Rect2i(wx - 1, top - 1, 14, 16), INK)
		img.fill_rect(Rect2i(wx, top, 12, 14), GLASS)
		img.fill_rect(Rect2i(wx + 1, top + 1, 3, 3), GLASS_HI)
		img.fill_rect(Rect2i(wx + 5, top, 2, 14), INK)
		img.fill_rect(Rect2i(wx, top + 6, 12, 1), INK)
		img.fill_rect(Rect2i(wx - 4, top - 1, 3, 16), SHUTTER)
		img.fill_rect(Rect2i(wx + 13, top - 1, 3, 16), SHUTTER)
		Branch.put(img, wx - 3, top + 3, SHUTTER.darkened(0.3))
		Branch.put(img, wx + 14, top + 3, SHUTTER.darkened(0.3))
		img.fill_rect(Rect2i(wx - 2, top + 15, 16, 3), Color("8a5a34"))
		for i in 8:
			Branch.put(img, wx - 1 + i * 2, top + 14, FLOWERS[(i + wx) % FLOWERS.size()])
			Branch.put(img, wx + i * 2, top + 14, MOSS)


static func _paint_roof(img: Image, rng: RandomNumberGenerator) -> void:
	# The great roof plane: a parallelogram from the ridge down to the eave,
	# shingled in rows that follow the slope, mossy here and there.
	var slope := EAVE_R - APEX
	var rows := 22
	for ui in 160:
		var u := ui / 159.0
		for vi in 220:
			var v := vi / 219.0
			var p := (APEX + slope * u + DEPTH * v).round()
			var row := int(u * rows)
			var col := int(v * 30.0 + (row % 2) * 0.5)
			var c: Color = SHINGLE[(col + row) % 3]
			var within := fmod(u * rows, 1.0)
			if within > 0.78:
				c = SHINGLE_DK
			elif within < 0.18:
				c = SHINGLE_HI
			if fmod(v * 30.0 + (row % 2) * 0.5, 1.0) < 0.06:
				c = SHINGLE_DK
			Branch.put(img, int(p.x), int(p.y), c)
	for i in 70:
		var p := (APEX + slope * rng.randf_range(0.15, 0.95) + DEPTH * rng.randf()).round()
		Branch.put(img, int(p.x), int(p.y), MOSS)
		Branch.put(img, int(p.x) + 1, int(p.y), MOSS_DK)
	# Ridge cap and the back edge of the roof.
	for vi in 82:
		var p := (APEX + DEPTH * (vi / 81.0)).round()
		img.fill_rect(Rect2i(int(p.x) - 1, int(p.y) - 1, 3, 2), SHINGLE_DK)
		Branch.put(img, int(p.x), int(p.y) - 2, INK)
	for ui in 90:
		var p := (APEX + DEPTH + slope * (ui / 89.0)).round()
		Branch.put(img, int(p.x), int(p.y), INK)
		Branch.put(img, int(p.x) - 1, int(p.y), SHINGLE_DK)
	# Eave fascia along the bottom of the roof plane.
	for vi in 82:
		var p := (EAVE_R + DEPTH * (vi / 81.0)).round()
		img.fill_rect(Rect2i(int(p.x), int(p.y), 2, 3), TRIM)
		Branch.put(img, int(p.x), int(p.y) + 3, INK)


static func _paint_chimney(img: Image, rng: RandomNumberGenerator) -> void:
	var x0 := 172
	for y in range(4, FLOOR + 4):
		for x in range(x0, x0 + 18):
			var course := y / 4
			var c: Color = STONE[(x / 6 + course) % 3]
			if y % 4 == 0 or (x + (course % 2) * 3) % 6 == 0:
				c = STONE_DK
			elif (x + y) % 9 == 0:
				c = STONE_HI
			Branch.put(img, x, y, c)
		Branch.put(img, x0, y, STONE_HI)
		Branch.put(img, x0 - 1, y, INK)
		Branch.put(img, x0 + 18, y, INK)
	img.fill_rect(Rect2i(x0 - 2, 3, 22, 3), STONE_DK)
	img.fill_rect(Rect2i(x0 - 2, 3, 22, 1), STONE_HI)
	for px: int in [x0 + 3, x0 + 11]:  # chimney pots
		img.fill_rect(Rect2i(px, 0, 4, 3), Color("8a4a2a"))
		Branch.put(img, px, 0, Color("b0603a"))
	# Ivy climbing the chimney.
	var ix := x0 + 2
	for y in range(FLOOR, 40, -1):
		ix = clampi(ix + rng.randi_range(-1, 1), x0 + 1, x0 + 16)
		Branch.put(img, ix, y, MOSS_DK)
		if rng.randf() < 0.45:
			Branch.leaf(img, ix + rng.randi_range(-2, 1), y, MOSS if rng.randf() < 0.6 else MOSS_DK)


static func _paint_front(img: Image, rng: RandomNumberGenerator) -> void:
	# Log courses on the front face, with round ends stacked at the corner.
	for y in range(WALL_TOP, FLOOR):
		var row := (y - WALL_TOP) % 4
		img.fill_rect(Rect2i(FRONT_L, y, CORNER - FRONT_L, 1), LOG_HI if row == 0 else (LOG_DK if row == 3 else LOG))
	for y in range(WALL_TOP, FLOOR, 4):
		for cx: int in [FRONT_L - 3, CORNER - 1]:
			img.fill_rect(Rect2i(cx, y, 4, 4), END_C)
			Branch.put(img, cx + 1, y + 1, LOG_DK)
			Branch.put(img, cx + 2, y + 2, LOG)
			Branch.put(img, cx + 3, y + 3, LOG_DK)
		for i in 2:
			Branch.put(img, rng.randi_range(FRONT_L + 2, CORNER - 3), y + 2, LOG_DK)
	# Gable: vertical boards under the roof edge, a round attic window.
	for y in range(int(APEX.y) + 4, WALL_TOP):
		var half := int((y - APEX.y) * (APEX.x - EAVE_L.x) / (EAVE_L.y - APEX.y)) - 5
		for x in range(int(APEX.x) - half, int(APEX.x) + half + 1):
			Branch.put(img, x, y, LOG_DK if (x - int(APEX.x)) % 4 == 0 else LOG)
	for y in range(-6, 7):
		for x in range(-6, 7):
			var d := Vector2(x, y).length()
			if d < 6.5:
				Branch.put(img, int(APEX.x) + x, 44 + y, INK if d > 5.2 else (GLASS_HI if x + y < -3 else GLASS))
	img.fill_rect(Rect2i(int(APEX.x), 39, 1, 11), INK)
	img.fill_rect(Rect2i(int(APEX.x) - 5, 44, 11, 1), INK)
	# Thick bargeboards along both gable slopes: the roof's front edge.
	for t in 100:
		var k := t / 99.0
		for side: Vector2 in [EAVE_L, EAVE_R]:
			var p := APEX.lerp(side, k).round()
			img.fill_rect(Rect2i(int(p.x) - 1, int(p.y), 3, 4), TRIM)
			Branch.put(img, int(p.x), int(p.y) + 4, LOG_DK)
			Branch.put(img, int(p.x), int(p.y) - 1, INK)
	img.fill_rect(Rect2i(int(APEX.x) - 2, int(APEX.y) - 2, 5, 3), TRIM)


static func _paint_porch(img: Image, rng: RandomNumberGenerator) -> void:
	# Porch windows and the front door.
	for wx: int in [24, 78]:
		img.fill_rect(Rect2i(wx - 1, 95, 16, 16), INK)
		img.fill_rect(Rect2i(wx, 96, 14, 14), GLASS)
		img.fill_rect(Rect2i(wx + 1, 97, 3, 3), GLASS_HI)
		img.fill_rect(Rect2i(wx + 6, 96, 2, 14), INK)
		img.fill_rect(Rect2i(wx, 102, 14, 1), INK)
	img.fill_rect(Rect2i(50, 98, 17, FLOOR - 98), INK)
	img.fill_rect(Rect2i(51, 100, 15, FLOOR - 100), Color("6b3f22"))
	img.fill_rect(Rect2i(53, 99, 11, 1), Color("6b3f22"))
	for x: int in [54, 58, 62]:
		img.fill_rect(Rect2i(x, 100, 1, FLOOR - 100), Color("4a2a16"))
	img.fill_rect(Rect2i(54, 103, 9, 5), INK)
	img.fill_rect(Rect2i(55, 104, 7, 3), GLASS)
	Branch.put(img, 63, 120, GLASS)
	# Porch roof: a shingled lean-to across the front, its top just visible.
	for y in range(84, 92):
		for x in range(2, 104):
			var c: Color = SHINGLE[(x / 4 + y) % 3]
			if y == 84:
				c = SHINGLE_HI
			elif y >= 90:
				c = LOG_DK if y == 90 else INK
			elif (x + y * 3) % 7 == 0:
				c = SHINGLE_DK
			Branch.put(img, x, y, c)
	for x in range(2, 104, 9):
		Branch.put(img, x + rng.randi_range(0, 4), 85, MOSS)
	# Posts, railings either side of the steps, and the floor.
	for post: int in [5, 34, 70, 98]:
		img.fill_rect(Rect2i(post, 92, 3, FLOOR - 92), Color("8a5a34"))
		img.fill_rect(Rect2i(post, 92, 1, FLOOR - 92), LOG_HI)
		img.fill_rect(Rect2i(post + 2, 92, 1, FLOOR - 92), LOG_DK)
	for seg: Vector2i in [Vector2i(4, 48), Vector2i(68, 100)]:
		img.fill_rect(Rect2i(seg.x, 116, seg.y - seg.x, 2), Color("8a5a34"))
		img.fill_rect(Rect2i(seg.x, 116, seg.y - seg.x, 1), LOG_HI)
		for x in range(seg.x + 1, seg.y, 3):
			img.fill_rect(Rect2i(x, 118, 1, FLOOR - 118), LOG_DK)
	img.fill_rect(Rect2i(0, FLOOR, CORNER + 4, 4), LOG)
	img.fill_rect(Rect2i(0, FLOOR, CORNER + 4, 1), LOG_HI)
	for x in range(3, CORNER + 4, 6):
		img.fill_rect(Rect2i(x, FLOOR + 1, 1, 3), LOG_DK)
	# Lantern on the porch beam by the door.
	img.fill_rect(Rect2i(46, 92, 1, 3), INK)
	img.fill_rect(Rect2i(44, 95, 5, 7), INK)
	img.fill_rect(Rect2i(45, 96, 3, 5), GLASS)


static func _paint_dormers(img: Image) -> void:
	for c: Vector2 in [Vector2(107, 38), Vector2(136, 35)]:
		var x0 := int(c.x) - 8
		var y0 := int(c.y) - 6
		img.fill_rect(Rect2i(x0, y0, 17, 14), LOG_MID)
		for y in range(y0, y0 + 14, 3):
			img.fill_rect(Rect2i(x0, y, 17, 1), LOG_DK)
		img.fill_rect(Rect2i(x0 + 4, y0 + 3, 9, 8), INK)
		img.fill_rect(Rect2i(x0 + 5, y0 + 4, 7, 6), GLASS)
		img.fill_rect(Rect2i(x0 + 8, y0 + 4, 1, 6), INK)
		Branch.put(img, x0 + 6, y0 + 5, GLASS_HI)
		for k in 11:  # its own little gable roof
			img.fill_rect(Rect2i(x0 - 2 + k, y0 - 1 - k / 2, 21 - k * 2, 1), SHINGLE[k % 3] if k > 0 else SHINGLE_DK)
		for k in 11:
			Branch.put(img, x0 - 2 + k, y0 - 1 - k / 2, TRIM)
			Branch.put(img, x0 + 18 - k, y0 - 1 - k / 2, TRIM)


static func _paint_details(img: Image, rng: RandomNumberGenerator) -> void:
	# Weathervane: a little iron rooster on the ridge.
	var r := (APEX + DEPTH * 0.5).round()
	img.fill_rect(Rect2i(int(r.x), int(r.y) - 9, 1, 8), INK)
	img.fill_rect(Rect2i(int(r.x) - 2, int(r.y) - 12, 5, 3), INK)
	Branch.put(img, int(r.x) + 3, int(r.y) - 13, INK)
	Branch.put(img, int(r.x) - 3, int(r.y) - 11, INK)
	# Firewood stacked against the side wall by the chimney.
	for row in 5:
		for i in 3:
			var lx := 156 + i * 5 + (row % 2) * 2
			var ly := FLOOR - _s(lx) - 10 - row * 4
			img.fill_rect(Rect2i(lx, ly, 4, 4), END_C)
			Branch.put(img, lx + 1, ly + 1, LOG_DK)
			Branch.put(img, lx + 2, ly + 2, Color("b07a42"))
	# A rocking chair on the porch, and hanging flower baskets.
	img.fill_rect(Rect2i(12, 112, 2, 22), LOG_DK)
	img.fill_rect(Rect2i(12, 124, 10, 2), LOG_DK)
	img.fill_rect(Rect2i(20, 124, 2, 10), LOG_DK)
	img.fill_rect(Rect2i(10, 134, 14, 1), LOG_DK)
	for bx: int in [20, 86]:
		img.fill_rect(Rect2i(bx, 92, 1, 4), INK)
		img.fill_rect(Rect2i(bx - 3, 96, 7, 3), Color("8a5a34"))
		for k in 7:
			Branch.put(img, bx - 3 + k, 95, FLOWERS[k % FLOWERS.size()] if k % 2 == 0 else MOSS)
			if k % 2 == 1:
				Branch.put(img, bx - 3 + k, 99 + (k % 3), MOSS_DK)
	# Steps down from the porch, ferns and flowers along the plinth.
	for i in 2:
		img.fill_rect(Rect2i(0, FLOOR - 3 + i * 3, 6 - i * 3, 1), LOG_HI)
	for i in 26:
		var fx := rng.randi_range(CORNER, BACK + 18)
		Branch.leaf(img, fx, FLOOR + 1 - _s(fx) - rng.randi_range(0, 4), MOSS if rng.randf() < 0.6 else MOSS_DK)
	for i in 10:
		var fx := rng.randi_range(CORNER, BACK)
		Branch.put(img, fx, FLOOR - 2 - _s(fx) - rng.randi_range(0, 3), FLOWERS[rng.randi() % FLOWERS.size()])
