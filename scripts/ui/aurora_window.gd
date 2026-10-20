class_name AuroraWindow
extends Node2D
## The night through the cabin window behind Barnaby's chair: stars over a
## far ridge, the lake, a fringe of spruce on the shore, and the northern
## lights rippling across it all, green and violet, mirrored in the water.
## Drawn pixel by pixel, with the window's own bars from the room painting
## laid back over it (set_frame), so it can sit above the firelight glow.
##
## `glow` (0..1) is how strongly the lights are out; set `bloom` true and
## they swell up to full over a couple of seconds.

## The glass, in the stage's pixels.
var rect := Rect2i(0, 0, 44, 28)
var glow := 0.35
var bloom := false
## Where the far shore meets the water, from the top of the glass.
var horizon := 20

var _t := 0.0
var _tick := 0.0
var _img: Image
var _tex: ImageTexture
var _bars: ImageTexture
var _stars: Array = []
var _trees: Array = []

const SKY_TOP := Color("0a0e24")
const SKY_LOW := Color("1c2852")
const RIDGE := Color("151d3a")
const RIDGE_SNOW := Color("3a4a78")
const LAKE := Color("0c1430")
const PINES := Color("070a14")
const GREEN := Color("6ff0a8")
const TEAL := Color("3cc7a0")
const VIOLET := Color("a874e8")


func _init(glass: Rect2i = Rect2i(0, 0, 44, 28)) -> void:
	rect = glass
	position = Vector2(glass.position)
	horizon = int(glass.size.y * 0.72)
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for i in 16:
		_stars.append([Vector2i(rng.randi_range(0, glass.size.x - 1), rng.randi_range(0, horizon - 6)), rng.randf() * TAU, rng.randf() < 0.3])
	var x := rng.randi_range(-2, 2)
	while x < glass.size.x + 3:
		_trees.append([x, rng.randi_range(4, 8)])
		x += rng.randi_range(3, 6)
	_img = Image.create_empty(glass.size.x, glass.size.y, false, Image.FORMAT_RGBA8)
	_paint()
	_tex = ImageTexture.create_from_image(_img)


func _process(delta: float) -> void:
	_t += delta
	if bloom:
		glow = move_toward(glow, 1.0, delta * 0.4)
	# Repainted a dozen times a second: the lights move slowly.
	_tick -= delta
	if _tick <= 0.0:
		_tick = 1.0 / 12.0
		_paint()
		_tex.update(_img)
		queue_redraw()


## Takes the window's bars from the room painting (its glass left clear).
func set_frame(room: Image) -> void:
	var bars := room.get_region(rect)
	_bars = ImageTexture.create_from_image(bars)
	queue_redraw()


func _draw() -> void:
	draw_texture(_tex, Vector2.ZERO)
	if _bars:
		draw_texture(_bars, Vector2.ZERO)


## How bright the curtain is at column x, row y (0 none .. 1 full).
func _aurora(x: float, y: float) -> float:
	var t := _t
	# The curtain's lower hem waves along; it rises in rays above it.
	var hem := _hem(x)
	var tall := rect.size.y * (0.24 + 0.2 * glow) + 3.0 * sin(x * 0.08 + t * 0.25 + 1.0)
	var above := hem - y
	if above < -1.0 or above > tall:
		return 0.0
	var rays := 0.55 + 0.45 * sin(x * 1.1 + t * 1.3) * sin(x * 0.29 - t * 0.8)
	var fade := 1.0 - clampf(above / tall, 0.0, 1.0)
	var hem_glow := 1.0 if above < 1.5 else 0.0
	return clampf((fade * fade * 0.85 + hem_glow * 0.3) * rays, 0.0, 1.0)


## Paints the view as it is now into _img.
func _paint() -> void:
	var w := rect.size.x
	var h := rect.size.y
	for y in h:
		for x in w:
			var c: Color
			var dither := Sprites.bayer(x, y)
			if y < horizon:
				c = SKY_TOP.lerp(SKY_LOW, float(y) / horizon)
				# The far ridge with snow along its crest.
				var ridge := horizon - 4.0 - 2.5 * sin(x * 0.23 + 0.6) - 1.5 * sin(x * 0.61)
				var a := _aurora(x, y) * glow
				if y >= ridge:
					c = RIDGE if y > ridge + 1.0 else RIDGE_SNOW
					a = 0.0
				if a > 0.0:
					var up := clampf((_hem(x) - y) / 9.0, 0.0, 1.0)
					var col := GREEN.lerp(TEAL, up * 0.8).lerp(VIOLET, smoothstep(0.45, 1.0, up))
					var steps := floorf(a * 4.0 + dither) / 4.0
					c = c.lerp(col, clampf(steps, 0.0, 0.92))
			else:
				# The lake: the lights again, broken into ripples.
				c = LAKE
				var my := horizon - (y - horizon) * 1.6 - 1.0
				var a := _aurora(x, my) * glow * 0.55
				var ripple := sin(y * 2.3 + _t * 2.0 + x * 0.15)
				if a > 0.0 and ripple > -0.2:
					var steps := floorf(a * 3.0 + dither) / 3.0
					c = c.lerp(TEAL, clampf(steps, 0.0, 0.7))
				elif ripple > 0.85 and (x + y) % 5 == 0:
					c = c.lightened(0.12)
			_img.set_pixel(x, y, c)
	# Stars, twinkling, washed out where the lights are bright.
	for s: Array in _stars:
		var p: Vector2i = s[0]
		var tw := 0.5 + 0.5 * sin(_t * (3.0 if s[2] else 1.2) + float(s[1]))
		if _aurora(p.x, p.y) * glow < 0.35 and tw > 0.25:
			_img.set_pixel(p.x, p.y, Color("fff1cf").lerp(Color("9fb0e0"), 1.0 - tw))
	# The firelight catching the glass, low in each pane.
	for pane: int in [w / 2 - 3, w - 3]:
		for k in 3:
			var gx := pane - k
			var gy := h - 2 - k
			_img.set_pixel(gx, gy, _img.get_pixel(gx, gy).lerp(Color("ffb050"), 0.35))
	# Spruce on the shore, black against the water.
	for tr: Array in _trees:
		var tx: int = tr[0]
		var th: int = tr[1]
		for k in th:
			var half := int(k * 0.5)
			for dx in range(-half, half + 1):
				var px := tx + dx
				var py := horizon - th + 2 + k
				if px >= 0 and px < w and py >= 0 and py < h:
					_img.set_pixel(px, py, PINES)


## The curtain's lower hem at column x, waving along.
func _hem(x: float) -> float:
	return rect.size.y * 0.46 + 3.0 * sin(x * 0.13 + _t * 0.35) + 1.5 * sin(x * 0.41 - _t * 0.6)
