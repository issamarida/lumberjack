class_name SquallScenery
extends Node2D
## Painted scenery on Stormcrag, one piece per kind:
##
##   "tunnel"  where the old tunnel under the mountain comes out (Level 7
##             ends inside it): the end of the mountain side-on, the tunnel
##             at path level propped with the giants' timbers, a few blue
##             crystals winking at the back, and the lip over the mouth hung
##             with icicles. The crew starts in the dark and walks out into
##             the storm. Origin: the tunnel floor at the level's left edge.
##   "pine"    a lone pine on the ridge, flattened by a hundred gales.
##   "cairn"   a stack of stones someone left to mark the way down.
##   "overhang" a great lump of the crag leaning out over the path, its
##             underside bearded with icicles. Origin: its underside, centred.
##
## Everything takes the world tint (bruise-violet in the storm, gold after).

const MOUTH := 64
const TALL := 52
const ROCK_TOP := -320
const INK := Color("120e1e")
const WOOD := Color("6b4a35")
const WOOD_HI := Color("9a6e4a")
const WOOD_DK := Color("3e2a1e")
const ICE := Color("b8e2ff")
const ICE_DK := Color("6f94c8")

var kind := "tunnel"
var _seed := 0
var _back: Texture2D
var _front: Texture2D
var _inside: Node2D
var _glints: Array[Vector2] = []
var _t := 0.0


func _init(what := "tunnel", s := 7) -> void:
	kind = what
	_seed = s
	z_index = 3 if kind == "tunnel" else -2


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = _seed * 4111 + 7
	match kind:
		"tunnel":
			_back = _bake_inside(rng)
			_front = _bake_mountain(rng)
			_inside = Node2D.new()
			_inside.z_index = -3
			_inside.z_as_relative = false
			_inside.draw.connect(_draw_inside)
			add_child(_inside)
		"pine":
			_front = _bake_pine(rng)
		"cairn":
			_front = _bake_cairn(rng)
		"overhang":
			_front = _bake_overhang(rng)
			z_index = -1


func _process(delta: float) -> void:
	_t += delta
	if _inside:
		_inside.queue_redraw()


func _draw() -> void:
	match kind:
		"tunnel":
			draw_texture(_front, Vector2(0, ROCK_TOP))
			# The lantern on its nail by the mouth, glowing.
			var lamp := Vector2(MOUTH + 3, -TALL + 10)
			draw_rect(Rect2(lamp + Vector2(0, -4), Vector2(1, 4)), INK)
			draw_rect(Rect2(lamp + Vector2(-2, 0), Vector2(5, 6)), INK)
			draw_rect(Rect2(lamp + Vector2(-1, 1), Vector2(3, 4)), Color("ffd76a") if fmod(_t, 2.3) > 0.1 else Color("ffb347"))
		"pine":
			draw_texture(_front, Vector2(-_front.get_width() / 2.0, -_front.get_height()))
		"cairn":
			draw_texture(_front, Vector2(-_front.get_width() / 2.0, -_front.get_height() + 1))
		"overhang":
			draw_texture(_front, Vector2(-_front.get_width() / 2.0, -_front.get_height() + 10))


func _draw_inside() -> void:
	_inside.draw_texture(_back, Vector2(0, -TALL - 2))
	var k := fmod(_t * 0.6, 1.0)
	for i in _glints.size():
		if fmod(k + i * 0.31, 1.0) < 0.12:
			var g := _glints[i]
			_inside.draw_rect(Rect2(g, Vector2.ONE), Color("e6f2ff"))
			for o: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
				_inside.draw_rect(Rect2(g + o, Vector2.ONE), Color(0.75, 0.88, 1.0, 0.6))


## The tunnel's insides: black far in, a cold storm-grey at the mouth, slate
## seams, timber props, and the cave's last crystals at the back.
func _bake_inside(rng: RandomNumberGenerator) -> ImageTexture:
	var w := MOUTH + 6
	var h := TALL + 4
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	var ramp := [Color("0a080e"), Color("15111c"), Color("221c2c"), Color("332a3e"), Color("4a3f58")]
	var rock := Ledge.rock_tile()
	for y in h:
		for x in w:
			var k := clampf((x - 4.0) / float(w - 6), 0.0, 1.0)
			k = k * k * 0.9
			var q := clampi(floori(k * 4.0 + Sprites.bayer(x, y) * 0.999), 0, 4)
			var c: Color = ramp[q]
			if rock.get_pixel((x + 41) % Ledge.ROCK_TILE, (y + 77) % Ledge.ROCK_TILE) == Ledge.MORTAR and Sprites.bayer(x, y) < 0.5:
				c = c.darkened(0.3)
			img.set_pixel(x, y, c)
	for x in w:
		Branch.put(img, x, 0, INK)
		Branch.put(img, x, 1, INK if rng.randf() < 0.6 else ramp[0])
	for post: Array in [[8, 0.6], [MOUTH - 20, 0.1]]:
		var px: int = post[0]
		var dim: float = post[1]
		for y in range(2, h):
			for dx in 4:
				var c := WOOD_HI if dx == 0 else (WOOD_DK if dx == 3 else WOOD)
				Branch.put(img, px + dx, y, c.darkened(dim))
		img.fill_rect(Rect2i(px - 2, 2, 8, 5), WOOD.darkened(dim))
		for dx in 8:
			Branch.put(img, px - 2 + dx, 7, INK)
	for c: Vector2i in [Vector2i(16, h - 1), Vector2i(22, h - 1), Vector2i(4, 14)]:
		var tall := rng.randi_range(5, 8) if c.y > 20 else 6
		var down := 1 if c.y > 20 else -1
		for k in tall:
			var half := int((tall - k) / 3.0)
			for dx in range(-half, half + 1):
				Branch.put(img, c.x + dx, c.y - k * down, Color("26375f") if dx > 0 else Color("3c5590"))
			Branch.put(img, c.x, c.y - k * down, Color("6f8fc8"))
		_glints.append(Vector2(c.x, c.y - (tall - 1) * down - TALL - 2))
	return ImageTexture.create_from_image(img)


## The mountain's end, side-on: granite all the way up, its face stepping
## back as it climbs, a heavy lintel over the tunnel hung with icicles, rime
## in the cracks and heather on the ledges.
func _bake_mountain(rng: RandomNumberGenerator) -> ImageTexture:
	var w := 104
	var floor_y := -ROCK_TOP
	var lip_y := floor_y - TALL
	var h := lip_y + 18
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	var rock := Ledge.rock_tile()
	var drift := 0.0
	var face := PackedInt32Array()
	face.resize(h)
	for y in h:
		drift = clampf(drift + rng.randf_range(-0.8, 0.8), -3.0, 3.0)
		var up := float(lip_y - y)
		var base := 76.0 + 10.0 * sin(up * 0.03) - clampf(up / 260.0, 0.0, 1.0) * 30.0
		face[y] = int(roundf(base + drift))
	for y in range(0, lip_y + 1):
		var f := face[y]
		for x in range(0, f):
			var c := rock.get_pixel((x + 23) % Ledge.ROCK_TILE, (y + 51) % Ledge.ROCK_TILE)
			var col: Color = CragRock.MORTAR_C if c == Ledge.MORTAR else CragRock.ROCK_RAMP[clampi(int((c.get_luminance() - 0.33) * 14.0), 0, 4)]
			var shade := clampf((x - (f - 16.0)) / 16.0, 0.0, 1.0)
			col = col.darkened(0.3 * floorf(shade * 3.0 + Sprites.bayer(x, y)) / 3.0)
			img.set_pixel(x, y, col)
		img.set_pixel(f - 1, y, INK)
		if y > 0 and face[y] > face[y - 1]:
			for x in range(face[y - 1] - 1, f - 1):
				Branch.put(img, x, y, CragRock.LIT)
				if rng.randf() < 0.3:
					Branch.put(img, x, y - 1, CragRock.HEATHER[rng.randi() % 3])
	# Rime in the seams.
	for i in 14:
		var cy := rng.randi_range(10, lip_y - 10)
		var cx := rng.randi_range(4, face[cy] - 6)
		for k in rng.randi_range(3, 9):
			Branch.put(img, cx, cy + k, CragRock.MORTAR_C)
			if k % 2 == 0:
				Branch.put(img, cx + 1, cy + k, CragRock.RIME)
			cx += rng.randi_range(-1, 1)
	# The lintel: a timber beam over the mouth, dark beneath.
	var lip_f := face[lip_y]
	for x in range(0, lip_f):
		img.set_pixel(x, lip_y, INK)
	img.fill_rect(Rect2i(MOUTH - 26, lip_y - 5, 36, 5), WOOD)
	img.fill_rect(Rect2i(MOUTH - 26, lip_y - 5, 36, 1), WOOD_HI)
	img.fill_rect(Rect2i(MOUTH - 26, lip_y - 1, 36, 1), WOOD_DK)
	# Icicles hanging from the lip.
	for i in 11:
		var ix := rng.randi_range(MOUTH - 30, lip_f - 2)
		var length := rng.randi_range(3, 15)
		for k in length:
			var half := 1 if k < length / 3 and length > 6 else 0
			for dx in range(-half, half + 1):
				Branch.put(img, ix + dx, lip_y + 1 + k, ICE if dx <= 0 else ICE_DK)
	return ImageTexture.create_from_image(img)


## A pine the gales have combed flat: a bent trunk, every branch streaming
## the same way.
func _bake_pine(rng: RandomNumberGenerator) -> ImageTexture:
	var w := 34
	var h := 40
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	var bark := Color("3a2a26")
	var needle := [Color("2c3a30"), Color("3a4a3a"), Color("4f5f48")]
	var x := 10.0
	for y in range(h - 1, 6, -1):
		var t := float(h - 1 - y) / float(h - 8)
		x += 0.35 * t
		Branch.put(img, int(x), y, bark)
		Branch.put(img, int(x) + 1, y, bark.darkened(0.3))
		if y < h - 10 and y % 3 == 0:
			var reach := int(lerpf(16.0, 5.0, t)) + rng.randi_range(-2, 2)
			for k in reach:
				var bx := int(x) + 1 + k
				var by := y - (1 if k > reach - 3 else 0)
				Branch.put(img, bx, by, needle[k % 3])
				if k % 2 == 0:
					Branch.put(img, bx, by + 1, needle[0])
			for k in 3:
				Branch.put(img, int(x) - 1 - k, y + 1, needle[1])
	return ImageTexture.create_from_image(img)


## A little cairn: flat stones stacked, a lichen spot or two.
func _bake_cairn(rng: RandomNumberGenerator) -> ImageTexture:
	var img := Image.create_empty(14, 16, false, Image.FORMAT_RGBA8)
	var y := 15
	var widths := [12, 10, 9, 7, 5, 3]
	for i in widths.size():
		var sw: int = widths[i]
		var sh := 3 if i < 2 else 2
		var sx := 7 - sw / 2 + rng.randi_range(-1, 1)
		img.fill_rect(Rect2i(sx, y - sh + 1, sw, sh), CragRock.ROCK_RAMP[3])
		img.fill_rect(Rect2i(sx, y - sh + 1, sw, 1), CragRock.LIT)
		img.fill_rect(Rect2i(sx, y, sw, 1), CragRock.ROCK_RAMP[1])
		Branch.put(img, sx + sw - 1, y - 1, CragRock.ROCK_RAMP[1])
		if rng.randf() < 0.5:
			Branch.put(img, sx + rng.randi_range(1, sw - 2), y - 1, Color("a0a050"))
		y -= sh
	return ImageTexture.create_from_image(img)


## A lump of granite leaning out over the path from high above, its underside
## bearded with icicles (the drip forms just under it).
func _bake_overhang(rng: RandomNumberGenerator) -> ImageTexture:
	var w := 80
	var h := 150
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	var rock := Ledge.rock_tile()
	var under := h - 10
	for y in under:
		# Narrow up top where it leaves the cliff, bulging out lower down.
		var t := float(y) / under
		var half := lerpf(14.0, 34.0, sin(t * PI * 0.62)) + rng.randf_range(-1.5, 1.5)
		var cx := 40.0 + (1.0 - t) * -20.0
		for x in range(int(cx - half), int(cx + half)):
			if x < 0 or x >= w:
				continue
			var c := rock.get_pixel((x + 61) % Ledge.ROCK_TILE, (y + 17) % Ledge.ROCK_TILE)
			var col: Color = CragRock.MORTAR_C if c == Ledge.MORTAR else CragRock.ROCK_RAMP[clampi(int((c.get_luminance() - 0.33) * 14.0), 0, 4)]
			if x > cx + half - 4.0:
				col = col.darkened(0.3)
			img.set_pixel(x, y, col)
		Branch.put(img, int(cx - half), y, CragRock.LIT)
		Branch.put(img, int(cx + half) - 1, y, INK)
	# Its ragged underside, and the icicles.
	for x in range(8, w - 8):
		Branch.put(img, x, under, INK)
		if rng.randf() < 0.45:
			var length := rng.randi_range(2, 9)
			for k in length:
				Branch.put(img, x, under + 1 + k, ICE if k < length - 1 else ICE_DK)
	return ImageTexture.create_from_image(img)

