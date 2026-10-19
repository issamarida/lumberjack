class_name SquallWeather
extends Node2D
## Rides along with the camera on Stormcrag: the near rain streaking in front
## of everything (Level 2's rain layer; the far rain is in the backdrop),
## drops bursting on the rock, the hiss of it, and the gale made visible:
## long streaks of wind tearing across the screen and torn heather whipping
## past whenever the Old Squall blows. When it is beaten the rain turns warm
## and gold in the sunbreak, thins, and stops.

const RAIN_SHADER := preload("res://shaders/backdrops/storm_rain.gdshader")

var def: LevelSquall
var _mat: ShaderMaterial
var _rect: ColorRect
var _splashes: StormWeather.Splashes
var _wind: Node2D
var _bits: CPUParticles2D
var _hiss: AudioStreamPlayer
var _t := 0.0


func _init(level_def: LevelSquall) -> void:
	def = level_def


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
	_wind = Node2D.new()
	_wind.draw.connect(_draw_wind)
	layer.add_child(_wind)

	_splashes = StormWeather.Splashes.new()
	_splashes.top_level = true
	add_child(_splashes)

	_bits = CPUParticles2D.new()
	_bits.texture = Sprites.tex("leaf")
	_bits.amount = 12
	_bits.lifetime = 2.2
	_bits.local_coords = false
	_bits.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_bits.emission_rect_extents = Vector2(10, 80)
	_bits.spread = 18.0
	_bits.initial_velocity_min = 120.0
	_bits.initial_velocity_max = 190.0
	_bits.gravity = Vector2(0, 30)
	_bits.angle_max = 360.0
	_bits.angular_velocity_min = -500.0
	_bits.angular_velocity_max = 500.0
	_bits.color_initial_ramp = Fx.palette_ramp(["8a4f78", "6b3d60", "6e7448", "a7678e"])
	_bits.z_index = 9
	_bits.emitting = false
	add_child(_bits)

	_hiss = AudioStreamPlayer.new()
	_hiss.stream = StormSounds.rain
	_hiss.bus = "SFX"
	_hiss.volume_db = -10.0
	add_child(_hiss)
	_hiss.play()


func _process(delta: float) -> void:
	_t += delta
	var cam := get_viewport().get_camera_2d()
	var left := cam.get_screen_center_position() - Vector2(160, 90) if cam else Vector2.ZERO
	var squall := def.squall
	var rain := squall.rain_amount() if squall else 1.0
	var warm := squall.sun_amount() if squall else 0.0
	var lit := squall.light() if squall else 0.0
	_mat.set_shader_parameter("cam", left)
	_mat.set_shader_parameter("amount", rain)
	_mat.set_shader_parameter("lit", roundf(maxf(lit, warm * 0.85) * 3.0) / 3.0)
	_rect.visible = rain > 0.02 and Settings.leaves
	_splashes.visible = Settings.leaves
	_splashes.tick(delta, left, rain)
	_hiss.volume_db = linear_to_db(maxf(rain, 0.001)) - 8.0
	if rain <= 0.01 and _hiss.playing:
		_hiss.stop()
	elif rain > 0.01 and not _hiss.playing:
		_hiss.play()
	# The gale: heather torn off the crag, streaming the way it blows.
	var w := squall.wind_at(squall.level.clock) / OldSquall.GUST_PUSH if squall and squall.level else 0.0
	_bits.emitting = absf(w) > 0.3 and Settings.leaves
	if absf(w) > 0.05:
		_bits.position = Vector2(-180.0 if w > 0.0 else 180.0, -20)
		_bits.direction = Vector2(signf(w), 0.15)
	_wind.set_meta("w", w)
	_wind.queue_redraw()


## Long pale streaks of wind racing across the screen while it blows.
func _draw_wind() -> void:
	var w: float = _wind.get_meta("w", 0.0)
	if absf(w) < 0.05 or not Settings.leaves:
		return
	var dir := signf(w)
	var k := absf(w)
	for i in 34:
		var h1 := fmod(sin(i * 12.9898) * 43758.5453, 1.0)
		var h2 := fmod(sin(i * 78.233) * 12543.123, 1.0)
		h1 = absf(h1)
		h2 = absf(h2)
		var y := roundf(8.0 + h1 * (View.size.y - 20.0) + sin(_t * 3.0 + i) * 2.0)
		var length := 10.0 + h2 * 26.0
		var speed := 300.0 + h2 * 220.0
		var x := fmod(h2 * 900.0 + _t * speed, View.size.x + 100.0) - 50.0
		if dir < 0.0:
			x = View.size.x - x
		var a := k * (0.25 + 0.3 * h1)
		_wind.draw_rect(Rect2(roundf(x - (length if dir > 0.0 else 0.0)), y, roundf(length), 1), Color(0.86, 0.84, 1.0, roundf(a * 4.0) / 4.0))
