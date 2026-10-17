class_name VillageProps
## Bakes the storm village's props (see VillageProp). Each returns
## [texture, offset from the node's origin].

const WOOD := Color("8a6240")
const WOOD_LIT := Color("b07e52")
const WOOD_DK := Color("5e3d24")
const INK := Color("2b1a17")
## Bunting strings over the square, one per favour done: [from, to] at the
## eaves (world pixels).
const BUNTING := [[Vector2(132, 82), Vector2(236, 84)], [Vector2(330, 80), Vector2(456, 104)],
	[Vector2(466, 104), Vector2(584, 82)], [Vector2(652, 80), Vector2(814, 86)]]
const FLAGS := [Color("e8604f"), Color("f0c24a"), Color("5fb562"), Color("5d9ae0"), Color("fff1cf")]

static var _cache := {}


static func bake(kind: String, w: int, s: int, h := 0) -> Array:
	var key := "%s/%d/%d/%d" % [kind, w, h, s]
	if not _cache.has(key):
		_cache[key] = _bake(kind, w, s, h)
	return _cache[key]


static func _bake(kind: String, w: int, s: int, h: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = s * 13 + w
	match kind:
		"crate":
			return [_crate(rng, w, h), Vector2.ZERO]
		"chimney":
			return [_chimney(w, h), Vector2(0, -4)]
		"plank":
			return [_plank(rng, w), Vector2(0, 0)]
		"ridge":
			# The storehouse's roof ridge: the barn draws it.
			return [_tex(_img(1, 1)), Vector2.ZERO]
		"balcony":
			return [_balcony(rng, w), Vector2(0, 0)]
		"southgate":
			return [_south_gate(rng), Vector2(-32, -64)]
		"well":
			return [_well(rng), Vector2(-15, -44)]
		"cellar":
			return [_cellar(rng, w), Vector2(0, 0)]
		"orchard":
			var tree := _orchard(rng, w)
			return [tree, Vector2(-tree.get_width() / 2.0, -tree.get_height())]
		"barn":
			return [_barn(rng), Vector2(-2, -112)]
		"garden":
			return [_garden(rng, w), Vector2(0, -40)]
		"henhouse":
			return [_henhouse(rng), Vector2(-2, -72)]
		"house":
			return [_house(rng), Vector2(0, -92)]
	return [ImageTexture.create_from_image(Image.create_empty(1, 1, false, Image.FORMAT_RGBA8)), Vector2.ZERO]


## Darkens everything painted so far (a dim interior).
static func _dim(img: Image, amount: float) -> void:
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a > 0.0:
				img.set_pixel(x, y, c.darkened(amount))


static func _img(w: int, h: int) -> Image:
	return Image.create_empty(maxi(w, 1), maxi(h, 1), false, Image.FORMAT_RGBA8)


static func _tex(img: Image) -> ImageTexture:
	return ImageTexture.create_from_image(img)


# --- walkable -------------------------------------------------------------------

## Crates stacked up, or a rain barrel if it is taller than wide.
static func _crate(rng: RandomNumberGenerator, w: int, h: int) -> ImageTexture:
	var img := _img(w, h)
	if h > w:
		VillagePaint.rect(img, 0, 0, w, h, INK)
		for y in range(1, h - 1):
			var bulge := 1 if y > 2 and y < h - 3 else 0
			VillagePaint.rect(img, 1 - bulge + 1, y, w - 4 + bulge * 2, 1, WOOD)
			VillagePaint.put(img, 2 - bulge, y, WOOD_LIT)
		for y: int in [3, h - 5]:
			VillagePaint.rect(img, 1, y, w - 2, 1, Color("4a4a52"))
		VillagePaint.rect(img, 2, 1, w - 4, 2, Color("6f9fc0"))
		return _tex(img)
	var y := 0
	while y < h:
		var ch := mini(rng.randi_range(14, 18), h - y)
		var x := 0
		while x < w:
			var cw := mini(rng.randi_range(14, 20), w - x)
			VillagePaint.rect(img, x, y, cw, ch, INK)
			VillagePaint.rect(img, x + 1, y + 1, cw - 2, ch - 2, WOOD)
			for k in range(y + 4, y + ch - 1, 4):
				VillagePaint.rect(img, x + 1, k, cw - 2, 1, WOOD_DK)
			VillagePaint.rect(img, x + 1, y + 1, cw - 2, 1, WOOD_LIT)
			for k in mini(cw, ch) - 2:
				VillagePaint.put(img, x + 1 + k * (cw - 2) / maxi(ch - 2, 1), y + 1 + k, WOOD_DK)
			x += cw
		y += ch
	return _tex(img)


static func _chimney(w: int, h: int) -> ImageTexture:
	var img := _img(w, h + 4)
	VillagePaint.chimney(img, 1, 4, h + 4, w - 2, false)
	# Twin pots on top.
	for px: int in [w / 3 - 2, 2 * w / 3 - 1]:
		VillagePaint.rect(img, px, 0, 4, 4, INK)
		VillagePaint.rect(img, px + 1, 0, 2, 4, Color("b0684a"))
	return _tex(img)


static func _plank(rng: RandomNumberGenerator, w: int) -> ImageTexture:
	var img := _img(w, 12)
	VillagePaint.rect(img, 0, 0, w, 4, INK)
	VillagePaint.rect(img, 0, 0, w, 3, WOOD)
	VillagePaint.rect(img, 0, 0, w, 1, WOOD_LIT)
	for x in range(3, w - 2, rng.randi_range(9, 13)):
		VillagePaint.put(img, x, 1, Color("4a4a52"))
	# Brackets under each end.
	for bx: int in [2, w - 6]:
		for k in 6:
			VillagePaint.put(img, bx + (k if bx < w / 2 else 3 - k / 2), 4 + k, WOOD_DK)
	return _tex(img)


static func _balcony(rng: RandomNumberGenerator, w: int) -> ImageTexture:
	var img := _img(w, 16)
	VillagePaint.rect(img, 0, 0, w, 4, INK)
	VillagePaint.rect(img, 0, 0, w, 3, WOOD)
	VillagePaint.rect(img, 0, 0, w, 1, WOOD_LIT)
	# A flower box hung under it, and its brackets.
	VillagePaint.rect(img, 6, 6, w - 12, 5, Color("6b4a35"))
	VillagePaint.rect(img, 6, 6, w - 12, 1, Color("8a6240"))
	for x in range(8, w - 8, 3):
		VillagePaint.put(img, x, 5, Color("6f8f3c"))
		if rng.randf() < 0.5:
			VillagePaint.put(img, x, 4, [Color("e8534a"), Color("ffe36a"), Color("c58cf0")][rng.randi() % 3])
	for bx: int in [1, w - 3]:
		VillagePaint.rect(img, bx, 3, 2, 10, WOOD_DK)
	return _tex(img)


# --- scenery --------------------------------------------------------------------

## The broken south gate: two posts, the arch beam fallen and leaning, the
## village's name still on it.
static func _south_gate(rng: RandomNumberGenerator) -> ImageTexture:
	var img := _img(64, 64)
	for px: int in [6, 52]:
		VillagePaint.rect(img, px - 1, 8, 8, 56, INK)
		VillagePaint.rect(img, px, 8, 6, 56, WOOD)
		VillagePaint.rect(img, px, 8, 1, 56, WOOD_LIT)
		VillagePaint.rect(img, px + 5, 8, 1, 56, WOOD_DK)
		VillagePaint.rect(img, px - 1, 6, 8, 3, Color("6a6258"))
	# The beam across the top, cracked and sagging in the middle.
	for k in 62:
		var sag := int(roundf(sin(PI * k / 61.0) * 3.0))
		VillagePaint.rect(img, 1 + k, 6 + sag, 1, 5, WOOD_DK if k % 9 == 0 else WOOD)
		VillagePaint.put(img, 1 + k, 6 + sag, WOOD_LIT)
		VillagePaint.put(img, 1 + k, 10 + sag, INK)
	for k in 4:
		VillagePaint.put(img, 31 + k % 2, 7 + k, INK)
	# The village's name board hangs under it on two ropes (the lettering
	# is drawn on top, see VillageProp).
	VillagePaint.rect(img, 8, 11, 1, 6, Color("c9a27a"))
	VillagePaint.rect(img, 55, 11, 1, 6, Color("c9a27a"))
	VillagePaint.rect(img, 6, 16, 52, 10, INK)
	VillagePaint.rect(img, 7, 17, 50, 8, Color("d9a36a"))
	VillagePaint.rect(img, 7, 17, 50, 1, Color("efc58f"))
	VillagePaint.rect(img, 7, 24, 50, 1, Color("a8703a"))
	# Moss on the posts.
	for i in 12:
		VillagePaint.put(img, rng.randi_range(6, 12), rng.randi_range(20, 60), Color("6a8040"))
		VillagePaint.put(img, rng.randi_range(52, 58), rng.randi_range(20, 60), Color("6a8040"))
	return _tex(img)


static func _well(rng: RandomNumberGenerator) -> ImageTexture:
	var img := _img(30, 44)
	# Roof on two posts.
	VillagePaint.rect(img, 4, 8, 2, 26, WOOD_DK)
	VillagePaint.rect(img, 24, 8, 2, 26, WOOD_DK)
	for k in 6:
		VillagePaint.rect(img, 1 + k, 7 - k, 28 - k * 2, 1, Color("7a4c3a") if k > 0 else INK)
	VillagePaint.rect(img, 1, 8, 28, 1, INK)
	# The crank, the rope and the bucket.
	VillagePaint.rect(img, 6, 13, 18, 2, WOOD)
	VillagePaint.rect(img, 15, 15, 1, 9, Color("c9a27a"))
	VillagePaint.rect(img, 13, 23, 5, 4, Color("6b4a35"))
	VillagePaint.rect(img, 13, 23, 5, 1, Color("8a8a92"))
	# The stone ring.
	for y in range(30, 44):
		for x in range(2, 28):
			var c: Color = VillagePaint.STONE[((x + (y / 3) * 2) / 5 + y / 3) % 4]
			if (y - 30) % 3 == 2 or (x + ((y / 3) % 2) * 2) % 5 == 0:
				c = Color("6a6258")
			VillagePaint.put(img, x, y, c)
	VillagePaint.rect(img, 1, 29, 28, 2, Color("b8ae9e"))
	VillagePaint.rect(img, 1, 28, 28, 1, INK)
	for i in 6:
		VillagePaint.put(img, rng.randi_range(3, 26), rng.randi_range(31, 42), Color("6a8040"))
	return _tex(img)


## The cellar under the storehouse: a dim stone vault, shelves of jars,
## barrels and a cold lamp.
static func _cellar(rng: RandomNumberGenerator, w: int) -> ImageTexture:
	var h := 44
	var img := _img(w, h)
	VillagePaint.stone_wall(img, rng, 0, w, 0, h)
	_dim(img, 0.55)
	for sx in range(60, w - 40, 90):
		VillagePaint.rect(img, sx, 14, 40, 2, WOOD)
		VillagePaint.rect(img, sx, 30, 40, 2, WOOD)
		for k in range(sx + 2, sx + 38, 6):
			VillagePaint.rect(img, k, 10, 4, 4, Color("6f9fc0"))
			VillagePaint.rect(img, k, 11, 4, 3, [Color("a33236"), Color("c98a2b"), Color("6a8040")][(k / 6) % 3])
			VillagePaint.rect(img, k, 26, 4, 4, Color("6f9fc0"))
	return _tex(img)


## A fruit tree: a stout trunk and a round crown dotted with fruit.
## Index 0 and 1 are apple trees; 2 is the tall old pear.
static func _orchard(rng: RandomNumberGenerator, index: int) -> ImageTexture:
	var tall := index == 2
	var w := 104 if tall else 92
	var h := 170 if tall else 120
	var img := _img(w, h)
	var cx := w / 2
	var bark := Color("6e4429")
	for y in range(h - (150 if tall else 80), h):
		var half := 3 + (2 if y > h - 10 else 0)
		VillagePaint.rect(img, cx - half, y, half * 2 + 1, 1, bark)
		VillagePaint.put(img, cx - half, y, Color("94603a"))
		VillagePaint.put(img, cx + half, y, Color("4a2c1a"))
	var dark := Color("3f6a2a")
	var mid := Color("5d8a30")
	var lit := Color("8fb840")
	var crown_y := 44 if tall else 40
	for i in (26 if tall else 20):
		var r := rng.randi_range(9, 15)
		var bx := cx + rng.randi_range(-w / 2 + r + 2, w / 2 - r - 2)
		var by := crown_y + rng.randi_range(-30 if tall else -24, 24 if tall else 18)
		for yy in range(-r, r + 1):
			for xx in range(-r, r + 1):
				if Vector2(xx, yy).length() > r:
					continue
				var shade := (xx + yy) / (r * 2.0)
				var c := lit if shade < -0.35 else (dark if shade > 0.25 else mid)
				if Sprites.bayer(bx + xx, by + yy) < 0.2 and c == mid:
					c = dark
				VillagePaint.put(img, bx + xx, by + yy, c)
	# Fruit.
	var fruit := Color("c3cf5a") if tall else Color("d8463a")
	for i in 18:
		var fx := cx + rng.randi_range(-w / 2 + 8, w / 2 - 8)
		var fy := crown_y + rng.randi_range(-20, 24)
		if img.get_pixel(fx, fy).a > 0.0:
			VillagePaint.rect(img, fx, fy, 2, 2, fruit)
			VillagePaint.put(img, fx, fy, fruit.lightened(0.4))
	return _tex(img)


## The burst storehouse: plank walls, the loft, the roof stove in.
static func _barn(rng: RandomNumberGenerator) -> ImageTexture:
	var w := 164
	var h := 112
	var img := _img(w, h)
	VillagePaint.board_wall(img, 2, w - 2, 36, h, [Color("5e3a28"), Color("553424"), Color("66402c")])
	# Posts and the loft's beam ends.
	for px: int in [2, w / 2 - 1, w - 6]:
		VillagePaint.rect(img, px, 36, 4, h - 36, WOOD_DK)
	# Hay spilling out of the loft.
	for i in 40:
		var hx := rng.randi_range(8, w - 8)
		VillagePaint.rect(img, hx, 56 + rng.randi_range(-3, 1), rng.randi_range(2, 5), 1, Color("d8b86e"))
	# The roof: broken shingles, its ridge a walkway, a big hole stove in.
	VillagePaint.roof(img, rng, 0, w, 20, 38, "shingle", VillagePaint.SHINGLE)
	VillagePaint.roof_hole(img, rng, 60, 24, 26, 12)
	VillagePaint.roof_hole(img, rng, 120, 26, 14, 9)
	return _tex(img)


static func _garden(rng: RandomNumberGenerator, w: int) -> ImageTexture:
	var img := _img(w, 40)
	for x in range(0, w, 14):
		VillagePaint.rect(img, x, 34, 10, 6, Color("4c3326"))
		VillagePaint.rect(img, x, 34, 10, 1, Color("664836"))
		for k in 3:
			VillagePaint.put(img, x + 2 + k * 3, 32, Color("5d7f2f"))
			VillagePaint.put(img, x + 2 + k * 3, 31, Color("85a046"))
			VillagePaint.put(img, x + 1 + k * 3, 33, Color("5d7f2f"))
	# A scarecrow with a patched coat and a straw hat.
	var sx := w - 30
	VillagePaint.rect(img, sx, 8, 2, 32, WOOD_DK)
	VillagePaint.rect(img, sx - 8, 14, 18, 2, WOOD_DK)
	VillagePaint.rect(img, sx - 4, 12, 10, 12, Color("5d7fb0"))
	VillagePaint.rect(img, sx - 2, 16, 3, 3, Color("d0463b"))
	VillagePaint.rect(img, sx - 2, 4, 6, 7, Color("efe2c4"))
	VillagePaint.rect(img, sx - 5, 3, 12, 2, Color("d8b86e"))
	VillagePaint.rect(img, sx - 2, 0, 6, 3, Color("d8b86e"))
	VillagePaint.put(img, sx, 6, INK)
	VillagePaint.put(img, sx + 2, 6, INK)
	# A low fence along the back.
	for x in range(0, w - 40, 8):
		VillagePaint.rect(img, x, 24, 2, 10, WOOD)
	VillagePaint.rect(img, 0, 26, w - 40, 1, WOOD_DK)
	for i in 6:
		VillagePaint.put(img, rng.randi_range(0, w - 1), rng.randi_range(30, 33), Color("e8d26a"))
	return _tex(img)


static func _henhouse(_rng: RandomNumberGenerator) -> ImageTexture:
	var img := _img(62, 72)
	# Stilts.
	for px: int in [6, 52]:
		VillagePaint.rect(img, px, 36, 3, 36, WOOD_DK)
	# The coop and its roof.
	VillagePaint.board_wall(img, 4, 58, 14, 36, [Color("c08a5a"), Color("b07848"), Color("d09a68")])
	for k in 7:
		VillagePaint.rect(img, 1 + k, 13 - k, 60 - k * 2, 1, Color("7a4c3a") if k > 0 else INK)
	VillagePaint.rect(img, 24, 22, 10, 14, INK)
	# A ramp down, and a hen peering out.
	for k in 24:
		VillagePaint.put(img, 34 + k, 36 + k, WOOD)
	VillagePaint.rect(img, 27, 27, 5, 4, Color("fff8ea"))
	VillagePaint.put(img, 31, 28, INK)
	VillagePaint.put(img, 32, 29, Color("ef7b2f"))
	VillagePaint.put(img, 28, 26, Color("e8534a"))
	return _tex(img)


## A cottage at the orchard's end, with a pie cooling on the sill.
static func _house(rng: RandomNumberGenerator) -> ImageTexture:
	var img := _img(132, 92)
	VillagePaint.chimney(img, 100, 2, 30, 9, false)
	VillagePaint.timbered_wall(img, rng, 8, 124, 40, 92, 0.3)
	VillagePaint.roof(img, rng, 2, 130, 10, 42, "thatch", VillagePaint.THATCH_WET)
	VillagePaint.window(img, 38, 52, 12, 10, "dark", Color("5d7fb0"))
	VillagePaint.door(img, 80, 70, 12, 22, Color("6a8a5a"))
	return _tex(img)


# --- bunting ----------------------------------------------------------------------

## Strings of little flags across the square: one more for every favour done.
static func draw_bunting(ci: CanvasItem, tasks: VillageTasks, t: float) -> void:
	if tasks == null:
		return
	var shown := tasks.done_count()
	for i in mini(shown, BUNTING.size()):
		var a: Vector2 = BUNTING[i][0]
		var b: Vector2 = BUNTING[i][1]
		var n := int((b.x - a.x) / 2.0)
		for k in n + 1:
			var u := float(k) / n
			var p := a.lerp(b, u) + Vector2(0, roundf(sin(PI * u) * 12.0))
			ci.draw_rect(Rect2(p.round(), Vector2.ONE), Color("4a3022"))
		for k in range(1, n / 4):
			var u := float(k * 4) / n
			var p := (a.lerp(b, u) + Vector2(0, roundf(sin(PI * u) * 12.0) + 1)).round()
			var sway := 1 if sin(t * 3.0 + k) > 0.6 else 0
			var c: Color = FLAGS[(k + i) % FLAGS.size()]
			ci.draw_rect(Rect2(p, Vector2(3, 1)), c)
			ci.draw_rect(Rect2(p + Vector2(sway, 1), Vector2(2, 1)), c)
			ci.draw_rect(Rect2(p + Vector2(sway + 1 - sway, 2), Vector2(1, 1)), c.darkened(0.2))
