class_name Cabin
extends Node2D
## Home: Barnaby's log cabin, flat and face-on like a picture in a storybook.
## A gable end of round logs with their notched ends stacked up both
## corners, a roof of dark shingles on its two slopes with a ridge log
## poking out at the peak, the plank door in the middle between two warm
## windows, a king post up the gable, a stone chimney standing up behind the
## roof with its smoke curling away into the night (ChimneySmoke), and bushes
## at its foot. Moss the cat keeps watch from the left window sill.
##
## Painted once at load; origin is on the ground under the door.

signal entered(door_x: float)

const W := 124
const H := 116
const DOOR_X := 0.0                ## door centre, relative to origin
## Where Moss sits (the bottom middle of her), on the left window sill.
const CAT_SPOT := Vector2(-29, -20)
## The top of the chimney pot, where the smoke leaves it.
const SMOKE := Vector2(31, -100)
const GLOWS := [
	Vector2(-29, -28), Vector2(29, -28),      # the windows
	Vector2(0, -60),                          # the gable window
]

var _tex: Texture2D
var _glows: Array[Sprite2D] = []
var _door_glow: Sprite2D
var _smoke: ChimneySmoke
var _cat: Sprite2D
var _t := 0.0
var _home := false
var _welcomed := false


func _ready() -> void:
	z_index = -1
	_tex = Cabin.bake()
	for spot: Vector2 in GLOWS:
		_glows.append(_glow(spot, 16, Color("ffb85a")))
	_door_glow = _glow(Vector2(DOOR_X, -14), 28, Color("ffcf6b"))
	_door_glow.visible = false
	_smoke = ChimneySmoke.new()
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
		draw_rect(Rect2(DOOR_X - 8, -34, 16, 29), Color("ffd76a"))
		draw_rect(Rect2(DOOR_X - 8, -34, 16, 2), Color("fff2b0"))
		draw_rect(Rect2(DOOR_X - 8, -34, 3, 29), Color("3d2618"))


## Puffs of chimney smoke (still used by the lodge on the pass, whose wind
## would tear a ribbon apart).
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

const INK := Color("1a1220")
## Round logs: lit along the top, shadow underneath, dark between them.
const LOG_HI := Color("9a6a44")
const LOG := Color("7a5034")
const LOG_MID := Color("613e28")
const LOG_DK := Color("2e1c16")
const END_HI := Color("e0b483")
const END_C := Color("c4945e")
const END_RING := Color("8a5e3a")
## The roof: dark slate shingles, lighter along each course's edge.
const SHINGLE := [Color("3a364d"), Color("433e57"), Color("35314a")]
const SHINGLE_HI := Color("5c5672")
const SHINGLE_DK := Color("221f30")
const TRIM := Color("6b4428")
const TRIM_HI := Color("8a5c38")
const STONE := [Color("4a4458"), Color("554e64"), Color("3e3a4c")]
const STONE_HI := Color("6e6680")
const GLASS := Color("ffc860")
const GLASS_HI := Color("fff0b4")
const GLASS_DK := Color("e8923a")
const DOOR := Color("5a3628")
const DOOR_HI := Color("6e4430")
const IRON := Color("1a1416")
const BUSH := [Color("1f3a30"), Color("2a4a3a"), Color("3a5e44")]
const BUSH_HI := Color("5a7a4a")
const FLOWER := [Color("e8a050"), Color("f0c870")]

## Image space: the ground row, the wall, the roof's peak and eaves.
const GROUND := H - 1
const WALL := Rect2i(18, 66, 88, 44)        # logs, x 18..106, y 66..110
const APEX := Vector2i(62, 30)
const EAVE_Y := 70
const ROOF_T := 9                            # how thick the roof edge is
const CHIMNEY := Rect2i(87, 18, 13, 30)


static func bake() -> ImageTexture:
	return ImageTexture.create_from_image(paint())


static func paint() -> Image:
	var img := Image.create_empty(W, H, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1977
	_paint_chimney(img, rng)
	_paint_gable(img, rng)
	_paint_wall(img, rng)
	_paint_roof(img, rng)
	_paint_windows(img)
	_paint_door(img)
	_outline(img)
	_paint_bushes(img, rng)
	return img


static func _put(img: Image, x: int, y: int, c: Color) -> void:
	Branch.put(img, x, y, c)


static func _rect(img: Image, x: int, y: int, w: int, h: int, c: Color) -> void:
	VillagePaint.rect(img, x, y, w, h, c)


## One round log across from x0 to x1 with its top at y: lit along the top,
## a bark seam or two, its own shadow underneath.
static func _log_row(img: Image, rng: RandomNumberGenerator, x0: int, x1: int, y: int) -> void:
	for x in range(x0, x1):
		_put(img, x, y, LOG_HI)
		_put(img, x, y + 1, LOG if rng.randf() > 0.05 else LOG_HI)
		_put(img, x, y + 2, LOG)
		_put(img, x, y + 3, LOG_MID)
		_put(img, x, y + 4, LOG_DK)
	for i in (x1 - x0) / 14:
		var kx := rng.randi_range(x0 + 2, x1 - 3)
		_put(img, kx, y + 2, LOG_DK)
		_put(img, kx + 1, y + 2, LOG_MID)


## A sawn log end: a round of pale wood with its rings.
static func _log_end(img: Image, cx: int, cy: int) -> void:
	for dy in range(-2, 3):
		for dx in range(-3, 4):
			var d := Vector2(dx / 3.2, dy / 2.4).length()
			if d <= 1.0:
				var c := END_C
				if d > 0.78:
					c = END_RING.darkened(0.25)
				elif d < 0.3:
					c = END_RING
				elif dx + dy < -1:
					c = END_HI
				_put(img, cx + dx, cy + dy, c)


static func _paint_wall(img: Image, rng: RandomNumberGenerator) -> void:
	# A low footing of dark fieldstone, then the logs.
	_rect(img, WALL.position.x - 2, GROUND - 4, WALL.size.x + 4, 5, STONE[2])
	var x := WALL.position.x - 2
	while x < WALL.end.x + 2:
		var w := rng.randi_range(4, 8)
		var c: Color = STONE[rng.randi() % STONE.size()]
		_rect(img, x, GROUND - 3, mini(w - 1, WALL.end.x + 2 - x), 4, c)
		_rect(img, x, GROUND - 3, mini(w - 1, WALL.end.x + 2 - x), 1, STONE_HI)
		x += w
	for y in range(WALL.position.y, GROUND - 4, 5):
		_log_row(img, rng, WALL.position.x, WALL.end.x, y)
	# The notched ends of the logs, stacked up both corners.
	for y in range(WALL.position.y + 2, GROUND - 4, 5):
		_log_end(img, WALL.position.x - 2, y)
		_log_end(img, WALL.end.x + 1, y)


## The gable: logs shortening toward the peak, a king post up the middle,
## a little window under the ridge.
static func _paint_gable(img: Image, rng: RandomNumberGenerator) -> void:
	var slope := float(WALL.size.x / 2 + 6) / float(EAVE_Y - APEX.y)
	for y in range(APEX.y + 6, WALL.position.y, 5):
		var half := int((y - APEX.y) * slope) - 4
		_log_row(img, rng, APEX.x - half, APEX.x + half, y)
	_rect(img, APEX.x - 2, APEX.y + 8, 4, WALL.position.y - APEX.y - 8, LOG_MID)
	_rect(img, APEX.x - 2, APEX.y + 8, 1, WALL.position.y - APEX.y - 8, LOG_HI)
	_rect(img, APEX.x + 1, APEX.y + 8, 1, WALL.position.y - APEX.y - 8, LOG_DK)
	# The small window up in the gable, either side of the post.
	_rect(img, APEX.x - 8, 50, 16, 10, INK)
	_rect(img, APEX.x - 7, 51, 14, 8, GLASS)
	_rect(img, APEX.x - 7, 51, 2, 2, GLASS_HI)
	_rect(img, APEX.x - 1, 51, 2, 8, LOG_MID)


## The roof edge on both slopes: shingles in courses along the slope, a
## bargeboard under them, eaves overhanging the walls, the ridge log's end
## at the peak.
static func _paint_roof(img: Image, rng: RandomNumberGenerator) -> void:
	for side: int in [-1, 1]:
		var eave := Vector2(APEX.x + side * (W / 2 - 1), EAVE_Y)
		var steps := int(Vector2(eave - Vector2(APEX)).length())
		for i in steps:
			var k := float(i) / steps
			var p := Vector2(APEX).lerp(eave, k)
			var x := int(roundf(p.x))
			var y0 := int(roundf(p.y))
			for t in ROOF_T:
				var y := y0 - ROOF_T + 2 + t
				# Courses running along the slope, each tile with a lit edge.
				var course := t / 3
				var tile := (i + course * 3) / 5
				var c: Color = SHINGLE[(tile + course) % SHINGLE.size()]
				if t % 3 == 0:
					c = SHINGLE_HI if (i + course) % 5 != 0 else SHINGLE_DK
				elif (i + course * 3) % 5 == 0:
					c = SHINGLE_DK
				if t == 0:
					c = SHINGLE_HI
				_put(img, x, y, c)
			# The bargeboard under the shingles.
			_put(img, x, y0 + 2, TRIM_HI)
			_put(img, x, y0 + 3, TRIM)
			_put(img, x, y0 + 4, LOG_DK)
	# The ridge log's end at the peak, and the purlin's end just under it.
	_log_end(img, APEX.x, APEX.y - ROOF_T + 3)
	_log_end(img, APEX.x, APEX.y + 2)


## The stone chimney, standing up behind the right slope of the roof.
static func _paint_chimney(img: Image, rng: RandomNumberGenerator) -> void:
	var r := CHIMNEY
	_rect(img, r.position.x, r.position.y, r.size.x, r.size.y, STONE[2])
	var y := r.position.y + 3
	var row := 0
	while y < r.end.y:
		var x := r.position.x - (row % 2) * 2
		while x < r.end.x:
			var w := rng.randi_range(3, 6)
			var c: Color = STONE[rng.randi() % STONE.size()]
			_rect(img, maxi(x, r.position.x), y, mini(w - 1, r.end.x - maxi(x, r.position.x)), 2, c)
			_put(img, maxi(x, r.position.x), y, STONE_HI)
			x += w
		y += 3
		row += 1
	# The cap, and the dark of the flue.
	_rect(img, r.position.x - 1, r.position.y, r.size.x + 2, 3, STONE[1])
	_rect(img, r.position.x - 1, r.position.y, r.size.x + 2, 1, STONE_HI)
	_rect(img, r.position.x + 3, r.position.y - 2, r.size.x - 6, 2, INK)


static func _window(img: Image, x: int, y: int) -> void:
	# A deep frame, four warm panes, a candle-bright corner, a sill.
	_rect(img, x - 2, y - 2, 18, 18, TRIM)
	_rect(img, x - 1, y - 1, 16, 16, INK)
	_rect(img, x, y, 14, 14, GLASS)
	_rect(img, x, y + 10, 14, 4, GLASS_DK)
	_rect(img, x + 1, y + 1, 3, 3, GLASS_HI)
	_rect(img, x + 6, y, 2, 14, TRIM)
	_rect(img, x, y + 6, 14, 2, TRIM)
	_rect(img, x - 3, y + 15, 20, 2, TRIM_HI)
	_rect(img, x - 3, y + 17, 20, 1, LOG_DK)


static func _paint_windows(img: Image) -> void:
	_window(img, 26, 79)
	_window(img, 84, 79)


## Oak planks under a lintel, iron hinges and latch, firelight under it, a
## stone step.
static func _paint_door(img: Image) -> void:
	var dx := APEX.x - 8
	var top := 82
	_rect(img, dx - 2, top - 3, 20, 2, TRIM_HI)
	_rect(img, dx - 1, top - 1, 18, GROUND - 3 - top + 1, INK)
	_rect(img, dx, top, 16, GROUND - 4 - top, DOOR)
	for x in range(dx + 1, dx + 16, 4):
		_rect(img, x, top, 1, GROUND - 4 - top, DOOR_HI)
	for hy: int in [top + 4, top + 17]:
		_rect(img, dx, hy, 11, 2, IRON)
	_rect(img, dx + 12, top + 12, 2, 2, Color("e8c060"))
	_rect(img, dx + 1, GROUND - 5, 14, 1, GLASS_DK)
	_rect(img, dx - 3, GROUND - 3, 22, 3, STONE[1])
	_rect(img, dx - 3, GROUND - 3, 22, 1, STONE_HI)


## One pixel of ink round the whole silhouette (not along the ground).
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


## Bushes at its foot either side, a few warm flowers caught in the light.
static func _paint_bushes(img: Image, rng: RandomNumberGenerator) -> void:
	for b: Vector3i in [Vector3i(8, 9, 7), Vector3i(21, 7, 5), Vector3i(100, 7, 5), Vector3i(114, 9, 7)]:
		var cx := b.x
		var r := b.y
		for i in 22:
			var a := rng.randf() * PI
			var d := rng.randf() * r
			var px := cx + int(cos(a) * d * 1.2)
			var py := GROUND - int(sin(a) * d * 0.9)
			for k in 3:
				var c: Color = BUSH[rng.randi() % BUSH.size()]
				if py < GROUND - b.z + 2:
					c = BUSH_HI if rng.randf() < 0.4 else BUSH[2]
				_put(img, px + k - 1, py, c)
				_put(img, px, py + 1, BUSH[0])
		for i in 2:
			_put(img, cx + rng.randi_range(-r + 2, r - 2), GROUND - rng.randi_range(2, b.z), FLOWER[i % 2])
