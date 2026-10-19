class_name TrailFoot
extends Node2D
## The foot of the path down from Stormcrag (Level 8 ends at the top of it),
## where the crew comes out of the rocks into their own sunlit woods: the
## last granite of the crag stepping down out of the left edge, still wet
## and steaming in the sun, an old birch leaning over the path with a last
## drip falling from its leaves, and, standing on the rocks, the end of the
## rainbow from over the lake, fading as the crew walks on.
##
## Two layers: the rocks, the birch and the rainbow behind the crew; ferns
## and dripping moss in front. Origin: the path at the level's left edge.

## Where the rocks end and the path begins (the crew walks on from here).
const FOOT := 56
const INK := Color("2b1a17")
## Sunlit granite, a little warm, darker where it is still wet.
const ROCK := [Color("3e3a3e"), Color("524d50"), Color("6a6463"), Color("847d78"), Color("a39b93")]
const WET := Color("c8d6e2")
const MOSS := [Color("a7c04a"), Color("8fae3c"), Color("6f8f2e"), Color("5d7f2a")]
const BARK := [Color("efe6d6"), Color("d6cbb6"), Color("5a4a40")]
const BOW := [Color(0.92, 0.42, 0.42), Color(1.0, 0.68, 0.38), Color(1.0, 0.92, 0.5), Color(0.56, 0.82, 0.5), Color(0.46, 0.66, 0.92), Color(0.62, 0.5, 0.86)]
## The steps of rock the path comes down: [x, top y (up from the path), width].
const STEPS := [[0, 96, 30], [0, 70, 44], [0, 46, 58], [0, 24, 70]]

var _back: Texture2D
var _front: Texture2D
var _behind: Node2D
var _vents: Array[Vector2] = []
var _leaf_tips: Array[Vector2] = []
var _t := 0.0
var _drip_t := 0.8
var _seed := 7


func _init(s := 7) -> void:
	_seed = s
	z_index = 3


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = _seed * 6271 + 5
	_back = _bake_rocks(rng)
	_front = _bake_ferns(rng)
	_behind = Node2D.new()
	_behind.z_index = -3
	_behind.z_as_relative = false
	_behind.draw.connect(_draw_behind)
	add_child(_behind)


func _process(delta: float) -> void:
	_t += delta
	_behind.queue_redraw()
	# A last drop now and then from the birch's leaves.
	_drip_t -= delta
	if _drip_t <= 0.0 and not _leaf_tips.is_empty():
		_drip_t = randf_range(0.9, 1.8)
		Fx.drip(get_parent(), global_position + _leaf_tips[randi() % _leaf_tips.size()])


func _clock() -> float:
	return Level.current.clock if Level.current else _t


func _draw() -> void:
	draw_texture(_front, Vector2(0, -_front.get_height() + 2))


func _draw_behind() -> void:
	var now := _clock()
	_behind.draw_texture(_back, Vector2(0, -_back.get_height()))
	# The rainbow's end, come down on the rocks, fading as the crew walks on.
	var fade := 1.0 - smoothstep(3.0, 20.0, now)
	if fade > 0.01:
		for y in range(-230, -8):
			var up := float(-y - 8) / 222.0
			var a := fade * 0.42 * (0.35 + 0.65 * (1.0 - up)) * (0.85 + 0.15 * sin(now * 1.3 + y * 0.05))
			for i in BOW.size():
				var x := 12 + i * 2 + roundi(up * 10.0)
				if Sprites.bayer(x, y) < a:
					_behind.draw_rect(Rect2(x, y, 2, 1), BOW[i])
	# Steam curling up off the wet rock in the sun.
	for i in _vents.size():
		var v := _vents[i]
		for k in 3:
			var phase := fmod(now * 0.35 + i * 0.37 + k * 0.33, 1.0)
			var rise := phase * 26.0
			var x := v.x + sin(phase * 7.0 + i) * 3.0 + phase * 4.0
			var col := Color(1.0, 0.98, 0.92, 0.5 * (1.0 - phase))
			if col.a > 0.06:
				_behind.draw_rect(Rect2(roundf(x), roundf(v.y - rise), 2 if phase < 0.5 else 1, 1), col)


## The crag's last steps: wet granite boulders piled down out of the left
## edge, each lit from the sun on its top, dark in the cracks between, moss
## on their crowns and water still shining on them; the birch at the foot.
func _bake_rocks(rng: RandomNumberGenerator) -> ImageTexture:
	var w := 112
	var h := 240
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	var base := h - 1
	# Boulders along the steps: [centre, radius], back to front.
	var stones: Array = []
	for s_i in STEPS.size():
		var step: Array = STEPS[s_i]
		var top := base - int(step[1])
		var right := int(step[2])
		var x := -6
		while x < right:
			var r := rng.randi_range(9, 15)
			stones.append([Vector2(x + r * 0.8, top + r * 0.9), float(r)])
			x += int(r * 1.4)
	for st: Array in stones:
		var c: Vector2 = st[0]
		var r: float = st[1]
		for y in range(int(c.y - r) - 1, int(c.y + r) + 1):
			for x in range(int(c.x - r) - 1, int(c.x + r) + 1):
				if x < 0 or x >= w or y < 0 or y > base:
					continue
				var o := (Vector2(x, y) - c) / r
				var d := o.length()
				if d > 1.0:
					continue
				var sh := -o.y * 0.8 - o.x * 0.4 + (Sprites.bayer(x, y) - 0.5) * 0.25
				var col: Color = ROCK[4] if sh > 0.62 else (ROCK[3] if sh > 0.05 else (ROCK[2] if sh > -0.55 else ROCK[1]))
				if d > 0.9:
					col = ROCK[0] if sh < 0.3 else ROCK[3]
				img.set_pixel(x, y, col)
		# Moss on its crown, a wet glint below it.
		for k in int(r * 1.2):
			var ax := int(c.x - r * 0.6 + k)
			var ay := int(c.y - sqrt(maxf(r * r - pow(ax - c.x, 2.0), 0.0)))
			if rng.randf() < 0.7:
				Branch.put(img, ax, ay, MOSS[rng.randi() % 3])
				if rng.randf() < 0.3:
					Branch.put(img, ax, ay - 1, MOSS[0])
		Branch.put(img, int(c.x - r * 0.35), int(c.y - r * 0.35), WET)
		Branch.put(img, int(c.x - r * 0.35) + 1, int(c.y - r * 0.35), Color("ffffff"))
		_vents.append(Vector2(c.x, c.y - r - h))
	# The birch, leaning out over the path from among the lowest stones.
	var x := 44.0
	var top_y := base - 76
	for y in range(base - 2, top_y, -1):
		var kink := 0.12 if y > base - 40 else 0.4
		x += kink
		var xi := int(x)
		for dx in 4:
			var c: Color = BARK[0] if dx < 2 else BARK[1]
			if ((y + dx * 2) % 11 == 0) or (dx == 3 and y % 4 == 0):
				c = BARK[2]
			Branch.put(img, xi + dx, y, c)
	# A branch reaching out over the path.
	for k in 22:
		Branch.put(img, int(x) + 3 + k, top_y + 10 - k / 3, BARK[1] if k % 6 else BARK[2])
	# Its crown: light leaves hanging over the path, drops at the tips.
	for i in 120:
		var cx := int(x) + rng.randi_range(-14, 34)
		var cy := top_y + rng.randi_range(-12, 14) + absi(cx - int(x) - 10) / 4
		Branch.leaf(img, cx, cy, Color(Branch.LEAF_COLORS[rng.randi() % 5]))
		if i % 12 == 0:
			_leaf_tips.append(Vector2(cx + 1, cy + 3 - h))
	return ImageTexture.create_from_image(img)


## Ferns and moss at the foot of the rocks, in front of the crew's boots.
func _bake_ferns(rng: RandomNumberGenerator) -> ImageTexture:
	var w := 90
	var h := 22
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	var floor_y := h - 3
	for f in 3:
		var fx := 8 + f * 20 + rng.randi_range(-3, 3)
		for frond in 6:
			var ang := lerpf(-2.7, -0.4, frond / 5.0) + rng.randf_range(-0.1, 0.1)
			var length := rng.randi_range(6, 13)
			for k in length:
				var p := Vector2(fx, floor_y) + Vector2(cos(ang), sin(ang)) * k + Vector2(0, k * k * 0.035)
				Branch.put(img, int(p.x), int(p.y), MOSS[3] if k < length - 3 else MOSS[1])
	# A glint of water on the fronds.
	for i in 6:
		Branch.put(img, rng.randi_range(4, w - 4), rng.randi_range(6, floor_y - 2), Color("e8f4ff"))
	return ImageTexture.create_from_image(img)
