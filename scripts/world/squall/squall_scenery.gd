class_name SquallScenery
extends Node2D
## Painted scenery on Stormcrag, one piece per kind:
##
##   "slide"   where the avalanche off the high pass came to rest (Level 7
##             ends with the crew riding it down): the snowy foot of the
##             mountain side-on, the slide's tongue heaped up against it,
##             broken pines sticking out of it, and the crew's split log
##             stuck nose-down in the snow. The crew starts digging out of
##             it. Origin: the floor at the level's left edge.
##   "pine"    a lone pine on the ridge, flattened by a hundred gales.
##   "cairn"   a stack of stones someone left to mark the way down.
##   "overhang" a great lump of the crag leaning out over the path, its
##             underside bearded with icicles. Origin: its underside, centred.
##
## Everything takes the world tint (bruise-violet in the storm, gold after).

const ROCK_TOP := -320
## How far the avalanche's tongue reaches out along the floor.
const TONGUE := 132
const INK := Color("120e1e")
const WOOD := Color("6b4a35")
const WOOD_HI := Color("9a6e4a")
const WOOD_DK := Color("3e2a1e")
const ICE := Color("b8e2ff")
const ICE_DK := Color("6f94c8")
const SNOW := [Color("f4f8ff"), Color("dfe8f8"), Color("c3d0ee"), Color("9eadda"), Color("7584bd")]

var kind := "slide"
var _seed := 0
var _front: Texture2D
var _t := 0.0


func _init(what := "slide", s := 7) -> void:
	kind = what
	_seed = s
	z_index = -2


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = _seed * 4111 + 7
	match kind:
		"slide":
			_front = _bake_slide(rng)
		"pine":
			_front = _bake_pine(rng)
		"cairn":
			_front = _bake_cairn(rng)
		"overhang":
			_front = _bake_overhang(rng)
			z_index = -1


func _draw() -> void:
	match kind:
		"slide":
			draw_texture(_front, Vector2(0, ROCK_TOP))
		"pine":
			draw_texture(_front, Vector2(-_front.get_width() / 2.0, -_front.get_height()))
		"cairn":
			draw_texture(_front, Vector2(-_front.get_width() / 2.0, -_front.get_height() + 1))
		"overhang":
			draw_texture(_front, Vector2(-_front.get_width() / 2.0, -_front.get_height() + 10))


## The foot of the high pass, side-on: its snowy north face climbing away to
## the west, and the avalanche's tongue heaped against it, churned into
## lumps, broken pines poking out, the split log stuck nose-down in it.
func _bake_slide(rng: RandomNumberGenerator) -> ImageTexture:
	var w := TONGUE + 20
	var floor_y := -ROCK_TOP
	var h := floor_y + 30
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	# The mountain's flank: granite under a skin of snow, receding up and
	# to the west.
	for y in range(0, floor_y + 30):
		var f := int(30.0 - (floor_y - y) * 0.28 + 3.0 * sin(y * 0.09))
		for x in range(0, maxi(f, 0)):
			# Snow lies thick on it, bluer away from the light, a dark rock
			# showing through here and there.
			var col: Color = SNOW[1 + clampi((f - x) / 6, 0, 2)]
			var cell := Vector2i(x / 3, y / 3)
			if x < f - 3 and fposmod(sin(cell.x * 12.9898 + cell.y * 78.233) * 43758.5453, 1.0) > 0.94:
				col = CragRock.ROCK_RAMP[1]
			img.set_pixel(x, y, col)
		if f > 0:
			img.set_pixel(f - 1, y, SNOW[0])
	# The tongue of the slide: lumps of packed snow heaped along the floor.
	for i in 26:
		var cx := rng.randf_range(0.0, TONGUE - 10.0)
		var reach := 1.0 - cx / TONGUE
		var r := rng.randf_range(5.0, 9.0) + 10.0 * reach
		var cy := floor_y + 6.0 - r * 0.6 - 18.0 * reach * reach
		for y in range(int(cy - r), int(cy + r) + 1):
			for x in range(int(cx - r), int(cx + r) + 1):
				if x < 0 or x >= w or y < 0 or y >= floor_y + 4:
					continue
				var d := Vector2(x - cx, (y - cy) * 1.2).length()
				if d > r:
					continue
				var lit := (x - cx) + (y - cy) < -r * 0.4
				img.set_pixel(x, y, SNOW[0] if lit else (SNOW[2] if d > r - 2.0 else SNOW[1]))
	# Broken pines thrown into it.
	for i in 4:
		var bx := rng.randi_range(10, TONGUE - 30)
		var by := floor_y - rng.randi_range(14, 30)
		var lean := rng.randf_range(0.45, 0.9) * (1.0 if rng.randf() < 0.5 else -1.0)
		for k in rng.randi_range(14, 26):
			var x := bx + int(k * lean)
			Branch.put(img, x, by - k, Color("2a2230"))
			Branch.put(img, x + 1, by - k, Color("3a3040"))
			if k % 4 == 0:
				Branch.put(img, x - 2, by - k, Color("1d3340"))
				Branch.put(img, x + 3, by - k, Color("1d3340"))
	# The split log, nose-down in the snow, its flat top to the sky.
	var lx := TONGUE - 46
	var ly := floor_y - 4
	for k in 34:
		var x := lx + k
		var y := ly - int(k * 0.55)
		for j in 5:
			var col := Color("3e3644") if j > 1 else (Color("b0a6b4") if j == 0 else Color("8e8494"))
			Branch.put(img, x, y + j, col)
	for k in 8:
		Branch.put(img, lx + k, ly + 3 - k / 3, SNOW[0])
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

