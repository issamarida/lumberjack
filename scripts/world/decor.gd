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


## Fills the gaps between the landmark trunks with more trees, each with a
## heavy, sun-flecked crown, so the path runs through a proper forest (but
## not in the `clear` stretches, Vector2(x0, x1)).
func add_forest(width: int, s: int, clear: Array = []) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = s
	var x := -20.0
	while x < width:
		var w := rng.randi_range(12, 26)
		var seed_t := rng.randi()
		var crown := _bake_crown(rng, w)
		var y := rng.randi_range(-84, -60)
		if not _cleared(x - 40.0, x + w + 40.0, clear):
			add_trunk(x, w, seed_t)
			_items.append([crown, Vector2(x + w / 2.0 - crown.get_width() / 2.0, y)])
		x += rng.randf_range(70.0, 140.0)
	queue_redraw()


static func _cleared(x0: float, x1: float, clear: Array) -> bool:
	for span: Vector2 in clear:
		if x1 > span.x and x0 < span.y:
			return true
	return false


func _bake_crown(rng: RandomNumberGenerator, trunk_w: int) -> ImageTexture:
	var iw := 70 + trunk_w * 2
	var ih := 96
	var img := Image.create_empty(iw, ih, false, Image.FORMAT_RGBA8)
	var dark := Color("2f4720")
	var mid := Color("4a6a28")
	var lit := Color("7d9f35")
	var fleck := Color("c3cf5a")
	# Overlapping leaf masses, each lit from the upper left.
	for i in 26:
		var r := rng.randi_range(7, 14)
		var cx := rng.randi_range(r, iw - r)
		var cy := rng.randi_range(r, ih - r - 18)
		for y in range(-r, r + 1):
			for x in range(-r, r + 1):
				var d := Vector2(x, y).length()
				if d > r - (1 if (x + y) % 3 == 0 else 0):
					continue
				var shade := (x + y) / float(r * 2)
				var c := mid
				if shade < -0.35:
					c = lit
				elif shade > 0.3:
					c = dark
				if d > r - 1.5 and y > 0:
					c = dark
				Branch.put(img, cx + x, cy + y, c)
	for i in 70:
		Branch.put(img, rng.randi_range(2, iw - 3), rng.randi_range(2, ih - 30), fleck)
	# Leaves dripping from the underside.
	for i in 22:
		var lx := rng.randi_range(4, iw - 5)
		var ly := ih - 30 + rng.randi_range(-4, 4)
		for k in rng.randi_range(2, 14):
			Branch.put(img, lx, ly + k, dark if k % 3 else mid)
	return ImageTexture.create_from_image(img)


## A lone round-crowned tree standing on a ledge (the open plains). `ground`
## is the ledge top; the tree sits behind the path.
func add_lone_tree(x: float, ground: float, s: int, size := 1.0) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = s * 97 + 5
	var h := int(34 * size) + rng.randi_range(0, 8)
	var cw := int(30 * size) + rng.randi_range(0, 8)
	var img := Image.create_empty(cw + 8, h + 4, false, Image.FORMAT_RGBA8)
	var cx := (cw + 8) / 2
	var bark := Color("6e4429")
	for y in range(h / 2, h + 4):
		var half := 1 + (2 if y > h else 1)
		img.fill_rect(Rect2i(cx - half, y, half * 2 + 1, 1), bark)
		Branch.put(img, cx - half, y, Color("94603a"))
	var dark := Color("3f6a2a")
	var mid := Color("5d8a30")
	var lit := Color("8fb840")
	for i in 14:
		var r := rng.randi_range(5, 9) * size
		var bx := cx + rng.randi_range(-cw / 3, cw / 3)
		var by := rng.randi_range(int(r), int(h * 0.55))
		for yy in range(-int(r), int(r) + 1):
			for xx in range(-int(r), int(r) + 1):
				if Vector2(xx, yy).length() > r:
					continue
				var shade := (xx + yy) / (r * 2.0)
				Branch.put(img, bx + xx, by + yy, lit if shade < -0.3 else (dark if shade > 0.3 else mid))
	for i in 18:
		Branch.put(img, rng.randi_range(2, cw + 5), rng.randi_range(2, h / 2), Color("c3cf5a"))
	_items.append([ImageTexture.create_from_image(img), Vector2(x - cx, ground - h - 4 + 3)])
	queue_redraw()


## A tall spruce of the northern woods standing behind the path: a straight
## dark trunk and tier on tier of drooping boughs, lit from the upper left.
## `ground` is where it stands; `height` its height in px.
func add_pine(x: float, ground: float, s: int, height := 140) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = s * 131 + height
	var w := int(height * 0.42)
	var img := Image.create_empty(w + 6, height + 2, false, Image.FORMAT_RGBA8)
	var cx := (w + 6) / 2
	var bark := Color("3d2a1e")
	img.fill_rect(Rect2i(cx - 1, height / 3, 3, height - height / 3 + 2), bark)
	Branch.put(img, cx - 1, height, Color("55392a"))
	var dark := Color("1f3320")
	var mid := Color("2c4529")
	var lit := Color("46663a")
	var tip := Color("5f8a46")
	var tiers := 7 + height / 40
	for t in tiers:
		var k := float(t) / (tiers - 1)
		var ty := int(4 + k * (height - 26))
		var half := 3.0 + k * (w / 2.0 - 3.0) + rng.randf_range(-1.5, 1.5)
		var drop := 6 + int(k * 8)
		for yy in drop + 1:
			var span := half * (0.35 + 0.65 * float(yy) / drop)
			for xx in range(-int(span), int(span) + 1):
				var edge := absf(xx) > span - 1.5
				# Boughs droop at their tips; a ragged lower edge.
				if yy == drop and (xx + t) % 3 == 0:
					continue
				var c := mid
				if xx < -span * 0.35:
					c = lit if not edge else tip
				elif xx > span * 0.45:
					c = dark
				if yy >= drop - 1:
					c = dark if xx > -span * 0.6 else mid
				Branch.put(img, cx + xx, ty + yy, c)
	for i in height / 3:
		var yy := rng.randi_range(6, height - 24)
		Branch.put(img, cx + rng.randi_range(-w / 3, -1), yy, tip)
	img.fill_rect(Rect2i(cx, 0, 1, 6), mid)
	Branch.put(img, cx, 0, tip)
	_items.append([ImageTexture.create_from_image(img), Vector2(x - cx, ground - height)])
	queue_redraw()


## A slim birch: a white trunk with black marks and a light, airy crown.
func add_birch(x: float, ground: float, s: int, height := 100) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = s * 71 + height
	var w := 44
	var img := Image.create_empty(w, height + 2, false, Image.FORMAT_RGBA8)
	var cx := w / 2
	for yy in range(height / 4, height + 2):
		var lean := int(roundf(sin(yy * 0.03 + s) * 1.0))
		Branch.put(img, cx + lean - 1, yy, Color("d8d0bc"))
		Branch.put(img, cx + lean, yy, Color("f2ecdc"))
		Branch.put(img, cx + lean + 1, yy, Color("b9b09c"))
		if rng.randf() < 0.18:
			Branch.put(img, cx + lean + rng.randi_range(-1, 0), yy, Color("2b2420"))
			Branch.put(img, cx + lean + rng.randi_range(0, 1), yy, Color("2b2420"))
	var dark := Color("45682a")
	var mid := Color("668c35")
	var lit := Color("95b44c")
	for i in 14:
		var r := rng.randi_range(4, 8)
		var bx := cx + rng.randi_range(-12, 12)
		var by := rng.randi_range(r, height / 2)
		for yy in range(-r, r + 1):
			for xx in range(-r, r + 1):
				if Vector2(xx, yy).length() > r or (xx * 3 + yy * 7) % 5 == 0:
					continue
				var shade := (xx + yy) / (r * 2.0)
				Branch.put(img, bx + xx, by + yy, lit if shade < -0.3 else (dark if shade > 0.3 else mid))
	_items.append([ImageTexture.create_from_image(img), Vector2(x - cx, ground - height)])
	queue_redraw()


func add_vines(width: int, s: int, clear: Array = []) -> void:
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
		var vx := rng.randi_range(0, width)
		if not _cleared(vx - 3.0, vx + 3.0, clear):
			_items.append([ImageTexture.create_from_image(img), Vector2(vx, -140)])
	queue_redraw()


func _draw() -> void:
	for item: Array in _items:
		draw_texture(item[0], item[1])
