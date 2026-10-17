class_name Fx
## One-shot particle bursts. CPU particles on a 320x180 canvas are nearly free,
## and because the whole frame is upscaled with nearest filtering they stay
## perfectly chunky even while spinning.

const LEAVES := ["8fae3c", "5d7f2a", "c3cf5a", "d98b2b", "e8a33d", "a7c04a"]
const CREAM := ["fff1cf", "f2d39b", "e9c48f"]
const MILK := ["fff8ea", "f6efdc", "ffffff"]
const GOLD := ["fff2b0", "ffd76a", "f6c13d"]
const BARK := ["8a5a34", "b77a43", "5e3a22"]
const SPORES := ["fff1cf", "f6d6c8", "e8b4a0"]
const WATER := ["d6f0ff", "a8d8f0", "ffffff"]
## Four lumberjacks landing at once must not flood the screen with leaves.
const MAX_LEAF_BURSTS := 4

static var _leaf_bursts := 0


## Leaves kicked up by a landing: they pop up, then flutter down past the branch.
static func leaf_burst(parent: Node, pos: Vector2, amount := 6) -> void:
	if _leaf_bursts >= MAX_LEAF_BURSTS:
		return
	var p := _burst(parent, pos, "leaf", amount, 1.6, LEAVES, {
		"spread": 75.0, "speed": Vector2(25, 60), "gravity": Vector2(8, 70),
		"damping": Vector2(25, 45), "spin": 220.0, "extents": Vector2(5, 1),
	})
	if p:
		_leaf_bursts += 1
		p.tree_exited.connect(func() -> void: _leaf_bursts -= 1)


## A bubbled lumberjack lands: the dandelion seed bursts into fluff.
static func seed_pop(parent: Node, pos: Vector2, tint: Color) -> void:
	_burst(parent, pos, "dot", 16, 0.9, ["ffffff", "fff8ea", tint.to_html(false)], {
		"spread": 180.0, "speed": Vector2(20, 60), "gravity": Vector2(0, -8), "damping": Vector2(40, 70),
	})
	_burst(parent, pos, "plus", 6, 0.6, GOLD, {
		"spread": 180.0, "speed": Vector2(20, 40), "gravity": Vector2.ZERO, "damping": Vector2(50, 80),
	})


## A puff of spores from a bounced mushroom.
static func spores(parent: Node, pos: Vector2, colors: Array = SPORES, amount := 10) -> void:
	_burst(parent, pos, "dot", amount, 1.4, colors, {
		"spread": 70.0, "speed": Vector2(12, 40), "gravity": Vector2(0, -6), "damping": Vector2(20, 40),
		"extents": Vector2(8, 1),
	})


## One drop of water shaken off (or dripping from a ledge).
static func drip(parent: Node, pos: Vector2) -> void:
	_burst(parent, pos, "dot", 1, 0.5, WATER, {
		"dir": Vector2(randf_range(-1, 1), -1), "spread": 30.0, "speed": Vector2(10, 30), "gravity": Vector2(0, 300),
	})


## A few leaves shaken loose from underneath a branch.
static func leaf_drop(parent: Node, pos: Vector2, amount := 3) -> void:
	_burst(parent, pos, "leaf", amount, 2.4, LEAVES, {
		"dir": Vector2.DOWN, "spread": 40.0, "speed": Vector2(4, 14), "gravity": Vector2(6, 26),
		"damping": Vector2(4, 10), "spin": 140.0, "extents": Vector2(7, 1), "explosive": 0.5,
	})


static func puff(parent: Node, pos: Vector2, amount := 8) -> void:
	_burst(parent, pos, "puff", amount, 0.55, CREAM, {
		"spread": 180.0, "speed": Vector2(14, 34), "gravity": Vector2(0, -12), "damping": Vector2(40, 60),
	})


static func sparkle(parent: Node, pos: Vector2) -> void:
	_burst(parent, pos, "plus", 8, 0.55, GOLD, {
		"spread": 180.0, "speed": Vector2(24, 52), "gravity": Vector2.ZERO, "damping": Vector2(60, 90),
	})


## Chopped mid-air: two clean halves fly apart in a splash of coconut milk.
static func coconut_split(parent: Node, pos: Vector2, dir: int) -> void:
	_burst(parent, pos, "coconut_half", 2, 0.9, ["ffffff"], {
		"dir": Vector2(dir, -1.4), "spread": 55.0, "speed": Vector2(70, 110), "gravity": Vector2(0, 520), "spin": 520.0,
	})
	_burst(parent, pos, "dot", 12, 0.5, MILK, {
		"dir": Vector2(dir, -1), "spread": 80.0, "speed": Vector2(40, 95), "gravity": Vector2(0, 320),
	})


## Dropped onto a branch: it cracks, spills, and is gone.
static func coconut_crack(parent: Node, pos: Vector2) -> void:
	_burst(parent, pos, "coconut_half", 2, 0.7, ["ffffff"], {
		"spread": 60.0, "speed": Vector2(40, 70), "gravity": Vector2(0, 480), "spin": 400.0,
	})
	_burst(parent, pos, "dot", 6, 0.4, MILK, {"spread": 70.0, "speed": Vector2(30, 60), "gravity": Vector2(0, 300)})


static func chips(parent: Node, pos: Vector2, extents := Vector2(14, 2)) -> void:
	_burst(parent, pos, "dot", 14, 0.8, BARK, {
		"spread": 70.0, "speed": Vector2(20, 60), "gravity": Vector2(0, 360), "extents": extents,
	})


## Loose stone and gravel tumbling into the chasm.
static func rubble(parent: Node, pos: Vector2, extents := Vector2(14, 2)) -> void:
	_burst(parent, pos, "puff", 10, 1.0, ["948c80", "7d766c", "c2b8a8"], {
		"spread": 50.0, "speed": Vector2(10, 40), "gravity": Vector2(0, 420), "extents": extents, "spin": 200.0,
	})
	_burst(parent, pos, "dot", 12, 0.6, ["b5a38c", "d8c4a3"], {
		"spread": 80.0, "speed": Vector2(15, 45), "gravity": Vector2(0, 300), "extents": extents,
	})


static func _burst(parent: Node, pos: Vector2, sprite: String, amount: int, life: float, colors: Array, cfg: Dictionary) -> CPUParticles2D:
	if parent == null or not parent.is_inside_tree():
		return null
	var p := CPUParticles2D.new()
	p.texture = Sprites.tex(sprite)
	p.amount = amount
	p.lifetime = life
	p.one_shot = true
	p.explosiveness = cfg.get("explosive", 0.95)
	p.local_coords = false
	p.position = pos
	p.z_index = 6
	p.direction = cfg.get("dir", Vector2.UP)
	p.spread = cfg.get("spread", 60.0)
	var speed: Vector2 = cfg.get("speed", Vector2(20, 40))
	p.initial_velocity_min = speed.x
	p.initial_velocity_max = speed.y
	p.gravity = cfg.get("gravity", Vector2(0, 60))
	var damping: Vector2 = cfg.get("damping", Vector2.ZERO)
	p.damping_min = damping.x
	p.damping_max = damping.y
	var spin: float = cfg.get("spin", 0.0)
	p.angular_velocity_min = -spin
	p.angular_velocity_max = spin
	p.angle_min = 0.0
	p.angle_max = 360.0 if spin > 0.0 else 0.0
	var extents: Vector2 = cfg.get("extents", Vector2.ZERO)
	if extents != Vector2.ZERO:
		p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		p.emission_rect_extents = extents
	p.color_initial_ramp = palette_ramp(colors)
	p.color_ramp = _fade_ramp()
	parent.add_child(p)
	p.emitting = true
	parent.get_tree().create_timer(life + 0.4, false).timeout.connect(p.queue_free)
	return p


## Public form of the burst, for level-specific effects.
static func burst(parent: Node, pos: Vector2, sprite: String, amount: int, life: float, colors: Array, cfg: Dictionary) -> CPUParticles2D:
	return _burst(parent, pos, sprite, amount, life, colors, cfg)


## A gradient that, sampled at random, picks one of a few flat palette colours.
static func palette_ramp(colors: Array) -> Gradient:
	var g := Gradient.new()
	g.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	var offsets := PackedFloat32Array()
	var cols := PackedColorArray()
	for i in colors.size():
		offsets.append(float(i) / colors.size())
		cols.append(Color(colors[i]))
	g.offsets = offsets
	g.colors = cols
	return g


static func _fade_ramp() -> Gradient:
	var g := Gradient.new()
	g.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	g.offsets = PackedFloat32Array([0.0, 0.75, 0.9])
	g.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.6), Color(1, 1, 1, 0.25)])
	return g
