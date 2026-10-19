class_name TopplingWall
extends Node2D
## The forest coming down behind the crew. A stand of tall old trunks lines
## the last stretch of the path; once the chase begins, a front of crashing
## timber and churning dust sweeps through it at a steady pace, and each
## trunk topples forward as it arrives, its crown slamming down exactly where
## the front has got to. Anyone the front reaches is caught.
##
## Everything here is a pure function of the front's x (which the director
## takes from the shared level clock), so every screen shows the same trees
## in the same places mid-fall.

## The trunks stand on the forest floor far below the path.
const BASE_Y := 190.0
## How far over a trunk ends up (radians from upright).
const TILT := 0.95
## How much of the front's travel one trunk takes to come down.
const FALL := 64.0
const DUST_SHADER := preload("res://shaders/backdrops/storm_dust.gdshader")

var director: StormDirector
## The front's x (world), or -INF while the forest still stands.
var front := -INF
## 0..1: how uneasy the old trunks are before the chase (creaks, a sway).
var unease := 0.0
var _from := 0.0
var _to := 0.0
var _trees: Array = []   # {x, h, tex, land, crashed}
var _dust: ColorRect
var _mat: ShaderMaterial
var _chips: CPUParticles2D
var _falling: Node2D
var _t := 0.0
static var _looks: Array[ImageTexture] = []


func _init(from_x := 0.0, to_x := 0.0) -> void:
	_from = from_x
	_to = to_x
	z_index = -4
	name = "Wall"


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2024
	if _looks.is_empty():
		for i in 6:
			_looks.append(TopplingWall.bake_tree(rng, i))
	# Trees whose crowns land all along the chase, one every 30-46 px.
	var land := _from + 18.0
	while land < _to + 30.0:
		var tex: ImageTexture = _looks[rng.randi() % _looks.size()]
		var h := float(tex.get_height() - 6)
		_trees.append({"x": roundf(land - h * sin(TILT)), "h": h, "tex": tex, "land": land, "crashed": false, "sway": rng.randf() * TAU})
		land += rng.randf_range(24.0, 52.0)
	_falling = Node2D.new()
	_falling.z_index = 9
	_falling.z_as_relative = false
	_falling.draw.connect(_draw_falling)
	add_child(_falling)
	_mat = ShaderMaterial.new()
	_mat.shader = DUST_SHADER
	_dust = ColorRect.new()
	_dust.size = Vector2(320, 180)
	_dust.material = _mat
	_dust.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dust.z_index = 8
	_dust.z_as_relative = false
	_dust.top_level = true
	add_child(_dust)
	_chips = CPUParticles2D.new()
	_chips.texture = Sprites.tex("dot")
	_chips.amount = 36
	_chips.lifetime = 1.1
	_chips.local_coords = false
	_chips.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_chips.emission_rect_extents = Vector2(6, 80)
	_chips.direction = Vector2(1, -0.4)
	_chips.spread = 35.0
	_chips.initial_velocity_min = 40.0
	_chips.initial_velocity_max = 110.0
	_chips.gravity = Vector2(0, 260)
	_chips.angular_velocity_min = -300.0
	_chips.angular_velocity_max = 300.0
	_chips.color_initial_ramp = Fx.palette_ramp(["8a5a34", "b77a43", "5e3a22", "5d7f2a", "6e6670"])
	_chips.z_index = 9
	_chips.z_as_relative = false
	_chips.top_level = true
	_chips.emitting = false
	add_child(_chips)


## The forest stands again (a fresh start of the chase).
func restart() -> void:
	for tree: Dictionary in _trees:
		tree["crashed"] = false


func _process(delta: float) -> void:
	_t += delta
	var cam := get_viewport().get_camera_2d()
	var left := (cam.get_screen_center_position() - Vector2(160, 90)).round() if cam else Vector2.ZERO
	_dust.global_position = left - View.margin
	_dust.size = View.size
	_mat.set_shader_parameter("margin", View.margin)
	_dust.visible = not is_inf(front) and front > left.x - 12.0
	_mat.set_shader_parameter("cam", left)
	_mat.set_shader_parameter("front", front if not is_inf(front) else -99999.0)
	var on_screen := not is_inf(front) and front > left.x - 10.0 and front < left.x + 330.0
	_chips.emitting = on_screen and Settings.leaves
	if on_screen:
		_chips.global_position = Vector2(front, left.y + 90.0)
	if not is_inf(front):
		for tree: Dictionary in _trees:
			if not tree["crashed"] and _fall(tree) >= 1.0:
				tree["crashed"] = true
				_crash(tree)
	queue_redraw()
	_falling.queue_redraw()


## 0 standing, 1 down (a little past 1 while it settles).
func _fall(tree: Dictionary) -> float:
	if is_inf(front):
		return 0.0
	return (front - (float(tree["land"]) - FALL)) / FALL


func _angle(tree: Dictionary) -> float:
	var p := _fall(tree)
	if p <= 0.0:
		# Creaking in place: a tremble as the front nears, a slow sway before.
		var near := clampf(1.0 + p * 2.0, 0.0, 1.0) if not is_inf(front) else unease
		return sin(_t * (2.0 + near * 9.0) + float(tree["sway"])) * 0.012 * near
	if p < 1.0:
		return TILT * p * p
	# A small bounce as it lands.
	var after := minf(p - 1.0, 0.4)
	return TILT - 0.05 * sin(after / 0.4 * PI)


func _crash(tree: Dictionary) -> void:
	var at := Vector2(float(tree["land"]), BASE_Y - float(tree["h"]) * cos(TILT))
	var parent := get_parent()
	Fx.burst(parent, at, "puff", 10, 1.1, ["6e6670", "8a8490", "5e5258"], {
		"spread": 90.0, "speed": Vector2(15, 50), "gravity": Vector2(0, -10), "damping": Vector2(20, 40), "extents": Vector2(16, 6)})
	Fx.chips(parent, at, Vector2(14, 4))
	Fx.leaf_drop(parent, at + Vector2(0, -6), 4)
	var me := Lumberjack.local_player
	var d := absf(me.global_position.x - at.x) if me else 999.0
	if d < 480.0:
		Audio.play("crash", lerpf(-2.0, -18.0, d / 480.0), 0.12)
	if d < 140.0:
		# Main shakes the camera (if the player allows it in the settings).
		var main := parent.get_parent() if parent else null
		if main and main.has_method("_add_shake"):
			main.call("_add_shake", lerpf(2.2, 0.8, d / 140.0))


## Standing trees are drawn here, behind the path; once a tree starts to
## fall it comes down over everything (see _draw_falling).
func _draw() -> void:
	for tree: Dictionary in _trees:
		if _fall(tree) <= 0.0:
			_draw_tree(self, tree)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_falling() -> void:
	for tree: Dictionary in _trees:
		if _fall(tree) > 0.0:
			_draw_tree(_falling, tree)
	_falling.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_tree(on: CanvasItem, tree: Dictionary) -> void:
	var tex: ImageTexture = tree["tex"]
	on.draw_set_transform(Vector2(float(tree["x"]), BASE_Y), _angle(tree), Vector2.ONE)
	on.draw_texture(tex, Vector2(-floorf(tex.get_width() / 2.0), -tex.get_height() + 2))


## A tall old tree, battered but still standing: wet bark with a pale lit
## edge, broken limb stubs, and a heavy, ragged crown of storm-torn leaves.
static func bake_tree(rng: RandomNumberGenerator, look: int) -> ImageTexture:
	var h := rng.randi_range(140, 215)
	var w := rng.randi_range(9, 15)
	var iw := 64
	var crown_h := 56
	var ih := h + 6
	var img := Image.create_empty(iw, ih, false, Image.FORMAT_RGBA8)
	var cx := iw / 2
	var bark := Color("4e3a33")
	var bark_lit := Color("7a6258")
	var bark_dk := Color("2e2224")
	var seam := Color("3a2a28")
	var moss := Color("4a5a34")
	# The trunk, flaring a little at the foot.
	for y in range(24, ih):
		var t := float(y) / ih
		var half := int(roundf(lerpf(w * 0.4, w * 0.5, t) + (2.0 if y > ih - 14 else 0.0)))
		for x in range(-half, half + 1):
			var c := bark
			if x <= -half:
				c = bark_lit
			elif x >= half - 1:
				c = bark_dk
			elif (x + 40 + int(roundf(sin(y * 0.15 + x) * 0.8))) % 4 == 0:
				c = seam
			Branch.put(img, cx + x, y, c)
		if rng.randf() < 0.06:
			Branch.put(img, cx + rng.randi_range(-half + 1, half - 2), y, moss)
	# Broken limb stubs down the trunk.
	for i in rng.randi_range(2, 4):
		var y := rng.randi_range(crown_h, ih - 40)
		var side := -1 if rng.randf() < 0.5 else 1
		for k in rng.randi_range(4, 8):
			Branch.put(img, cx + side * (w / 2 + k), y - k / 2, bark)
			Branch.put(img, cx + side * (w / 2 + k), y - k / 2 + 1, bark_dk)
		Branch.put(img, cx + side * (w / 2 + 1), y, Color("c9a27a"))
	# Limbs reaching up into the crown.
	for b in rng.randi_range(4, 6):
		var ang := rng.randf_range(-PI * 0.85, -PI * 0.15)
		var length := rng.randf_range(14.0, 24.0)
		var start := Vector2(cx, rng.randi_range(30, 44))
		for st in int(length):
			var p := (start + Vector2(cos(ang), sin(ang)) * st).round()
			Branch.put(img, int(p.x), int(p.y), bark)
			Branch.put(img, int(p.x), int(p.y) + 1, bark_dk)
	# A heavy crown: overlapping clumps of dark, rain-soaked leaves, lit along
	# the top, with a few blown-brown ones and gaps torn through it.
	var dark := Color("1f2420")
	var mid := Color("2c3426")
	var lit := Color("46503a")
	var rust := Color("5a3c26")
	var bare := look % 3 == 0
	# The wind comes from the east: the crown is thrown back to the west, most
	# of all at the top.
	for i in (8 if bare else rng.randi_range(11, 16)):
		var r := rng.randi_range(4, 8)
		var by := rng.randi_range(r + 1, crown_h - r)
		var blown := int((1.0 - float(by) / crown_h) * 9.0)
		var bx := cx - blown + rng.randi_range(-18 + r, 16 - r)
		for y in range(-r, r + 1):
			for x in range(-r, r + 1):
				var d := Vector2(x, y).length()
				if d > r - (1 if (x * 3 + y) % 4 == 0 else 0):
					continue
				var shade := (x + y) / float(r * 2)
				var c := mid
				if shade < -0.35:
					c = lit
				elif shade > 0.3:
					c = dark
				if rng.randf() < 0.07:
					c = rust
				Branch.put(img, bx + x, by + y, c)
	# Torn holes, and leaves dripping off the underside.
	for i in rng.randi_range(8, 14):
		var hx := cx + rng.randi_range(-20, 20)
		var hy := rng.randi_range(4, crown_h - 6)
		var hr := rng.randi_range(2, 4)
		for y in range(-hr, hr + 1):
			for x in range(-hr, hr + 1):
				if x * x + y * y <= hr * hr:
					Branch.put(img, hx + x, hy + y, Color.TRANSPARENT)
	for i in 10:
		var lx := cx + rng.randi_range(-18, 18)
		for k in rng.randi_range(2, 7):
			Branch.put(img, lx, crown_h - 8 + rng.randi_range(-3, 3) + k, dark if k % 3 else mid)
	# Leaves torn loose, streaming off the windward edge.
	for i in rng.randi_range(5, 9):
		var sy := rng.randi_range(6, crown_h - 10)
		var sx := cx - 20 - int((1.0 - float(sy) / crown_h) * 9.0)
		for k in rng.randi_range(3, 8):
			if rng.randf() < 0.7:
				Branch.put(img, sx - k * 2, sy + k / 3, rust if k % 3 == 0 else mid)
	return ImageTexture.create_from_image(img)
