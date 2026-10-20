class_name FrostHill
extends StaticBody2D
## The top of the pass: a real mountain you walk up and over, not a stair of
## pillars. Its surface follows `profile` (points in its own x, world y),
## solid all the way down; a cap of new snow over blue-black slate that
## shows through in ledges on the steep bits, a moonlit west edge where it
## rises, and the gorge's dark coming up from below as it does under every
## rock on the pass.
##
## Origin: x at its left end, y at world 0 (the profile's y are world y).

## How far down it is solid (and painted, before the dark takes it).
const DEPTH := 260.0

var profile: PackedVector2Array
var seed_id := 0
var _tex: Texture2D
var _top := 0.0
var _w := 0


func _init(points: PackedVector2Array, s := 0) -> void:
	profile = points
	seed_id = s
	collision_layer = 1
	collision_mask = 0


func _ready() -> void:
	_w = int(profile[profile.size() - 1].x)
	var poly := PackedVector2Array(profile)
	poly.append(Vector2(_w, DEPTH))
	poly.append(Vector2(0, DEPTH))
	var col := CollisionPolygon2D.new()
	col.polygon = poly
	add_child(col)
	_top = INF
	for p in profile:
		_top = minf(_top, p.y)
	_tex = _bake()


func is_solid() -> bool:
	return true


## The highest part of it (for things that only need a rough idea).
func surface() -> Rect2:
	return Rect2(global_position + Vector2(0, _top), Vector2(_w, 6))


## The snow surface at world x (INF off either end).
func top_at(x: float) -> float:
	var lx := x - global_position.x
	if lx < 0.0 or lx > _w:
		return INF
	for i in range(1, profile.size()):
		if lx <= profile[i].x:
			var a := profile[i - 1]
			var b := profile[i]
			return lerpf(a.y, b.y, (lx - a.x) / maxf(b.x - a.x, 0.001))
	return profile[profile.size() - 1].y


func _bake() -> ImageTexture:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4410 + seed_id
	var top := int(floorf(_top)) - 4
	var h := int(DEPTH) - top
	var img := Image.create_empty(_w, h, false, Image.FORMAT_RGBA8)
	var x0 := global_position.x
	for x in _w:
		var surf := top_at(x0 + x + 0.5)
		var s := int(roundf(surf)) - top
		var steep := absf(top_at(x0 + x + 2.5) - top_at(x0 + x - 1.5)) / 4.0 if x > 1 and x < _w - 3 else 0.0
		# Thinner snow where it is steep: the slate shows in ledges there.
		var snow := 6 if steep < 0.3 else (4 if steep < 0.5 else 3)
		for y in range(s, h):
			var wy := y + top
			var d := y - s
			# The same snowpack as the north face below (FrostSlope): crust,
			# then bands deepening to blue, then the dark.
			var c: Color = FrostArt.SNOW[0]
			if d >= 3:
				c = FrostArt.SNOW[1]
			if d >= 11 or (d >= 9 and Sprites.bayer(int(x0) + x, wy) < (d - 8) / 3.0):
				c = FrostArt.SNOW[2]
			if d >= 47 or (d >= 44 and Sprites.bayer(int(x0) + x, wy) < (d - 43) / 4.0):
				c = FrostArt.SNOW[3]
			if d >= 110 or (d >= 100 and Sprites.bayer(int(x0) + x, wy) < (d - 99) / 11.0):
				c = FrostSlope.DEEP
			img.set_pixel(x, y, c)
		# Sparkle in the crust, and the odd snow-buried rock on the slope.
		if rng.randf() < 0.07:
			img.set_pixel(x, s, Color.WHITE)
		if s > 0:
			img.set_pixel(x, s - 1, FrostArt.SNOW[1] if rng.randf() < 0.25 else Color(0, 0, 0, 0))
	# Slate breaking through on the steep pitches: a few ragged outcrops
	# under the crust, each with snow lodged on top.
	for i in _w / 45:
		var ox := rng.randi_range(20, _w - 30)
		var steep := absf(top_at(x0 + ox + 3.0) - top_at(x0 + ox - 3.0)) / 6.0
		if steep < 0.28:
			continue
		var ow := rng.randi_range(9, 18)
		var depth := rng.randi_range(6, 14)
		var oh := rng.randi_range(4, 8)
		for xx in ow:
			var sy := int(roundf(top_at(x0 + ox + xx))) - top + depth
			var hh := oh - int(absf(xx - ow / 2.0) / (ow / 2.0) * 3.0) + rng.randi_range(0, 1)
			for yy in hh:
				var c: Color = FrostArt.ROCK[3] if yy == 0 else (FrostArt.ROCK[2] if xx < ow / 2 else FrostArt.ROCK[1])
				if xx == 0:
					c = FrostArt.MOON_EDGE
				Branch.put(img, ox + xx, sy + yy, c)
			Branch.put(img, ox + xx, sy - 1, FrostArt.SNOW[1])
	# Boulders half buried in the snow, dark under white caps.
	for i in _w / 60:
		var bx := rng.randi_range(10, _w - 14)
		var by := int(roundf(top_at(x0 + bx + 4))) - top
		var bw := rng.randi_range(6, 11)
		var bh := rng.randi_range(3, 5)
		for yy in bh:
			for xx in bw:
				var k := Vector2((xx - bw / 2.0) / (bw / 2.0), (yy - bh) / float(bh)).length()
				if k < 1.0:
					var c: Color = FrostArt.ROCK[3] if xx < bw / 2 else FrostArt.ROCK[2]
					if yy == 0:
						c = FrostArt.SNOW[0]
					elif yy == 1:
						c = FrostArt.SNOW[2]
					Branch.put(img, bx + xx, by - bh + yy + 2, c)
	# Its far end melts into the snowfield of the run (same snow, same
	# height), so the mountain and the north face are one slope.
	for x in range(maxi(_w - 28, 0), _w):
		var k := float(x - (_w - 28)) / 28.0
		var s := int(roundf(top_at(x0 + x + 0.5))) - top
		for y in range(s + 2, h):
			if Sprites.bayer(int(x0) + x, y + top) < k:
				img.set_pixel(x, y, Color(0, 0, 0, 0))
	# Moonlight along the west face where the climb begins.
	for y in range(0, h):
		var lx := 0
		while lx < 6 and img.get_pixel(lx, y).a == 0.0:
			lx += 1
		if lx < 6 and y + top > profile[0].y + 6:
			img.set_pixel(lx, y, FrostArt.MOON_EDGE if y + top < profile[0].y + 70 else FrostArt.ROCK[3])
	return ImageTexture.create_from_image(img)


func _draw() -> void:
	draw_texture(_tex, Vector2(0, int(floorf(_top)) - 4))
