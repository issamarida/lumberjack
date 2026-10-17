class_name GiantStump
extends StaticBody2D
## A stump far too big for any lumberjack to fell: what is left of a tree
## the giants took down. Its cut top is the walkable bit; solid all round, it
## drops away into the mist like the stone pillars do.
##
## The cut is ragged, which is rather the point: splinters of the hinge
## still stand up at one end, the face is torn through the middle, and the
## bark is bitten by great V-shaped axe notches. Riding axes thud into the
## side of a stump and hang there.
##
## opts: "axe" (true: a giant's axe left buried in the top), "hinge" (-1 or
## 1: which end the splinters stand at, 0 for none), "moss" (0..1), "haze"
## (fade it back into the distance), "solid" (false: scenery behind the path).

const PAD := 12      ## room above the top for splinters
const FLARE := 10    ## the trunk widens toward its roots

const BARK := Color("6b4a35")
const BARK_LIT := Color("9a6e4a")
const BARK_DK := Color("4a3022")
const GROOVE := Color("2e1f18")
const SAP := Color("e8c48e")
const SAP_DK := Color("c99a62")
const HEART := Color("b8754a")
const MOSS := [Color("5d7f2a"), Color("8fae3c"), Color("a7c04a")]

var width := 80
var seed_id := 0
var opts := {}
var _h := 0.0
var _tex: Texture2D
var _axe: Texture2D
var _axe_x := 0


func _init(w := 80, s := 0, options := {}) -> void:
	width = w
	seed_id = s
	opts = options
	collision_layer = 1
	collision_mask = 0
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED


func _ready() -> void:
	_h = Ledge.depth() - position.y
	if opts.get("solid", true):
		var shape := RectangleShape2D.new()
		shape.size = Vector2(width, _h)
		var col := CollisionShape2D.new()
		col.shape = shape
		col.position = Vector2(width / 2.0, _h / 2.0)
		add_child(col)
	else:
		# Scenery: a colossus standing back from the path.
		z_index = -4
		collision_layer = 0
	_tex = GiantStump.bake(width, int(_h), seed_id, opts)
	if opts.get("axe", false):
		_axe_x = width / 2 + 8
		_axe = GiantStump.bake_buried_axe()


func is_solid() -> bool:
	return true


func surface() -> Rect2:
	return Rect2(global_position, Vector2(width, 6))


func _draw() -> void:
	if _axe:
		draw_texture(_axe, Vector2(_axe_x - 30, -_axe.get_height() + 4), Color(1, 1, 1) if opts.get("solid", true) else Color(0.92, 0.92, 0.9))
	draw_texture(_tex, Vector2(-FLARE, -PAD))
	if opts.get("solid", true):
		draw_texture_rect(Ledge.depth_fade(), Rect2(-FLARE, 8, width + FLARE * 2, _h - 8), true, Color(1, 1, 1, 0.8))


static func bake(w: int, h: int, s: int, o := {}) -> ImageTexture:
	var rng := RandomNumberGenerator.new()
	rng.seed = s * 4421 + w
	var iw := w + FLARE * 2
	var img := Image.create_empty(iw, h + PAD, false, Image.FORMAT_RGBA8)
	var top := PAD
	# The trunk: a column of bark that flares out toward the roots.
	var flare := func(y: int) -> int:
		return int(roundf(FLARE * smoothstep(60.0, 180.0, y)))
	paint_bark(img, rng, top + 4, h + PAD, func(y: int) -> Vector2i:
		var f: int = flare.call(y - top)
		return Vector2i(FLARE - f, FLARE + w + f))
	# The cut: pale wood with growth rings, a darker heart, cracks, and (on
	# a ragged stump) a torn ridge where the two cuts never quite met.
	var ridge := rng.randi_range(w / 3, w * 2 / 3)
	for x in w:
		var u := (x - w / 2.0) / (w / 2.0)
		var ring := int(absf(u) * w / 7.0)
		for y in range(top, top + 5):
			var c := SAP if ring % 2 == 0 else SAP_DK
			if absf(u) < 0.18:
				c = HEART if (ring + y) % 2 == 0 else HEART.darkened(0.12)
			if y == top:
				c = c.lightened(0.18)
			if y == top + 4:
				c = BARK_DK
			img.set_pixel(FLARE + x, y, c)
		if absi(x - ridge) < 3 and rng.randf() < 0.8:
			Branch.put(img, FLARE + x, top - 1, SAP_DK)
	# Radial cracks across the face.
	for i in maxi(2, w / 30):
		var cx := rng.randi_range(4, w - 5)
		for y in range(top + 1, top + 4):
			Branch.put(img, FLARE + cx + (y % 2), y, BARK_DK)
	# The hinge: splintered fibres still standing at one end.
	var hinge: int = o.get("hinge", 1 if rng.randf() < 0.5 else -1)
	if hinge != 0:
		var from := 0 if hinge < 0 else w - mini(w / 4, 22)
		var span := mini(w / 4, 22)
		var x := from
		while x < from + span:
			var tall := rng.randi_range(3, PAD - 1)
			var lean := rng.randi_range(-1, 1)
			for k in tall:
				var px := FLARE + x + (lean * k) / 4
				Branch.put(img, px, top - 1 - k, SAP if k < tall - 2 else SAP_DK.lightened(0.1))
				Branch.put(img, px + 1, top - 1 - k, SAP_DK)
			Branch.put(img, FLARE + x + (lean * tall) / 4, top - tall, BARK_DK)
			x += rng.randi_range(2, 4)
	# Axe notches bitten into the bark near the top.
	for i in maxi(1, w / 50):
		var nx := rng.randi_range(6, w - 16)
		var ny := top + rng.randi_range(14, 40)
		_notch(img, FLARE + nx, ny, rng.randi_range(7, 12), rng)
	# Moss on the sunny side, shelf fungus here and there.
	var moss: float = o.get("moss", 0.6)
	for i in int(w * moss / 3.0):
		var mx := FLARE + rng.randi_range(0, w / 2)
		var my := top + 5 + rng.randi_range(0, 60)
		for k in rng.randi_range(1, 5):
			Branch.put(img, mx + k % 2, my + k, MOSS[rng.randi() % 3] if k > 0 else MOSS[2])
	for i in maxi(1, w / 60):
		var fx := FLARE + (0 if rng.randf() < 0.5 else w - 1)
		var fy := top + rng.randi_range(30, 90)
		var side := -1 if fx == FLARE else 1
		for k in 5:
			Branch.put(img, fx + side * (k / 2), fy, Color("e9c48f"))
			Branch.put(img, fx + side * (k / 2), fy + 1, Color("c98a5a"))
	# A grassy fringe where the cut meets the bark, so it sits in the world.
	for x in range(0, iw):
		if rng.randf() < 0.18:
			Branch.put(img, x, top + 4, MOSS[0])
	# Far-off stumps (scenery) sit back in the haze and sink into the mist.
	var haze: float = o.get("haze", 0.0)
	if haze > 0.0:
		for y in img.get_height():
			var fade := clampf((y - 150.0) / 80.0, 0.0, 1.0)
			for x in iw:
				var c := img.get_pixel(x, y)
				if c.a <= 0.0:
					continue
				if fade > 0.0 and Sprites.bayer(x, y) < fade:
					img.set_pixel(x, y, Color(0, 0, 0, 0))
				else:
					img.set_pixel(x, y, c.lerp(GiantArt.HAZE, haze + fade * 0.3))
	return ImageTexture.create_from_image(img)


## Giant-scale bark: deep vertical furrows between broad plates, lit on the
## left, with horizontal checks across the plates. `span(y)` gives the
## column's left and right edge (exclusive) on each row.
static func paint_bark(img: Image, rng: RandomNumberGenerator, y0: int, y1: int, span: Callable) -> void:
	# Where the furrows run: 1 on a furrow, 2 just beside it.
	var iw := img.get_width()
	var groove := PackedByteArray()
	groove.resize(iw + 8)
	var x := 0
	while x < iw:
		groove[x] = 1
		groove[x + 1] = 2
		x += rng.randi_range(6, 11)
	var wobble := rng.randf() * 10.0
	var lit_dk := BARK_LIT.darkened(0.25)
	var bark_dk := BARK.darkened(0.25)
	var dark_dk := BARK_DK.darkened(0.25)
	for y in range(y0, mini(y1, img.get_height())):
		var e: Vector2i = span.call(y)
		var w := maxi(e.y - e.x, 1)
		var lit_to := e.x + int(w * 0.18)
		var dark_from := e.x + int(w * 0.8)
		for px in range(e.x, e.y):
			var shift := int(roundf(sin(y * 0.05 + px * 0.3 + wobble) * 1.2))
			var g := groove[clampi(px + shift, 0, iw + 7)]
			var c: Color
			if g == 1:
				c = GROOVE
			elif px < lit_to:
				c = lit_dk if g == 2 else BARK_LIT
			elif px >= dark_from:
				c = dark_dk if g == 2 else BARK_DK
			else:
				c = bark_dk if g == 2 else BARK
			if (px * 13 + y / 9 * 7) % 31 == 0:
				c = c.darkened(0.2)
			img.set_pixel(px, y, c)
		img.set_pixel(e.x, y, BARK_LIT.lightened(0.1))
		img.set_pixel(e.y - 1, y, GROOVE)


static func _notch(img: Image, x: int, y: int, size: int, rng: RandomNumberGenerator) -> void:
	# An axe bite seen side-on: a dark upper lip where the blade went in, pale
	# wood sloping out below it, a few chips hanging off. Two or three bites
	# overlap, never quite lined up (ragged, as Barnaby will point out).
	for b in rng.randi_range(2, 3):
		var bx := x + rng.randi_range(-3, 3)
		var by := y + b * 4 + rng.randi_range(-1, 1)
		var half := size + rng.randi_range(-2, 2)
		for dx in range(-half, half + 1):
			var edge := absi(dx) / float(half)
			var depth := int(roundf((1.0 - edge * edge) * 4.0))
			Branch.put(img, bx + dx, by, GROOVE)
			for k in range(1, depth + 1):
				Branch.put(img, bx + dx, by + k, SAP if k < depth else SAP_DK)
			if depth > 0 and rng.randf() < 0.15:
				Branch.put(img, bx + dx, by + depth + 1, SAP_DK)


## A giant's axe left standing in the stump: the haft leans away up out of
## sight, the great steel head buried to the eye. Origin: the buried head's
## middle at (30, height - 4).
static func bake_buried_axe() -> ImageTexture:
	var h := 150
	var img := Image.create_empty(70, h, false, Image.FORMAT_RGBA8)
	var ink := Color("2b1a17")
	# The haft, leaning right, thick as a tree branch.
	for k in h - 10:
		var y := h - 8 - k
		var x := 30 + k * 26 / h
		for dx in range(-4, 5):
			var c := Color("d9a36a") if dx < -1 else (Color("b07a42") if dx < 2 else Color("8a5a34"))
			if absi(dx) == 4:
				c = ink
			if (y / 9) % 5 == 0 and absi(dx) < 4:
				c = c.darkened(0.15)
			Branch.put(img, x + dx, y, c)
	# Leather wraps on the grip.
	for y in range(30, 52):
		var x := 30 + (h - 8 - y) * 26 / h
		for dx in range(-3, 4):
			Branch.put(img, x + dx, y, Color("5e3a22") if (y + dx) % 3 else Color("74471f"))
	# The head, mostly buried: a steel cheek showing above the wood.
	img.fill_rect(Rect2i(8, h - 12, 46, 9), ink)
	img.fill_rect(Rect2i(9, h - 11, 44, 7), Color("8b8fa3"))
	img.fill_rect(Rect2i(9, h - 11, 44, 2), Color("c9ccd8"))
	img.fill_rect(Rect2i(9, h - 11, 3, 7), Color("e3e4ea"))
	return ImageTexture.create_from_image(img)
