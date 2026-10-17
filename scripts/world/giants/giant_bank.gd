class_name GiantBank
extends StaticBody2D
## The floor of the giants' wood: a mossy bank of dark earth held together
## by roots as thick as a lumberjack is tall, coiling through it and out of
## its sides. Like the stone pillars elsewhere, it is solid all round and
## sinks into the dark below (and the morning mist covers the rest).

const LIP := 4
const TUFT := 5

const EARTH := Color("5a3c26")
const EARTH_DK := Color("3e2a1c")
const EARTH_LT := Color("6e4c32")
const ROOT := Color("8a6240")
const ROOT_LIT := Color("b08454")
const ROOT_DK := Color("5a3c26")
const ROOT_EDGE := Color("2e1f18")

var width := 120
var seed_id := 0
var _h := 0.0
var _tex: Texture2D


func _init(w := 120, s := 0) -> void:
	width = w
	seed_id = s
	collision_layer = 1
	collision_mask = 0
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED


func _ready() -> void:
	_h = Ledge.depth() - position.y
	var shape := RectangleShape2D.new()
	shape.size = Vector2(width, _h)
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = Vector2(width / 2.0, _h / 2.0)
	add_child(col)
	_tex = GiantBank.bake(width, int(_h), seed_id)


func is_solid() -> bool:
	return true


func surface() -> Rect2:
	return Rect2(global_position, Vector2(width, 6))


func _draw() -> void:
	draw_texture(_tex, Vector2(-LIP, -TUFT))
	draw_texture_rect(Ledge.depth_fade(), Rect2(-LIP, 4, width + LIP * 2, _h - 4), true, Color(1, 1, 1, 0.85))


static func bake(w: int, h: int, s: int) -> ImageTexture:
	var rng := RandomNumberGenerator.new()
	rng.seed = s * 2719 + w
	var iw := w + LIP * 2
	var ih := h + TUFT
	var img := Image.create_empty(iw, ih, false, Image.FORMAT_RGBA8)
	var top := TUFT
	# Earth, crumbly and dark, a little lighter just under the turf.
	img.fill_rect(Rect2i(LIP, top + 2, w, ih - top - 2), EARTH)
	img.fill_rect(Rect2i(LIP, top + 2, w, 4), EARTH.lerp(EARTH_LT, 0.5))
	for i in w * mini(ih, 90) / 14:
		var x := rng.randi_range(LIP, iw - LIP - 1)
		var y := top + 2 + rng.randi_range(0, mini(ih - top - 3, 88))
		img.set_pixel(x, y, EARTH_DK if rng.randf() < 0.7 else EARTH_LT)
	for y in range(top + 2, ih):
		var inset := LIP + (1 if rng.randf() < 0.3 else 0)
		if inset > LIP:
			img.set_pixel(LIP, y, Color.TRANSPARENT)
			img.set_pixel(iw - LIP - 1, y, Color.TRANSPARENT)
		img.set_pixel(inset, y, EARTH_LT)
		img.set_pixel(iw - inset - 1, y, EARTH_DK)
	# Giant roots coiling through the bank and out of its sides.
	for i in maxi(1, w / 70):
		var y0 := float(top + rng.randi_range(10, 46))
		var thick := rng.randf_range(5.0, 10.0)
		var x := float(LIP - rng.randi_range(4, 12))
		var y := y0
		var slope := rng.randf_range(-0.25, 0.25)
		while x < iw + 6:
			_root_disc(img, int(x), int(y), thick)
			x += 1.0
			y += slope + sin(x * 0.04 + i) * 0.35
			y = clampf(y, top + 8.0, top + 70.0)
			thick = clampf(thick + rng.randf_range(-0.15, 0.15), 5.0, 12.0)
	# Stones and pale pebbles caught among the roots.
	for i in w / 30:
		var sx := rng.randi_range(LIP + 4, iw - LIP - 6)
		var sy := top + rng.randi_range(8, 40)
		for dy in range(-2, 3):
			for dx in range(-3, 4):
				if Vector2(dx * 0.8, dy).length() < 2.6:
					Branch.put(img, sx + dx, sy + dy, Ledge.STONE_LIT if dy < 0 else Ledge.STONE[1])
	# Turf on top: a lit edge, a mossy lip hanging over, blades and toadstools.
	img.fill_rect(Rect2i(0, top, iw, 1), Ledge.GRASS[0])
	img.fill_rect(Rect2i(0, top + 1, iw, 2), Ledge.GRASS[2])
	for x in iw:
		if rng.randf() < 0.45:
			img.set_pixel(x, top + 1, Ledge.GRASS[1])
		for k in (rng.randi_range(0, 4) if rng.randf() < 0.5 else 0):
			Branch.put(img, x, top + 3 + k, Ledge.GRASS[3] if k % 2 == 0 else Ledge.GRASS[2])
		if rng.randf() < 0.3:
			for k in rng.randi_range(1, 3):
				Branch.put(img, x, top - 1 - k, Ledge.GRASS[1] if k < 2 else Ledge.GRASS[0])
		elif rng.randf() < 0.03:
			Branch.put(img, x, top - 1, Ledge.GRASS[3])
			Branch.put(img, x, top - 2, Ledge.FLOWERS[rng.randi() % Ledge.FLOWERS.size()])
	for i in maxi(1, w / 60):
		var mx := rng.randi_range(LIP + 6, iw - LIP - 7)
		Branch.put(img, mx, top - 1, Color("f6efdc"))
		Branch.put(img, mx, top - 2, Color("f6efdc"))
		for k: int in [-2, -1, 0, 1, 2]:
			Branch.put(img, mx + k, top - 3, Color("d83a2c"))
		for k: int in [-1, 0, 1]:
			Branch.put(img, mx + k, top - 4, Color("d83a2c"))
		Branch.put(img, mx - 1, top - 3, Color("fff1cf"))
		Branch.put(img, mx + 1, top - 4, Color("fff1cf"))
	for y in range(top, top + 3):
		img.set_pixel(0, y, Color.TRANSPARENT)
		img.set_pixel(iw - 1, y, Color.TRANSPARENT)
	return ImageTexture.create_from_image(img)


## One slice of a root: a round section, bark-dark at the rim and lit on top.
static func _root_disc(img: Image, x: int, y: int, r: float) -> void:
	for dy in range(-int(r), int(r) + 1):
		var v := dy / r
		var c := ROOT
		if v < -0.55:
			c = ROOT_LIT
		elif v > 0.5:
			c = ROOT_DK
		if absf(v) > 0.86:
			c = ROOT_EDGE
		if (x / 3 + int(dy * 1.5)) % 7 == 0 and absf(v) < 0.8:
			c = c.darkened(0.15)
		Branch.put(img, x, y + dy, c)
