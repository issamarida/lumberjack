class_name StormDecor
extends Node2D
## The smashed forest standing behind the path: great trunks snapped off
## at ragged heights with lightning scars still glowing, torn branches
## hanging out of the broken canopy, and fallen trunks leaning where they
## came down. All baked once; only the embers move.

var _items: Array = []    # [Texture2D, Vector2]
var _back: Array = []     # drawn further back (fallen trunks)
var _embers: Array = []   # [Vector2, phase]
var _glow: Node2D
var _t := 0.0
var _redraw := 0.0


func _init() -> void:
	z_index = -5


func _ready() -> void:
	_glow = Node2D.new()
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_glow.material = mat
	_glow.draw.connect(_draw_glow)
	add_child(_glow)


func _process(delta: float) -> void:
	_t += delta
	_redraw -= delta
	if _redraw <= 0.0:
		_redraw = 1.0 / 12.0
		_glow.queue_redraw()


## Fills [from, to) with snags, hanging limbs and fallen trunks.
func populate(from: float, to: float, s: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = s
	var x := from + rng.randf_range(10.0, 60.0)
	while x < to:
		# Mostly tall wrecks, now and then a low stump behind the path.
		var top := rng.randi_range(-40, 30) if rng.randf() < 0.7 else rng.randi_range(50, 80)
		add_snag(x, top, rng.randi())
		x += rng.randf_range(110.0, 210.0)
	x = from + rng.randf_range(30.0, 90.0)
	while x < to:
		add_hanging(x, rng.randi())
		x += rng.randf_range(90.0, 170.0)
	queue_redraw()


## A great trunk snapped off at `top` (world y), one long spike left
## standing, a lightning scar down its face with embers in it.
func add_snag(x: float, top: int, s: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = s
	var w := rng.randi_range(12, 28)
	var spike := rng.randi_range(8, 40)
	var base := 240
	var ih := base - top + spike
	var iw := w + 12
	var img := Image.create_empty(iw, ih, false, Image.FORMAT_RGBA8)
	var bark := Color("4a3632")
	var lit := Color("6a5048")
	var dk := Color("2c2124")
	var seam := Color("3a2a28")
	var wood := Color("d9b884")
	var char_c := Color("1a1416")
	var x0 := 6
	# The ragged break: high on one side (the spike), low on the other.
	var tall_left := rng.randf() < 0.5
	var forked := rng.randf() < 0.3
	var tops: Array[int] = []
	for i in w:
		var k := float(i) / (w - 1)
		var lean := k if not tall_left else 1.0 - k
		if forked:
			# Split in two: a prong at each side, a notch torn down the middle.
			lean = 1.0 - absf(k - 0.5) * 2.0
		var y := int(spike * (1.0 - lean * lean)) + rng.randi_range(-2, 2)
		tops.append(clampi(spike - y, 0, ih - 1))
	# Some lean, the way they were left.
	var tilt := rng.randf_range(-0.08, 0.08) if rng.randf() < 0.5 else 0.0
	var pivot := Vector2(x + w / 2.0, top - spike + ih)
	var first_ember := _embers.size()
	for i in w:
		for y in range(tops[i], ih):
			var c := bark
			if i == 0:
				c = lit
			elif i >= w - 2:
				c = dk
			elif (i + int(roundf(sin(y * 0.17 + i) * 0.8))) % 5 == 0:
				c = seam
			img.set_pixel(x0 + i, y, c)
		# Pale torn wood at the break, charred at the very tip.
		for k in 3:
			Branch.put(img, x0 + i, tops[i] + k, wood if k > 0 else char_c)
	# Some were struck: a dark furrow down the face, pale-edged, with a few
	# embers still alive deep in it.
	if rng.randf() < 0.45:
		var sx := w / 2 + rng.randi_range(-3, 3)
		var scar := rng.randi_range(18, 50)
		var from_y := spike + rng.randi_range(0, 6)
		for y in range(from_y, from_y + scar):
			var j := sx + int(roundf(sin(y * 0.3 + s) * 1.5))
			var taper := 1 if y > from_y + scar - 6 else 0
			Branch.put(img, x0 + j - 1 + taper, y, wood.darkened(0.35))
			Branch.put(img, x0 + j, y, char_c)
			if taper == 0:
				Branch.put(img, x0 + j + 1, y, char_c)
			if (y - from_y) % 9 == 4 and y < from_y + scar - 8 and rng.randf() < 0.7:
				_embers.append([Vector2(x + j + rng.randi_range(0, 1), top - spike + y), rng.randf() * TAU])
	# Bark ridges catching a little light, and a shelf fungus now and then.
	for i in rng.randi_range(1, 3):
		var ry := spike + rng.randi_range(10, 120)
		if rng.randf() < 0.5:
			for k in 3:
				Branch.put(img, x0 + w + k - 1, ry, Color("b8702a") if k < 2 else Color("8a4a24"))
			Branch.put(img, x0 + w, ry - 1, Color("d98b4a"))
	# A torn limb still hanging off one side.
	var ly := spike + rng.randi_range(10, 30)
	var side := -1 if tall_left else 1
	for k in rng.randi_range(10, 18):
		var lx := (w if side > 0 else -1) + side * (k / 3)
		Branch.put(img, x0 + lx, ly + k, bark if k % 4 else dk)
	for i in range(first_ember, _embers.size()):
		var e: Vector2 = _embers[i][0]
		_embers[i][0] = (pivot + (e - pivot).rotated(tilt)).round()
	_items.append([ImageTexture.create_from_image(img), Vector2(x - x0, top - spike), tilt, pivot])


## A fallen trunk lying slantwise behind the path, its cut end facing out.
func add_fallen(x: float, s: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = s
	var length := rng.randi_range(70, 130)
	var rise := rng.randf_range(0.25, 0.6) * (-1.0 if rng.randf() < 0.5 else 1.0)
	var thick := rng.randi_range(6, 9)
	var ih := int(absf(rise) * length) + thick + 4
	var img := Image.create_empty(length + 6, ih, false, Image.FORMAT_RGBA8)
	var bark := Color("4e3a33")
	var lit := Color("70564a")
	var dk := Color("2e2224")
	for i in length:
		var y0 := int(roundf((i if rise > 0.0 else length - i) * absf(rise)))
		y0 = ih - thick - 2 - y0
		for k in thick:
			var c := bark
			if k == 0:
				c = lit
			elif k >= thick - 2:
				c = dk
			elif (i + k * 3) % 11 == 0:
				c = dk
			Branch.put(img, i + 3, y0 + k, c)
	# The cut end: rings of pale wood.
	var end_x := 3 if rise > 0.0 else length + 2
	var end_y := ih - thick - 2 if rise > 0.0 else ih - thick - 2 - int(roundf(length * absf(rise)))
	for k in thick:
		Branch.put(img, end_x, end_y + k, Color("c9a27a") if k % 3 else Color("9a7650"))
		Branch.put(img, end_x + (1 if rise > 0.0 else -1), end_y + k, Color("b48a5e"))
	_back.append([ImageTexture.create_from_image(img), Vector2(x, rng.randi_range(70, 150) - ih)])


## A broken branch dangling from the canopy by a strip of bark, dead
## leaves still clinging to its twigs.
func add_hanging(x: float, s: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = s
	var length := rng.randi_range(70, 150)
	var img := Image.create_empty(30, length + 8, false, Image.FORMAT_RGBA8)
	var bark := Color("4a3632")
	var dk := Color("2c2124")
	var leaves := [Color("6b4a2a"), Color("8a5a2a"), Color("4a5030"), Color("a0522d")]
	var drift := rng.randf_range(-0.12, 0.12)
	var cx := 15.0
	for y in length:
		cx += drift + sin(y * 0.05) * 0.05
		var bx := int(roundf(cx))
		var thick := 1 if y < length * 0.35 else 2
		for k in thick:
			Branch.put(img, bx + k, y, bark if k == 0 else dk)
		if y > length * 0.4 and y % 7 == 0:
			var side := 1 if (y / 7) % 2 == 0 else -1
			for k in rng.randi_range(3, 6):
				Branch.put(img, bx + side * k, y + k / 2, bark)
			for k in rng.randi_range(3, 6):
				Branch.put(img, bx + side * rng.randi_range(3, 7), y + rng.randi_range(0, 4), leaves[rng.randi() % leaves.size()])
	# The snapped end, pale wood showing.
	var ex := int(roundf(cx))
	Branch.put(img, ex, length, Color("c9a27a"))
	Branch.put(img, ex + 1, length, Color("b48a5e"))
	Branch.put(img, ex + 1, length + 1, Color("c9a27a"))
	_items.append([ImageTexture.create_from_image(img), Vector2(x - 15, -150), 0.0, Vector2.ZERO])


func _draw() -> void:
	for item: Array in _back:
		draw_texture(item[0], item[1], Color(0.82, 0.8, 0.86))
	for item: Array in _items:
		var tilt: float = item[2]
		if tilt == 0.0:
			draw_texture(item[0], item[1])
			continue
		var pivot: Vector2 = item[3]
		draw_set_transform(pivot, tilt, Vector2.ONE)
		draw_texture(item[0], (item[1] as Vector2) - pivot)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_glow() -> void:
	for e: Array in _embers:
		var heat := 0.5 + 0.5 * sin(_t * 1.6 + float(e[1]))
		if heat < 0.2:
			continue
		var c := Color("ffcf6b") if heat > 0.8 else (Color("ff9a3c") if heat > 0.45 else Color("b4482a"))
		_glow.draw_rect(Rect2(e[0], Vector2.ONE), c)
