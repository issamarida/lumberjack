class_name CaveExit
extends Node2D
## Where the old tunnel under the mountain comes out (Level 7 ends inside
## it): the end of the mountain seen side-on, a mossy cliff rising out of
## sight with the tunnel running into it at path level, propped with the
## giants' timbers. Its lip is hung with roots and ivy, ferns spill over the
## threshold, and deep inside a few blue crystals still glint. The crew
## starts in the dark and walks out into the afternoon.
##
## Two layers: the tunnel's dim insides behind the crew, and the mountain
## and its greenery in front of them. Origin: the tunnel floor at the
## level's left edge.

## The tunnel: where its ceiling ends (the mouth) and how tall it is.
const MOUTH := 56
const TALL := 54
const ROCK_TOP := -340
## The cliff face (x) at heights above the tunnel's ceiling: it juts out at
## the lip, bulges, then steps back as it climbs out of sight.
const FACE := [[0, 60], [10, 64], [40, 74], [70, 66], [96, 54], [120, 58], [150, 44], [190, 40], [240, 30], [300, 26]]

const INK := Color("2b1a17")
const WOOD := Color("6b4a35")
const WOOD_HI := Color("9a6e4a")
const WOOD_DK := Color("3e2a1e")

var _back: Texture2D
var _front: Texture2D
var _floor: Texture2D
var _tunnel: Image
var _glints: Array[Vector2] = []
var _t := 0.0
var _seed := 0
var _inside: Node2D


func _init(s := 7) -> void:
	_seed = s
	z_index = 3


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = _seed * 7919 + 13
	_back = _bake_tunnel(rng)
	_front = _bake_mountain(rng)
	_floor = _bake_floor(rng)
	# The insides sit behind the crew; the mountain in front of them.
	_inside = Node2D.new()
	_inside.z_index = -3
	_inside.z_as_relative = false
	_inside.draw.connect(_draw_inside)
	add_child(_inside)
	# The tunnel floor: bare earth and stone over the pillar's grass, under
	# the crew's boots.
	var ground := Sprite2D.new()
	ground.texture = _floor
	ground.centered = false
	ground.position = Vector2(0, -4)
	ground.z_index = 1
	ground.z_as_relative = false
	add_child(ground)


func _process(delta: float) -> void:
	_t += delta
	_inside.queue_redraw()


func _draw() -> void:
	draw_texture(_front, Vector2(0, ROCK_TOP))


func _draw_inside() -> void:
	_inside.draw_texture(_back, Vector2(0, -TALL - 2))
	# The crystals at the back wink now and then.
	var k := fmod(_t * 0.6, 1.0)
	for i in _glints.size():
		if fmod(k + i * 0.31, 1.0) < 0.12:
			var g := _glints[i]
			_inside.draw_rect(Rect2(g, Vector2.ONE), Color("e6f2ff"))
			for o: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
				_inside.draw_rect(Rect2(g + o, Vector2.ONE), Color(0.75, 0.88, 1.0, 0.6))


## Where the cliff face is, `above` px over the tunnel's ceiling.
static func face_at(above: float) -> float:
	for i in range(1, FACE.size()):
		var a: Array = FACE[i - 1]
		var b: Array = FACE[i]
		if above <= float(b[0]):
			return lerpf(float(a[1]), float(b[1]), (above - float(a[0])) / float(b[0] - a[0]))
	return float((FACE[-1] as Array)[1])


## The tunnel's insides: near-black far in, warming toward the mouth where
## the afternoon spills across the floor; slate seams, stalactites, two of
## the giants' timber props, and a few crystals at the very back.
func _bake_tunnel(rng: RandomNumberGenerator) -> ImageTexture:
	var w := MOUTH + 8
	var h := TALL + 4
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	var ramp := [Color("0d0a0e"), Color("1a1418"), Color("2c2224"), Color("45342c"), Color("6a4e38")]
	var rock := Ledge.rock_tile()
	for y in h:
		for x in w:
			var k := clampf((x - 4.0) / float(w - 6), 0.0, 1.0)
			k = k * k * 0.9 + clampf((y - h + 14.0) / 14.0, 0.0, 1.0) * k * 0.3
			var q := clampi(floori(k * 4.0 + Sprites.bayer(x, y) * 0.999), 0, 4)
			var c: Color = ramp[q]
			# Slate seams in the walls, barely there in the dark.
			if rock.get_pixel((x + 41) % Ledge.ROCK_TILE, (y + 77) % Ledge.ROCK_TILE) == Ledge.MORTAR and Sprites.bayer(x, y) < 0.5:
				c = c.darkened(0.3)
			img.set_pixel(x, y, c)
	# The ceiling's underside and stalactites.
	for x in w:
		Branch.put(img, x, 0, Color("0a0809"))
		Branch.put(img, x, 1, Color("0a0809") if rng.randf() < 0.6 else ramp[0])
	for i in 9:
		var sx := rng.randi_range(1, w - 6)
		var length := rng.randi_range(2, 6)
		for k in length:
			Branch.put(img, sx, 2 + k, Color("0a0809"))
			if k < length - 2:
				Branch.put(img, sx + 1, 2 + k, Color("0a0809"))
	# Timber props: a post deep in the dark, one near the mouth in the light.
	for post: Array in [[6, 0.65], [MOUTH - 22, 0.0]]:
		var px: int = post[0]
		var dim: float = post[1]
		for y in range(2, h):
			for dx in 5:
				var c := WOOD_HI if dx == 0 else (WOOD_DK if dx == 4 else WOOD)
				if (y + dx * 3) % 11 == 0 and dx > 0 and dx < 4:
					c = WOOD_DK
				Branch.put(img, px + dx, y, c.darkened(dim))
		# The beam's end, square on, nailed to the post.
		img.fill_rect(Rect2i(px - 2, 2, 9, 7), WOOD.darkened(dim))
		img.fill_rect(Rect2i(px - 1, 3, 7, 5), Color("8a6240").darkened(dim))
		Branch.put(img, px + 2, 5, Color("c9a27a").darkened(dim))
		Branch.put(img, px + 3, 4, Color("5e3d24").darkened(dim))
		for dx in 9:
			Branch.put(img, px - 2 + dx, 9, INK)
	# Crystals at the back: the cave saying goodbye.
	for c: Vector2i in [Vector2i(14, h - 1), Vector2i(20, h - 1), Vector2i(3, 18)]:
		var tall := rng.randi_range(5, 9) if c.y > 20 else 6
		var down := 1 if c.y > 20 else -1
		for k in tall:
			var half := int((tall - k) / 3.0)
			for dx in range(-half, half + 1):
				Branch.put(img, c.x + dx, c.y - k * down, Color("26375f") if dx > 0 else Color("3c5590"))
			Branch.put(img, c.x, c.y - k * down, Color("6f8fc8"))
		_glints.append(Vector2(c.x, c.y - (tall - 1) * down - TALL - 2))
	_tunnel = img
	return ImageTexture.create_from_image(img)


## The tunnel floor where the pillar's grass would be: packed earth and
## pebbles, dark far in, catching the light (and a little moss) at the mouth.
func _bake_floor(rng: RandomNumberGenerator) -> ImageTexture:
	var w := MOUTH + 6
	var img := Image.create_empty(w, 9, false, Image.FORMAT_RGBA8)
	for x in w:
		var k := clampf((x - 6.0) / float(w - 8), 0.0, 1.0)
		var dark := 0.7 * (1.0 - k)
		# Over the grass blades, more of the tunnel's own darkness.
		for y in 3:
			if x < w - 8 and x < _tunnel.get_width():
				img.set_pixel(x, y, _tunnel.get_pixel(x, _tunnel.get_height() - 6 + y))
		for y in range(4, 9):
			var c: Color = Ledge.DIRT[0] if y > 4 else Ledge.DIRT[3]
			if rng.randf() < 0.2:
				c = Ledge.DIRT[rng.randi_range(1, 2)]
			# Fade out the last columns so the grass outside takes over.
			if x > w - 6 and Sprites.bayer(x, y) < (x - (w - 6)) / 6.0:
				continue
			img.set_pixel(x, y, c.darkened(dark))
		if rng.randf() < 0.18:
			Branch.put(img, x, 3, Color("9b8571").darkened(dark))
		if x > w - 16 and rng.randf() < 0.4:
			Branch.put(img, x, 4, Ledge.GRASS[2].darkened(dark * 0.5))
	return ImageTexture.create_from_image(img)


## The mountain's end: boulders all the way up, darker and cooler than the
## pillars, turning away from the sun at the face. A heavy lip over the
## tunnel hung with roots and ivy; moss and grass on every step of the face;
## a little pine clinging to a ledge; ferns at the threshold.
func _bake_mountain(rng: RandomNumberGenerator) -> ImageTexture:
	var w := 96
	var floor_y := -ROCK_TOP          # image row of the tunnel floor
	var lip_y := floor_y - TALL        # image row of the tunnel's ceiling
	var h := floor_y + 4
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	var face := PackedInt32Array()
	face.resize(h)
	var drift := 0.0
	for y in h:
		drift = clampf(drift + rng.randf_range(-0.7, 0.7), -2.0, 2.0)
		face[y] = int(roundf(CaveExit.face_at(float(lip_y - y)) + drift))
	var rock := Ledge.rock_tile()
	var ox := rng.randi_range(0, 90)
	var oy := rng.randi_range(0, 90)
	var cool := Color("6a7088")
	for y in range(0, lip_y + 1):
		var f := face[y]
		for x in range(0, f):
			var c := rock.get_pixel((x + ox) % Ledge.ROCK_TILE, (y + oy) % Ledge.ROCK_TILE)
			c = c.lerp(cool, 0.18).darkened(0.12)
			# Turning away from the sun toward the face, in dithered steps.
			var shade := clampf((x - (f - 18.0)) / 18.0, 0.0, 1.0)
			c = c.darkened(0.26 * floorf(shade * 3.0 + Sprites.bayer(x, y)) / 3.0)
			img.set_pixel(x, y, c)
		img.set_pixel(f - 1, y, INK)
		Branch.put(img, f - 2, y, Ledge.STONE_DK.darkened(0.3))
		# Where the face juts out below a recess, its top catches the light.
		if y > 0 and face[y] > face[y - 1]:
			for x in range(face[y - 1] - 1, f - 1):
				Branch.put(img, x, y, Ledge.STONE_LIT)
	# The lip: a heavy lintel, dark underneath.
	var lip_f := face[lip_y]
	for x in range(0, lip_f):
		img.set_pixel(x, lip_y, INK)
		Branch.put(img, x, lip_y - 1, Color("3a3238"))
		if x % 7 == 3 and x < lip_f - 2:
			Branch.put(img, x, lip_y + 1, INK)
	# Moss and grass on every step of the face, and lit specks on the rock.
	for y in range(2, lip_y):
		var step := face[y] - face[y - 2]
		if step >= 2 or rng.randf() < 0.012:
			var x0 := face[y - 2] - rng.randi_range(4, 10)
			for x in range(maxi(x0, 0), face[y] - 1):
				Branch.put(img, x, y - 1, Ledge.GRASS[0])
				Branch.put(img, x, y, Ledge.GRASS[2])
				if rng.randf() < 0.45:
					Branch.put(img, x, y + 1, Ledge.GRASS[3])
				if rng.randf() < 0.35:
					for k in rng.randi_range(1, 3):
						Branch.put(img, x, y - 1 - k, Ledge.GRASS[1] if k < 2 else Ledge.GRASS[0])
				elif rng.randf() < 0.05:
					Branch.put(img, x, y - 2, Ledge.FLOWERS[rng.randi() % Ledge.FLOWERS.size()])
	# A little pine clinging to the highest step in view.
	var py := lip_y - 150
	var px := face[py] - 12
	for k in 22:
		var half := int((22 - k) / 3.5)
		for dx in range(-half, half + 1):
			Branch.put(img, px + dx, py - 3 - k, Color("3f5a2a") if dx > 0 else Color("5d7f2a"))
	for k in 5:
		Branch.put(img, px, py - k, WOOD_DK)
	# Ivy down the face and over the mouth.
	for i in 10:
		var vy := rng.randi_range(lip_y - 220, lip_y - 16)
		var vx := face[vy] - rng.randi_range(2, 14)
		var length := rng.randi_range(24, 80)
		for k in length:
			var y := vy + k
			if y >= lip_y + 22:
				break
			var x := vx + int(roundf(sin(k * 0.13 + i) * 1.5))
			if y < lip_y and x >= face[y] + 1:
				x = face[y] - 1
			Branch.put(img, x, y, Color("4f6d24"))
			if k % 4 == 0:
				Branch.leaf(img, x + (1 if k % 8 == 0 else -3), y, Color(Branch.LEAF_COLORS[rng.randi() % 5]))
	# Roots dangling from the lip into the sunshine.
	for i in 13:
		var rx := rng.randi_range(MOUTH - 26, lip_f - 2)
		var length := rng.randi_range(4, 18)
		for k in length:
			Branch.put(img, rx, lip_y + 1 + k, Ledge.ROOT if k % 5 != 4 else Color("8a6240"))
			if rng.randf() < 0.2:
				rx += rng.randi_range(-1, 1)
	# Ferns spilling over the threshold, in front of the crew's boots.
	for f in 2:
		var fx := MOUTH + 8 + f * 12 + rng.randi_range(-2, 2)
		for frond in 6:
			var ang := lerpf(-2.7, -0.4, frond / 5.0) + rng.randf_range(-0.1, 0.1)
			var length := rng.randi_range(6, 12)
			for k in length:
				var p := Vector2(fx, floor_y) + Vector2(cos(ang), sin(ang)) * k + Vector2(0, k * k * 0.035)
				Branch.put(img, int(p.x), int(p.y), Color("4f6d24") if k < length - 3 else Ledge.GRASS[1])
	return ImageTexture.create_from_image(img)
