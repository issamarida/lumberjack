class_name Ledge
extends StaticBody2D
## A pillar of earth and stone rising out of the misty chasm: a grassy top,
## a band of rooty dirt, then layered rock all the way down. Solid on every
## side. Its art is baked once; a shared dithered fade sinks it into the deep.

const DEPTH := Level.DEATH_Y + 30.0
const LIP := 3       ## grass overhangs the rock by this much on each side
const TUFT := 4      ## room above the surface for grass blades and flowers

const GRASS := [Color("a7c04a"), Color("8fae3c"), Color("6f8f2e"), Color("5d7f2a")]
const DIRT := [Color("7a5233"), Color("6a4529"), Color("5e3d24"), Color("8a6240")]
const STONE := [Color("948c80"), Color("8b8378"), Color("7d766c"), Color("a39b8e")]
const STONE_LIT := Color("c2b8a8")
const STONE_DK := Color("5c564e")
const ROOT := Color("c9a27a")
const FLOWERS := [Color("ffe36a"), Color("e8534a"), Color("fff1cf"), Color("c58cf0")]

const ROCK_TILE := 192
const ROCK_CELL := 13
const ROCK := [Color("8a7f70"), Color("7a6f62"), Color("968a78"), Color("6e665c"), Color("83796a")]
const MORTAR := Color("3e3830")

var width: int
var seed_id: int
var _tex: Texture2D
static var _fade: Texture2D
static var _rock: Image


func _init(w := 100, s := 0) -> void:
	width = w
	seed_id = s
	collision_layer = 1
	collision_mask = 0
	z_index = 0
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED


func _ready() -> void:
	var h := DEPTH - position.y
	var shape := RectangleShape2D.new()
	shape.size = Vector2(width, h)
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = Vector2(width / 2.0, h / 2.0)
	add_child(col)
	_tex = Ledge.bake(width, int(h), seed_id, false)


func _draw() -> void:
	draw_texture(_tex, Vector2(-LIP, -TUFT))
	draw_texture_rect(Ledge.depth_fade(), Rect2(-LIP, 0, width + LIP * 2, DEPTH - position.y), true)


func is_solid() -> bool:
	return true


func surface() -> Rect2:
	return Rect2(global_position, Vector2(width, 6))


func on_stood(_player: Node2D, _landed: bool) -> void:
	pass


## Darkness creeping up from the chasm, ordered-dithered. Shared by every pillar.
static func depth_fade() -> Texture2D:
	if _fade:
		return _fade
	var h := 300
	var img := Image.create_empty(4, h, false, Image.FORMAT_RGBA8)
	var dark := Color("2b211b")
	for y in h:
		var v := clampf((y - 40.0) / 130.0, 0.0, 1.0)
		for x in 4:
			var level := floorf(v * 4.0 + Sprites.bayer(x, y))
			if level > 0.0:
				img.set_pixel(x, y, Color(dark, minf(level / 4.0, 1.0)))
	_fade = ImageTexture.create_from_image(img)
	return _fade


## `rubble` paints a teetering stack of loose, pale boulders instead.
static func bake(w: int, h: int, s: int, rubble: bool) -> ImageTexture:
	var rng := RandomNumberGenerator.new()
	rng.seed = s * 6151 + w
	var iw := w + LIP * 2
	var img := Image.create_empty(iw, h + TUFT, false, Image.FORMAT_RGBA8)
	var top := TUFT
	if rubble:
		_paint_rubble(img, rng, w, h)
		return ImageTexture.create_from_image(img)

	var dirt_depth := rng.randi_range(8, 12)
	# Rock: chunks of the shared boulder tile, then rough, lit/shaded edges.
	var rock := Ledge.rock_tile()
	var half := ROCK_TILE / 2
	for by in range(top + 3, top + h, half):
		for bx in range(LIP, iw - LIP, half):
			var src := Vector2i(rng.randi_range(0, half), rng.randi_range(0, half))
			var size := Vector2i(mini(half, iw - LIP - bx), mini(half, top + h - by))
			img.blit_rect(rock, Rect2i(src, size), Vector2i(bx, by))
	for y in range(top + 3, top + h):
		var inset := LIP + (1 if rng.randf() < 0.35 else 0)
		if inset > LIP:
			img.set_pixel(LIP, y, Color.TRANSPARENT)
			img.set_pixel(iw - LIP - 1, y, Color.TRANSPARENT)
		img.set_pixel(inset, y, STONE_LIT)
		img.set_pixel(iw - inset - 1, y, STONE_DK)
		img.set_pixel(iw - inset - 2, y, STONE_DK if rng.randf() < 0.6 else MORTAR)
	# Moss creeping down the upper rocks.
	for i in w / 3:
		var mx := rng.randi_range(LIP, iw - LIP - 1)
		for k in rng.randi_range(0, 4):
			Branch.put(img, mx, top + dirt_depth + 2 + k, GRASS[3] if k % 2 == 0 else GRASS[2])
	# Cracks wandering down the face.
	for i in maxi(1, w / 40):
		var cx := rng.randi_range(LIP + 4, iw - LIP - 5)
		var cy := top + dirt_depth + rng.randi_range(2, 20)
		for k in rng.randi_range(6, 18):
			Branch.put(img, cx, cy + k, STONE_DK)
			cx += rng.randi_range(-1, 1)
	_paint_ores(img, rng, w, h, top + dirt_depth + 3)

	# Dirt band with a wavy lower edge, pebbles and roots.
	for x in range(LIP, iw - LIP):
		var d := dirt_depth + int(roundf(sin(x * 0.35 + s) * 1.5))
		img.fill_rect(Rect2i(x, top + 2, 1, d), DIRT[0])
		if rng.randf() < 0.35:
			img.set_pixel(x, top + 2 + rng.randi_range(1, d - 1), DIRT[rng.randi_range(1, 3)])
		img.set_pixel(x, top + 1 + d, DIRT[2])
	for i in w / 12:
		var rx := rng.randi_range(LIP + 2, iw - LIP - 3)
		var ry := top + 3 + rng.randi_range(0, dirt_depth - 2)
		img.fill_rect(Rect2i(rx, ry, 2, 1), Color("9b8571"))
	for i in w / 16:
		var rx := rng.randi_range(LIP + 3, iw - LIP - 4)
		var length := rng.randi_range(4, dirt_depth + 8)
		for k in length:
			Branch.put(img, rx, top + 3 + k, ROOT if k < dirt_depth else Color(ROOT, 0.7))
			if rng.randf() < 0.25:
				rx += rng.randi_range(-1, 1)
	# Roots and moss spilling over the sides.
	for side_x: int in [LIP - 1, iw - LIP]:
		for k in rng.randi_range(4, dirt_depth + 6):
			Branch.put(img, side_x, top + 3 + k, ROOT if k % 3 != 2 else GRASS[3])

	# Grass: a lit top edge, a mossy lip that overhangs, blades and flowers.
	img.fill_rect(Rect2i(0, top, iw, 1), GRASS[0])
	img.fill_rect(Rect2i(0, top + 1, iw, 2), GRASS[2])
	for x in iw:
		if rng.randf() < 0.45:
			img.set_pixel(x, top + 1, GRASS[1])
		var drip := rng.randi_range(0, 3) if rng.randf() < 0.4 else 0
		for k in drip:
			Branch.put(img, x, top + 3 + k, GRASS[3])
		if rng.randf() < 0.35:
			var blade := rng.randi_range(1, 3)
			for k in blade:
				Branch.put(img, x, top - 1 - k, GRASS[1] if k < blade - 1 else GRASS[0])
		elif rng.randf() < 0.035:
			Branch.put(img, x, top - 1, GRASS[3])
			Branch.put(img, x, top - 2, FLOWERS[rng.randi() % FLOWERS.size()])
	# Toadstools here and there.
	for i in w / 70:
		var mx := rng.randi_range(LIP + 6, iw - LIP - 7)
		Branch.put(img, mx, top - 1, Color("f6efdc"))
		for k: int in [-1, 0, 1]:
			Branch.put(img, mx + k, top - 2, Color("d83a2c"))
		Branch.put(img, mx, top - 3, Color("d83a2c"))
		Branch.put(img, mx, top - 2, Color("fff1cf"))
	# Chip the corners so the pillars read as rock, not boxes.
	for y in range(top, top + 3):
		img.set_pixel(0, y, Color.TRANSPARENT)
		img.set_pixel(iw - 1, y, Color.TRANSPARENT)
	return ImageTexture.create_from_image(img)


## A tileable field of rounded boulders: Voronoi cells, each lit from the
## top-left and shaded bottom-right, with dark mortar in the seams.
static func rock_tile() -> Image:
	if _rock:
		return _rock
	var n := ROCK_TILE / ROCK_CELL
	var rng := RandomNumberGenerator.new()
	rng.seed = 90210
	var pts: Array[Vector2] = []
	var cols: Array[Color] = []
	for cy in n:
		for cx in n:
			pts.append(Vector2(cx + rng.randf_range(0.15, 0.85), cy + rng.randf_range(0.15, 0.85)) * ROCK_CELL)
			cols.append(ROCK[rng.randi() % ROCK.size()])
	var img := Image.create_empty(ROCK_TILE, ROCK_TILE, false, Image.FORMAT_RGBA8)
	var light := Vector2(-0.7, -0.7)
	for y in ROCK_TILE:
		for x in ROCK_TILE:
			var p := Vector2(x, y)
			var gx := x / ROCK_CELL
			var gy := y / ROCK_CELL
			var d1 := 1e9
			var d2 := 1e9
			var best := 0
			var best_pt := Vector2.ZERO
			for oy in range(-1, 2):
				for ox in range(-1, 2):
					var cx := posmod(gx + ox, n)
					var cy := posmod(gy + oy, n)
					var q := pts[cy * n + cx] + Vector2((gx + ox - cx), (gy + oy - cy)) * ROCK_CELL
					var d := p.distance_squared_to(q)
					if d < d1:
						d2 = d1
						d1 = d
						best = cy * n + cx
						best_pt = q
					elif d < d2:
						d2 = d
			var edge := sqrt(d2) - sqrt(d1)
			var c: Color = cols[best]
			if edge < 1.1:
				c = MORTAR
			else:
				var shade := (p - best_pt).normalized().dot(light) * clampf(sqrt(d1) / (ROCK_CELL * 0.55), 0.0, 1.0)
				if shade > 0.45:
					c = c.lightened(0.18)
				elif shade < -0.4 or edge < 2.1:
					c = c.darkened(0.2)
			img.set_pixel(x, y, c)
	_rock = img
	return _rock


## Ore veins are added in a later pass; plain rock for now.
static func _paint_ores(_img: Image, _rng: RandomNumberGenerator, _w: int, _h: int, _from_y: int) -> void:
	pass


static func _paint_rubble(img: Image, rng: RandomNumberGenerator, w: int, h: int) -> void:
	var top := TUFT
	var iw := w + LIP * 2
	# A flat cracked slab on top, then boulders stacked down into the dark.
	img.fill_rect(Rect2i(LIP - 1, top, w + 2, 6), Color("b5a38c"))
	img.fill_rect(Rect2i(LIP - 1, top, w + 2, 1), Color("d8c4a3"))
	img.fill_rect(Rect2i(LIP - 1, top + 5, w + 2, 1), Color("6d5a49"))
	for i in maxi(2, w / 12):
		var cx := rng.randi_range(LIP + 3, iw - LIP - 4)
		for k in 4:
			Branch.put(img, cx + (k % 2), top + 1 + k, Color("6d5a49"))
	var y := top + 6
	while y < top + h:
		var r := rng.randi_range(3, 7)
		var cx := iw / 2 + rng.randi_range(-w / 4, w / 4)
		for dy in range(-r, r + 1):
			for dx in range(-r - 2, r + 3):
				if Vector2(dx * 0.8, dy).length() <= r:
					var c := STONE[1] if dy > -r / 2 else STONE_LIT
					if dy > r / 2 or dx > r:
						c = STONE_DK
					Branch.put(img, cx + dx, y + r + dy, c)
		y += r + rng.randi_range(1, 4)
	for i in 6:
		Branch.put(img, rng.randi_range(LIP, iw - LIP), top - 1, GRASS[3])
