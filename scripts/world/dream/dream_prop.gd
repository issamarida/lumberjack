class_name DreamProp
extends Node2D
## Scenery that grows on the dream islands, purely for looking at:
##   "shroom"   a towering glowing toadstool; its spots pulse on the beat
##   "crystal"  a cluster of tall crystals that wink in turn
##   "bulbs"    lamp-flowers nodding on long stems, a warm glow in the purple
## Origin is where it meets the ground.

var kind := "shroom"
var size := 1.0
var seed_id := 0
var _tex: Texture2D
var _lit: Texture2D
var _glow: Sprite2D
var _level: Level
var _anchor := Vector2.ZERO
var _h := 0


func _init(prop_kind := "shroom", scale_hint := 1.0, s := 0) -> void:
	kind = prop_kind
	size = scale_hint
	seed_id = s
	z_index = -1


func _ready() -> void:
	_level = Level.current
	match kind:
		"crystal":
			_bake_crystal()
		"bulbs":
			_bake_bulbs()
		_:
			_bake_shroom()
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow = Sprite2D.new()
	_glow.material = mat
	_glow.show_behind_parent = true
	var tint := Color("b48cff") if kind == "shroom" else (Color("ffc89a") if kind == "bulbs" else Color("9fe8ff"))
	_glow.texture = Sprites.glow(int(10 + 8 * size), tint)
	_glow.position = Vector2(0, -_h * 0.8).round()
	add_child(_glow)


func _process(_delta: float) -> void:
	queue_redraw()


func _beat() -> Vector2:
	if _level == null:
		return Vector2.ZERO
	var b := _level.clock / RhythmPlatform.beat(LevelDream.BPM)
	return Vector2(floorf(b), b - floorf(b))


func _draw() -> void:
	var b := _beat()
	var pulse := b.y < 0.22 and int(b.x + seed_id) % 2 == 0
	draw_texture(_lit if pulse and _lit else _tex, _anchor)
	_glow.modulate.a = 0.9 if pulse else 0.6


## A tall toadstool: a pale wavy stalk with a skirt, a violet dome with a
## bright rim, and cyan spots that light up on the beat.
func _bake_shroom() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_id * 4421 + 7
	var cap_w := int(30 * size) | 1
	var stalk_h := int(22 + 20 * size)
	_h = stalk_h + 10
	var w := cap_w + 4
	var h := stalk_h + 12
	var cx := w / 2
	var base := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	var stalk := Color("e8dcff")
	var stalk_dk := Color("a99ad0")
	for y in range(8, h):
		var x := cx + int(roundf(sin(y * 0.09 + seed_id) * 2.0 * size))
		var half := 2 + int(roundf(size * 1.5)) + (1 if y > h - 6 else 0)
		base.fill_rect(Rect2i(x - half, y, half * 2 + 1, 1), stalk)
		Branch.put(base, x + half, y, stalk_dk)
		Branch.put(base, x + half - 1, y, stalk_dk)
		Branch.put(base, x - half, y, stalk.lightened(0.2))
	base.fill_rect(Rect2i(cx - 4, 12, 9, 2), Color("c9b8f0"))
	var spots: Array[Vector2i] = []
	for x in range(2, w - 2):
		var u := (x - cx) / (cap_w / 2.0)
		if absf(u) > 1.0:
			continue
		var top := int(roundf(9.0 - (1.0 - u * u) * 9.0))
		var rim := 11 - int(roundf(absf(u) * 2.5))
		for y in range(top, rim + 1):
			var c := Color("7b4bc8")
			if y == top:
				c = Color("c8a8ff")
			elif y >= rim - 1:
				c = Color("43277a")
			elif u > 0.5:
				c = Color("6a3fb0")
			base.set_pixel(x, y, c)
		Branch.put(base, x, rim + 1, Color("c9b8f0") if absf(u) < 0.85 else Color("43277a"))
		if rng.randf() < 0.22 and rim - top > 2:
			spots.append(Vector2i(x, rng.randi_range(top + 1, rim - 2)))
	var lit := base.duplicate()
	for s in spots:
		base.set_pixel(s.x, s.y, Color("4fb8dc"))
		lit.set_pixel(s.x, s.y, Color("dcfbff"))
		Branch.put(lit, s.x + 1, s.y, Color("9fe8ff"))
	_tex = ImageTexture.create_from_image(base)
	_lit = ImageTexture.create_from_image(lit)
	_anchor = Vector2(-cx, -h + 1)


func _bake_crystal() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_id * 313 + 5
	var w := 22
	var h := int(18 + 14 * size)
	_h = h
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	var lit := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	var pals := [[Color("e2ccff"), Color("a88ae8"), Color("6a4ab0")], [Color("c8f8ff"), Color("6fd0ec"), Color("3a86b0")], [Color("ffd6f0"), Color("e889c8"), Color("a04a90")]]
	for i in 4:
		var pal: Array = pals[rng.randi() % pals.size()]
		var x0 := 4 + i * 4 + rng.randi_range(-1, 1)
		var tall := rng.randi_range(h / 2, h - 1)
		var lean := rng.randi_range(-1, 1)
		for k in tall:
			var y := h - 1 - k
			var x := x0 + (k * lean) / 6
			var cap := k >= tall - 2
			Branch.put(img, x, y, pal[0] if not cap else pal[0].lightened(0.3))
			Branch.put(img, x + 1, y, pal[1])
			if k < tall - 3:
				Branch.put(img, x + 2, y, pal[2])
			Branch.put(lit, x, y, Color("ffffff") if cap or k % 5 == 0 else pal[0].lightened(0.2))
			Branch.put(lit, x + 1, y, pal[0])
			if k < tall - 3:
				Branch.put(lit, x + 2, y, pal[1])
	_tex = ImageTexture.create_from_image(img)
	_lit = ImageTexture.create_from_image(lit)
	_anchor = Vector2(-w / 2, -h + 1)


func _bake_bulbs() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_id * 97 + 3
	var w := 20
	var h := int(16 + 12 * size)
	_h = h
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	var lit := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	for i in 3:
		var x := 4 + i * 6 + rng.randi_range(-1, 1)
		var top := rng.randi_range(2, h / 2)
		for y in range(top + 3, h):
			var sx := x + int(roundf(sin(y * 0.3 + i) * 1.0))
			for im: Image in [img, lit]:
				im.set_pixel(sx, y, Color("4cc2ae") if y % 4 else Color("2f8a8c"))
		for im: Image in [img, lit]:
			var on := im == lit
			im.fill_rect(Rect2i(x - 1, top, 3, 3), Color("ffc89a") if not on else Color("fff2d8"))
			im.set_pixel(x, top + 1, Color("fff2d8") if not on else Color("ffffff"))
			im.set_pixel(x - 1, top + 3, Color("4cc2ae"))
			im.set_pixel(x + 1, top + 3, Color("4cc2ae"))
	_tex = ImageTexture.create_from_image(img)
	_lit = ImageTexture.create_from_image(lit)
	_anchor = Vector2(-w / 2, -h + 1)
