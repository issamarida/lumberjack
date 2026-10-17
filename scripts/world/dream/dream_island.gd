class_name DreamIsland
extends StaticBody2D
## A floating island in the dream: a lawn of glowing mint grass on purple
## loam, tapering underneath into a keel of rock studded with crystals, with
## glowing roots trailing into the void. Solid everywhere its rock is drawn;
## the art is baked once, and its crystals wink on the beat.

const TUFT := 5      ## room above the surface for grass and flowers
const SLAB := 10     ## the solid lawn-and-loam layer before the keel narrows
const ROOTS := 18    ## room below the keel for hanging roots

const GRASS := [Color("c2fbe2"), Color("7fe8c8"), Color("4cc2ae"), Color("2f8a8c")]
const LOAM := [Color("5e3274"), Color("73428c"), Color("48265c")]
const ROCK := [Color("4e2f70"), Color("452a66"), Color("3b235a"), Color("311d4e")]
const BOULDER_LIT := Color("6a4a94")
const RIM := Color("8a64b8")
const SHADE := Color("231335")
const INK := Color("170a24")
const DEEP := Color("1d0f2e")
const CRYSTALS := [[Color("a8f6ff"), Color("4fb8dc")], [Color("ffc2ea"), Color("d06ab8")], [Color("e2ccff"), Color("8f6be0")]]
const PETALS := [Color("ff9ed8"), Color("ffe08a"), Color("fff6ff"), Color("a8f8ff"), Color("ffc89a")]
const BULBS := [Color("ffd0f0"), Color("a8f8ff"), Color("ffc89a")]

var width: int
var depth: int
var seed_id: int
var _tex: Texture2D
var _glints: Array[Vector2] = []
var _level: Level


func _init(w := 120, s := 0, keel := -1) -> void:
	width = w
	seed_id = s
	depth = keel if keel >= 0 else clampi(int(w * 0.4), 18, 64)
	collision_layer = 1
	collision_mask = 0


func _ready() -> void:
	_level = Level.current
	var keel := _keel_profile()
	# The collision follows the rock: a flat lawn, then the keel's point.
	var poly := PackedVector2Array([Vector2(0, 0), Vector2(width, 0)])
	for i in range(keel.size() - 1, -1, -1):
		poly.append(Vector2(clampf(i * 8.0, 0.0, width), SLAB + keel[i]))
	var col := CollisionPolygon2D.new()
	col.polygon = poly
	add_child(col)
	_tex = _bake()


func is_solid() -> bool:
	return true


func surface() -> Rect2:
	return Rect2(global_position, Vector2(width, 6))


func on_stood(_player: Node2D, _landed: bool) -> void:
	pass


func _process(_delta: float) -> void:
	if not _glints.is_empty():
		queue_redraw()


func _draw() -> void:
	draw_texture(_tex, Vector2(-1, -TUFT))
	# Crystals in the keel wink in turn, one every beat.
	if _level == null:
		return
	var beats := _level.clock / RhythmPlatform.beat(LevelDream.BPM)
	var s := floori(beats)
	var frac := beats - s
	if frac > 0.3:
		return
	for i in _glints.size():
		if (s + i * 3 + seed_id) % 5 != 0:
			continue
		var g := _glints[i] + Vector2(-1, -TUFT)
		var c := Color(1, 1, 1, 1.0 - frac / 0.3)
		draw_rect(Rect2(g, Vector2.ONE), c)
		if frac < 0.15:
			for o: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
				draw_rect(Rect2(g + o, Vector2.ONE), Color(c, c.a * 0.6))


## How far the keel reaches below the lawn, every 8 px across.
func _keel_profile() -> PackedFloat32Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_id * 977 + width
	var out := PackedFloat32Array()
	var n := int(ceilf(width / 8.0)) + 1
	for i in n:
		var u := clampf(i * 8.0 / width, 0.0, 1.0) * 2.0 - 1.0
		var k := (1.0 - pow(absf(u), 1.5)) * depth * rng.randf_range(0.8, 1.0)
		out.append(roundf(maxf(k, 0.0)))
	out[0] = 0.0
	out[n - 1] = 0.0
	return out


func _bake() -> ImageTexture:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_id * 6151 + width
	var keel := _keel_profile()
	var iw := width + 2
	var ih := TUFT + SLAB + depth + ROOTS
	var img := Image.create_empty(iw, ih, false, Image.FORMAT_RGBA8)
	var top := TUFT
	var bottoms := PackedInt32Array()
	bottoms.resize(width)
	for x in width:
		var f := x / 8.0
		var i := floori(f)
		var k := lerpf(keel[i], keel[mini(i + 1, keel.size() - 1)], f - i)
		bottoms[x] = top + SLAB + int(roundf(k)) + (rng.randi_range(-1, 0) if k > 2.0 else 0)
	var loam_depth := rng.randi_range(5, 7)
	var rock := Ledge.rock_tile()
	for x in width:
		var px := x + 1
		var b := bottoms[x]
		for y in range(top, b):
			var d := y - top
			var c: Color
			if d < 3:
				c = GRASS[1] if d == 0 else (GRASS[2] if d == 1 else GRASS[3])
			elif d < 3 + loam_depth:
				c = LOAM[0] if (x * 3 + y * 5) % 11 > 1 else LOAM[1 + (x + y) % 2]
			else:
				# The game's own boulder tile, re-coloured into dream purples.
				var src := rock.get_pixel(posmod(x + seed_id * 37, Ledge.ROCK_TILE), posmod(y + seed_id * 13, Ledge.ROCK_TILE))
				var lum := src.get_luminance()
				if lum < 0.3:
					c = INK.lerp(ROCK[3], 0.5)
				elif lum < 0.42:
					c = ROCK[3]
				elif lum < 0.48:
					c = ROCK[1]
				elif lum < 0.56:
					c = ROCK[0]
				else:
					c = BOULDER_LIT
			# Rock darkens as it reaches into the void (ordered dither).
			var fade := clampf((y - top - SLAB) / 40.0, 0.0, 1.0)
			if d >= 3 and Sprites.bayer(px, y) < fade * 0.8:
				c = c.lerp(DEEP, 0.6)
			img.set_pixel(px, y, c)
		img.set_pixel(px, top, GRASS[0] if rng.randf() < 0.6 else GRASS[1])
		img.set_pixel(px, b - 1, INK)
	# Lit left flank, shaded right flank, an inked edge all round the keel.
	for x in width:
		var px := x + 1
		var b := bottoms[x]
		var left := x == 0 or bottoms[x - 1] < b - 1
		var right := x == width - 1 or bottoms[x + 1] < b - 1
		for y in range(top + 3, b - 1):
			var lower_l := x == 0 or y >= bottoms[x - 1]
			var lower_r := x == width - 1 or y >= bottoms[x + 1]
			if lower_l:
				img.set_pixel(px, y, RIM if y < top + SLAB + 10 else ROCK[0])
			elif lower_r:
				img.set_pixel(px, y, SHADE)
		if left or x == 0:
			img.set_pixel(px, b - 1, INK)
		if right or x == width - 1:
			img.set_pixel(px, b - 1, INK)
	# Glowing root threads through the loam.
	for i in width / 14:
		var rx := rng.randi_range(3, width - 4)
		for k in rng.randi_range(3, loam_depth + 4):
			if top + 3 + k < bottoms[rx] - 1:
				Branch.put(img, rx + 1, top + 3 + k, Color("c86ab0") if k % 3 else Color("ff9fd8"))
			if rng.randf() < 0.3:
				rx = clampi(rx + rng.randi_range(-1, 1), 1, width - 2)
	# Crystal clusters poking out of the keel.
	for i in maxi(1, width / 45):
		var cx := rng.randi_range(6, width - 7)
		var cy := top + SLAB + rng.randi_range(2, maxi(3, (bottoms[cx] - top - SLAB) / 2))
		if cy >= bottoms[cx] - 2:
			continue
		var pair: Array = CRYSTALS[rng.randi() % CRYSTALS.size()]
		for s in rng.randi_range(2, 3):
			var sx := cx + s * 2 - 2
			var length := rng.randi_range(3, 6)
			var lean := -1 if sx < width / 2 else 1
			for k in length:
				var x := sx + (k * lean) / 3 + 1
				Branch.put(img, x, cy + k, pair[0] if k < 2 else pair[1])
				Branch.put(img, x + 1, cy + k, pair[1])
			_glints.append(Vector2(sx + 1, cy))
	# Roots trailing from the keel, glowing at the tips.
	for i in maxi(2, width / 11):
		var rx := rng.randi_range(2, width - 3)
		var y0 := bottoms[rx]
		var length := rng.randi_range(3, ROOTS - 3)
		var x := rx + 1
		for k in length:
			Branch.put(img, x, y0 + k, Color("6a3f8a") if k < length - 3 else Color("8a4aa0"))
			if rng.randf() < 0.2:
				x += rng.randi_range(-1, 1)
		var bulb: Color = BULBS[rng.randi() % BULBS.size()]
		Branch.put(img, x, y0 + length, bulb)
		Branch.put(img, x, y0 + length + 1, bulb.darkened(0.25))
	# The lawn: drips, blades, tiny glowing flowers and dream toadstools.
	for x in width:
		var px := x + 1
		if rng.randf() < 0.35:
			for k in rng.randi_range(1, 3):
				Branch.put(img, px, top + 3 + k, GRASS[3])
		if rng.randf() < 0.4:
			var blade := rng.randi_range(1, 3)
			for k in blade:
				Branch.put(img, px, top - 1 - k, GRASS[1] if k < blade - 1 else GRASS[0])
		elif rng.randf() < 0.06:
			var petal: Color = PETALS[rng.randi() % PETALS.size()]
			Branch.put(img, px, top - 1, GRASS[2])
			Branch.put(img, px, top - 2, petal)
			if rng.randf() < 0.5:
				Branch.put(img, px - 1, top - 2, petal.darkened(0.15))
				Branch.put(img, px + 1, top - 2, petal.darkened(0.15))
				Branch.put(img, px, top - 3, petal.lightened(0.3))
	for i in width / 60:
		var mx := rng.randi_range(4, width - 5) + 1
		Branch.put(img, mx, top - 1, Color("e8dcff"))
		Branch.put(img, mx, top - 2, Color("e8dcff"))
		for k: int in [-1, 0, 1]:
			Branch.put(img, mx + k, top - 3, Color("9a62e0"))
		Branch.put(img, mx, top - 4, Color("b48cff"))
		Branch.put(img, mx + 1, top - 3, Color("9fe8ff"))
	# Chip the corners so it reads as earth, not a box.
	for y in range(top, top + 2):
		img.set_pixel(0, y, Color.TRANSPARENT)
		img.set_pixel(iw - 1, y, Color.TRANSPARENT)
	return ImageTexture.create_from_image(img)
