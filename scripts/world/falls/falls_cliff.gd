class_name FallsCliff
extends Node2D
## The great cliff beside the falls, painted in world space right behind the
## rocks (shaders/backdrops/falls_cliff.gdshader does the painting).
##
## Its outline is laid out here, row by row: as wide as a gorge at the foot,
## narrowing as it rises so the sky opens up around it, and always reaching
## out far enough to hold every rock the climb is built from. Ferns, flowering
## moss, hanging vines and the odd wind-bent pine are baked once and dotted
## over the face. Spray boils up from the plunge pool and from the broad ledge
## halfway up, each with a little rainbow in it.

const TOP_Y := -1480
const BOTTOM_Y := 300
## The river tips over the lip here; the cliff top is a little higher.
const LIP_Y := -1268
const PLATEAU_Y := -1278
const POOL_Y := 164
## The plunge pool runs between the two banks at the foot of the falls.
const POOL_X := Vector2(112, 238)
## The second cloud of spray, halfway up: x, y, size.
const MIST := Vector3(176, -906, 30)
## The falls: left and right edges at the lip, then at the pool.
const BAND := Vector4(152, 200, 132, 220)
const SHADER := preload("res://shaders/backdrops/falls_cliff.gdshader")

## Rows of the outline, from TOP_Y down: the face spans left..right.
static var _left := PackedInt32Array()
static var _right := PackedInt32Array()

var _rect: ColorRect
var _items: Array = []   # [Texture2D, Vector2]


func _init() -> void:
	z_index = -10


## Lays the outline out around the rocks. `holds` are the rocks' rects (top
## surface position, width); every one ends up backed by the face.
static func build_outline(holds: Array) -> void:
	var n := BOTTOM_Y - TOP_Y
	var rng := RandomNumberGenerator.new()
	rng.seed = 4404
	var lf := PackedFloat32Array()
	var rf := PackedFloat32Array()
	lf.resize(n)
	rf.resize(n)
	var jl := 0.0
	var jr := 0.0
	var hold_l := 0
	var hold_r := 0
	for i in n:
		var y := float(TOP_Y + i)
		# Crags: the edge steps in and out every few rows.
		hold_l -= 1
		hold_r -= 1
		if hold_l <= 0:
			jl = clampf(jl + rng.randf_range(-6.0, 6.0), -10.0, 10.0)
			hold_l = rng.randi_range(3, 10)
		if hold_r <= 0:
			jr = clampf(jr + rng.randf_range(-6.0, 6.0), -10.0, 10.0)
			hold_r = rng.randi_range(3, 10)
		var open_l := smoothstep(60.0, -820.0, y)
		var open_r := smoothstep(-380.0, -1120.0, y)
		lf[i] = lerpf(-12.0, 76.0, open_l) + jl * open_l
		rf[i] = lerpf(334.0, 262.0, open_r) + jr * open_r
	# Reach out to hold every rock, easing in and out over a few rows. Rocks
	# up on top of the cliff get a grassy mound under them instead.
	for i in n:
		if TOP_Y + i < PLATEAU_Y:
			lf[i] = 400.0
			rf[i] = -100.0
	for r: Rect2 in holds:
		var y0 := int(r.position.y) - 6 - TOP_Y
		var y1 := int(r.position.y) + 20 - TOP_Y
		if r.position.y < PLATEAU_Y:
			var ml := 0.0
			var mr := 0.0
			for i in range(maxi(int(r.position.y) + 2 - TOP_Y, 0), PLATEAU_Y - TOP_Y):
				var down := float(i - (int(r.position.y) + 2 - TOP_Y))
				if i % 3 == 0:
					ml = clampf(ml + rng.randf_range(-1.6, 1.6), -2.0, 3.0)
					mr = clampf(mr + rng.randf_range(-1.6, 1.6), -2.0, 3.0)
				var spread := pow(down, 0.8) * 1.6
				lf[i] = minf(lf[i], r.position.x + 3.0 - spread + ml)
				rf[i] = maxf(rf[i], r.end.x - 3.0 + spread - mr)
			continue
		for i in range(maxi(y0 - 30, PLATEAU_Y - TOP_Y), mini(y1 + 30, n)):
			var dist := maxi(0, maxi(y0 - i, i - y1))
			lf[i] = minf(lf[i], r.position.x + 3.0 + dist * 1.4)
			rf[i] = maxf(rf[i], r.end.x - 3.0 - dist * 1.4)
	_left.resize(n)
	_right.resize(n)
	for i in n:
		_left[i] = clampi(int(lf[i]), -16, 400)
		_right[i] = clampi(int(rf[i]), -100, 335)


static func left_at(y: float) -> int:
	var i := clampi(int(y) - TOP_Y, 0, _left.size() - 1)
	return _left[i] if _left.size() > 0 else 0


static func right_at(y: float) -> int:
	var i := clampi(int(y) - TOP_Y, 0, _right.size() - 1)
	return _right[i] if _right.size() > 0 else 320


## The falls' left and right edges at height y.
static func falls_at(y: float) -> Vector2:
	var t := clampf((y - LIP_Y) / float(POOL_Y - LIP_Y), 0.0, 1.0)
	return Vector2(lerpf(BAND.x, BAND.z, t), lerpf(BAND.y, BAND.w, t))


func _ready() -> void:
	var img := Image.create_empty(1, _left.size(), false, Image.FORMAT_RGBA8)
	for i in _left.size():
		var l := clampi(_left[i] + 16, 0, 255)
		var r := clampi(_right[i] - 80, 0, 255)
		if _left[i] > _right[i]:
			l = 255
			r = 0
		img.set_pixel(0, i, Color8(l, r, 0, 255))
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter("edge_tex", ImageTexture.create_from_image(img))
	mat.set_shader_parameter("origin", Vector2(0, TOP_Y))
	mat.set_shader_parameter("size", Vector2(320, BOTTOM_Y - TOP_Y))
	mat.set_shader_parameter("lip_y", float(LIP_Y))
	mat.set_shader_parameter("plateau_y", float(PLATEAU_Y))
	mat.set_shader_parameter("pool_y", float(POOL_Y))
	mat.set_shader_parameter("band", BAND)
	mat.set_shader_parameter("mist2", MIST)
	_rect = ColorRect.new()
	_rect.position = Vector2(0, TOP_Y)
	_rect.size = Vector2(320, BOTTOM_Y - TOP_Y)
	_rect.material = mat
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_rect)
	_dress()
	add_child(_spray(Vector2((BAND.z + BAND.w) / 2.0, POOL_Y - 4), Vector2((BAND.w - BAND.z) / 2.0, 3), 46, 3.2))
	add_child(_spray(Vector2((BAND.x + BAND.y) / 2.0, LIP_Y + 10), Vector2((BAND.y - BAND.x) / 2.0, 2), 10, 1.4))


func _draw() -> void:
	for item: Array in _items:
		draw_texture(item[0], item[1])


## Ferns, moss cushions starred with flowers, vines hanging off the face,
## and here and there a wind-bent pine leaning out from the edge of the cliff.
func _dress() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7712
	var y := float(BOTTOM_Y - 150)
	while y > PLATEAU_Y + 12:
		y -= rng.randf_range(6.0, 15.0)
		var l := left_at(y)
		var r := right_at(y)
		var f := falls_at(y)
		for k in 2:
			var x := rng.randf_range(l + 4, r - 4)
			if x > f.x - 6.0 and x < f.y + 6.0:
				continue
			var pick := rng.randf()
			var tex: Texture2D
			if pick < 0.4:
				tex = _bake_fern(rng)
			elif pick < 0.7:
				tex = _bake_cushion(rng)
			else:
				tex = _bake_vine(rng)
			_items.append([tex, Vector2(roundf(x - tex.get_width() / 2.0), roundf(y))])
	# Pines clinging to the edges, out in the open air.
	y = -160.0
	while y > PLATEAU_Y + 40:
		y -= rng.randf_range(70.0, 150.0)
		var left := rng.randf() < 0.5
		var x := float(left_at(y)) if left else float(right_at(y))
		if (left and x < 8.0) or (not left and x > 312.0):
			continue
		var tree := _bake_cliff_pine(rng, -1 if left else 1)
		var at := Vector2(x - tree.get_width() + 4, y - tree.get_height() + 3) if left else Vector2(x - 4, y - tree.get_height() + 3)
		_items.append([tree, at.round()])
	queue_redraw()


## Mist boiling up where the water lands.
func _spray(at: Vector2, extents: Vector2, amount: int, life: float) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.texture = Sprites.tex("dot")
	p.amount = amount
	p.lifetime = life
	p.preprocess = life
	p.position = at
	p.local_coords = false
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = extents
	p.direction = Vector2.UP
	p.spread = 70.0
	p.initial_velocity_min = 8.0
	p.initial_velocity_max = 30.0
	p.gravity = Vector2(0, -4)
	p.damping_min = 4.0
	p.damping_max = 10.0
	p.scale_amount_min = 1.0
	p.scale_amount_max = 2.0
	p.color_initial_ramp = Fx.palette_ramp(["ffffff", "e8f6ff", "d6f0ff"])
	var fade := Gradient.new()
	fade.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	fade.offsets = PackedFloat32Array([0.0, 0.5, 0.8])
	fade.colors = PackedColorArray([Color(1, 1, 1, 0.9), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0.25)])
	p.color_ramp = fade
	p.z_index = 12
	return p


func _bake_fern(rng: RandomNumberGenerator) -> ImageTexture:
	var img := Image.create_empty(15, 9, false, Image.FORMAT_RGBA8)
	var dark := Color("4f6d2a")
	var mid := Color("6f8f2e")
	var lit := Color("a7c04a")
	for f in rng.randi_range(3, 5):
		var dir := -1.0 if f % 2 == 0 else 1.0
		var length := rng.randi_range(4, 7)
		for s in length:
			var x := 7 + int(dir * s)
			var yy := 2 + int(s * s / 8.0) + (f / 2)
			Branch.put(img, x, yy, mid if s < length - 1 else lit)
			if s % 2 == 1:
				Branch.put(img, x, yy + 1, dark)
	Branch.put(img, 7, 1, lit)
	Branch.put(img, 7, 2, mid)
	return ImageTexture.create_from_image(img)


func _bake_cushion(rng: RandomNumberGenerator) -> ImageTexture:
	var w := rng.randi_range(6, 11)
	var img := Image.create_empty(w, 4, false, Image.FORMAT_RGBA8)
	for x in w:
		var h := 2 if x == 0 or x == w - 1 else 3
		for k in h:
			Branch.put(img, x, 3 - k, Color("5d7f2a") if k == 0 else Color("8fae3c"))
		if rng.randf() < 0.3:
			Branch.put(img, x, 4 - h, Color("c3cf5a"))
	for i in rng.randi_range(1, 3):
		Branch.put(img, rng.randi_range(1, w - 2), 0, Ledge.FLOWERS[rng.randi() % Ledge.FLOWERS.size()])
	return ImageTexture.create_from_image(img)


func _bake_vine(rng: RandomNumberGenerator) -> ImageTexture:
	var length := rng.randi_range(14, 34)
	var img := Image.create_empty(5, length, false, Image.FORMAT_RGBA8)
	var phase := rng.randf() * TAU
	for yy in length:
		var x := 2 + int(roundf(sin(yy * 0.3 + phase) * 0.8))
		Branch.put(img, x, yy, Color("4f6d2a"))
		if yy % 4 == 1:
			Branch.put(img, x + (1 if (yy / 4) % 2 == 0 else -1), yy, Color("8fae3c"))
	return ImageTexture.create_from_image(img)


## A little pine that took root in a crack at the cliff's edge: a trunk
## leaning out over the drop, then turning up, with three tiers of needles.
## `dir` is the way it leans (-1 left, 1 right).
func _bake_cliff_pine(rng: RandomNumberGenerator, dir: int) -> ImageTexture:
	var w := 22
	var h := 26
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	var bark := Color("6b4a35")
	var bark_dk := Color("3e2a1e")
	var dark := Color("2f4a2a")
	var mid := Color("44663a")
	var lit := Color("6f8f45")
	var base_x := 3 if dir > 0 else w - 4
	# The trunk: out sideways from the rock, then up.
	var x := float(base_x)
	var y := float(h - 2)
	var lean := rng.randi_range(5, 9)
	for i in lean:
		x += dir
		y -= 0.45
		Branch.put(img, int(x), int(y), bark)
		Branch.put(img, int(x), int(y) + 1, bark_dk)
	var top_x := int(x)
	for k in range(int(y), 6, -1):
		Branch.put(img, top_x, k, bark)
	# Three tiers of needles, the lowest widest, lit on the sunny (west) side.
	for tier in 3:
		var ty := int(y) - 2 - tier * 5
		var half := 6 - tier * 2
		for row in 4:
			var span := half - row + (1 if row == 0 else 0)
			for dx in range(-span, span + 1):
				var c := mid
				if dx < -span + 2 or row == 0:
					c = lit
				elif dx > span - 2:
					c = dark
				Branch.put(img, top_x + dx, ty - row, c)
	Branch.put(img, top_x, int(y) - 17, lit)
	Branch.put(img, top_x, int(y) - 18, lit)
	return ImageTexture.create_from_image(img)
