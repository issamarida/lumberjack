class_name SquallFace
extends Node2D
## The Old Squall's face, drawn over its cloud: a heavy brow, two eyes of
## lightning and a mouth of wind. It is grumpy rather than cruel, and every
## move it makes shows on its face first: a breath drawn in (eyes wide,
## cheeks puffed, a little round mouth) before a gale; a glare and a growl
## before the ice; heavy lids peering down as it stoops; screwed-up eyes when
## the eye is struck; a dizzy spin between rounds; and at the very end, eyes
## closed and a long, tired sigh.
##
## Moods come from the host with a time (OldSquall.set_mood), and each one
## blends from the last over a moment, so every screen shows the same face.
## The face is painted into a small image per expression (cached) and drawn
## unshaded; only the sparks and the glint of its gaze are drawn per frame.
## Origin: the eye (the heart of the cloud). Features sit above it.

## Mood -> [eye open 0..1, anger (inner brow down), mouth half-width,
## mouth opening, frown (corners down; < 0 smiles), round mouth, eye shape].
## Eye shapes: 0 open, 1 squeezed shut (> <), 2 closed and calm, 3 closed
## laughing (^ ^), 4 dizzy spirals.
const MOODS := {
	"brood": [0.25, 0.7, 14, 1.0, 0.9, 0.0, 0],
	"glare": [0.55, 1.0, 16, 3.0, 1.0, 0.0, 0],
	"look": [0.8, 0.6, 14, 2.0, 0.7, 0.0, 0],
	"inhale": [1.0, 0.2, 6, 8.0, 0.0, 1.0, 0],
	"blow": [0.3, 0.9, 7, 11.0, 0.0, 1.0, 1],
	"fling": [0.8, 1.0, 19, 9.0, 0.4, 0.0, 0],
	"stoop": [0.45, 0.5, 15, 5.0, 0.6, 0.0, 0],
	"hurt": [0.6, 0.0, 13, 6.0, -0.2, 0.0, 1],
	"dizzy": [0.8, 0.0, 12, 4.0, -0.5, 0.0, 4],
	"roar": [1.0, 1.0, 22, 14.0, 0.3, 0.0, 0],
	"hoo": [0.6, 0.0, 10, 7.0, -0.6, 1.0, 3],
	"shock": [1.0, -0.4, 9, 12.0, 0.0, 1.0, 0],
	"sigh": [0.6, -0.3, 9, 8.0, 0.0, 1.0, 2],
	"content": [0.6, -0.4, 13, 1.0, -0.8, 0.0, 2],
}
const BLEND := 0.18
## The painted face: its size, and where the eye (origin) sits in it.
const SIZE := Vector2i(100, 56)
const ORIGIN := Vector2i(50, 54)
const EYE_L := Vector2i(26, 22)
const EYE_R := Vector2i(74, 22)
const MOUTH := Vector2i(50, 40)

const SOCKET := Color("120e1e")
const BROW := Color("1d1830")
const BROW_HI := Color("4a3e60")
const LIP := Color("8a7cb4")
const LIP_DK := Color("3d3356")
const WHITE := Color("fffbe8")
const GOLD := Color("ffe27a")
const EDGE := Color("b9a8ff")
const THROAT := Color("4a3f86")

var squall: OldSquall
var _cache := {}


func _init() -> void:
	z_index = -8
	z_as_relative = false
	var mat := CanvasItemMaterial.new()
	mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = mat


func _process(_delta: float) -> void:
	queue_redraw()


## The mood's numbers right now, blended from the last mood.
func params() -> Array:
	var now := squall.level.clock
	var to: Array = MOODS.get(squall.mood, MOODS["glare"])
	var from: Array = MOODS.get(squall.mood_prev, to)
	var k := clampf((now - squall.mood_at) / BLEND, 0.0, 1.0)
	var out: Array = []
	for i in 6:
		out.append(lerpf(float(from[i]), float(to[i]), k))
	out.append(to[6] if k > 0.5 else from[6])
	return out


func _draw() -> void:
	if squall == null or squall.gone():
		return
	var p := params()
	var now := squall.level.clock
	# Blink now and then (only an open, calm-ish eye blinks).
	var blink := fmod(now + 1.7, 4.3) < 0.12 and int(p[6]) == 0 and squall.mood != "roar"
	var open := 0.08 if blink else float(p[0])
	var wob := int(now * 12.0) % 4 if squall.mood == "hurt" else 0
	var key := "%d|%d|%d|%d|%d|%d|%d|%d" % [roundi(open * 10.0), roundi(float(p[1]) * 10.0), roundi(float(p[2])), roundi(float(p[3])),
		roundi(float(p[4]) * 10.0), roundi(float(p[5])), int(p[6]), wob]
	if not _cache.has(key):
		if _cache.size() > 160:
			_cache.clear()
		_cache[key] = SquallFace.paint(open, float(p[1]), float(p[2]), float(p[3]), float(p[4]), float(p[5]) > 0.5, int(p[6]), wob)
	var fade := squall.fade_amount()
	if fade >= 0.98:
		return
	var tint := Color(1, 1, 1, 1.0 - roundf(fade * 4.0) / 4.0)
	draw_texture(_cache[key], -Vector2(ORIGIN), tint)
	if int(p[6]) == 0 and open > 0.35 and fade < 0.5:
		_draw_gaze(open)
	_draw_sparks(now, float(p[1]))
	_draw_breath(now)


## A brighter glint in each eye, turned toward whoever it is watching.
func _draw_gaze(open: float) -> void:
	var look := squall.look_dir()
	for e: Vector2i in [EYE_L, EYE_R]:
		var at := Vector2(e - ORIGIN) + Vector2(roundf(look.x * 4.0), roundf(look.y * minf(open * 4.0, 2.0)))
		draw_rect(Rect2(at + Vector2(-1, -1), Vector2(3, 2)), Color.WHITE)


## Lightning flicking off the corners of its eyes when it is angry.
func _draw_sparks(now: float, anger: float) -> void:
	if anger < 0.5 or squall.fade_amount() > 0.1:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = int(now * 10.0) * 31
	if rng.randf() > 0.55:
		return
	for side: int in [-1, 1]:
		var e := Vector2((EYE_R if side > 0 else EYE_L) - ORIGIN) + Vector2(side * 11, -1)
		var p := e
		for s in 3:
			var q := p + Vector2(side * rng.randi_range(1, 3), rng.randi_range(-2, 1))
			draw_rect(Rect2(q, Vector2.ONE), GOLD if s == 0 else EDGE)
			p = q


## Wind drawn in toward the mouth on a breath, and blown out of it in a gale.
func _draw_breath(now: float) -> void:
	var mouth := Vector2(MOUTH - ORIGIN)
	var mood := squall.mood
	if squall.stage == OldSquall.Stage.ASLEEP:
		# Snoring: a slow puff of mist with each breath out.
		var out := fmod(now * 0.9 / TAU + 0.25, 1.0)
		if out < 0.4:
			for i in 4:
				var k := out / 0.4
				draw_rect(Rect2(mouth + Vector2(-8 + i * 5, 6.0 + k * 10.0 + i % 2), Vector2(3, 1)), Color(0.86, 0.84, 1.0, 0.5 * (1.0 - k)))
		return
	if mood != "inhale" and mood != "blow" and mood != "sigh":
		return
	var dir := float(squall.gust_dir())
	for i in 9:
		var lane := (i - 4) * 3.0
		var phase := fmod(now * (1.6 if mood == "inhale" else 2.4) + i * 0.37, 1.0)
		var col := Color(0.86, 0.84, 1.0, 0.7 * (1.0 - phase))
		if mood == "inhale":
			# Streaks drawn in from both sides.
			var side := -1.0 if i % 2 == 0 else 1.0
			var x := side * lerpf(70.0, 8.0, phase)
			draw_rect(Rect2(mouth + Vector2(x - side * 6.0, lane * 0.6), Vector2(6, 1)), col)
		elif mood == "blow":
			var x := dir * lerpf(10.0, 150.0, phase)
			draw_rect(Rect2(mouth + Vector2(x - (8.0 if dir > 0.0 else 0.0), lane + sin(phase * 6.0 + i) * 2.0), Vector2(8 + i % 3 * 3, 1)), col)
		else:
			# A soft, warm sigh rolling out.
			var x := lerpf(4.0, 40.0, phase) * (1.0 if i % 2 == 0 else -1.0)
			draw_rect(Rect2(mouth + Vector2(x, lane * 0.4 + phase * 6.0), Vector2(3, 1)), Color(1.0, 0.95, 0.85, 0.5 * (1.0 - phase)))


# --- painting ---------------------------------------------------------------------

static func paint(open: float, anger: float, mouth_w: float, mouth_open: float, frown: float, round_mouth: bool, shape: int, wob: int) -> ImageTexture:
	var img := Image.create_empty(SIZE.x, SIZE.y, false, Image.FORMAT_RGBA8)
	SquallFace._paint_eye(img, EYE_L, -1, open, anger, shape)
	SquallFace._paint_eye(img, EYE_R, 1, open, anger, shape)
	SquallFace._paint_mouth(img, mouth_w, mouth_open, frown, round_mouth, wob)
	return ImageTexture.create_from_image(img)


## One eye of lightning under a heavy brow. `side` -1 is its left eye (on
## the left of the picture); anger pulls the inner end of the brow down and
## cuts the eye into a glare (below 0 it lifts it: surprise, a sigh).
static func _paint_eye(img: Image, c: Vector2i, side: int, open: float, anger: float, shape: int) -> void:
	var hw := 10.0
	var hh := maxf(open * 6.5, 0.8)
	var brow := func(x: float) -> float:
		var inner := clampf((hw - side * x) / (2.0 * hw), 0.0, 1.0)
		return -maxf(hh, 2.5) - 3.0 + anger * 6.5 * inner
	match shape:
		1:
			# Screwed shut: a chevron pointing in at the nose (> <).
			for k in 9:
				var x := -side * (4 - absi(k - 4)) * 2 + side * 4
				var y := k - 4
				_put(img, c.x + x - side, c.y + y, SOCKET)
				_put(img, c.x + x, c.y + y, WHITE)
				_put(img, c.x + x + side, c.y + y, GOLD)
				_put(img, c.x + x + side * 2, c.y + y, SOCKET)
		2, 3:
			# Closed: a bow down (calm, asleep) or up (laughing).
			var bow := 3.0 if shape == 2 else -3.5
			for x in range(-9, 10):
				var y := roundi(bow * (1.0 - pow(x / 9.0, 2.0)))
				_put(img, c.x + x, c.y + y - 1, SOCKET)
				_put(img, c.x + x, c.y + y, GOLD if shape == 3 else EDGE)
				_put(img, c.x + x, c.y + y + 1, SOCKET)
		4:
			# Dizzy: a little spiral.
			for i in 34:
				var a := i * 0.55
				var r := i * 0.26
				_put(img, c.x + roundi(cos(a * side) * r), c.y + roundi(sin(a) * r * 0.8), WHITE if i % 3 else GOLD)
		_:
			for y in range(-9, 10):
				for x in range(-12, 13):
					var fx := float(x)
					var fy := float(y)
					var d := Vector2(fx / hw, fy / hh).length()
					var cut: float = float(brow.call(fx)) + 2.0
					if d <= 1.0 and fy >= cut:
						_put(img, c.x + x, c.y + y, WHITE if d < 0.42 else (GOLD if d < 0.78 else EDGE))
					elif d <= 1.0 + 1.6 / hw and fy >= cut - 1.0:
						_put(img, c.x + x, c.y + y, SOCKET)
	# The brow: a heavy dark ridge, lit along its top.
	for x in range(-12, 13):
		var y := roundi(float(brow.call(clampf(float(x), -hw, hw))))
		if shape != 0:
			y = roundi(-6.0 + anger * 4.0 * clampf((hw - side * x) / (2.0 * hw), 0.0, 1.0))
		var tip := absi(x) >= 11
		for k in (2 if tip else 3):
			img.set_pixel(c.x + x, c.y + y - k + 1, BROW)
		img.set_pixel(c.x + x, c.y + y - (1 if tip else 2), BROW_HI)


## A mouth of wind: a frowning crack when it broods, a round O when it
## breathes, a great dark gape when it roars. Violet light glows down its
## throat.
static func _paint_mouth(img: Image, mw: float, mo: float, frown: float, round_mouth: bool, wob: int) -> void:
	var c := MOUTH
	if round_mouth:
		var r := maxf(mo / 2.0, 1.5)
		for y in range(-10, 11):
			for x in range(-10, 11):
				var d := Vector2(x, y * 1.1).length()
				if d <= r:
					var col := SOCKET
					if y > r * 0.2 and d < r - 0.8 and (x + y) % 2 == 0:
						col = THROAT
					_put(img, c.x + x, c.y + y, col)
				elif d <= r + 1.2:
					_put(img, c.x + x, c.y + y, LIP if y > -r * 0.3 else LIP_DK)
		return
	var hw := maxi(int(mw), 2)
	for x in range(-hw, hw + 1):
		var u := float(x) / hw
		# Corners pulled down in a frown (or up in a smile).
		var mid := frown * (5.0 * u * u - 2.0)
		if wob > 0:
			mid += sin(x * 1.1 + wob * 1.6) * 1.2
		var half := mo / 2.0 * sqrt(maxf(1.0 - u * u, 0.0))
		var cy := c.y + roundi(mid)
		if half < 0.8:
			_put(img, c.x + x, cy - 1, LIP_DK)
			_put(img, c.x + x, cy, SOCKET)
			_put(img, c.x + x, cy + 1, SOCKET if absi(x) < hw - 1 else LIP)
			_put(img, c.x + x, cy + 2, LIP)
			continue
		var top := cy - roundi(half)
		var bot := cy + roundi(half)
		for y in range(top, bot + 1):
			var col := SOCKET
			if y >= bot - maxi(1, roundi(half * 0.7)) and absi(x) < hw - 2 and (x + y) % 2 == 0:
				col = THROAT
			_put(img, c.x + x, y, col)
		_put(img, c.x + x, top - 1, LIP_DK)
		_put(img, c.x + x, bot + 1, LIP)
		_put(img, c.x + x, bot + 2, LIP_DK)


static func _put(img: Image, x: int, y: int, col: Color) -> void:
	if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height():
		return
	if col.a < 1.0:
		var under := img.get_pixel(x, y)
		if under.a > 0.0:
			return
	img.set_pixel(x, y, col)
