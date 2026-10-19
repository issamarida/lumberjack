class_name FrostArt
## The First Frost Pass, painted: everything up here is cold. Blue-black
## slate under a heavy cap of new snow, moonlight along the western edges,
## ice in the cracks and hanging from every lip, pines bowed under snow.
## The only warm colour on the whole mountain is fire (Campfire).
##
## Pixel art baked once into textures, like every other place in the game:
## flat colour ramps, hard edges, ordered dithering where light falls off.

## Snow, from moonlit to deep shadow.
const SNOW := [Color("f4f8ff"), Color("dfe8f8"), Color("c3d0ee"), Color("9eadda"), Color("7584bd")]
## Slate, darkest to lightest, its joints, and its moonlit and shadowed edges.
const ROCK := [Color("161a30"), Color("1f2440"), Color("292f52"), Color("343c66"), Color("454f7e")]
const JOINT := Color("10132a")
const MOON_EDGE := Color("7d8ac0")
const DARK_EDGE := Color("0f1226")
## Ice: deep, body, shine.
const ICE := [Color("4f86c6"), Color("86c2ec"), Color("c8ecff"), Color("ffffff")]
## Pine needles under snow.
const NEEDLE := [Color("0f1f2c"), Color("16303c"), Color("21404c")]
## What the depths fade into.
const ABYSS := Color("070a18")

## How tall the fade is: solid dark below it.
const FADE_H := 180.0

static var _fade: Texture2D


## Darkness rising out of the gorge under every pillar, ordered-dithered,
## solid by the bottom (pillars are filled with the dark below it).
static func depth_fade() -> Texture2D:
	if _fade:
		return _fade
	var h := int(FADE_H)
	var img := Image.create_empty(4, h, false, Image.FORMAT_RGBA8)
	for y in h:
		var v := clampf((y - 30.0) / 120.0, 0.0, 1.0)
		for x in 4:
			var level := floorf(v * 4.0 + Sprites.bayer(x, y))
			if level > 0.0:
				img.set_pixel(x, y, Color(ABYSS, minf(level / 4.0, 1.0)))
	_fade = ImageTexture.create_from_image(img)
	return _fade


## A slate pillar under a cap of snow. The texture starts CAP pixels above
## the walking surface (the snow mounds up a little) and runs `h` below it;
## the snow overhangs both sides by LIP, hung with icicles.
const CAP := 4
const LIP := 3


static func bake_rock(w: int, h: int, s: int) -> ImageTexture:
	var rng := RandomNumberGenerator.new()
	rng.seed = s * 9157 + w
	var iw := w + LIP * 2
	var top := CAP
	var img := Image.create_empty(iw, h + CAP, false, Image.FORMAT_RGBA8)
	# Slate in tilted courses, like the crag's granite but colder and wetter.
	img.fill_rect(Rect2i(LIP, top + 4, w, h - 4), JOINT)
	var y := top + 4
	var course := 0
	while y < top + h:
		var bh := rng.randi_range(5, 10)
		var x := LIP - rng.randi_range(0, 14)
		var shade := clampi(3 - course / 2, 1, 3)
		while x < LIP + w:
			var bw := rng.randi_range(10, 28)
			var tilt := rng.randi_range(-1, 1)
			for bx in bw:
				var y0 := y + roundi(tilt * float(bx) / bw)
				for by in bh:
					var px := x + bx
					var py := y0 + by
					if px < LIP or px >= LIP + w or py < top + 4 or py >= top + h:
						continue
					if (bx == 0 or bx == bw - 1) and (by == 0 or by == bh - 1):
						continue
					var col: Color = ROCK[shade]
					if by == 0:
						col = ROCK[shade + 1]
					elif by == bh - 1 or bx == bw - 1:
						col = JOINT if by == bh - 1 else ROCK[shade - 1]
					elif rng.randf() < 0.04:
						col = ROCK[shade + 1]
					img.set_pixel(px, py, col)
			# A little snow lodged on top of the odd block.
			if rng.randf() < 0.35 and y > top + 8:
				for k in rng.randi_range(3, 8):
					Branch.put(img, clampi(x + 2 + k, LIP, LIP + w - 1), y, SNOW[2] if k % 3 else SNOW[1])
			x += bw
		y += bh
		course += 1
	# A frozen trickle down the face here and there, ice in its cracks.
	for i in maxi(1, w / 70):
		var cx := rng.randi_range(LIP + 3, LIP + w - 4)
		var cy := top + rng.randi_range(8, 24)
		for k in rng.randi_range(4, 10):
			Branch.put(img, cx, cy + k, ICE[0] if k % 3 else ICE[1])
			if rng.randf() < 0.3:
				cx = clampi(cx + rng.randi_range(-1, 1), LIP + 1, LIP + w - 2)
	# A ragged silhouette: the moon catches the west edge, the east is black.
	for yy in range(top + 2, top + h):
		var inset := LIP + (1 if rng.randf() < 0.3 else 0)
		for xx in range(LIP, inset):
			img.set_pixel(xx, yy, Color.TRANSPARENT)
			img.set_pixel(iw - 1 - xx, yy, Color.TRANSPARENT)
		img.set_pixel(inset, yy, MOON_EDGE if yy < top + 70 else ROCK[3])
		img.set_pixel(iw - inset - 1, yy, DARK_EDGE)
	_paint_cap(img, rng, 0, iw, top)
	return ImageTexture.create_from_image(img)


## The snow cap: a soft mound along the top that overhangs the edges, a
## bright moonlit crust, blue shadow underneath, icicles off both lips.
static func _paint_cap(img: Image, rng: RandomNumberGenerator, x0: int, x1: int, top: int) -> void:
	var w := x1 - x0
	var depth := []
	for x in w:
		# How far the snow mounds above the surface (0..CAP) and hangs below it.
		var mound := 1.0 + 1.5 * sin(PI * float(x) / maxf(w - 1.0, 1.0)) + rng.randf_range(-0.6, 0.6)
		var hang := 4 + rng.randi_range(0, 2)
		if x < 2 or x >= w - 2:
			hang -= 1
		depth.append([clampi(roundi(mound), 0, CAP - 1), hang])
	for x in w:
		var up: int = depth[x][0]
		var down: int = depth[x][1]
		for yy in range(top - up, top + down):
			var k := yy - (top - up)
			var col: Color = SNOW[1]
			if k == 0:
				col = SNOW[0]
			elif yy >= top + down - 1:
				col = SNOW[3]
			elif yy >= top + down - 2:
				col = SNOW[2]
			elif k == 1 and rng.randf() < 0.5:
				col = SNOW[0]
			img.set_pixel(x0 + x, yy, col)
		# Sparkle in the crust.
		if rng.randf() < 0.06:
			img.set_pixel(x0 + x, top - up, Color.WHITE)
	# Icicles off the lips, longest at the very edges.
	for side: int in [0, 1]:
		var n := rng.randi_range(1, 3)
		for i in n:
			var ix := x0 + (rng.randi_range(0, 4) if side == 0 else w - 1 - rng.randi_range(0, 4))
			var base: int = top + int(depth[ix - x0][1])
			var length := rng.randi_range(2, 6)
			for k in length:
				Branch.put(img, ix, base + k, ICE[2] if k < length - 1 else ICE[1])


## A snowdrift heaped across a gap: soft, bright, a little blue underneath,
## ragged where it overhangs. `w` wide; origin at its walking surface, with
## TOP pixels of mound above it.
const DRIFT_TOP := 4


static func bake_drift(w: int, s: int) -> ImageTexture:
	var rng := RandomNumberGenerator.new()
	rng.seed = s * 4513 + w
	var h := DRIFT_TOP + 12
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	for x in w:
		var t := float(x) / maxf(w - 1.0, 1.0)
		var mound := roundi(1.0 + 2.5 * sin(PI * t) + rng.randf_range(-0.4, 0.4))
		var under := roundi(6.0 + 4.0 * sin(PI * t) + rng.randf_range(-1.0, 1.0))
		if x == 0 or x == w - 1:
			under = 3
		for yy in range(DRIFT_TOP - mound, DRIFT_TOP + under):
			var k := yy - (DRIFT_TOP - mound)
			var col: Color = SNOW[1]
			if k == 0:
				col = SNOW[0]
			elif yy >= DRIFT_TOP + under - 1:
				col = SNOW[4]
			elif yy >= DRIFT_TOP + under - 3:
				col = SNOW[3]
			elif yy > DRIFT_TOP + 1 and (x + yy) % 7 == 0:
				col = SNOW[2]
			img.set_pixel(x, yy, col)
		if rng.randf() < 0.08:
			img.set_pixel(x, DRIFT_TOP - mound, Color.WHITE)
	return ImageTexture.create_from_image(img)


## A pine bowed under snow, `h` tall: tiers of dark needles, each heavy with
## a white load along its top, a dark trunk at the foot. Origin bottom-centre.
static func bake_pine(h: int, s: int, far := false) -> ImageTexture:
	var rng := RandomNumberGenerator.new()
	rng.seed = s * 3301 + h
	var w := int(h * 0.62) | 1
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	var cx := w / 2
	var trunk := 4
	img.fill_rect(Rect2i(cx - 1, h - trunk, 3, trunk), Color("1a1424") if not far else NEEDLE[1])
	var tiers := maxi(3, h / 9)
	var tier_h := float(h - trunk) / tiers
	for t in tiers:
		var y0 := int(t * tier_h)
		var y1 := int((t + 1) * tier_h) + 2
		var half_w := (w / 2.0) * (0.35 + 0.65 * float(t + 1) / tiers)
		for yy in range(y0, mini(y1, h - trunk)):
			var f := float(yy - y0) / maxf(y1 - y0, 1.0)
			var hw := roundi(half_w * (0.3 + 0.7 * f))
			for xx in range(-hw, hw + 1):
				var col: Color = NEEDLE[0] if xx > 0 else NEEDLE[1]
				if far:
					col = NEEDLE[2]
				img.set_pixel(clampi(cx + xx, 0, w - 1), yy, col)
		# The snow load: a white crust along each tier's upper slope, drooping
		# at the tips.
		for xx in range(-int(half_w), int(half_w) + 1):
			var f := absf(xx) / maxf(half_w, 1.0)
			var yy := y0 + roundi(f * (y1 - y0 - 2) * 0.75)
			if yy < h - trunk and rng.randf() < 0.92:
				img.set_pixel(clampi(cx + xx, 0, w - 1), yy, SNOW[0] if xx <= 0 else SNOW[2])
				if rng.randf() < 0.5 and yy + 1 < h - trunk:
					img.set_pixel(clampi(cx + xx, 0, w - 1), yy + 1, SNOW[2] if xx <= 0 else SNOW[3])
	img.set_pixel(cx, 0, SNOW[0])
	return ImageTexture.create_from_image(img)


## A rock lip jutting out over the path, snow on its back and a fringe of
## icicles under it (where the falling icicles come from). `w` wide; origin
## at its underside's left end.
static func bake_overhang(w: int, s: int) -> ImageTexture:
	var rng := RandomNumberGenerator.new()
	rng.seed = s * 6011 + w
	var h := 30
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	var base := 20
	for x in w:
		var thick := roundi(8.0 + 6.0 * sin(PI * float(x) / maxf(w - 1.0, 1.0)) + rng.randf_range(-1.5, 1.5))
		for yy in range(base - thick, base):
			var col: Color = ROCK[2]
			if yy == base - 1:
				col = DARK_EDGE
			elif yy > base - 4:
				col = ROCK[1]
			elif rng.randf() < 0.06:
				col = ROCK[3]
			img.set_pixel(x, yy, col)
		# Snow on its back.
		var top := base - thick
		for k in rng.randi_range(2, 4):
			if top - k >= 0:
				img.set_pixel(x, top - k, SNOW[0] if k == 0 else SNOW[1])
		img.set_pixel(x, top, SNOW[2])
		# Icicles along the underside.
		if rng.randf() < 0.42:
			var length := rng.randi_range(2, 8)
			for k in length:
				if base + k < h:
					img.set_pixel(x, base + k, ICE[2] if k < length - 2 else ICE[1])
	return ImageTexture.create_from_image(img)
