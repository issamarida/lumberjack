class_name StormWeather
extends Node2D
## Rides along with the camera through the storm: the near layer of rain
## streaking in front of everything (the far layer is in the backdrop),
## drops splashing on whatever they hit, torn leaves whipping past on the
## wind, and the hiss of rain. All of it eases off at dawn.

const RAIN_SHADER := preload("res://shaders/backdrops/storm_rain.gdshader")

var storm: LevelStorm
var _mat: ShaderMaterial
var _rect: ColorRect
var _splashes: Splashes
var _leaves: CPUParticles2D
var _hiss: AudioStreamPlayer


func _init(def: LevelStorm) -> void:
	storm = def


func _ready() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 3
	add_child(layer)
	_mat = ShaderMaterial.new()
	_mat.shader = RAIN_SHADER
	_rect = ColorRect.new()
	_rect.material = _mat
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_rect)
	View.cover(_rect)

	_splashes = Splashes.new()
	_splashes.top_level = true
	add_child(_splashes)

	_leaves = CPUParticles2D.new()
	_leaves.texture = Sprites.tex("leaf")
	_leaves.amount = 10
	_leaves.lifetime = 3.0
	_leaves.preprocess = 3.0
	_leaves.local_coords = false
	_leaves.position = Vector2(200, -40)
	_leaves.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_leaves.emission_rect_extents = Vector2(10, 80)
	_leaves.direction = Vector2(-1, 0.3)
	_leaves.spread = 20.0
	_leaves.initial_velocity_min = 90.0
	_leaves.initial_velocity_max = 150.0
	_leaves.gravity = Vector2(-20, 30)
	_leaves.angle_max = 360.0
	_leaves.angular_velocity_min = -400.0
	_leaves.angular_velocity_max = 400.0
	_leaves.color_initial_ramp = Fx.palette_ramp(["6b4a2a", "8a5a2a", "a0522d", "4a5030"])
	_leaves.z_index = 9
	add_child(_leaves)

	_hiss = AudioStreamPlayer.new()
	_hiss.stream = StormSounds.rain
	_hiss.bus = "SFX"
	_hiss.volume_db = -10.0
	add_child(_hiss)
	_hiss.play()


func _process(delta: float) -> void:
	var cam := get_viewport().get_camera_2d()
	var left := cam.get_screen_center_position() - Vector2(160, 90) if cam else Vector2.ZERO
	var rain := 1.0 - storm.dawn
	var flash := storm.director.flash if storm.director else 0.0
	_mat.set_shader_parameter("cam", left)
	_mat.set_shader_parameter("amount", rain)
	_mat.set_shader_parameter("lit", roundf(flash * 3.0) / 3.0)
	_rect.visible = rain > 0.02 and Settings.leaves
	_leaves.emitting = rain > 0.3 and Settings.leaves
	_splashes.visible = Settings.leaves
	_splashes.tick(delta, left, rain)
	_hiss.volume_db = linear_to_db(maxf(rain, 0.001)) - 8.0
	if rain <= 0.01 and _hiss.playing:
		_hiss.stop()
	elif rain > 0.01 and not _hiss.playing:
		_hiss.play()


## Raindrops bursting on whatever they land on, a few pixels each.
class Splashes extends Node2D:
	var _drops: Array = []   # [Vector2, age]
	var _acc := 0.0

	func _init() -> void:
		z_index = 3

	func tick(delta: float, left: Vector2, rain: float) -> void:
		var level := Level.current
		if level == null:
			return
		_acc += delta * 70.0 * rain
		while _acc >= 1.0:
			_acc -= 1.0
			var x := roundf(left.x - View.margin.x + randf() * View.size.x)
			var y := level.surface_below(x, left.y - View.margin.y)
			if not is_inf(y) and y < left.y + 180.0 + View.margin.y:
				_drops.append([Vector2(x, y), 0.0])
		for d: Array in _drops:
			d[1] += delta
		_drops = _drops.filter(func(d: Array) -> bool: return d[1] < 0.2)
		queue_redraw()

	func _draw() -> void:
		var c := Color(0.75, 0.8, 0.95, 0.8)
		for d: Array in _drops:
			var p: Vector2 = d[0]
			if d[1] < 0.07:
				draw_rect(Rect2(p + Vector2(0, -1), Vector2.ONE), c)
			elif d[1] < 0.14:
				draw_rect(Rect2(p + Vector2(-1, -2), Vector2.ONE), c)
				draw_rect(Rect2(p + Vector2(1, -2), Vector2.ONE), c)
			else:
				draw_rect(Rect2(p + Vector2(-2, -1), Vector2.ONE), Color(c, 0.5))
				draw_rect(Rect2(p + Vector2(2, -1), Vector2.ONE), Color(c, 0.5))
