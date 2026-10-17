class_name DreamMotes
extends Node2D
## The dream's ambience, carried along with the camera: pastel motes rising
## slowly through the air and a few glittering specks winking on and off.

const MOTES := ["ffc6ec", "c8f8ff", "dccaff", "fff2b0", "ffffff"]


func _ready() -> void:
	add_child(_layer("dot", 26, 9.0, Vector2(4, 10), MOTES))
	add_child(_layer("plus", 7, 6.0, Vector2(1, 4), ["ffffff", "c8f8ff", "ffc6ec"]))


func _layer(sprite: String, count: int, life: float, speed: Vector2, colors: Array) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.texture = Sprites.tex(sprite)
	p.amount = count
	p.lifetime = life
	p.preprocess = life
	p.local_coords = false
	p.position = Vector2(0, 40)
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(200, 90)
	p.direction = Vector2.UP
	p.spread = 25.0
	p.initial_velocity_min = speed.x
	p.initial_velocity_max = speed.y
	p.gravity = Vector2(0, -1)
	p.tangential_accel_min = -3.0
	p.tangential_accel_max = 3.0
	p.color_initial_ramp = Fx.palette_ramp(colors)
	var twinkle := Gradient.new()
	twinkle.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	twinkle.offsets = PackedFloat32Array([0.0, 0.1, 0.3, 0.45, 0.6, 0.8, 0.92])
	twinkle.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0.5), Color(1, 1, 1, 1), Color(1, 1, 1, 0.4), Color(1, 1, 1, 0.9), Color(1, 1, 1, 0.3), Color(1, 1, 1, 0)])
	p.color_ramp = twinkle
	p.z_index = 9
	return p
