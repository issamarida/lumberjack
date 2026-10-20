class_name Cabin
extends Node2D
## Home: Barnaby's log cabin, side-on and flat like every house on the road
## (see Cottage), in dark oak. A long wall of logs with notched ends at the
## corners on a footing of fieldstone, a roof of weathered cedar shakes gone
## mossy, a stone chimney standing on its own foundation at the far end, a
## covered porch with a bench where Moss the cat keeps watch, a lantern by
## the door, lamplit windows with flower boxes, the woodpile, and the
## chopping block with the axe in it. Everything stands on the ground: the
## painting's bottom row is the earth it sits on.
##
## Painted once at load; origin is on the ground under its middle.

signal entered(door_x: float)

const W := 176
const H := 112
const DOOR_X := -26.0              ## door centre, relative to origin
## Where Moss sits (the bottom middle of her), on the porch bench.
const CAT_SPOT := Vector2(-49, -13)
## The top of the chimney, where the smoke leaves it.
const SMOKE := Vector2(70, -108)
const GLOWS := [
	Vector2(-49, -22), Vector2(-1, -22),      # porch windows
	Vector2(39, -35),                         # end window
	Vector2(-13, -29),                        # porch lantern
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
		draw_rect(Rect2(DOOR_X - 7, -31, 14, 25), Color("ffd76a"))
		draw_rect(Rect2(DOOR_X - 7, -31, 14, 2), Color("fff2b0"))
		draw_rect(Rect2(DOOR_X - 7, -31, 3, 25), Color("3d2618"))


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
## Dark oak logs: lit along the top, in shadow underneath, chinked dark.
const LOG_HI := Color("7a5238")
const LOG := Color("5c3c29")
const LOG_MID := Color("4c3121")
const LOG_DK := Color("2e1d14")
const END_C := Color("a0754d")
const END_RING := Color("75512f")
const PLANK := Color("4a3022")
const PLANK_HI := Color("634130")
## Weathered cedar shakes, with moss.
const SHAKE := [Color("54433a"), Color("4a3a32"), Color("5e4c40")]
const SHAKE_HI := Color("75614f")
const SHAKE_DK := Color("2c221d")
const MOSS := Color("6f8f2e")
const MOSS_HI := Color("8fae3c")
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
const FLOWERS := [Color("f2ecd8"), Color("f6c13d"), Color("b48ae0"), Color("e88aa0"), Color("ef7b2f")]

## The ground row, the log wall, the roof and the chimney (image space).
const GROUND := H - 1
const WALL := Rect2i(20, 59, 128, 46)      # x 20..148, logs y 59..104
const FOOTING := 105                         # fieldstone y 105..111
const ROOF_TOP := 20
const ROOF_EAVE := 62
const ROOF_X := Vector2i(6, 156)
const CHIMNEY_X := 150
const CHIMNEY_TOP := 6
const PORCH := Vector2i(18, 108)             # deck x
const PORCH_ROOF := 70


static func bake() -> ImageTexture:
	return ImageTexture.create_from_image(paint())


static func paint() -> Image:
	var img := Image.create_empty(W, H, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1977
	_paint_roof(img, rng)
	_paint_wall(img, rng)
	_paint_footing(img, rng)
	_paint_windows(img, rng)
	_paint_door(img)
	_paint_porch(img, rng)
	_paint_woodpile(img, rng)
	_paint_chimney(img, rng)
	_paint_block(img)
	_outline(img)
	_paint_ground(img, rng)
	return img


static func _put(img: Image, x: int, y: int, c: Color) -> void:
	Branch.put(img, x, y, c)


static func _rect(img: Image, x: int, y: int, w: int, h: int, c: Color) -> void:
	VillagePaint.rect(img, x, y, w, h, c)


## The roof from its long side: rows of cedar shakes from the ridge down to
## the eaves (a touch wider at the eaves), lit along the ridge, dark under
## the drip edge, with moss gathered in the shade.
static func _paint_roof(img: Image, rng: RandomNumberGenerator) -> void:
	var h := ROOF_EAVE - ROOF_TOP
	# Course by course from the eaves up, each a row of split shakes of odd
	# widths, each shake darker where the course above shades it and with a
	# ragged butt end; the courses above overlap the ones below.
	var y_row := ROOF_EAVE - 5
	var course := 0
	while y_row >= ROOF_TOP - 1:
		var x := ROOF_X.x - (course % 2) * 2
		while x < ROOF_X.y:
			var w := rng.randi_range(3, 6)
			var c: Color = SHAKE[rng.randi() % SHAKE.size()].lerp(Color("6a5442"), rng.randf() * 0.25)
			var butt := rng.randi_range(0, 1)
			for yy in range(y_row, y_row + 5 + butt):
				var k := float(yy - ROOF_TOP) / h
				var inset := int(roundf((1.0 - clampf(k, 0.0, 1.0)) * 5.0))
				for xx in range(x, x + w):
					if xx < ROOF_X.x + inset or xx >= ROOF_X.y - inset or yy < ROOF_TOP or yy >= ROOF_EAVE:
						continue
					var cc := c
					if yy - y_row < 2:
						cc = c.darkened(0.3)
					elif xx == x:
						cc = SHAKE_DK
					elif yy == y_row + 2 and xx == x + 1:
						cc = c.lightened(0.15)
					_put(img, xx, yy, cc)
			x += w
		y_row -= 5
		course += 1
	# The light along the ridge, the shade under the drip edge.
	for x in range(ROOF_X.x, ROOF_X.y):
		for y in [ROOF_TOP, ROOF_TOP + 1]:
			if img.get_pixel(x, y).a > 0.0:
				_put(img, x, y, SHAKE_HI if y == ROOF_TOP else img.get_pixel(x, y).lightened(0.12))
		if img.get_pixel(x, ROOF_EAVE - 1).a > 0.0:
			_put(img, x, ROOF_EAVE - 1, SHAKE_DK)
	# Moss: small soft cushions caught along the lower courses, in shade.
	for i in 16:
		var cx := rng.randi_range(ROOF_X.x + 8, ROOF_X.y - 10)
		var cy := ROOF_EAVE - 5 * rng.randi_range(1, 4) + 1
		var r := rng.randi_range(1, 3)
		for dx in range(-r - 1, r + 2):
			var tall := r - absi(dx) / 2
			for dy in tall:
				var c := MOSS_DK if dy == 0 else (MOSS if dy < tall - 1 else MOSS_HI)
				_put(img, cx + dx, cy - dy, c)
	# The ridge cap, and the bargeboards at both ends.
	_rect(img, ROOF_X.x + 5, ROOF_TOP - 2, ROOF_X.y - ROOF_X.x - 10, 2, PLANK_HI)
	_rect(img, ROOF_X.x + 5, ROOF_TOP - 2, ROOF_X.y - ROOF_X.x - 10, 1, LOG_HI)
	for y in range(ROOF_TOP - 2, ROOF_EAVE + 1):
		var inset := int(roundf((1.0 - float(y - ROOF_TOP) / h) * 5.0))
		_put(img, ROOF_X.x + inset, y, PLANK_HI)
		_put(img, ROOF_X.y - inset - 1, y, PLANK)
	# The eave board along the bottom edge.
	_rect(img, ROOF_X.x - 1, ROOF_EAVE, ROOF_X.y - ROOF_X.x + 2, 2, PLANK)
	_rect(img, ROOF_X.x - 1, ROOF_EAVE, ROOF_X.y - ROOF_X.x + 2, 1, PLANK_HI)


## Horizontal logs of dark oak, chinked, with knots and checks, and the
## notched ends of the corner logs stacked out past both ends.
static func _paint_wall(img: Image, rng: RandomNumberGenerator) -> void:
	for y in range(WALL.position.y, WALL.end.y):
		var r := (y - WALL.position.y) % 5
		for x in range(WALL.position.x, WALL.end.x):
			var c := LOG_MID
			match r:
				0: c = LOG_HI
				1: c = LOG if rng.randf() > 0.06 else LOG_HI
				2: c = LOG
				4: c = LOG_DK
			_put(img, x, y, c)
	for i in 40:
		var kx := rng.randi_range(WALL.position.x + 2, WALL.end.x - 3)
		var ky := WALL.position.y + rng.randi_range(0, WALL.size.y / 5 - 1) * 5 + 2
		_put(img, kx, ky, LOG_DK)
		if rng.randf() < 0.5:
			_put(img, kx + 1, ky, LOG_MID)
	# The eave's shadow on the top logs.
	for x in range(WALL.position.x, WALL.end.x):
		for y in range(WALL.position.y, WALL.position.y + 4):
			if Sprites.bayer(x, y) < 0.6 - (y - WALL.position.y) * 0.15:
				_put(img, x, y, LOG_DK)
	for y in range(WALL.position.y, WALL.end.y, 5):
		_log_end(img, WALL.position.x - 5, y)
		_log_end(img, WALL.end.x, y)


## A sawn log end: pale wood, a ring, the heart, a dark rim.
static func _log_end(img: Image, x: int, y: int) -> void:
	_rect(img, x, y, 5, 5, END_C)
	for c: Vector2i in [Vector2i(0, 0), Vector2i(4, 0), Vector2i(0, 4), Vector2i(4, 4)]:
		_put(img, x + c.x, y + c.y, Color(0, 0, 0, 0))
	_rect(img, x + 1, y + 4, 3, 1, LOG_DK)
	_put(img, x + 1, y + 1, Color("c49a6c"))
	_put(img, x + 3, y + 2, END_RING)
	_put(img, x + 2, y + 2, LOG_DK)


## A low footing of fieldstone the logs sit on, standing on the ground.
static func _paint_footing(img: Image, rng: RandomNumberGenerator) -> void:
	_rect(img, WALL.position.x - 4, FOOTING, WALL.size.x + 8, GROUND - FOOTING + 1, STONE_DK)
	var x := WALL.position.x - 4
	while x < WALL.end.x + 4:
		var w := rng.randi_range(5, 9)
		var c: Color = STONE[rng.randi() % STONE.size()]
		var w2 := mini(w - 1, WALL.end.x + 4 - x)
		_rect(img, x, FOOTING + 1, w2, GROUND - FOOTING, c)
		_rect(img, x, FOOTING + 1, w2, 1, c.lightened(0.15))
		if rng.randf() < 0.3:
			_put(img, x + 1, GROUND - 1, MOSS)
		x += w


static func _window(img: Image, rng: RandomNumberGenerator, x: int, y: int, w: int, h: int, box: bool) -> void:
	_rect(img, x - 2, y - 2, w + 4, h + 4, PLANK)
	_rect(img, x - 1, y - 1, w + 2, h + 2, INK)
	_rect(img, x, y, w, h, GLASS)
	_rect(img, x, y + h - 3, w, 3, GLASS_DK)
	_rect(img, x + 1, y + 1, 2, 2, GLASS_HI)
	_rect(img, x + w / 2, y, 1, h, INK)
	_rect(img, x, y + h / 2, w, 1, INK)
	for sx: int in [x - 6, x + w + 2]:
		_rect(img, sx, y - 1, 4, h + 2, SHUTTER)
		_rect(img, sx, y - 1, 1, h + 2, SHUTTER_HI)
		for k in range(y + 1, y + h, 3):
			_rect(img, sx + 1, k, 3, 1, SHUTTER.darkened(0.3))
	if box:
		var by := y + h + 2
		_rect(img, x - 2, by, w + 4, 3, PLANK_HI)
		_rect(img, x - 2, by + 2, w + 4, 1, LOG_DK)
		for i in range(0, w + 4, 2):
			_put(img, x - 2 + i, by - 1, MOSS if i % 4 == 0 else MOSS_DK)
			if rng.randf() < 0.7:
				_put(img, x - 2 + i + (1 if i % 4 else 0), by - 2, FLOWERS[rng.randi() % FLOWERS.size()])


static func _paint_windows(img: Image, rng: RandomNumberGenerator) -> void:
	_window(img, rng, 32, 84, 14, 12, false)
	_window(img, rng, 80, 84, 14, 12, true)
	_window(img, rng, 120, 70, 14, 12, true)


## Heavy oak planks under a rounded head, iron strap hinges, a latch, a
## wreath, and firelight under it.
static func _paint_door(img: Image) -> void:
	var dx := 55
	var top := 81
	_rect(img, dx - 2, top - 2, 18, GROUND - top - 3, PLANK)
	_rect(img, dx - 1, top - 1, 16, GROUND - top - 4, INK)
	_rect(img, dx, top + 1, 14, GROUND - top - 7, DOOR)
	_rect(img, dx + 2, top, 10, 1, DOOR)
	for x in range(dx + 1, dx + 14, 4):
		_rect(img, x, top + 1, 1, GROUND - top - 7, DOOR_HI)
	for hy: int in [top + 4, top + 16]:
		_rect(img, dx, hy, 10, 2, IRON)
		_put(img, dx + 9, hy + 2, IRON)
	_rect(img, dx + 11, top + 11, 2, 3, IRON)
	_put(img, dx + 12, top + 11, Color("8a8f9a"))
	_rect(img, dx + 1, GROUND - 7, 12, 1, GLASS_DK)
	for a in 12:
		var ang := a * TAU / 12.0
		var p := Vector2(dx + 7, top + 8) + Vector2(cos(ang), sin(ang)) * 3.0
		_put(img, int(p.x), int(p.y), MOSS if a % 3 else FLOWERS[a % FLOWERS.size()])


## The covered porch: a plank deck on the ground, log posts, a shake roof on
## a beam, a bench for Moss, a lantern by the door, steps down to the yard.
static func _paint_porch(img: Image, rng: RandomNumberGenerator) -> void:
	# The deck, resting on the ground (its own stones under it).
	_rect(img, PORCH.x, GROUND - 5, PORCH.y - PORCH.x, 4, PLANK_HI)
	_rect(img, PORCH.x, GROUND - 5, PORCH.y - PORCH.x, 1, Color("8a6446"))
	for x in range(PORCH.x + 2, PORCH.y, 6):
		_rect(img, x, GROUND - 4, 1, 3, PLANK)
	_rect(img, PORCH.x, GROUND - 1, PORCH.y - PORCH.x, 1, STONE_DK)
	# Two steps down at the open end.
	_rect(img, PORCH.x - 6, GROUND - 3, 6, 3, PLANK_HI)
	_rect(img, PORCH.x - 6, GROUND - 3, 6, 1, Color("8a6446"))
	_rect(img, PORCH.x - 3, GROUND - 5, 3, 2, PLANK_HI)
	# Posts from the deck up to the beam.
	for px: int in [PORCH.x + 1, PORCH.y - 5]:
		_rect(img, px, PORCH_ROOF + 6, 4, GROUND - 5 - PORCH_ROOF - 6, LOG)
		_rect(img, px, PORCH_ROOF + 6, 1, GROUND - 5 - PORCH_ROOF - 6, LOG_HI)
		_rect(img, px + 3, PORCH_ROOF + 6, 1, GROUND - 5 - PORCH_ROOF - 6, LOG_DK)
	# Its roof: shakes on a beam, a little mossy.
	for y in range(PORCH_ROOF, PORCH_ROOF + 4):
		for x in range(PORCH.x - 3, PORCH.y + 3):
			var c: Color = SHAKE[(x / 4 + y) % SHAKE.size()]
			if y == PORCH_ROOF:
				c = SHAKE_HI
			elif (x + y * 2) % 5 == 0:
				c = SHAKE_DK
			_put(img, x, y, c)
	for i in 10:
		var mx := rng.randi_range(PORCH.x, PORCH.y - 2)
		_rect(img, mx, PORCH_ROOF, rng.randi_range(2, 4), 1, MOSS_HI)
	_rect(img, PORCH.x - 3, PORCH_ROOF + 4, PORCH.y - PORCH.x + 6, 2, PLANK)
	_rect(img, PORCH.x - 3, PORCH_ROOF + 4, PORCH.y - PORCH.x + 6, 1, PLANK_HI)
	# The bench under the first window, for Moss.
	_rect(img, 29, 99, 20, 2, PLANK_HI)
	_rect(img, 29, 100, 20, 1, LOG_DK)
	for bx: int in [30, 46]:
		_rect(img, bx, 101, 2, GROUND - 5 - 101, LOG_MID)
	# The lantern on the beam by the door.
	var lx := 73
	_rect(img, lx + 1, PORCH_ROOF + 6, 1, 3, IRON)
	_rect(img, lx - 1, PORCH_ROOF + 9, 5, 7, IRON)
	_rect(img, lx, PORCH_ROOF + 10, 3, 5, GLASS)
	_put(img, lx + 1, PORCH_ROOF + 10, GLASS_HI)
	# A pumpkin by the door, and a pair of boots.
	_rect(img, 72, GROUND - 10, 7, 5, Color("ef7b2f"))
	_rect(img, 73, GROUND - 11, 5, 1, Color("ef7b2f"))
	_rect(img, 75, GROUND - 10, 1, 5, Color("c8432f"))
	_rect(img, 75, GROUND - 13, 1, 2, MOSS_DK)
	_rect(img, 96, GROUND - 11, 3, 6, Color("3a2416"))
	_rect(img, 100, GROUND - 11, 3, 6, Color("3a2416"))
	_rect(img, 96, GROUND - 7, 4, 2, Color("3a2416"))
	_rect(img, 100, GROUND - 7, 4, 2, Color("3a2416"))


## Split firewood stacked against the wall between the porch and the chimney.
static func _paint_woodpile(img: Image, rng: RandomNumberGenerator) -> void:
	for row in 5:
		for i in 9:
			var lx := 113 + i * 4 + (row % 2) * 2
			if lx + 4 > CHIMNEY_X - 2:
				continue
			var ly := GROUND - 4 - row * 4
			_rect(img, lx, ly, 4, 4, END_C if (i + row) % 3 else Color("b88a5c"))
			_put(img, lx, ly, Color(0, 0, 0, 0))
			_put(img, lx + 1, ly + 1, END_RING)
			_put(img, lx + 2, ly + 2, LOG_DK)
			_rect(img, lx, ly + 3, 4, 1, LOG_DK)
	_rect(img, 112, GROUND, CHIMNEY_X - 113, 1, LOG_DK)


## Fieldstone from its own footing on the ground up past the roof: broad at
## the hearth, stepping in at the shoulders, a cap and a flue.
static func _paint_chimney(img: Image, rng: RandomNumberGenerator) -> void:
	var y := GROUND
	while y > CHIMNEY_TOP:
		var hgt := rng.randi_range(3, 5)
		var wide := 18 if y > 66 else (15 if y > 60 else 12)
		var x0 := CHIMNEY_X + (18 - wide) / 2
		_rect(img, x0, y - hgt + 1, wide, hgt, STONE_DK)
		var x := x0 + rng.randi_range(-1, 0)
		while x < x0 + wide:
			var w := mini(rng.randi_range(4, 7), x0 + wide - x)
			var c: Color = STONE[rng.randi() % STONE.size()]
			_rect(img, maxi(x, x0), y - hgt + 2, w - 1, hgt - 1, c)
			_rect(img, maxi(x, x0), y - hgt + 2, w - 1, 1, c.lightened(0.15))
			if rng.randf() < 0.15:
				_put(img, maxi(x, x0) + 1, y, MOSS)
			x += w
		y -= hgt
	var cx := CHIMNEY_X + 3
	_rect(img, cx - 1, CHIMNEY_TOP - 2, 14, 3, STONE_DK)
	_rect(img, cx - 1, CHIMNEY_TOP - 2, 14, 1, STONE_HI)
	_rect(img, cx + 2, CHIMNEY_TOP - 5, 8, 3, Color("5a3a2a"))
	_rect(img, cx + 2, CHIMNEY_TOP - 5, 8, 1, Color("7a4e38"))
	# Ivy up the shaded side.
	var ix := CHIMNEY_X + 14
	for yy in range(GROUND - 1, 40, -1):
		ix = clampi(ix + rng.randi_range(-1, 1), CHIMNEY_X + 10, CHIMNEY_X + 16)
		if yy < 66 and ix > CHIMNEY_X + 13:
			ix = CHIMNEY_X + 13
		_put(img, ix, yy, MOSS_DK)
		if rng.randf() < 0.4:
			Branch.leaf(img, ix + rng.randi_range(-2, 0), yy, MOSS if rng.randf() < 0.6 else MOSS_DK)


## The chopping block by the steps, the axe bitten into it.
static func _paint_block(img: Image) -> void:
	var bx := 2
	_rect(img, bx, GROUND - 7, 9, 8, LOG)
	_rect(img, bx, GROUND - 7, 9, 2, END_C)
	_rect(img, bx, GROUND - 7, 1, 8, LOG_HI)
	_rect(img, bx + 8, GROUND - 5, 1, 6, LOG_DK)
	_put(img, bx + 3, GROUND - 6, END_RING)
	_rect(img, bx + 2, GROUND - 10, 5, 3, Color("8b8fa3"))
	_rect(img, bx + 2, GROUND - 10, 5, 1, Color("e3e4ea"))
	for k in 8:
		_put(img, bx + 6 + k, GROUND - 10 - k, Color("b07a42") if k < 7 else Color("6b4424"))


## One pixel of ink round the whole silhouette (not along the ground), as
## every house on the road has.
static func _outline(img: Image) -> void:
	var src := img.duplicate() as Image
	for y in GROUND:
		for x in W:
			if src.get_pixel(x, y).a > 0.0:
				continue
			for o: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var q := Vector2i(x, y) + o
				if q.x >= 0 and q.y >= 0 and q.x < W and q.y < H and src.get_pixel(q.x, q.y).a > 0.0:
					img.set_pixel(x, y, INK)
					break


## Grass and ferns growing up round its foot, so it sits in the ground.
static func _paint_ground(img: Image, rng: RandomNumberGenerator) -> void:
	for x in W:
		if rng.randf() < 0.55:
			var hgt := rng.randi_range(1, 3)
			for k in hgt:
				_put(img, x, GROUND - k, MOSS_HI if k == hgt - 1 else MOSS)
	for i in 10:
		var fx := rng.randi_range(0, W - 3)
		Branch.leaf(img, fx, GROUND - 2 - rng.randi_range(0, 2), MOSS if rng.randf() < 0.5 else MOSS_DK)
