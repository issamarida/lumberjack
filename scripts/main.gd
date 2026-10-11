extends Node2D
## Wires the game together: backdrop, world, camera, light, menus.
##
## Layers, back to front:
##   -10  backdrop shader (sky, sun, parallax jungle)
##     0  world (trunks, palms, branches, lumberjack, coconuts, leaves, ferns)
##     5  god rays (additive)
##     8  intro cutscene
##    10  HUD and menus
##
## The hour follows the journey (see Daylight): the further east the camera,
## the lower the sun, until dusk falls over the lake by the cabin.

enum State { TITLE, CUTSCENE, PLAYING, PAUSED, HOME }

const BACKDROP := preload("res://shaders/backdrop.gdshader")
const GOD_RAYS := preload("res://shaders/god_rays.gdshader")
const VIEW := Vector2(320, 180)
const LOOK := Vector2(22, -26)

var state := State.TITLE
var level: Level
var player: Lumberjack
var camera: Camera2D
var hud: Hud
var overlay: Overlay

var _backdrop: ShaderMaterial
var _rays: ShaderMaterial
var _rays_rect: ColorRect
var _ambient: CPUParticles2D
var _fireflies: CPUParticles2D
var _tint: CanvasModulate
var _foreground: Foreground
var _checkpoint := Level.START
var _time := 0.0
var _mangoes := 0
var _chopped := 0
var _shake := 0.0
var _busy := false
var _reveal := 0.0   ## 0..1: the camera tilts up to take in the cabin at the end


func _ready() -> void:
	_backdrop = _fullscreen_layer(-10, BACKDROP).material as ShaderMaterial

	player = Lumberjack.new()
	player.position = Level.START
	add_child(player)
	level = Level.new()
	add_child(level)
	_foreground = Foreground.new()
	add_child(_foreground)

	camera = Camera2D.new()
	camera.limit_left = 0
	camera.limit_right = Level.WIDTH
	camera.limit_top = -90
	camera.limit_bottom = 200
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 6.0
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	camera.position = player.position + LOOK
	add_child(camera)
	camera.reset_smoothing()
	_ambient = _make_ambient_leaves()
	camera.add_child(_ambient)
	_fireflies = _make_fireflies()
	camera.add_child(_fireflies)
	_tint = CanvasModulate.new()
	add_child(_tint)

	_rays_rect = _fullscreen_layer(5, GOD_RAYS)
	_rays = _rays_rect.material as ShaderMaterial

	var ui := CanvasLayer.new()
	ui.layer = 10
	add_child(ui)
	hud = Hud.new()
	hud.visible = false
	hud.set_mangoes(0, level.mango_total)
	ui.add_child(hud)
	overlay = Overlay.new()
	ui.add_child(overlay)

	overlay.play_requested.connect(_start)
	overlay.resume_requested.connect(_resume)
	overlay.title_requested.connect(_back_to_title)
	player.hurt.connect(_on_hurt)
	player.fainted.connect(_on_fainted)
	player.landed.connect(func(impact: float) -> void:
		if impact > 250.0:
			_add_shake(1.2))
	player.coconut_chopped.connect(func() -> void: _chopped += 1)
	level.checkpoint_reached.connect(func(pos: Vector2) -> void: _checkpoint = pos)
	level.mango_collected.connect(_on_mango)
	level.home_reached.connect(_on_home)
	Settings.changed.connect(_apply_settings)
	_apply_settings()

	overlay.open(Overlay.Screen.TITLE)
	overlay.reveal()


func _physics_process(delta: float) -> void:
	camera.position = player.position + Vector2(LOOK.x * player.facing, LOOK.y - 52.0 * _reveal)
	if _shake > 0.0:
		_shake = maxf(_shake - delta * 6.0, 0.0)
		camera.offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)).round() * ceilf(_shake)
	else:
		camera.offset = Vector2.ZERO


func _process(delta: float) -> void:
	var top_left := camera.get_screen_center_position() - VIEW / 2.0
	_backdrop.set_shader_parameter("cam", top_left)
	_rays.set_shader_parameter("cam_x", top_left.x)
	_foreground.follow(top_left.x)
	var day := Daylight.journey(top_left.x / (Level.WIDTH - VIEW.x))
	Daylight.apply(_backdrop, _rays, day.x, day.y, day.z)
	_reveal = smoothstep(0.9, 1.0, day.x)
	_tint.color = Daylight.tint_at(day.x)
	_fireflies.modulate.a = smoothstep(0.5, 0.8, day.x)
	_fireflies.emitting = Settings.leaves and day.x > 0.5
	if state == State.PLAYING:
		_time += delta
		if player.position.y > Level.DEATH_Y and not _busy:
			_respawn(false)


func _unhandled_input(event: InputEvent) -> void:
	if state == State.PLAYING and event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		_pause()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and state == State.PLAYING:
		_pause()


# --- flow ---------------------------------------------------------------------

func _start() -> void:
	state = State.CUTSCENE
	overlay.open(Overlay.Screen.NONE)
	var story := Cutscene.new()
	add_child(story)
	story.finished.connect(func() -> void:
		story.queue_free()
		overlay.reveal()
		_begin_play())


func _begin_play() -> void:
	state = State.PLAYING
	hud.visible = true
	player.controllable = true


func _pause() -> void:
	if _busy:
		return
	state = State.PAUSED
	get_tree().paused = true
	Audio.muffle(true)
	overlay.open(Overlay.Screen.PAUSE)


func _resume() -> void:
	state = State.PLAYING
	get_tree().paused = false
	Audio.muffle(false)
	overlay.open(Overlay.Screen.NONE)


func _back_to_title() -> void:
	overlay.curtain(func() -> void:
		get_tree().paused = false
		Audio.muffle(false)
		get_tree().reload_current_scene())


func _respawn(refill: bool) -> void:
	_busy = true
	player.controllable = false
	overlay.curtain(func() -> void:
		player.respawn(_checkpoint, refill)
		camera.position = player.position + LOOK
		camera.reset_smoothing()
		Fx.puff(self, _checkpoint + Vector2(0, -6))
		player.controllable = state == State.PLAYING
		_busy = false)


func _on_hurt(hp: int) -> void:
	hud.set_hp(hp)
	if hp < Lumberjack.MAX_HP:
		_add_shake(2.0)


func _on_fainted() -> void:
	_busy = true
	player.controllable = false
	get_tree().create_timer(0.6, false).timeout.connect(_respawn.bind(true))


func _on_mango() -> void:
	_mangoes += 1
	hud.set_mangoes(_mangoes, level.mango_total)


func _on_home(door_x: float) -> void:
	state = State.HOME
	player.controllable = false
	player.auto_walk_to = door_x
	var tw := create_tween()
	tw.tween_interval(0.7)
	tw.tween_callback(func() -> void:
		player.go_inside()
		level.cabin.welcome()
		Audio.play("home"))
	tw.tween_interval(1.6)
	tw.tween_callback(func() -> void:
		overlay.curtain(func() -> void:
			hud.visible = false
			var ending := Cutscene.new("ending")
			add_child(ending)
			ending.finished.connect(func() -> void:
				overlay.show_home({
					"time": "%d:%02d" % [int(_time) / 60, int(_time) % 60],
					"mangoes": "%d/%d" % [_mangoes, level.mango_total],
					"chopped": str(_chopped),
				}))))


# --- helpers ------------------------------------------------------------------

func _add_shake(amount: float) -> void:
	if Settings.shake:
		_shake = maxf(_shake, amount)


func _apply_settings() -> void:
	_rays_rect.visible = Settings.sun_rays
	_ambient.emitting = Settings.leaves
	_ambient.visible = Settings.leaves
	_fireflies.visible = Settings.leaves


func _fullscreen_layer(layer: int, shader: Shader) -> ColorRect:
	var canvas := CanvasLayer.new()
	canvas.layer = layer
	add_child(canvas)
	var rect := ColorRect.new()
	rect.size = VIEW
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = shader
	rect.material = mat
	canvas.add_child(rect)
	return rect


## Fireflies wake up as the light goes: soft additive specks that pulse.
func _make_fireflies() -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.texture = Sprites.tex("dot")
	p.amount = 34
	p.lifetime = 5.0
	p.preprocess = 5.0
	p.local_coords = false
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(190, 80)
	p.position = Vector2(0, 10)
	p.direction = Vector2.UP
	p.spread = 180.0
	p.initial_velocity_min = 2.0
	p.initial_velocity_max = 7.0
	p.gravity = Vector2(0, -1)
	p.tangential_accel_min = -4.0
	p.tangential_accel_max = 4.0
	p.scale_amount_min = 1.0
	p.scale_amount_max = 2.0
	p.color_initial_ramp = Fx.palette_ramp(["fff2b0", "e4f58a", "ffd76a"])
	var pulse := Gradient.new()
	pulse.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	pulse.offsets = PackedFloat32Array([0.0, 0.15, 0.3, 0.55, 0.7, 0.85])
	pulse.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0.5), Color(1, 1, 1, 1), Color(1, 1, 1, 0.5), Color(1, 1, 1, 1), Color(1, 1, 1, 0.3)])
	p.color_ramp = pulse
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	p.material = mat
	p.z_index = 9
	p.emitting = false
	return p


## Leaves drifting down through the light, always, everywhere.
func _make_ambient_leaves() -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.texture = Sprites.tex("leaf")
	p.amount = 22
	p.lifetime = 11.0
	p.preprocess = 11.0
	p.local_coords = false
	p.position = Vector2(0, -120)
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(230, 4)
	p.direction = Vector2(0.4, 1)
	p.spread = 25.0
	p.initial_velocity_min = 6.0
	p.initial_velocity_max = 14.0
	p.gravity = Vector2(3, 10)
	p.damping_min = 1.0
	p.damping_max = 2.0
	p.angle_min = 0.0
	p.angle_max = 360.0
	p.angular_velocity_min = -90.0
	p.angular_velocity_max = 90.0
	p.color_initial_ramp = Fx.palette_ramp(Fx.LEAVES)
	p.z_index = 9
	return p
