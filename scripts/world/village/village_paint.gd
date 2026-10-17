class_name VillagePaint
## Brushes for baking the storm village's buildings into images: thatch and
## shingle roofs, plaster and timber, boards, stone, windows and doors. Every
## brush paints hard pixels (with Branch.put / fill_rect) and dithers its
## shading, so the houses sit on the same grid as everything else.

const INK := Color("2b1a17")
const THATCH := [Color("c9a35a"), Color("b38c48"), Color("d8b86e"), Color("9c763a")]
const THATCH_WET := [Color("8f7a52"), Color("7c6844"), Color("9c8a60"), Color("675638")]
const THATCH_NEW := [Color("e6c878"), Color("d8b45e"), Color("f2d98e"), Color("c49e4c")]
const SHINGLE := [Color("8a5a46"), Color("7a4c3a"), Color("9a6a52")]
const SHINGLE_NEW := [Color("c08a5a"), Color("b07848"), Color("d09a68")]
const SLATE := [Color("5e6674"), Color("525a66"), Color("6a7280")]
const PLASTER := Color("e8dcc4")
const PLASTER_DK := Color("c8b89c")
const TIMBER := Color("5e3a22")
const BOARD := [Color("8a6a4e"), Color("7a5c42"), Color("94735a")]
const BOARD_BLUE := [Color("6c8496"), Color("5e7486"), Color("7a92a2")]
const STONE := [Color("a39a8c"), Color("948b7e"), Color("b1a898"), Color("8a8174")]
const GLASS_DARK := Color("2e3440")
const GLASS_LIT := Color("ffd37a")
const RAFTER := Color("3e2a1e")
const HOLE := Color("1e1612")


static func put(img: Image, x: int, y: int, c: Color) -> void:
	Branch.put(img, x, y, c)


static func rect(img: Image, x: int, y: int, w: int, h: int, c: Color) -> void:
	if w <= 0 or h <= 0:
		return
	var r := Rect2i(x, y, w, h).intersection(Rect2i(0, 0, img.get_width(), img.get_height()))
	if r.size.x > 0 and r.size.y > 0:
		img.fill_rect(r, c)


## A roof seen from its long side: a trapezoid from the ridge down to the
## eaves, a little wider at the bottom. `kind` "thatch", "shingle", "slate".
## Returns the rows' left/right edges so holes and patches can follow them.
static func roof(img: Image, rng: RandomNumberGenerator, x0: int, x1: int, top: int, bottom: int, kind: String, palette: Array) -> void:
	var h := bottom - top
	for y in range(top, bottom):
		var k := float(y - top) / h
		var inset := int(roundf((1.0 - k) * 6.0))
		for x in range(x0 + inset, x1 - inset):
			var c: Color
			match kind:
				"thatch":
					# Shaggy vertical straw, combed in layers.
					var layer := (y - top) / 5
					var n := (x * 7 + layer * 13 + rng.randi_range(0, 2)) % palette.size()
					c = palette[n]
					if (y - top) % 5 == 4:
						c = (palette[3] as Color).darkened(0.1)
				"shingle", "slate":
					var row := (y - top) / 4
					var off := (row % 2) * 3
					c = palette[((x + off) / 6 + row) % palette.size()]
					if (y - top) % 4 == 3 or (x + off) % 6 == 0:
						c = (palette[1] as Color).darkened(0.3)
			# Light along the top, shade under the eaves.
			if y - top < 2:
				c = c.lightened(0.18)
			elif bottom - y <= 2:
				c = c.darkened(0.3)
			put(img, x, y, c)
		put(img, x0 + inset - 1, y, INK)
		put(img, x1 - inset, y, INK)
	rect(img, x0 + 6, top - 1, x1 - x0 - 12, 1, INK)
	rect(img, x0, bottom, x1 - x0, 1, INK)
	# A ridge cap along the top.
	rect(img, x0 + 6, top, x1 - x0 - 12, 2, (palette[3] as Color).darkened(0.15) if kind == "thatch" else (palette[0] as Color).lightened(0.1))


## A ragged hole torn in a roof, rafters showing in the dark.
static func roof_hole(img: Image, rng: RandomNumberGenerator, cx: int, top: int, w: int, h: int) -> void:
	for y in h:
		var half := int(roundf(w / 2.0 * sin(PI * (y + 0.5) / h))) + rng.randi_range(-1, 1)
		for x in range(-half, half + 1):
			put(img, cx + x, top + y, HOLE)
		put(img, cx - half - 1, top + y, INK)
		put(img, cx + half + 1, top + y, INK)
	for x in range(-w / 2 + 1, w / 2, 4):
		for y in range(1, h - 1):
			put(img, cx + x + y / 3, top + y, RAFTER)


## A neat patch over where the hole was: fresh straw or new shingles.
static func roof_patch(img: Image, _rng: RandomNumberGenerator, cx: int, top: int, w: int, h: int, kind: String) -> void:
	var pal: Array = THATCH_NEW if kind == "thatch" else SHINGLE_NEW
	for y in range(-1, h + 1):
		for x in range(-w / 2 - 1, w / 2 + 2):
			var c: Color = pal[(x + 20 + (y / 4) * 3) / (3 if kind == "thatch" else 5) % pal.size()]
			if kind != "thatch" and (y + 8) % 4 == 3:
				c = c.darkened(0.25)
			put(img, cx + x, top + y, c)
	# Fresh pegs or a binding cord.
	for x in range(-w / 2, w / 2 + 1, 4):
		put(img, cx + x, top + h / 2, Color("fff1cf") if kind == "thatch" else Color("5e3a22"))


## Plaster panels framed in dark timber (posts, rails and braces).
static func timbered_wall(img: Image, rng: RandomNumberGenerator, x0: int, x1: int, top: int, bottom: int, wet: float) -> void:
	var plaster := PLASTER.lerp(Color("b8b0a0"), wet)
	rect(img, x0, top, x1 - x0, bottom - top, plaster)
	for i in (x1 - x0) * (bottom - top) / 20:
		put(img, rng.randi_range(x0, x1 - 1), rng.randi_range(top, bottom - 1), PLASTER_DK.lerp(Color("9a9284"), wet))
	# Damp creeping up from the ground.
	for x in range(x0, x1):
		for y in range(bottom - 6, bottom):
			if Sprites.bayer(x, y) < (y - (bottom - 6)) / 6.0 * (0.4 + wet * 0.5):
				put(img, x, y, plaster.darkened(0.2))
	rect(img, x0, top, x1 - x0, 2, TIMBER)
	rect(img, x0, bottom - 2, x1 - x0, 2, TIMBER)
	var bay := 18
	var x := x0
	while x < x1:
		rect(img, x, top, 2, bottom - top, TIMBER)
		x += bay
	rect(img, x1 - 2, top, 2, bottom - top, TIMBER)
	rect(img, x0, top + (bottom - top) / 2, x1 - x0, 1, TIMBER)


static func board_wall(img: Image, x0: int, x1: int, top: int, bottom: int, pal: Array) -> void:
	for x in range(x0, x1):
		var plank := (x - x0) / 5
		var c: Color = pal[plank % pal.size()]
		rect(img, x, top, 1, bottom - top, c)
		if (x - x0) % 5 == 0:
			rect(img, x, top, 1, bottom - top, (pal[1] as Color).darkened(0.35))
	for y in range(top + 3, bottom, 9):
		for x in range(x0 + 2, x1, 5):
			put(img, x, y, (pal[0] as Color).darkened(0.5))


static func stone_wall(img: Image, rng: RandomNumberGenerator, x0: int, x1: int, top: int, bottom: int) -> void:
	rect(img, x0, top, x1 - x0, bottom - top, Color("6a6258"))
	var y := top
	var row := 0
	while y < bottom:
		var rh := rng.randi_range(4, 6)
		var x := x0 - (row % 2) * 4
		while x < x1:
			var w := rng.randi_range(6, 11)
			var c: Color = STONE[rng.randi() % STONE.size()]
			rect(img, maxi(x, x0), y, mini(w - 1, x1 - maxi(x, x0)), rh - 1, c)
			rect(img, maxi(x, x0), y, mini(w - 2, x1 - maxi(x, x0)), 1, c.lightened(0.12))
			x += w
		y += rh
		row += 1


## A window with a sill and shutters. `state`: "dark", "broken", "lit".
static func window(img: Image, x: int, y: int, w: int, h: int, state: String, shutter: Color) -> void:
	rect(img, x - 1, y - 1, w + 2, h + 2, INK)
	rect(img, x, y, w, h, GLASS_LIT if state == "lit" else GLASS_DARK)
	if state == "lit":
		rect(img, x, y, w, 1, Color("fff2b0"))
		rect(img, x + w / 2, y, 1, h, Color("c98a2b"))
		rect(img, x, y + h / 2, w, 1, Color("c98a2b"))
	else:
		rect(img, x + w / 2, y, 1, h, TIMBER)
		rect(img, x, y + h / 2, w, 1, TIMBER)
		put(img, x + 1, y + 1, Color("6e7a8a"))
	if state == "broken":
		# A pane knocked out, a shard left in the frame.
		rect(img, x, y, w / 2, h / 2, HOLE)
		put(img, x + 1, y + h / 2 - 2, Color("9aa6b4"))
	rect(img, x - 2, y + h + 1, w + 4, 2, TIMBER)
	put(img, x - 2, y + h + 1, Color("8a6240"))
	# Shutters: both open and straight, or one hanging off its hinge.
	rect(img, x - 4, y, 3, h, shutter)
	rect(img, x - 4, y, 1, h, shutter.darkened(0.3))
	if state != "broken":
		rect(img, x + w + 1, y, 3, h, shutter)
		rect(img, x + w + 3, y, 1, h, shutter.darkened(0.3))
	else:
		for k in h:
			put(img, x + w + 1 + k / 3, y + 2 + k, shutter)
			put(img, x + w + 2 + k / 3, y + 2 + k, shutter.darkened(0.2))


static func door(img: Image, x: int, y: int, w: int, h: int, c: Color) -> void:
	rect(img, x - 1, y - 1, w + 2, h + 1, INK)
	rect(img, x, y, w, h, c)
	for k in range(x + 2, x + w, 3):
		rect(img, k, y, 1, h, c.darkened(0.25))
	rect(img, x, y + 3, w, 1, c.darkened(0.35))
	rect(img, x, y + h - 4, w, 1, c.darkened(0.35))
	put(img, x + w - 2, y + h / 2, Color("e8c060"))


static func chimney(img: Image, x: int, top: int, bottom: int, w: int, broken: bool) -> void:
	rect(img, x - 1, top - 1, w + 2, bottom - top + 1, INK)
	for y in range(top, bottom):
		for xx in range(x, x + w):
			var brick := ((y - top) / 3 + (xx - x + ((y - top) / 3 % 2) * 2) / 4) % 3
			var c: Color = [Color("a0583e"), Color("8c4a34"), Color("b0684a")][brick]
			if (y - top) % 3 == 2:
				c = Color("5e3a2a")
			put(img, xx, y, c)
	if broken:
		# The pot knocked off, a crumbled top.
		put(img, x, top, Color(0, 0, 0, 0))
		put(img, x + w - 1, top, Color(0, 0, 0, 0))
		put(img, x + w - 2, top, Color(0, 0, 0, 0))
		put(img, x + w - 1, top + 1, Color(0, 0, 0, 0))
	else:
		rect(img, x - 1, top - 3, w + 2, 3, INK)
		rect(img, x, top - 2, w, 2, Color("c07a5a"))
