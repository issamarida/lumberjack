class_name PlainsWeather
extends Node2D
## Rides along with the camera over the plains: leaves drifting through the
## afternoon light, until the storm comes. Over the last two screens the wind
## gets up and blows them sideways, and the first fat raindrops fall.

var storm_from := 3000.0
var level_end := 3700.0
var _leaves: CPUParticles2D
var _rain: CPUParticles2D


func _init(from_x := 3000.0, end_x := 3700.0) -> void:
	storm_from = from_x
	level_end = end_x


func _ready() -> void:
	_leaves = CPUParticles2D.new()
	_leaves.texture = Sprites.tex("leaf")
	_leaves.amount = 22
	_leaves.lifetime = 9.0
	_leaves.preprocess = 9.0
	_leaves.local_coords = false
	_leaves.position = Vector2(0, -120)
	_leaves.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_leaves.emission_rect_extents = Vector2(230, 4)
	_leaves.direction = Vector2(0.4, 1)
	_leaves.spread = 25.0
	_leaves.initial_velocity_min = 6.0
	_leaves.initial_velocity_max = 14.0
	_leaves.gravity = Vector2(3, 10)
	_leaves.damping_min = 1.0
	_leaves.damping_max = 2.0
	_leaves.angle_max = 360.0
	_leaves.angular_velocity_min = -90.0
	_leaves.angular_velocity_max = 90.0
	_leaves.color_initial_ramp = Fx.palette_ramp(Fx.LEAVES)
	_leaves.z_index = 9
	add_child(_leaves)

	_rain = CPUParticles2D.new()
	_rain.texture = Sprites.tex("streak")
	_rain.particle_flag_align_y = true
	_rain.amount = 26
	_rain.lifetime = 0.8
	_rain.local_coords = false
	_rain.position = Vector2(40, -100)
	_rain.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_rain.emission_rect_extents = Vector2(220, 2)
	_rain.direction = Vector2(-0.35, 1)
	_rain.spread = 3.0
	_rain.initial_velocity_min = 230.0
	_rain.initial_velocity_max = 280.0
	_rain.gravity = Vector2.ZERO
	_rain.color = Color(0.75, 0.8, 0.92, 0.75)
	_rain.z_index = 9
	_rain.emitting = false
	add_child(_rain)


func _process(_delta: float) -> void:
	var x := (get_parent() as Node2D).global_position.x if get_parent() is Node2D else 0.0
	var wind := smoothstep(storm_from, level_end, x)
	_leaves.gravity = Vector2(lerpf(3.0, 70.0, wind), lerpf(10.0, 4.0, wind))
	_leaves.direction = Vector2(lerpf(0.4, 1.0, wind), lerpf(1.0, 0.25, wind))
	_leaves.initial_velocity_max = lerpf(14.0, 60.0, wind)
	_leaves.visible = Settings.leaves
	_rain.emitting = wind > 0.35 and Settings.leaves
	_rain.modulate.a = clampf((wind - 0.35) * 2.5, 0.0, 1.0)
