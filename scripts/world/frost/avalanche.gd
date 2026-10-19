class_name Avalanche
extends Node2D
## The avalanche, as seen: a wall of snow (shaders/backdrops/avalanche)
## drawn over the playfield wherever its front has reached, chunks of ice
## thrown ahead of it, its roar, and the ground shaking under the crew.
## Where its front is comes from FrostRide (a pure function of the shared
## clock); this only shows it.

const SHADER := preload("res://shaders/backdrops/avalanche.gdshader")

## The front's world x (-INF: nowhere yet), the snow under it, and how much
## of it there is (0..1).
var front := -INF
var ground := Vector2.ZERO
var slope := 0.3
var power := 0.0
var _rect: ColorRect
var _mat: ShaderMaterial
var _chunks: CPUParticles2D
var _roar: AudioStreamPlayer


func _ready() -> void:
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_rect = ColorRect.new()
	_rect.material = _mat
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.top_level = true
	_rect.z_index = 8
	_rect.z_as_relative = false
	add_child(_rect)
	_chunks = CPUParticles2D.new()
	_chunks.texture = Sprites.tex("puff")
	_chunks.amount = 16
	_chunks.lifetime = 1.0
	_chunks.local_coords = false
	_chunks.direction = Vector2(1, -0.6)
	_chunks.spread = 35.0
	_chunks.initial_velocity_min = 90.0
	_chunks.initial_velocity_max = 170.0
	_chunks.gravity = Vector2(0, 300)
	_chunks.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_chunks.emission_rect_extents = Vector2(4, 30)
	_chunks.color_initial_ramp = Fx.palette_ramp(["ffffff", "dfe8f8", "9eadda"])
	_chunks.z_index = 8
	_chunks.emitting = false
	add_child(_chunks)
	_roar = AudioStreamPlayer.new()
	_roar.stream = FrostSounds.roar
	_roar.bus = "SFX"
	_roar.volume_db = -60.0
	add_child(_roar)


func _process(delta: float) -> void:
	var cam := get_viewport().get_camera_2d()
	var left := (cam.get_screen_center_position() - View.DESIGN / 2.0).round() if cam else Vector2.ZERO
	var live := not is_inf(front) and power > 0.0
	_rect.visible = live and front > left.x - View.margin.x - 60.0
	if _rect.visible:
		_rect.global_position = left - View.margin
		_rect.size = View.size
		_mat.set_shader_parameter("cam", left)
		_mat.set_shader_parameter("margin", View.margin)
		_mat.set_shader_parameter("front", front)
		_mat.set_shader_parameter("ground", ground)
		_mat.set_shader_parameter("slope", slope)
		_mat.set_shader_parameter("power", power)
	var near := 0.0
	if live:
		var me := Lumberjack.local_player
		var gap := absf((me.global_position.x if me else left.x + 160.0) - front)
		near = clampf(1.0 - gap / 520.0, 0.0, 1.0) * power
	_chunks.emitting = live and near > 0.2 and Settings.leaves
	if live:
		_chunks.global_position = Vector2(front - 6.0, ground.y - 20.0)
	var want := -60.0 if near <= 0.0 else lerpf(-26.0, -1.0, near)
	_roar.volume_db = move_toward(_roar.volume_db, want, delta * 30.0)
	if want > -59.0 and not _roar.playing:
		_roar.play()
	elif _roar.volume_db <= -59.5 and _roar.playing:
		_roar.stop()


## 0..1: how hard the ground shakes here (for the camera).
func rumble() -> float:
	if is_inf(front) or power <= 0.0:
		return 0.0
	var me := Lumberjack.local_player
	if me == null:
		return 0.0
	return clampf(1.0 - absf(me.global_position.x - front) / 400.0, 0.0, 1.0) * power
