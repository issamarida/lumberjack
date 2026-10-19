class_name FrostSlope
extends Node2D
## The mountain itself, painted big: the snowfield on the north face that
## the sled runs down (its surface follows the rail, FrostRail, dropping into
## gullies under the jumps), and the steep shoulder of the peak above the
## summit, cornice and all, where the avalanche breaks loose. Scenery only
## (the sled carries the crew; nothing here is solid).
##
## Baked once, column by column, into strips a few hundred pixels wide.

const STRIP := 256
const DEEP := Color("2a3260")

var rail: FrostRail
## The shoulder: from (x0, y0) high on the left down to (x1, y1) by the
## summit; it reaches down to `foot` (hidden behind the summit's rocks).
var shoulder := Rect2()
var foot := 0.0
## How far down the snowfield is painted.
var bottom := 900.0
var _strips: Array = []   # [Texture2D, Vector2]


func _init(the_rail: FrostRail, shoulder_from: Vector2, shoulder_to: Vector2, shoulder_foot: float, depth: float) -> void:
	rail = the_rail
	shoulder = Rect2(shoulder_from, shoulder_to - shoulder_from)
	foot = shoulder_foot
	bottom = depth
	z_index = -3


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7171
	_bake_range(int(shoulder.position.x), int(shoulder.end.x), rng, true)
	_bake_range(int(rail.start().x) - 8, int(rail.end().x) + 600, rng, false)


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
		hi = foot if is_shoulder else bottom
		var top := int(floorf(lo)) - 3
		var img := Image.create_empty(w, int(hi) - top + 1, false, Image.FORMAT_RGBA8)
		for i in w:
			_paint_column(img, i, int(roundf(tops[i])) - top, int(hi) - top, x + i, rng, is_shoulder)
		_strips.append([ImageTexture.create_from_image(img), Vector2(x, top)])
		x += w


## The shoulder's snow at world x: steep and concave, a peak's flank easing
## down onto the saddle of the pass.
func shoulder_top(x: float) -> float:
	var u := clampf((x - shoulder.position.x) / maxf(shoulder.size.x, 1.0), 0.0, 1.0)
	return lerpf(shoulder.position.y, shoulder.end.y, 1.0 - pow(1.0 - u, 1.8))


func _top(x: int, is_shoulder: bool, rng: RandomNumberGenerator) -> float:
	if is_shoulder:
		return shoulder_top(x) + 3.0 * sin(x * 0.07) + 2.0 * sin(x * 0.23)
	if x > rail.end().x:
		return rail.end().y
	return rail.ground_at(x)


func _paint_column(img: Image, cx: int, top: int, bottom_row: int, wx: int, rng: RandomNumberGenerator, is_shoulder: bool) -> void:
	if top >= bottom_row:
		return
	var h := bottom_row - top
	# The crust, then the snowpack darkening into the deep in dithered steps.
	img.fill_rect(Rect2i(cx, top, 1, mini(3, h)), FrostArt.SNOW[0])
	if h > 3:
		img.fill_rect(Rect2i(cx, top + 3, 1, mini(8, h - 3)), FrostArt.SNOW[1])
	if h > 11:
		img.fill_rect(Rect2i(cx, top + 11, 1, mini(36, h - 11)), FrostArt.SNOW[2])
	if h > 47:
		img.fill_rect(Rect2i(cx, top + 47, 1, mini(80, h - 47)), FrostArt.SNOW[3])
	if h > 127:
		img.fill_rect(Rect2i(cx, top + 127, 1, h - 127), DEEP)
	# Dithered seams between the bands, so they read as snow, not stripes.
	for seam: int in [11, 47, 127]:
		for k in 4:
			var y := top + seam - 2 + k
			if y > top and y < bottom_row and Sprites.bayer(cx, y) < (k + 1) / 5.0:
				var below := FrostArt.SNOW[2] if seam == 11 else (FrostArt.SNOW[3] if seam == 47 else DEEP)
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


func _draw() -> void:
	for s: Array in _strips:
		draw_texture(s[0], s[1])
