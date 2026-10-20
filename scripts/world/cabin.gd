class_name Cabin
extends Node2D
## Home: a snug log cabin of dark oak in three-quarter view, the way they
## build them up north. A turf roof green with grass and wildflowers (a
## birch sapling has taken root up there), lamplit windows with flower
## boxes, a covered porch with a bench where Moss the cat keeps watch, a
## fieldstone chimney breathing smoke, and the woodpile and chopping block
## of a lumberjack who is finally home.
##
## Painted once at load; origin is the middle of the porch floor (the
## painting's bottom edge is the ground).

signal entered(door_x: float)

const W := 184
const H := 128
const FLOOR := H - 4               ## porch floor top, image space
const DOOR_X := -33.0              ## door centre, relative to origin
## Where Moss sits (the bottom middle of her), on the porch bench.
const CAT_SPOT := Vector2(-64, -12)
## The top of the chimney, where the smoke leaves it.
const SMOKE := Vector2(60, -120)
const SLANT := 0.1                 ## how much the side wall rises per pixel of depth
const GLOWS := [
	Vector2(-58, -20), Vector2(-8, -20),      # front windows
	Vector2(32, -30),                         # side window
	Vector2(-33, -78),                        # gable window
	Vector2(-16, -28),                        # porch lantern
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
	_door_glow = _glow(Vector2(DOOR_X, -16), 26, Color("ffcf6b"))
	_door_glow.visible = false

	_smoke = Cabin.chimney_smoke()
	_smoke.position = SMOKE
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
		# The door swung open: firelight in the doorway, the door edge-on.
		draw_rect(Rect2(DOOR_X - 6, -27, 13, 23), Color("ffd76a"))
		draw_rect(Rect2(DOOR_X - 4, -29, 9, 2), Color("ffd76a"))
		draw_rect(Rect2(DOOR_X - 6, -27, 2, 23), Color("3d2618"))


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

const INK := Color("21150f")
## Dark oak: each log lit along its top, in shadow underneath, chinked dark.
const LOG_HI := Color("7a5238")
const LOG := Color("5c3c29")
const LOG_MID := Color("4c3121")
const LOG_DK := Color("2e1d14")
const END_C := Color("a0754d")
const END_RING := Color("75512f")
const PLANK := Color("4a3022")
const PLANK_HI := Color("634130")
## The turf roof.
const TURF := Color("466a28")
const TURF_HI := Color("5f8a33")
const TURF_LIT := Color("7ea443")
const TURF_DK := Color("2e4a1c")
const BIRCH := Color("ece5d2")
const BIRCH_DK := Color("4a423a")
const FLOWERS := [Color("f2ecd8"), Color("f6c13d"), Color("b48ae0"), Color("e88aa0"), Color("ef7b2f")]
const MOSS := Color("6f8f2e")
const MOSS_DK := Color("4f6d24")
const STONE := [Color("7d7a74"), Color("6c6964"), Color("8f8a80"), Color("857a6c")]
const STONE_HI := Color("aaa396")
const STONE_DK := Color("45423e")
const GLASS := Color("ffc65a")
const GLASS_HI := Color("fff0b0")
const GLASS_DK := Color("e89a3a")
const SHUTTER := Color("3f5a37")
const SHUTTER_HI := Color("56744a")
const DOOR := Color("3d2618")
const DOOR_HI := Color("57382a")
const IRON := Color("1b1614")

## The front (gable) face spans x FRONT_L..CORNER; the side wall recedes from
## CORNER to BACK, rising SLANT px per px.
const FRONT_L := 18
const CORNER := 100
const BACK := 160
const WALL_TOP := 74
## The roof's front edge: the ridge, and the eaves either side.
const APEX := Vector2(59, 30)
const EAVE_L := Vector2(6, 70)
const EAVE_R := Vector2(112, 70)
## How the roof runs back from its front edge to the far gable.
const DEPTH := Vector2(60, -6)
const CHIMNEY_X := 144
const CHIMNEY_W := 16


static func _s(x: float) -> int:
	return int((x - CORNER) * SLANT)


static func bake() -> ImageTexture:
	return ImageTexture.create_from_image(paint())


static func paint() -> Image:
	var img := Image.create_empty(W, H, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1977
	_paint_side_wall(img, rng)
	_paint_woodpile(img, rng)
	_paint_roof(img, rng)
	_paint_chimney(img, rng)
	_paint_front(img, rng)
	_paint_gable_edge(img, rng)
	_paint_porch(img, rng)
	_paint_yard(img, rng)
	return img


## A horizontal log course at row r (0 at the top of the log): lit top,
## body, shadow, then the dark chinking.
static func _log_c(r: int, rng: RandomNumberGenerator) -> Color:
	match r:
		0:
			return LOG_HI
		1:
			return LOG if rng.randf() > 0.08 else LOG_HI
		2:
			return LOG_MID
	return LOG_DK


static func _window(img: Image, x: int, y: int, w: int, h: int) -> void:
	# A deep frame, four warm panes, a candle-bright corner, a sill.
	img.fill_rect(Rect2i(x - 1, y - 1, w + 2, h + 2), INK)
	img.fill_rect(Rect2i(x, y, w, h), GLASS)
	img.fill_rect(Rect2i(x, y + h - 3, w, 3), GLASS_DK)
	img.fill_rect(Rect2i(x + 1, y + 1, 2, 2), GLASS_HI)
	img.fill_rect(Rect2i(x + w / 2, y, 1, h), INK)
	img.fill_rect(Rect2i(x, y + h / 2, w, 1), INK)
	img.fill_rect(Rect2i(x - 2, y + h + 1, w + 4, 2), PLANK_HI)
	img.fill_rect(Rect2i(x - 2, y + h + 2, w + 4, 1), LOG_DK)


static func _shutters(img: Image, x: int, y: int, w: int, h: int) -> void:
	for sx: int in [x - 5, x + w + 1]:
		img.fill_rect(Rect2i(sx, y - 1, 4, h + 2), SHUTTER)
		img.fill_rect(Rect2i(sx, y - 1, 1, h + 2), SHUTTER_HI)
		for k in range(y + 1, y + h, 3):
			img.fill_rect(Rect2i(sx + 1, k, 3, 1), SHUTTER.darkened(0.3))


static func _flower_box(img: Image, x: int, y: int, w: int, rng: RandomNumberGenerator) -> void:
	img.fill_rect(Rect2i(x, y, w, 3), PLANK_HI)
	img.fill_rect(Rect2i(x, y + 2, w, 1), LOG_DK)
	for i in range(0, w, 2):
		Branch.put(img, x + i, y - 1, MOSS if i % 4 == 0 else MOSS_DK)
		if rng.randf() < 0.7:
			Branch.put(img, x + i + (1 if i % 4 else 0), y - 2, FLOWERS[rng.randi() % FLOWERS.size()])
	for i in range(1, w, 4):
		Branch.put(img, x + i, y + 3, MOSS_DK)


static func _paint_side_wall(img: Image, rng: RandomNumberGenerator) -> void:
	# Log courses following the slant, on a low plinth of fieldstone.
	for x in range(CORNER, BACK):
		var s := _s(x)
		for y in range(WALL_TOP - s, FLOOR - s - 4):
			Branch.put(img, x, y, _log_c((y + s - WALL_TOP) % 4, rng))
		for y in range(FLOOR - s - 4, H - s):
			var c: Color = STONE[(x / 4 + y / 3) % 4]
			if y % 3 == 0 or (x + (y / 3) * 2) % 5 == 0:
				c = STONE_DK
			Branch.put(img, x, y, c)
	# Log ends where the back wall meets it.
	for y in range(WALL_TOP - _s(BACK), FLOOR - _s(BACK) - 4, 4):
		_log_end(img, BACK - 2, y)
	# One window, shuttered, with a box of flowers.
	var wx := 118
	var top := 92 - _s(wx)
	_window(img, wx, top, 13, 14)
	_shutters(img, wx, top, 13, 14)
	_flower_box(img, wx - 2, top + 17, 17, rng)
	# Moss creeping up from the plinth.
	for i in 40:
		var mx := rng.randi_range(CORNER + 1, BACK - 2)
		Branch.put(img, mx, FLOOR - _s(mx) - 4 - rng.randi_range(0, 5), MOSS if rng.randf() < 0.5 else MOSS_DK)


static func _log_end(img: Image, x: int, y: int) -> void:
	# A sawn log end: pale wood, a ring, the heart, a dark rim.
	img.fill_rect(Rect2i(x, y, 5, 4), END_C)
	Branch.put(img, x, y, LOG_DK)
	Branch.put(img, x + 4, y, LOG_DK)
	Branch.put(img, x, y + 3, LOG_DK)
	Branch.put(img, x + 4, y + 3, LOG_DK)
	Branch.put(img, x + 1, y + 1, END_RING)
	Branch.put(img, x + 3, y + 2, END_RING)
	Branch.put(img, x + 2, y + 1, LOG_DK)


static func _paint_woodpile(img: Image, rng: RandomNumberGenerator) -> void:
	# Split firewood stacked against the side wall under the eave.
	for row in 6:
		for i in 3:
			var lx := 134 + i * 3 + (row % 2) * 2 - (1 if row > 3 else 0)
			var ly := FLOOR - _s(lx) - 6 - row * 3
			img.fill_rect(Rect2i(lx, ly, 3, 3), END_C if (i + row) % 3 else Color("b88a5c"))
			Branch.put(img, lx + 1, ly + 1, END_RING)
			Branch.put(img, lx + 2, ly + 2, LOG_DK)
	img.fill_rect(Rect2i(132, FLOOR - _s(132) - 4, 14, 1), LOG_DK)


static func _paint_roof(img: Image, rng: RandomNumberGenerator) -> void:
	# The turf: a living roof plane from the ridge down to the eave, in
	# clumps of grass lit from the upper left, darker toward the eave,
	# flecked with flowers.
	var slope := EAVE_R - APEX
	var clumps: Array = []
	for i in 70:
		clumps.append([Vector2(rng.randf(), rng.randf()), rng.randf_range(0.03, 0.08), rng.randf() < 0.5])
	for ui in 170:
		var u := ui / 169.0
		for vi in 200:
			var v := vi / 199.0
			var p := (APEX + slope * u + DEPTH * v).round()
			var c := TURF
			for cl: Array in clumps:
				var d := Vector2((u - (cl[0] as Vector2).x) * 1.6, v - (cl[0] as Vector2).y).length()
				if d < float(cl[1]):
					# Each clump lit on its upper side, shaded under.
					var top := u < (cl[0] as Vector2).x
					c = (TURF_HI if top else TURF) if cl[2] else (TURF if top else TURF_DK)
					break
			if u > 0.85 and rng.randf() < (u - 0.85) * 4.0:
				c = TURF_DK
			if u < 0.05 or (u < 0.12 and rng.randf() < 0.35):
				c = TURF_LIT
			Branch.put(img, int(p.x), int(p.y), c)
	# Blades standing up off the turf, flowers.
	for i in 120:
		var p := (APEX + slope * rng.randf_range(0.05, 0.95) + DEPTH * rng.randf()).round()
		Branch.put(img, int(p.x), int(p.y) - 1, TURF_HI if rng.randf() < 0.6 else TURF_LIT)
	for i in 30:
		var p := (APEX + slope * rng.randf_range(0.1, 0.9) + DEPTH * rng.randf_range(0.05, 0.95)).round()
		Branch.put(img, int(p.x), int(p.y) - 1, FLOWERS[rng.randi() % FLOWERS.size()])
	# A birch sapling that has taken root up there.
	var sap := (APEX + slope * 0.24 + DEPTH * 0.72).round()
	var sx := int(sap.x)
	var sy := int(sap.y)
	img.fill_rect(Rect2i(sx, sy - 12, 1, 12), BIRCH)
	Branch.put(img, sx, sy - 5, BIRCH_DK)
	Branch.put(img, sx, sy - 9, BIRCH_DK)
	Branch.put(img, sx + 1, sy - 8, BIRCH)
	Branch.put(img, sx + 2, sy - 9, BIRCH)
	for k in 26:
		var a := rng.randf() * TAU
		var r := rng.randf() * 5.0
		var lx := sx + int(cos(a) * r * 1.2)
		var ly := sy - 14 + int(sin(a) * r * 0.9)
		Branch.put(img, lx, ly, TURF_LIT if sin(a) < -0.2 else (TURF_HI if k % 3 else Color("c3cf5a")))
	# The ridge, the back edge, and the eave log holding the turf on, with
	# grass spilling over it.
	for vi in 62:
		var p := (APEX + DEPTH * (vi / 61.0)).round()
		Branch.put(img, int(p.x), int(p.y) - 1, TURF_LIT)
		Branch.put(img, int(p.x), int(p.y) - 2, INK)
	for ui in 90:
		var p := (APEX + DEPTH + slope * (ui / 89.0)).round()
		Branch.put(img, int(p.x), int(p.y), INK)
	for vi in 62:
		var p := (EAVE_R + DEPTH * (vi / 61.0)).round()
		img.fill_rect(Rect2i(int(p.x), int(p.y), 1, 3), LOG if vi % 5 else END_C)
		Branch.put(img, int(p.x), int(p.y) + 3, INK)
		if rng.randf() < 0.55:
			for d in rng.randi_range(1, 4):
				Branch.put(img, int(p.x), int(p.y) + d, TURF_DK if d > 1 else TURF)


static func _paint_chimney(img: Image, rng: RandomNumberGenerator) -> void:
	# Fieldstone: rounded stones of every size and a little colour, set in
	# dark mortar, rising from the ground past the eave, broader at the foot.
	var x0 := CHIMNEY_X
	var top := 12
	var foot := H - _s(x0 + CHIMNEY_W)
	var y := foot
	while y > top:
		var hgt := rng.randi_range(3, 5)
		var wide := _chimney_wide(y, foot)
		var x := x0 - wide + rng.randi_range(-1, 1)
		var right := x0 + CHIMNEY_W + wide
		img.fill_rect(Rect2i(x0 - wide, y - hgt, CHIMNEY_W + wide * 2, hgt), STONE_DK)
		while x < right:
			var wid := mini(rng.randi_range(4, 8), right - x)
			_stone(img, Rect2i(x, y - hgt, wid, hgt), rng)
			x += wid
		y -= hgt
	# Its shadowed edges, the cap, the flue.
	for yy in range(top, foot):
		var wide := _chimney_wide(yy, foot)
		Branch.put(img, x0 - wide - 1, yy, INK)
		Branch.put(img, x0 + CHIMNEY_W + wide, yy, INK)
	img.fill_rect(Rect2i(x0 - 2, top - 3, CHIMNEY_W + 4, 3), STONE_DK)
	img.fill_rect(Rect2i(x0 - 2, top - 3, CHIMNEY_W + 4, 1), STONE_HI)
	img.fill_rect(Rect2i(x0 + 3, top - 6, CHIMNEY_W - 6, 3), INK)
	img.fill_rect(Rect2i(x0 + 4, top - 5, CHIMNEY_W - 8, 2), Color("5a3a2a"))
	# Ivy climbing it.
	var ix := x0 + 3
	for yy in range(foot - 1, 50, -1):
		ix = clampi(ix + rng.randi_range(-1, 1), x0 + 1, x0 + CHIMNEY_W - 2)
		Branch.put(img, ix, yy, MOSS_DK)
		if rng.randf() < 0.4:
			Branch.leaf(img, ix + rng.randi_range(-2, 1), yy, MOSS if rng.randf() < 0.6 else MOSS_DK)


## The chimney's breadth beyond its stack at height y: the firebox at the
## foot, stepping in at the shoulders.
static func _chimney_wide(y: int, foot: int) -> int:
	if y > foot - 34:
		return 4
	return 2 if y > foot - 40 else 0


## One rounded stone in a mortar course: corners knocked off, lit at its
## top left, shaded at its bottom right.
static func _stone(img: Image, r: Rect2i, rng: RandomNumberGenerator) -> void:
	var c: Color = STONE[rng.randi() % STONE.size()].lerp(Color("8a7a66") if rng.randf() < 0.3 else Color("6f7a86"), rng.randf_range(0.0, 0.25))
	for yy in range(r.position.y, r.end.y - 1):
		for xx in range(r.position.x, r.end.x - 1):
			var corner := (xx == r.position.x or xx == r.end.x - 2) and (yy == r.position.y or yy == r.end.y - 2)
			if corner and r.size.x > 3:
				continue
			var col := c
			if yy == r.position.y or xx == r.position.x:
				col = c.lightened(0.18)
			elif yy == r.end.y - 2 or xx == r.end.x - 2:
				col = c.darkened(0.18)
			Branch.put(img, xx, yy, col)
	if rng.randf() < 0.2:
		Branch.put(img, r.position.x + 1, r.end.y - 2, MOSS)


static func _paint_front(img: Image, rng: RandomNumberGenerator) -> void:
	# Log courses across the gable end.
	for y in range(WALL_TOP, FLOOR):
		for x in range(FRONT_L, CORNER):
			Branch.put(img, x, y, _log_c((y - WALL_TOP) % 4, rng))
	# Knots and checks in the oak.
	for i in 30:
		var kx := rng.randi_range(FRONT_L + 2, CORNER - 3)
		var ky := WALL_TOP + rng.randi_range(0, (FLOOR - WALL_TOP) / 4 - 1) * 4 + 1
		Branch.put(img, kx, ky, LOG_DK)
		if rng.randf() < 0.4:
			Branch.put(img, kx + 1, ky, LOG_MID)
	# Saddle-notched corners: the log ends stacked out past each side.
	for y in range(WALL_TOP, FLOOR, 4):
		_log_end(img, FRONT_L - 4, y)
		_log_end(img, CORNER - 1, y)
	# The gable: upright planks under the roof, a round window with a cross.
	for y in range(int(APEX.y) + 4, WALL_TOP):
		var half := int((y - APEX.y) * (APEX.x - EAVE_L.x) / (EAVE_L.y - APEX.y)) - 4
		for x in range(int(APEX.x) - half, int(APEX.x) + half + 1):
			var c := PLANK if (x - int(APEX.x)) % 5 != 0 else LOG_DK
			if (x - int(APEX.x)) % 5 == 1:
				c = PLANK_HI
			Branch.put(img, x, y, c)
	img.fill_rect(Rect2i(int(APEX.x) - 30, WALL_TOP - 2, 61, 2), LOG_DK)
	var gw := Vector2(APEX.x, 50)
	for yy in range(-6, 7):
		for xx in range(-6, 7):
			var d := Vector2(xx, yy).length()
			if d < 6.5:
				var c := INK if d > 5.0 else (GLASS_HI if xx + yy < -3 else GLASS)
				Branch.put(img, int(gw.x) + xx, int(gw.y) + yy, c)
	img.fill_rect(Rect2i(int(gw.x), int(gw.y) - 5, 1, 11), INK)
	img.fill_rect(Rect2i(int(gw.x) - 5, int(gw.y), 11, 1), INK)


## The front edge of the roof: a broad bargeboard, the birch bark under the
## turf, and the turf itself hanging over in tufts.
static func _paint_gable_edge(img: Image, rng: RandomNumberGenerator) -> void:
	for t in 120:
		var k := t / 119.0
		for side: Vector2 in [EAVE_L, EAVE_R]:
			var p := APEX.lerp(side, k).round()
			var x := int(p.x)
			var y := int(p.y)
			Branch.put(img, x, y - 4, TURF_HI)
			Branch.put(img, x, y - 3, TURF)
			Branch.put(img, x, y - 2, TURF_DK)
			Branch.put(img, x, y - 1, BIRCH if t % 7 else BIRCH_DK)
			img.fill_rect(Rect2i(x - 1, y, 3, 3), PLANK_HI)
			Branch.put(img, x, y + 3, LOG_DK)
			if rng.randf() < 0.2:
				Branch.put(img, x, y - 5, TURF_LIT)
	# Grass spilling off the eaves at both ends, the crossed boards at the peak.
	for side: Vector2 in [EAVE_L, EAVE_R]:
		for k in 7:
			var hx := int(side.x) + (k - 3)
			for d in rng.randi_range(1, 5):
				Branch.put(img, hx, int(side.y) - 1 + d, TURF if d < 3 else TURF_DK)
	for k in 6:
		Branch.put(img, int(APEX.x) - 3 + k, int(APEX.y) - 6 + k, PLANK_HI)
		Branch.put(img, int(APEX.x) + 3 - k, int(APEX.y) - 6 + k, PLANK_HI)


static func _paint_porch(img: Image, rng: RandomNumberGenerator) -> void:
	# Two windows either side of the door, shuttered, with flower boxes.
	for wx: int in [27, 77]:
		_window(img, wx, 101, 14, 13)
		_shutters(img, wx, 101, 14, 13)
		_flower_box(img, wx - 2, 117, 18, rng)
	# The door: heavy oak planks under a rounded head, iron strap hinges, a
	# latch, and firelight under it.
	var dx := int(APEX.x) - 7
	img.fill_rect(Rect2i(dx - 1, 99, 16, FLOOR - 99), INK)
	img.fill_rect(Rect2i(dx, 101, 14, FLOOR - 101), DOOR)
	img.fill_rect(Rect2i(dx + 2, 100, 10, 1), DOOR)
	for x in range(dx + 1, dx + 14, 4):
		img.fill_rect(Rect2i(x, 101, 1, FLOOR - 101), DOOR_HI)
	for hy: int in [104, 116]:
		img.fill_rect(Rect2i(dx, hy, 10, 2), IRON)
		Branch.put(img, dx + 9, hy + 2, IRON)
	img.fill_rect(Rect2i(dx + 11, 111, 2, 3), IRON)
	Branch.put(img, dx + 12, 111, Color("8a8f9a"))
	img.fill_rect(Rect2i(dx + 1, FLOOR - 1, 12, 1), GLASS_DK)
	# The porch roof: a lean-to of turf on a beam, across the front.
	for x in range(6, 110):
		Branch.put(img, x, 88, TURF_HI if (x * 7) % 5 else TURF_LIT)
		Branch.put(img, x, 89, TURF)
		Branch.put(img, x, 90, TURF_DK if x % 3 else TURF)
		Branch.put(img, x, 91, BIRCH if x % 9 else BIRCH_DK)
		img.fill_rect(Rect2i(x, 92, 1, 3), PLANK_HI if x % 11 else LOG_MID)
		Branch.put(img, x, 95, INK)
		if rng.randf() < 0.3:
			for d in rng.randi_range(1, 3):
				Branch.put(img, x, 91 + d, TURF_DK)
		if rng.randf() < 0.12:
			Branch.put(img, x, 87, FLOWERS[rng.randi() % FLOWERS.size()])
	# Rough log posts at its corners, the plank floor, two steps.
	for post: int in [8, 106]:
		img.fill_rect(Rect2i(post, 96, 4, FLOOR - 96), LOG)
		img.fill_rect(Rect2i(post, 96, 1, FLOOR - 96), LOG_HI)
		img.fill_rect(Rect2i(post + 3, 96, 1, FLOOR - 96), LOG_DK)
	img.fill_rect(Rect2i(4, FLOOR, CORNER + 10, 4), PLANK_HI)
	img.fill_rect(Rect2i(4, FLOOR + 3, CORNER + 10, 1), LOG_DK)
	for x in range(6, CORNER + 14, 7):
		img.fill_rect(Rect2i(x, FLOOR, 1, 3), LOG_DK)
	img.fill_rect(Rect2i(0, FLOOR + 1, 5, 1), PLANK_HI)
	img.fill_rect(Rect2i(0, FLOOR + 2, 4, 2), PLANK)
	# A lantern on the beam right of the door.
	var lx := int(APEX.x) + 15
	img.fill_rect(Rect2i(lx + 1, 95, 1, 2), IRON)
	img.fill_rect(Rect2i(lx - 1, 97, 5, 6), IRON)
	img.fill_rect(Rect2i(lx, 98, 3, 4), GLASS)
	Branch.put(img, lx + 1, 98, GLASS_HI)
	img.fill_rect(Rect2i(lx - 1, 103, 5, 1), IRON)
	# The bench Moss sits on, left of the door.
	img.fill_rect(Rect2i(16, 116, 18, 2), PLANK_HI)
	img.fill_rect(Rect2i(16, 117, 18, 1), LOG_DK)
	for bx: int in [17, 31]:
		img.fill_rect(Rect2i(bx, 118, 2, FLOOR - 118), LOG_MID)
	# A wreath of dried flowers on the door.
	for a in 12:
		var ang := a * TAU / 12.0
		var p := Vector2(dx + 7, 108) + Vector2(cos(ang), sin(ang)) * 3.0
		Branch.put(img, int(p.x), int(p.y), MOSS if a % 3 else FLOWERS[a % FLOWERS.size()])


static func _paint_yard(img: Image, rng: RandomNumberGenerator) -> void:
	# The chopping block with the axe in it, by the corner.
	var cx := 112
	img.fill_rect(Rect2i(cx, H - 8, 10, 8), LOG)
	img.fill_rect(Rect2i(cx, H - 8, 10, 2), END_C)
	img.fill_rect(Rect2i(cx, H - 8, 1, 8), LOG_HI)
	img.fill_rect(Rect2i(cx + 9, H - 6, 1, 6), LOG_DK)
	Branch.put(img, cx + 3, H - 7, END_RING)
	Branch.put(img, cx + 6, H - 7, END_RING)
	# The axe: head bitten into the block, handle angled up.
	img.fill_rect(Rect2i(cx + 3, H - 11, 5, 3), Color("8b8fa3"))
	img.fill_rect(Rect2i(cx + 3, H - 11, 5, 1), Color("e3e4ea"))
	for k in 9:
		Branch.put(img, cx + 7 + k, H - 11 - k / 2 - (k + 1) / 2, Color("b07a42") if k < 8 else Color("6b4424"))
	# Ferns and a few flowers along the foot of the walls.
	for i in 26:
		var fx := rng.randi_range(CORNER + 2, BACK + 18)
		Branch.leaf(img, fx, H - 2 - _s(fx) - rng.randi_range(0, 3), MOSS if rng.randf() < 0.6 else MOSS_DK)
	for i in 8:
		var fx := rng.randi_range(CORNER + 4, BACK)
		Branch.put(img, fx, H - 3 - _s(fx) - rng.randi_range(0, 3), FLOWERS[rng.randi() % FLOWERS.size()])
