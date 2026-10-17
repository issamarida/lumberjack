class_name VillageGround
extends StaticBody2D
## Solid ground in the storm village, baked once. Origin is the top-left of
## the walking surface.
##   "cobble": the square's cobbled lane, rain-dark, grass along the edges
##   "alley":  the old town's narrower, mossier setts
##   "bed":    the brook's bed of wet pebbles
##   "grass":  orchard turf over rich dark soil
##   "cellar": flagstones under the storehouse
## A ground with a `slab` height is a floor over open space (the storehouse
## floor over its cellar): solid only that thick.

const COBBLE := [Color("8d8478"), Color("7f776c"), Color("978d80"), Color("857b6e")]
const COBBLE_LIT := Color("b3a998")
const MORTAR := Color("4a4038")
const SOIL := [Color("5e4130"), Color("54392a"), Color("664836"), Color("4c3326")]
const GRASS := [Color("6f8f3c"), Color("5d7f2f"), Color("85a046")]
const MOSS := Color("6a8040")
const PEBBLE := [Color("a59c90"), Color("8f8579"), Color("6f675e"), Color("c0b6a6")]

var width := 100
var look := "cobble"
var slab := 0
var _h := 0
var _tex: Texture2D


func _init(w := 100, kind := "cobble", slab_height := 0) -> void:
	width = w
	look = kind
	slab = slab_height
	collision_layer = 1
	collision_mask = 0
	z_index = 0


func _ready() -> void:
	_h = slab if slab > 0 else int(Ledge.depth() - position.y)
	var shape := RectangleShape2D.new()
	shape.size = Vector2(width, _h)
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = Vector2(width / 2.0, _h / 2.0)
	add_child(col)
	_tex = _bake()


func is_solid() -> bool:
	return true


func surface() -> Rect2:
	return Rect2(global_position, Vector2(width, 6))


func _draw() -> void:
	draw_texture(_tex, Vector2(0, -3))
	if slab == 0:
		draw_texture_rect(Ledge.depth_fade(), Rect2(0, 0, width, _h), true)


func _bake() -> ImageTexture:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(position.x) * 31 + width
	var ih := (_h if slab > 0 else mini(_h, 150)) + 3
	var img := Image.create_empty(width, ih, false, Image.FORMAT_RGBA8)
	var top := 3
	match look:
		"cobble", "alley":
			_soil(img, rng, top + 9, ih)
			_cobbles(img, rng, top, 9 if look == "cobble" else 8, look == "alley")
			_grass_lip(img, rng, top, look == "alley")
		"bed":
			_soil(img, rng, top + 2, ih)
			for i in width * 2:
				var x := rng.randi_range(0, width - 3)
				var y := top + rng.randi_range(0, 6)
				var c: Color = PEBBLE[rng.randi() % PEBBLE.size()]
				img.fill_rect(Rect2i(x, y, rng.randi_range(2, 3), 2), c)
				Branch.put(img, x, y, c.lightened(0.2))
		"grass":
			_soil(img, rng, top + 3, ih)
			if slab == 0:
				_roots(img, rng, top + 3, ih)
			_grass_lip(img, rng, top, false)
			for x in width:
				img.fill_rect(Rect2i(x, top, 1, 3 + (1 if rng.randf() < 0.3 else 0)), GRASS[rng.randi() % GRASS.size()])
			if slab > 0:
				# A floor of boards over the cellar, its beam ends showing.
				img.fill_rect(Rect2i(0, top + 4, width, slab - 4), Color("6b4a35"))
				img.fill_rect(Rect2i(0, top + 4, width, 1), Color("8a6240"))
				img.fill_rect(Rect2i(0, top + slab - 1, width, 1), Color("3e2a1e"))
				for x in range(6, width, 22):
					img.fill_rect(Rect2i(x, top + 5, 3, slab - 6), Color("4a3326"))
		"cellar":
			img.fill_rect(Rect2i(0, top, width, ih - top), Color("4a4038"))
			var x := 0
			while x < width:
				var w := rng.randi_range(10, 18)
				img.fill_rect(Rect2i(x, top, w - 1, 4), Color("7d7266") if rng.randf() < 0.5 else Color("6e655a"))
				img.fill_rect(Rect2i(x, top, w - 1, 1), Color("9a8f80"))
				x += w
			_soil(img, rng, top + 5, ih)
	return ImageTexture.create_from_image(img)


func _soil(img: Image, rng: RandomNumberGenerator, from: int, to: int) -> void:
	img.fill_rect(Rect2i(0, from, width, to - from), SOIL[0])
	# Wet topsoil fading down into darker clay, in dithered bands.
	for y in range(from, mini(to, from + 24)):
		var k := (y - from) / 24.0
		for x in width:
			if Sprites.bayer(x, y) > k:
				img.set_pixel(x, y, SOIL[2] if y - from < 3 else Color("5a3d2c"))
	for i in width * (to - from) / 14:
		var x := rng.randi_range(0, width - 1)
		var y := rng.randi_range(from, to - 1)
		img.fill_rect(Rect2i(x, y, rng.randi_range(1, 4), 1), SOIL[rng.randi() % SOIL.size()])
	# A dark seam of rain soaked in under the surface.
	img.fill_rect(Rect2i(0, from, width, 1), Color("3e2a1e"))
	# Stones and the odd root in the earth.
	for i in width / 9:
		var x := rng.randi_range(0, width - 4)
		var y := rng.randi_range(from + 2, mini(to - 3, from + 50))
		var c: Color = PEBBLE[rng.randi() % 3]
		img.fill_rect(Rect2i(x, y, 3, 2), c.darkened(0.25))
		Branch.put(img, x + 1, y, c)
	for i in width / 40:
		var x := rng.randi_range(0, width - 1)
		var y := from + rng.randi_range(1, 6)
		for k in rng.randi_range(4, 9):
			Branch.put(img, x + k, y + (k / 3) % 2, Color("8a6240"))


## The orchard's roots wandering down through the earth, and the odd big
## stone the plough never found.
func _roots(img: Image, rng: RandomNumberGenerator, from: int, to: int) -> void:
	var x := rng.randi_range(10, 40)
	while x < width - 6:
		var tips: Array = [[float(x), float(from)]]
		for k in rng.randi_range(18, 40):
			var grown: Array = []
			for t: Array in tips:
				var nx := float(t[0]) + rng.randf_range(-0.9, 0.9)
				var ny := float(t[1]) + 1.0
				if ny >= to:
					continue
				Branch.put(img, int(nx), int(ny), Color("8a6240") if k < 12 else Color("6e4c32"))
				grown.append([nx, ny])
				if rng.randf() < 0.07 and tips.size() < 5:
					grown.append([nx + 1.0, ny])
			tips = grown
		x += rng.randi_range(40, 90)
	for i in width / 45:
		var sx := rng.randi_range(2, width - 9)
		var sy := rng.randi_range(from + 6, mini(to - 5, from + 40))
		img.fill_rect(Rect2i(sx, sy, 7, 4), Color("7d766c"))
		img.fill_rect(Rect2i(sx + 1, sy - 1, 5, 1), Color("948c80"))
		img.fill_rect(Rect2i(sx + 1, sy, 4, 1), Color("b3a998"))
		img.fill_rect(Rect2i(sx, sy + 4, 7, 1), Color("3e3830"))


## Rounded setts in rows, each lit on top, rain-dark between.
func _cobbles(img: Image, rng: RandomNumberGenerator, top: int, band: int, mossy: bool) -> void:
	img.fill_rect(Rect2i(0, top, width, band), MORTAR)
	var y := top
	var row := 0
	while y < top + band:
		var rh := 4 if row % 2 == 0 else 3
		var x := -(row % 2) * 3
		while x < width:
			var w := rng.randi_range(4, 7)
			var c: Color = COBBLE[rng.randi() % COBBLE.size()]
			img.fill_rect(Rect2i(maxi(x, 0), y, mini(w - 1, width - maxi(x, 0)), rh - 1), c)
			for k in w - 3:
				Branch.put(img, x + 1 + k, y, COBBLE_LIT if row == 0 else c.lightened(0.12))
			Branch.put(img, x, y, MORTAR)
			Branch.put(img, x + w - 2, y + rh - 2, MORTAR)
			if mossy and rng.randf() < 0.25:
				Branch.put(img, x + rng.randi_range(0, w - 2), y + rh - 1, MOSS)
			x += w
		y += rh
		row += 1


## Grass and weeds pushing up along the edge of the stone.
func _grass_lip(img: Image, rng: RandomNumberGenerator, top: int, sparse: bool) -> void:
	for x in width:
		if rng.randf() < (0.12 if sparse else 0.3):
			var h := rng.randi_range(1, 3)
			for k in h:
				Branch.put(img, x, top - 1 - k, GRASS[rng.randi() % GRASS.size()])
	if not sparse:
		for i in width / 30:
			var x := rng.randi_range(2, width - 3)
			Branch.put(img, x, top - 3, Color("e8d26a") if rng.randf() < 0.5 else Color("fff1cf"))
