class_name FrostSlope
extends Node2D
## The mountain itself, painted big: the snowfield on the north face that
## the sled runs down (its surface follows the rail, FrostRail, dropping into
## gullies under the jumps), and the steep shoulder of the peak above the
## summit, cornice and all, where the avalanche breaks loose. Scenery only
## (the sled carries the crew; nothing here is solid).
##
## The peak is one mountain with the pass: its flank rises out of the ground
## well before the summit (RISE) and its foot dissolves into the dark of the
## gorges, so nothing about it says "something happens here". At the brink
## a bank of snow drifts over the end of the summit's slate (the apron, in
## front of it), so the rock runs on into the snowfield without a seam.
##
## Baked once, column by column, into strips a few hundred pixels wide.

const STRIP := 256
const DEEP := Color("2a3260")
## How far left of the shoulder the peak starts to rise out of the ground:
## its far flank, steeper than the side the avalanche comes down.
const RISE := 340.0
## The peak's foot dissolves into the dark over this many pixels.
const FOOT_FADE := 70.0
## The apron at the brink: from this far onto the rock to this far past it.
const APRON := Vector2(34.0, 14.0)
## The far mountains' colours (the backdrop's): the long rise of the peak is
## painted toward these, hazy with distance, brightening to full snow on
## the flank the avalanche comes down. Crust, three bands, the deep.
const HAZE := [Color("7088c6"), Color("5a74b6"), Color("4866af"), Color("3a5a9c"), Color("1c3564")]

var rail: FrostRail
## The shoulder: from (x0, y0) high on the left down to (x1, y1) by the
## summit; it reaches down to `foot` (hidden behind the summit's rocks).
var shoulder := Rect2()
var foot := 0.0
## How far down the snowfield is painted.
var bottom := 900.0
## The world x where the summit's slate ends at the brink (the apron covers
## it), or NAN for none.
var rock_end := NAN
var _strips: Array = []   # [Texture2D, Vector2]
var _apron: Node2D


func _init(the_rail: FrostRail, shoulder_from: Vector2, shoulder_to: Vector2, shoulder_foot: float, depth: float) -> void:
	rail = the_rail
	shoulder = Rect2(shoulder_from, shoulder_to - shoulder_from)
	foot = shoulder_foot
	bottom = depth
	z_index = -3


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7171
	_bake_range(int(shoulder.position.x - RISE), int(shoulder.end.x), rng, true)
	_bake_range(int(rail.start().x) - 8, int(rail.end().x) + 600, rng, false)
	if not is_nan(rock_end):
		_bake_apron(rng)


func _bake_range(x0: int, x1: int, rng: RandomNumberGenerator, is_shoulder: bool) -> void:
	var x := x0
	while x < x1:
		var w := mini(STRIP, x1 - x)
		var tops := PackedFloat32Array()
		var lo := INF
		var hi := -INF
		for i in w:
			var t := _top(x + i, is_shoulder, rng)
			tops.append(t)
			lo = minf(lo, t)
		hi = foot + FOOT_FADE if is_shoulder else bottom
		var top := int(floorf(lo)) - 3
		var img := Image.create_empty(w, int(hi) - top + 1, false, Image.FORMAT_RGBA8)
		for i in w:
			_paint_column(img, i, int(roundf(tops[i])) - top, int(hi) - top, x + i, rng, is_shoulder, haze_at(x + i) if is_shoulder else 0.0)
			if is_shoulder:
				_fade_foot(img, i, int(foot) - top, int(hi) - top, x + i)
		_strips.append([ImageTexture.create_from_image(img), Vector2(x, top)])
		x += w


## The shoulder's snow at world x: steep and concave, a peak's flank easing
## down onto the saddle of the pass; left of the peak, its long rise out of
## the ground (gentle at first, steepening toward the top).
func shoulder_top(x: float) -> float:
	if x < shoulder.position.x:
		var v := clampf((x - (shoulder.position.x - RISE)) / RISE, 0.0, 1.0)
		var up := sin(v * PI * 0.5)
		up = lerpf(up * up, up, 0.55)
		return lerpf(foot + 10.0, shoulder.position.y, up)
	var u := clampf((x - shoulder.position.x) / maxf(shoulder.size.x, 1.0), 0.0, 1.0)
	return lerpf(shoulder.position.y, shoulder.end.y, 1.0 - pow(1.0 - u, 1.8))


## How hazy the peak is painted at world x (0 on its flank, toward 1 at the
## far end of its rise).
func haze_at(x: float) -> float:
	return 0.75 * (1.0 - smoothstep(shoulder.position.x - RISE, shoulder.position.x + 30.0, x))


func _top(x: int, is_shoulder: bool, rng: RandomNumberGenerator) -> float:
	if is_shoulder:
		# A ridgeline with some character: small steps and knolls, more of
		# them higher up.
		var high := clampf((foot - shoulder_top(x)) / maxf(foot - shoulder.position.y, 1.0), 0.0, 1.0)
		return shoulder_top(x) + (3.0 * sin(x * 0.07) + 2.0 * sin(x * 0.23)) * (0.4 + 0.6 * high) + 4.0 * high * sin(x * 0.031 + 1.3)
	if x > rail.end().x:
		return rail.end().y
	return rail.ground_at(x)


func _paint_column(img: Image, cx: int, top: int, bottom_row: int, wx: int, rng: RandomNumberGenerator, is_shoulder: bool, haze := 0.0) -> void:
	if top >= bottom_row:
		return
	var h := bottom_row - top
	# Snow, or (with haze) the far blue of the range behind.
	var band := [FrostArt.SNOW[0], FrostArt.SNOW[1], FrostArt.SNOW[2], FrostArt.SNOW[3], DEEP]
	if haze > 0.0:
		for i in band.size():
			band[i] = (band[i] as Color).lerp(HAZE[i], haze)
	# The crust, then the snowpack darkening into the deep in dithered steps.
	img.fill_rect(Rect2i(cx, top, 1, mini(3, h)), band[0])
	if h > 3:
		img.fill_rect(Rect2i(cx, top + 3, 1, mini(8, h - 3)), band[1])
	if h > 11:
		img.fill_rect(Rect2i(cx, top + 11, 1, mini(36, h - 11)), band[2])
	if h > 47:
		img.fill_rect(Rect2i(cx, top + 47, 1, mini(80, h - 47)), band[3])
	if h > 127:
		img.fill_rect(Rect2i(cx, top + 127, 1, h - 127), band[4])
	# Dithered seams between the bands, so they read as snow, not stripes.
	for seam: int in [11, 47, 127]:
		for k in 4:
			var y := top + seam - 2 + k
			if y > top and y < bottom_row and Sprites.bayer(cx, y) < (k + 1) / 5.0:
				var below: Color = band[2] if seam == 11 else (band[3] if seam == 47 else band[4])
				img.set_pixel(cx, y, below)
	# Wind-carved ripples across the surface, and the odd sparkle.
	if rng.randf() < 0.05:
		img.set_pixel(cx, top, Color.WHITE)
	var ripple := int(fposmod(wx * 0.37 + top * 0.0, 23.0))
	if ripple == 0 and h > 20:
		for k in 3:
			img.set_pixel(cx, top + 6 + k * 5, FrostArt.SNOW[2])
	# Slate breaking through: dark outcrops under a lip of snow.
	if rng.randf() < 0.02 and h > 40:
		var oy := top + rng.randi_range(16, mini(h - 12, 90))
		var ow := rng.randi_range(3, 9)
		for k in ow:
			if cx + k < img.get_width():
				img.fill_rect(Rect2i(cx + k, oy, 1, rng.randi_range(3, 7)), FrostArt.ROCK[2] if k else FrostArt.MOON_EDGE)
				img.set_pixel(cx + k, oy - 1, FrostArt.SNOW[0])
	if is_shoulder and top < 6:
		# The cornice: a heavy curl of snow overhanging the very top.
		img.fill_rect(Rect2i(cx, maxi(top - 0, 0), 1, 2), FrostArt.SNOW[0])


## The bottom of the peak sinking into the dark of the gorge, in dithered
## steps (so no edge shows across a gap in the rocks).
func _fade_foot(img: Image, cx: int, from_row: int, to_row: int, wx: int) -> void:
	for y in range(maxi(from_row, 0), mini(to_row + 1, img.get_height())):
		var k := float(y - from_row) / maxf(to_row - from_row, 1.0)
		if Sprites.bayer(wx, y) < k:
			img.set_pixel(cx, y, Color(0, 0, 0, 0))
		elif img.get_pixel(cx, y).a > 0.0:
			img.set_pixel(cx, y, img.get_pixel(cx, y).lerp(DEEP, k * 0.6))


## A bank of snow over the end of the summit's slate, in front of it, its
## surface running on into the snowfield; its rock side breaks up in dithered
## steps, so the slate gives way to snow with no line between them.
func _bake_apron(rng: RandomNumberGenerator) -> void:
	var x0 := int(rock_end - APRON.x)
	var x1 := int(rock_end + APRON.y)
	var top_y := rail.start().y
	var tops := PackedFloat32Array()
	var lo := INF
	for x in range(x0, x1):
		var t := top_y if x <= int(rock_end) else minf(rail.ground_at(x), top_y)
		tops.append(t)
		lo = minf(lo, t)
	var top := int(floorf(lo)) - 3
	var img := Image.create_empty(x1 - x0, int(bottom) - top + 1, false, Image.FORMAT_RGBA8)
	for i in x1 - x0:
		_paint_column(img, i, int(roundf(tops[i])) - top, int(bottom) - top, x0 + i, rng, false)
	# Its rock side: a lumpy edge, widest where it pillows over the top of the
	# slate, drawing in down the face; a darker rim gives the bank its shape.
	for y in img.get_height():
		var wy := float(top + y)
		var down := smoothstep(top_y, top_y + 140.0, wy)
		var edge := rock_end - lerpf(APRON.x - 4.0, 8.0, down) + 3.0 * sin(wy * 0.21) + 2.0 * sin(wy * 0.53 + 1.0)
		for i in x1 - x0:
			var wx := float(x0 + i)
			if wx < edge:
				img.set_pixel(i, y, Color(0, 0, 0, 0))
			elif wx < edge + 1.0 and img.get_pixel(i, y).a > 0.0:
				img.set_pixel(i, y, FrostArt.SNOW[3] if wy < top_y + 40.0 else DEEP)
	_apron = Node2D.new()
	_apron.z_index = 1
	_apron.z_as_relative = false
	var tex := ImageTexture.create_from_image(img)
	_apron.draw.connect(func() -> void: _apron.draw_texture(tex, Vector2(x0, top)))
	add_child(_apron)


func _draw() -> void:
	for s: Array in _strips:
		draw_texture(s[0], s[1])
