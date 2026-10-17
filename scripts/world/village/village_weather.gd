class_name VillageWeather
extends Node2D
## Rides along with the camera through the storm village: a cold drizzle
## slanting down at dawn, thinning as the favours get done and gone by the
## time the sun breaks through; a few wet leaves tugged off the trees; and,
## once it is warm, the odd dandelion seed drifting in the light.

var def: LevelVillage
var _rain: CPUParticles2D
var _leaves: CPUParticles2D
var _fluff: CPUParticles2D


func _init(level_def: LevelVillage = null) -> void:
	def = level_def


func _ready() -> void:
	_rain = CPUParticles2D.new()
	_rain.texture = Sprites.tex("streak")
	_rain.particle_flag_align_y = true
	_rain.amount = 60
	_rain.lifetime = 0.75
	_rain.preprocess = 0.75
	_rain.local_coords = false
	_rain.position = Vector2(30, -110)
	_rain.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_rain.emission_rect_extents = Vector2(220, 2)
	_rain.direction = Vector2(-0.22, 1)
	_rain.spread = 2.0
	_rain.initial_velocity_min = 240.0
	_rain.initial_velocity_max = 290.0
	_rain.gravity = Vector2.ZERO
	_rain.color = Color(0.78, 0.83, 0.92, 0.55)
	_rain.z_index = 9
	add_child(_rain)

	_leaves = CPUParticles2D.new()
	_leaves.texture = Sprites.tex("leaf")
	_leaves.amount = 10
	_leaves.lifetime = 8.0
	_leaves.preprocess = 8.0
	_leaves.local_coords = false
	_leaves.position = Vector2(0, -110)
	_leaves.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_leaves.emission_rect_extents = Vector2(220, 4)
	_leaves.direction = Vector2(0.6, 1)
	_leaves.spread = 25.0
	_leaves.initial_velocity_min = 8.0
	_leaves.initial_velocity_max = 20.0
	_leaves.gravity = Vector2(14, 12)
	_leaves.angle_max = 360.0
	_leaves.angular_velocity_min = -120.0
	_leaves.angular_velocity_max = 120.0
	_leaves.color_initial_ramp = Fx.palette_ramp(["8fae3c", "6f8f2e", "c3a050", "a7c04a"])
	_leaves.z_index = 9
	add_child(_leaves)

	_fluff = CPUParticles2D.new()
	_fluff.texture = Sprites.tex("dot")
	_fluff.amount = 12
	_fluff.lifetime = 7.0
	_fluff.preprocess = 7.0
	_fluff.local_coords = false
	_fluff.position = Vector2(0, 20)
	_fluff.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_fluff.emission_rect_extents = Vector2(200, 80)
	_fluff.direction = Vector2(1, -0.2)
	_fluff.spread = 30.0
	_fluff.initial_velocity_min = 3.0
	_fluff.initial_velocity_max = 8.0
	_fluff.gravity = Vector2(2, -1)
	_fluff.color = Color(1.0, 0.98, 0.9, 0.85)
	_fluff.z_index = 9
	_fluff.emitting = false
	add_child(_fluff)


func _process(_delta: float) -> void:
	var w := def.warmth if def else 0.0
	var wet := clampf(1.0 - w * 2.2, 0.0, 1.0)
	_rain.emitting = wet > 0.02 and Settings.leaves
	_rain.modulate.a = roundf(wet * 4.0) / 4.0
	_leaves.visible = Settings.leaves
	_leaves.gravity = Vector2(lerpf(14.0, 3.0, w), 12.0)
	_fluff.emitting = w > 0.6 and Settings.leaves
	_fluff.modulate.a = clampf((w - 0.6) * 3.0, 0.0, 1.0)
