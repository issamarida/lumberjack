class_name CaveArt
## The crystal cave's palette and its painting helpers: hexagonal crystal
## prisms with a lit face, a mid face and a shadow face, cool slate rock
## (the shared boulder tile, recoloured), and the stalactite that falls to
## meet the axe. Everything is painted into Images once and baked.

const INK := Color("0b0f24")
## Crystal faces, dark to light, plus the white of a glint.
const CRYSTAL := [Color("1b2c66"), Color("2c56a8"), Color("4f93e0"), Color("98d6ff"), Color("e9fbff")]
## Bell crystals and the glass they grow, by tone: amethyst and emerald.
const AMETHYST := [Color("26124a"), Color("46247f"), Color("7a4cd6"), Color("b48cff"), Color("f1e6ff")]
const EMERALD := [Color("0c3326"), Color("176146"), Color("2fa36a"), Color("7fe3a6"), Color("e6fff0")]
## Crystals that have gone dark: the same shapes, grey and cracked.
const HUSK := [Color("1c1f2c"), Color("2c3142"), Color("434a60"), Color("5f6880"), Color("8a93a8")]
## Slate, darkest to lightest, for the walls and pillars.
const SLATE := [Color("14151f"), Color("1d1f2c"), Color("272a3a"), Color("33374b"), Color("41465d"), Color("555b75"), Color("6d7590")]
const RIM := Color("9aa3bd")
const RIM_HI := Color("c4cbe0")
const WET := Color("7f8aa8")
const MORTAR := Color("0e0f17")

static var _rock: Image
static var _cache := {}


## A bell's colour set by tone name ("violet" or "green").
static func tone(tone_name: String) -> Array:
	return EMERALD if tone_name == "green" else AMETHYST


## A hexagonal crystal standing on `base` (its foot, centre), leaning by
## `tilt` radians: width `w`, height `h` to the tip. `shades` picks the
## colour set (CRYSTAL or HUSK).
static func prism(img: Image, base: Vector2, w: float, h: float, tilt: float, shades: Array = CRYSTAL, cracked := false) -> void:
	var half := w / 2.0
	var tip := maxf(w * 0.9, 3.0)
	var c := cos(-tilt)
	var s := sin(-tilt)
	# Only look inside the box the leaning crystal covers.
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for corner: Vector2 in [Vector2(-half, 0.0), Vector2(half, 0.0), Vector2(-half, h), Vector2(half, h)]:
		var q := base + Vector2(corner.x * c + corner.y * s, corner.x * s - corner.y * c)
		lo = lo.min(q)
		hi = hi.max(q)
	var cells := {}
	for y in range(floori(lo.y) - 1, ceili(hi.y) + 1):
		for x in range(floori(lo.x) - 1, ceili(hi.x) + 1):
			# Into the crystal's own frame: u across, v up from the foot.
			var rx := x + 0.5 - base.x
			var ry := base.y - (y + 0.5)
			var u := rx * c - ry * s
			var v := rx * s + ry * c
			if absf(u) > half or v < 0.0 or v > h - tip * absf(u) / half:
				continue
			cells[Vector2i(x, y)] = Vector2(u, v)
	for p: Vector2i in cells:
		var uv: Vector2 = cells[p]
		var edge := not (cells.has(p + Vector2i.LEFT) and cells.has(p + Vector2i.RIGHT) and cells.has(p + Vector2i.UP) and cells.has(p + Vector2i.DOWN))
		var col: Color
		var third := half / 3.0
		if edge:
			col = INK
		elif uv.x < -third:
			col = shades[3]          # the lit face
		elif uv.x <= third:
			col = shades[2]          # the face toward us
		else:
			col = shades[1]          # the shadow face
		if not edge:
			# Ridges where the faces meet, and a bright edge up the lit side.
			if absf(uv.x + third) < 0.5:
				col = shades[4] if uv.y > h * 0.35 else shades[3]
			elif absf(uv.x - third) < 0.5:
				col = shades[1].darkened(0.2)
			# The tip's facets: lighter on the left, darker on the right.
			if uv.y > h - tip:
				col = shades[4] if uv.x < -third * 0.5 else (shades[3] if uv.x < third else shades[2])
			# Deep down near the foot the crystal clouds over.
			if uv.y < 2.0:
				col = shades[0]
		Branch.put(img, p.x, p.y, col)
	if cracked and cells.size() > 12:
		# A dark crack zig-zagging across the dead crystal.
		var keys := cells.keys()
		var at: Vector2i = keys[keys.size() / 2]
		for k in 6:
			if cells.has(at):
				Branch.put(img, at.x, at.y, INK)
			at += Vector2i(1 if k % 2 == 0 else 0, -1)


## A cluster of prisms fanning out of one spot, tallest at the back.
static func cluster(img: Image, foot: Vector2, size: float, rng: RandomNumberGenerator, shades: Array = CRYSTAL, cracked := false) -> void:
	var count := 3 + int(size * 1.5) + rng.randi_range(0, 1)
	var specs: Array = []
	for i in count:
		var side := (float(i) / maxf(count - 1, 1) - 0.5) * 2.0
		var tilt := side * 0.55 + rng.randf_range(-0.12, 0.12)
		var h := size * rng.randf_range(16.0, 30.0) * (1.0 - absf(side) * 0.45)
		var w := clampf(h * rng.randf_range(0.26, 0.36), 4.0, 15.0)
		var off := Vector2(side * size * 6.0 + rng.randf_range(-2.0, 2.0), rng.randf_range(-1.0, 2.0))
		specs.append([h, foot + off, w, tilt])
	specs.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for sp: Array in specs:
		prism(img, sp[1], sp[2], sp[0], sp[3], shades, cracked and rng.randf() < 0.6)


## A tileable field of layered slate: flat blocks stacked in strata (the
## same Voronoi idea as the boulder tile outside, squashed flat), each block
## catching light on its top edge, dark seams between them.
static func rock_tile() -> Image:
	if _rock:
		return _rock
	const SIZE := 192
	const CW := 24.0
	const CH := 8.0
	var nx := int(SIZE / CW)
	var ny := int(SIZE / CH)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7171
	var pts: Array[Vector2] = []
	var cols: Array[int] = []
	for cy in ny:
		var row_shift := rng.randf_range(0.0, 1.0)
		for cx in nx:
			pts.append(Vector2((cx + row_shift * 0.5 + rng.randf_range(0.1, 0.6)) * CW, (cy + rng.randf_range(0.3, 0.7)) * CH))
			cols.append([2, 3, 3, 4, 2, 3, 5][rng.randi() % 7])
	var img := Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	for y in SIZE:
		for x in SIZE:
			var gx := int(x / CW)
			var gy := int(y / CH)
			var d1 := 1e9
			var d2 := 1e9
			var best := 0
			var best_pt := Vector2.ZERO
			for oy in range(-1, 2):
				for ox in range(-1, 2):
					var cx := posmod(gx + ox, nx)
					var cy := posmod(gy + oy, ny)
					var q := pts[cy * nx + cx] + Vector2((gx + ox - cx) * CW, (gy + oy - cy) * CH)
					# Squash the distance so cells come out long and flat.
					var dv := Vector2(x - q.x, (y - q.y) * 2.6)
					var d := dv.length_squared()
					if d < d1:
						d2 = d1
						d1 = d
						best = cy * nx + cx
						best_pt = q
					elif d < d2:
						d2 = d
			var edge := sqrt(d2) - sqrt(d1)
			var i: int = cols[best]
			var c: Color
			if edge < 1.6:
				c = MORTAR
			elif y - best_pt.y < -CH * 0.28 and edge < 6.0:
				c = SLATE[mini(i + 1, 6)]        # the lit top of the block
			elif y - best_pt.y > CH * 0.3:
				c = SLATE[i - 1]                 # its shadowed underside
			else:
				c = SLATE[i]
			if (x * 7 + y * 13) % 29 == 0:
				c = c.lightened(0.08)             # grit
			img.set_pixel(x, y, c)
	_rock = img
	return _rock


## A pillar of slate rising from the deep: a pale wet rim on top with little
## stalagmite nubs and crystal splinters, boulders below with blue veins,
## a lit left edge and a dark right one. `h` is from the top to the bottom.
static func pillar(w: int, h: int, s: int, lip := 2, nub := 5) -> ImageTexture:
	var key := "pillar%d:%d:%d" % [w, h, s]
	if _cache.has(key):
		return _cache[key]
	var rng := RandomNumberGenerator.new()
	rng.seed = s * 7393 + w
	var iw := w + lip * 2
	var top := nub
	var img := Image.create_empty(iw, h + top, false, Image.FORMAT_RGBA8)
	var tile := rock_tile()
	var half := tile.get_width() / 2
	for by in range(top + 2, top + h, half):
		for bx in range(lip, iw - lip, half):
			var src := Vector2i(rng.randi_range(0, half), rng.randi_range(0, half))
			var size := Vector2i(mini(half, iw - lip - bx), mini(half, top + h - by))
			img.blit_rect(tile, Rect2i(src, size), Vector2i(bx, by))
	# Rough sides: lit on the left, in shadow on the right.
	for y in range(top + 2, top + h):
		var bite := 1 if rng.randf() < 0.3 else 0
		for k in bite:
			img.set_pixel(lip + k, y, Color.TRANSPARENT)
		img.set_pixel(lip + bite, y, SLATE[5])
		img.set_pixel(iw - lip - 1, y, SLATE[0])
		img.set_pixel(iw - lip - 2, y, SLATE[1] if rng.randf() < 0.6 else MORTAR)
	# Water stains running down the face.
	for i in maxi(1, w / 30):
		var wx := rng.randi_range(lip + 3, iw - lip - 4)
		for k in rng.randi_range(8, 30):
			Branch.put(img, wx, top + 3 + k, SLATE[4] if k % 3 else WET)
	# Blue crystal veins in the rock.
	for i in maxi(1, w * h / 2600):
		var p := Vector2i(rng.randi_range(lip + 4, iw - lip - 6), top + rng.randi_range(10, maxi(11, mini(h - 20, 90))))
		for k in rng.randi_range(3, 7):
			Branch.put(img, p.x, p.y, CRYSTAL[1])
			Branch.put(img, p.x + 1, p.y, CRYSTAL[2])
			Branch.put(img, p.x, p.y - 1, CRYSTAL[3] if rng.randf() < 0.4 else CRYSTAL[1])
			p += Vector2i(rng.randi_range(-1, 2), rng.randi_range(-1, 1))
	# The top: a pale rim catching the light, a darker band under it.
	img.fill_rect(Rect2i(0, top, iw, 1), RIM)
	img.fill_rect(Rect2i(0, top + 1, iw, 2), SLATE[4])
	for x in iw:
		if rng.randf() < 0.3:
			img.set_pixel(x, top, RIM_HI)
		if rng.randf() < 0.4:
			img.set_pixel(x, top + 1, SLATE[5])
		if rng.randf() < 0.25:
			# Drips of limestone hanging off the lip.
			for k in rng.randi_range(1, 3):
				Branch.put(img, x, top + 3 + k, SLATE[3] if k < 2 else SLATE[2])
	# Stalagmite nubs and crystal splinters poking up from the top.
	var x := rng.randi_range(2, 8)
	while nub >= 2 and x < iw - 3:
		if rng.randf() < 0.55:
			var nh := rng.randi_range(1, nub - 1)
			for k in nh:
				Branch.put(img, x, top - 1 - k, SLATE[4] if k < nh - 1 else RIM)
				if k == 0:
					Branch.put(img, x + 1, top - 1, SLATE[3])
		else:
			var ch := rng.randi_range(2, nub)
			for k in ch:
				Branch.put(img, x, top - 1 - k, CRYSTAL[3] if k == ch - 1 else CRYSTAL[2])
				Branch.put(img, x + 1, top - 1 - k, CRYSTAL[1])
		x += rng.randi_range(5, 13)
	for y in range(top, top + 2):
		img.set_pixel(0, y, Color.TRANSPARENT)
		img.set_pixel(iw - 1, y, Color.TRANSPARENT)
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex


## Darkness creeping up from below, ordered-dithered; shared by every pillar.
static func depth_fade() -> Texture2D:
	if _cache.has("fade"):
		return _cache["fade"]
	var h := 300
	var img := Image.create_empty(4, h, false, Image.FORMAT_RGBA8)
	var dark := Color("05060b")
	for y in h:
		var v := clampf((y - 30.0) / 90.0, 0.0, 1.0)
		for x in 4:
			var level := floorf(v * 4.0 + Sprites.bayer(x, y))
			if level > 0.0:
				img.set_pixel(x, y, Color(dark, minf(level / 4.0, 1.0)))
	var tex := ImageTexture.create_from_image(img)
	_cache["fade"] = tex
	return tex


## The stalactite that cracks off the ceiling: wet slate with a crystal tip.
const STALACTITE := [
	"KKKKKKK",
	"KsSSSsK",
	"KsSSssK",
	".KsSsK.",
	".KsSsK.",
	"..KSK..",
	"..KcK..",
	"..KCK..",
	"...K...",
]
## Just its crystal tip, drawn self-lit so a falling one shows in the dark.
const STALACTITE_TIP := [
	".......",
	".......",
	".......",
	".......",
	".......",
	".......",
	"...c...",
	"..cCc..",
	"...C...",
]
const STALACTITE_PAL := {
	"K": Color("0b0f24"), "S": Color("6d7590"), "s": Color("41465d"),
	"C": Color("e9fbff"), "c": Color("4f93e0"),
}


static func stalactite() -> Texture2D:
	if not _cache.has("stalactite"):
		_cache["stalactite"] = Sprites.make(STALACTITE, STALACTITE_PAL)
	return _cache["stalactite"]


static func stalactite_tip() -> Texture2D:
	if not _cache.has("stalactite_tip"):
		var pal := STALACTITE_PAL.duplicate()
		pal["c"] = Color(0.31, 0.58, 0.88, 0.7)
		_cache["stalactite_tip"] = Sprites.make(STALACTITE_TIP, pal)
	return _cache["stalactite_tip"]


## Where the glow-worms live on a lip of rock `w` wide, relative to its top
## left corner: a cluster of three at each end (the first six spots, they
## mark the edges), then one every 9-14 px along the dark band under the rim.
static func worm_spots(w: int, s: int) -> PackedVector2Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = s * 6151 + w
	var out := PackedVector2Array([
		Vector2(-1, 2), Vector2(0, 2), Vector2(-1, 3),
		Vector2(w, 2), Vector2(w - 1, 2), Vector2(w, 3),
	])
	var x := rng.randi_range(5, 9)
	while x < w - 5:
		out.append(Vector2(x, 2 + rng.randi_range(0, 1)))
		x += rng.randi_range(9, 14)
	return out


## A tiny lantern carried at the hip: brass, glass and flame.
const LANTERN := [
	".k.",
	"kFk",
	"kLk",
	"kkk",
]


static func hip_lantern() -> Texture2D:
	if not _cache.has("hip_lantern"):
		_cache["hip_lantern"] = Sprites.make(LANTERN, {"k": Color("6b4a24"), "F": Color("fff2b0"), "L": Color("ffb84a")})
	return _cache["hip_lantern"]


## A soft halo of hard pixels (three dithered steps), in any colour.
static func halo(radius: int, color: Color, strength := 0.16) -> Texture2D:
	var key := "halo%d%s%.2f" % [radius, color.to_html(), strength]
	if _cache.has(key):
		return _cache[key]
	var size := radius * 2 + 1
	var img := Image.create_empty(size, size, false, Image.FORMAT_RGBA8)
	for y in size:
		for x in size:
			var d := Vector2(x - radius, y - radius).length() / radius
			var v := clampf(1.0 - d, 0.0, 1.0)
			var level := floorf(v * 3.0 + Sprites.bayer(x, y))
			if level > 0.0:
				img.set_pixel(x, y, Color(color, minf(level, 3.0) * strength))
	var t := ImageTexture.create_from_image(img)
	_cache[key] = t
	return t
