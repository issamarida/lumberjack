class_name StormGate
extends Node2D
## The gate of the village beyond the forest, first seen at dawn: two stout
## posts under a little shingled roof, a carved sign with a bell on it,
## lanterns still burning from the night, and a palisade of pointed stakes
## running off either side. The storm got here too: shingles are missing,
## one stake has snapped, and a gate leaf hangs off one hinge.
##
## Origin on the ground at the middle of the gateway. Pure scenery; the
## level's exit sits in the gateway.

const W := 150
const H := 92

var _tex: Texture2D
var _glow: Node2D
var _t := 0.0


func _ready() -> void:
	z_index = -2
	_tex = StormGate.bake()
	_glow = Node2D.new()
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_glow.material = mat
	_glow.draw.connect(_draw_glow)
	add_child(_glow)


func _process(delta: float) -> void:
	_t += delta
	_glow.queue_redraw()


func _draw() -> void:
	draw_texture(_tex, Vector2(-W / 2, -H + 1))


func _draw_glow() -> void:
	for side: int in [-1, 1]:
		var at := Vector2(side * 21 + (1 if side > 0 else -1), -48)
		var a := 0.6 + roundf(sin(_t * 8.0 + side) + sin(_t * 21.0) * 0.5) * 0.1
		_glow.draw_texture(Sprites.glow(16, Color("ffcf6b")), at - Vector2(16, 16), Color(1, 1, 1, a))
		_glow.draw_rect(Rect2(at + Vector2(-1, -1), Vector2(2, 3)), Color("ffe9a8"))


static func bake() -> ImageTexture:
	var img := Image.create_empty(W, H, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1313
	var cx := W / 2
	var ground := H - 1
	var wood := Color("8a5a34")
	var wood_lit := Color("b77a43")
	var wood_dk := Color("5e3a22")
	var ink := Color("2b1a17")
	var shingle := Color("6a4a3a")
	var shingle_lit := Color("8e6a52")
	# The palisade: pointed stakes running off both ways, a little lower.
	for side: int in [-1, 1]:
		var x := cx + side * 30
		var i := 0
		while x > 2 and x < W - 4:
			var tall := 44 + rng.randi_range(-4, 4)
			var broken := side < 0 and i == 3
			if broken:
				tall = 22
			for y in range(ground - tall, ground + 1):
				for k in 4:
					var c := wood if k > 0 and k < 3 else (wood_lit if k == 0 else wood_dk)
					Branch.put(img, x + k, y, c)
			if broken:
				# Snapped off: pale splinters at the break.
				for k in 4:
					Branch.put(img, x + k, ground - tall - (k % 2), Color("e8c99a"))
			else:
				Branch.put(img, x + 1, ground - tall - 1, wood)
				Branch.put(img, x + 2, ground - tall - 1, wood_dk)
				Branch.put(img, x + 1, ground - tall - 2, wood_lit)
			# A rail lashing the stakes together.
			Branch.put(img, x, ground - 30, wood_dk)
			Branch.put(img, x + 3, ground - 30, wood_dk)
			x += side * 6
			i += 1
		var rail_x := 2 if side < 0 else cx + 30
		img.fill_rect(Rect2i(rail_x, ground - 31, cx - 32, 2), wood_dk)
	# The two great posts.
	for side: int in [-1, 1]:
		var px := cx + side * 22 - 3
		img.fill_rect(Rect2i(px - 1, ground - 74, 8, 75), ink)
		img.fill_rect(Rect2i(px, ground - 73, 6, 74), wood)
		img.fill_rect(Rect2i(px, ground - 73, 1, 74), wood_lit)
		img.fill_rect(Rect2i(px + 5, ground - 73, 1, 74), wood_dk)
		for y in range(ground - 70, ground, 9):
			Branch.put(img, px + 2, y, wood_dk)
			Branch.put(img, px + 3, y + 1, wood_dk)
		# Lantern brackets and the lanterns themselves.
		var lx := px + (6 if side > 0 else -3)
		Branch.put(img, lx, ground - 54, ink)
		Branch.put(img, lx + 1, ground - 54, ink)
		img.fill_rect(Rect2i(lx - 1 + (1 if side > 0 else 0), ground - 52, 4, 6), ink)
		img.fill_rect(Rect2i(lx + (1 if side > 0 else 0), ground - 51, 2, 4), Color("ffd76a"))
	# The crossbeam and the little roof over it, a few shingles torn away.
	img.fill_rect(Rect2i(cx - 32, ground - 76, 64, 5), ink)
	img.fill_rect(Rect2i(cx - 31, ground - 75, 62, 3), wood)
	img.fill_rect(Rect2i(cx - 31, ground - 75, 62, 1), wood_lit)
	for row in 8:
		var y := ground - 78 - row * 2
		var half := 36 - row * 4
		for x in range(-half, half + 1):
			var missing := row == 2 and x > 8 and x < 15
			if missing:
				continue
			var c := shingle if (x + row * 3) % 6 else ink
			if row % 2 == 0 and x % 6 == 0:
				c = shingle_lit
			Branch.put(img, cx + x, y, c)
			Branch.put(img, cx + x, y + 1, shingle.darkened(0.2))
		Branch.put(img, cx - half - 1, y, ink)
		Branch.put(img, cx + half + 1, y, ink)
	# The sign, hanging from the beam, a bell carved into it.
	for k in 4:
		Branch.put(img, cx - 9, ground - 70 + k, ink)
		Branch.put(img, cx + 9, ground - 70 + k, ink)
	img.fill_rect(Rect2i(cx - 12, ground - 66, 24, 11), ink)
	img.fill_rect(Rect2i(cx - 11, ground - 65, 22, 9), Color("d9a36a"))
	img.fill_rect(Rect2i(cx - 11, ground - 65, 22, 1), Color("efc58f"))
	for y in 5:
		var half := 1 + y / 2
		for x in range(-half, half + 1):
			Branch.put(img, cx + x, ground - 64 + y, Color("6b3f22"))
	Branch.put(img, cx, ground - 65, Color("6b3f22"))
	Branch.put(img, cx, ground - 58, Color("6b3f22"))
	# One gate leaf swung wide, hanging off its lower hinge.
	for y in 40:
		var lean := y / 6
		for k in 12:
			var c := wood if k % 4 else wood_dk
			Branch.put(img, cx + 18 - k - lean, ground - 42 + y, c)
	for k in 12:
		Branch.put(img, cx + 18 - k, ground - 40, ink)
	return ImageTexture.create_from_image(img)
