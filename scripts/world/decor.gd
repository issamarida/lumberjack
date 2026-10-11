class_name Decor
extends Node2D
## Background scenery inside the playfield: giant tree trunks the branches
## grow from, and vines dangling out of the canopy. All baked once.

var _items: Array = []   # [Texture2D, Vector2]


func _init() -> void:
	z_index = -5


func add_trunk(x: float, w: int, s: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = s * 53 + w
	var h := 400
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	var base := Color("6e4429")
	var lit := Color("94603a")
	var shade := Color("4a2c1a")
	var grain := Color("5a3720")
	var moss := Color("6f7a34")
	img.fill_rect(Rect2i(0, 0, w, h), base)
	img.fill_rect(Rect2i(0, 0, 3, h), lit)
	img.fill_rect(Rect2i(w - 4, 0, 4, h), shade)
	img.fill_rect(Rect2i(w - 1, 0, 1, h), Color("3a2214"))
	for i in w * 6:
		var gx := rng.randi_range(3, w - 5)
		var gy := rng.randi_range(0, h - 12)
		img.fill_rect(Rect2i(gx, gy, 1, rng.randi_range(4, 12)), grain)
	for i in 8:
		var my := rng.randi_range(20, h - 20)
		for k in rng.randi_range(6, 14):
			Branch.put(img, rng.randi_range(0, 5), my + k, moss)
	_items.append([ImageTexture.create_from_image(img), Vector2(x, -140)])
	queue_redraw()


func add_vines(width: int, s: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = s
	var vine := Color("5d7f2a")
	var leaves := [Color("8fae3c"), Color("a7c04a"), Color("6f8f2e")]
	for i in width / 60:
		var length := rng.randi_range(60, 170)
		var img := Image.create_empty(5, length, false, Image.FORMAT_RGBA8)
		for y in length:
			var x := 2 + int(roundf(sin(y * 0.08 + i) * 1.0))
			Branch.put(img, x, y, vine)
			if y % 6 == 0:
				var side := 1 if (y / 6) % 2 == 0 else -1
				Branch.put(img, x + side, y, leaves[rng.randi() % 3])
				Branch.put(img, x + side * 2, y + 1, leaves[rng.randi() % 3])
		_items.append([ImageTexture.create_from_image(img), Vector2(rng.randi_range(0, width), -140)])
	queue_redraw()


func _draw() -> void:
	for item: Array in _items:
		draw_texture(item[0], item[1])
