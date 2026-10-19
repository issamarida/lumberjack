class_name CaveAmbient
extends Node2D
## Rides along with the camera through the cave: motes of crystal dust that
## glimmer as they drift (they shine by themselves, so they show in the
## dark), and now and then a drop of water falling from the roof. Out in the
## daylight at either end they fade away. Past the mouth, the storm's rain
## slants in, only outside the cave.

## x -> 0..1 how dark the cave is there.
var darkness: Callable
## World x where the rock roof ends and the rain begins.
var rain_from := INF
var _motes: CPUParticles2D
var _drops: CPUParticles2D
var _rain: CPUParticles2D


func _ready() -> void:
	_motes = CPUParticles2D.new()
	_motes.texture = Sprites.tex("dot")
	_motes.amount = 26
	_motes.lifetime = 7.0
	_motes.preprocess = 7.0
	_motes.local_coords = false
	_motes.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_motes.emission_rect_extents = Vector2(200, 100)
	_motes.direction = Vector2(0.3, -1)
	_motes.spread = 180.0
	_motes.initial_velocity_min = 1.0
	_motes.initial_velocity_max = 5.0
	_motes.gravity = Vector2(0, -0.6)
	_motes.tangential_accel_min = -3.0
	_motes.tangential_accel_max = 3.0
	_motes.color_initial_ramp = Fx.palette_ramp(["98d6ff", "4f93e0", "e9fbff", "6db0ff"])
	var twinkle := Gradient.new()
	twinkle.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	twinkle.offsets = PackedFloat32Array([0.0, 0.12, 0.3, 0.42, 0.6, 0.75, 0.9])
	twinkle.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0.35), Color(1, 1, 1, 0.8), Color(1, 1, 1, 0.35), Color(1, 1, 1, 0.9), Color(1, 1, 1, 0.4), Color(1, 1, 1, 0)])
	_motes.color_ramp = twinkle
	_motes.material = CaveLight.glow()
	_motes.z_index = 9
	add_child(_motes)

	_drops = CPUParticles2D.new()
	_drops.texture = Sprites.tex("streak")
	_drops.amount = 3
	_drops.lifetime = 1.4
	_drops.local_coords = false
	_drops.position = Vector2(0, -96)
	_drops.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_drops.emission_rect_extents = Vector2(170, 2)
	_drops.direction = Vector2.DOWN
	_drops.spread = 0.0
	_drops.initial_velocity_min = 40.0
	_drops.initial_velocity_max = 60.0
	_drops.gravity = Vector2(0, 220)
	_drops.color = Color(0.7, 0.86, 1.0, 0.45)
	_drops.material = CaveLight.unshaded()
	_drops.z_index = 9
	add_child(_drops)

	_rain = CPUParticles2D.new()
	_rain.texture = Sprites.tex("streak")
	_rain.amount = 60
	_rain.lifetime = 0.7
	_rain.local_coords = false
	_rain.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_rain.direction = Vector2(-0.2, 1)
	_rain.spread = 2.0
	_rain.initial_velocity_min = 260.0
	_rain.initial_velocity_max = 320.0
	_rain.gravity = Vector2(0, 200)
	_rain.color = Color(0.72, 0.76, 0.92, 0.55)
	_rain.material = CaveLight.unshaded()
	_rain.z_index = 9
	_rain.emitting = false
	add_child(_rain)


func _process(_delta: float) -> void:
	var x := (get_parent() as Node2D).global_position.x if get_parent() is Node2D else 0.0
	var dark: float = darkness.call(x) if darkness.is_valid() else 1.0
	var a := clampf(dark * 1.4 - 0.2, 0.0, 1.0)
	_motes.modulate.a = a
	_drops.modulate.a = a
	_motes.emitting = a > 0.05
	_drops.emitting = a > 0.3
	# Rain falls only where the sky is, past the lip of the mouth.
	var span := x + 190.0 - rain_from
	_rain.emitting = span > 10.0
	if span > 10.0:
		var w := minf(span, 400.0)
		_rain.emission_rect_extents = Vector2(w / 2.0, 2)
		_rain.global_position = Vector2(x + 190.0 - w / 2.0 + 40.0, (get_parent() as Node2D).global_position.y - 100.0)
