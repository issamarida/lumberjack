class_name CaveThunder
extends Node2D
## The Old Squall, heard through the mountain. Near the far end of the
## tunnel the rock starts to shiver: first a far-off rumble now and then
## (grit trickles from the roof, the crystals tinkle, the near rock judders a
## pixel), and closer to the mouth each rumble ends in lightning that floods
## the tunnel with cold light, then the boom. By the mouth the storm is the
## light you jump by, and its shaking knocks stalactites loose near the crew
## (to dodge, or to chop for a boost).
##
## Every strike is a pure function of the shared level clock: strike k
## falls at strike_time(k), and the rock shivers for SHIVER seconds before
## it, so every machine rumbles and flashes on the same frames. Only the
## stalactites it shakes loose are the host's to place.
##
## It wakes the glow-worms near the camera while the lightning lasts (a
## "cave_waker" that moves with the view).

## First strike, average gap and how far a gap may stray from it (s).
const FIRST := 3.0
const EVERY := 6.5
const JITTER := 2.6
## The rock shivers for this long before a strike.
const SHIVER := 1.2
## The lightning: [seconds from the strike, brightness], a double flicker
## and then steps down into the dark.
const FLASHES := [[0.0, 1.0], [0.1, 0.35], [0.18, 0.9], [0.32, 0.6], [0.46, 0.3], [0.6, 0.0]]

var level: Level
## World x where the rumbles can first be heard, where the lightning first
## reaches, and the mouth's opening (it is brightest there).
var heard_from := 0.0
var lit_from := 0.0
var mouth_x := 0.0
## This frame: how hard the rock shivers (0..1) and the lightning's light
## where the camera is (0..1, already scaled by how near the mouth it is).
var shiver := 0.0
var flash := 0.0
var _cam_x := 0.0
var _last_rumble := -1
var _last_strike := -1
var _shaken := -1
var _dust: CPUParticles2D


func _ready() -> void:
	add_to_group("cave_waker")
	_dust = CPUParticles2D.new()
	_dust.texture = Sprites.tex("dot")
	_dust.amount = 40
	_dust.lifetime = 1.6
	_dust.local_coords = false
	_dust.emitting = false
	_dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_dust.emission_rect_extents = Vector2(170, 2)
	_dust.direction = Vector2.DOWN
	_dust.spread = 6.0
	_dust.initial_velocity_min = 4.0
	_dust.initial_velocity_max = 20.0
	_dust.gravity = Vector2(0, 160)
	_dust.color_initial_ramp = Fx.palette_ramp(["9aa3bd", "6d7590", "c4cbe0"])
	_dust.z_index = 8
	add_child(_dust)


## When strike k falls (level clock).
static func strike_time(k: int) -> float:
	var h := fposmod(sin(k * 78.233 + 1.7) * 43758.5453, 1.0)
	return FIRST + k * EVERY + (h - 0.5) * JITTER


## The strike whose shiver or flash is under way (or next) at `clock`.
static func strike_at(clock: float) -> int:
	var k := maxi(0, floori((clock - FIRST) / EVERY) - 1)
	while strike_time(k + 1) - SHIVER <= clock:
		k += 1
	return k


## 0..1 lightning, `since` seconds after a strike.
static func lightning(since: float) -> float:
	if since < 0.0:
		return 0.0
	var v := 0.0
	for f: Array in FLASHES:
		if since >= float(f[0]):
			v = f[1]
	return v


## 0..1: how hard the rock shivers at `clock` (stepped, rising to the strike
## and dying away just after it).
static func shiver_at(clock: float) -> float:
	var k := strike_at(clock)
	var to := strike_time(k) - clock
	if to > SHIVER or to < -0.5:
		return 0.0
	if to >= 0.0:
		return ceilf((1.0 - to / SHIVER) * 3.0) / 3.0
	return 1.0 if to > -0.25 else 0.34


## 0..1: how loud the storm is at world x (0 before `heard_from`).
func nearness(x: float) -> float:
	return smoothstep(heard_from, mouth_x, x)


## 0..1: how much of the lightning reaches world x.
func reach(x: float) -> float:
	return smoothstep(lit_from - 120.0, mouth_x - 40.0, x)


func _process(_delta: float) -> void:
	if level == null:
		return
	var cam := get_viewport().get_camera_2d()
	var center := cam.get_screen_center_position() if cam else Vector2.ZERO
	_cam_x = center.x
	var t := level.clock
	var k := strike_at(t)
	var near := nearness(_cam_x)
	shiver = shiver_at(t) * near
	flash = lightning(t - strike_time(k)) * reach(_cam_x)
	# The shiver: grit trickles from the roof all across the view.
	_dust.position = Vector2(center.x, center.y - 96.0)
	_dust.emitting = shiver > 0.0 and Settings.leaves
	# Sounds only for a strike as it happens (not one that fell while this
	# machine's camera was elsewhere).
	if t >= strike_time(k) - SHIVER and _last_rumble != k:
		_last_rumble = k
		if level.active and near > 0.0 and t < strike_time(k) - SHIVER + 0.25:
			Audio.play("rumble", lerpf(-24.0, -6.0, near))
	if t >= strike_time(k) and _last_strike != k:
		_last_strike = k
		# Far off, only a deep roll; by the mouth, a crack of thunder.
		if level.active and near > 0.0 and t < strike_time(k) + 0.25:
			Audio.play("thunder", lerpf(-22.0, -2.0, near), 0.1)


## Host: whoever is in the last stretch when a strike lands gets a
## stalactite shaken loose near them (the shiver has warned them).
func _physics_process(_delta: float) -> void:
	if not Net.is_host() or level == null or not level.active:
		return
	var k := strike_at(level.clock)
	if level.clock >= strike_time(k) and _shaken != k:
		_shaken = k
		if level.clock < strike_time(k) + 0.25:
			_shake_loose(k)


## Host: near the mouth, every strike knocks a stalactite loose over each
## lumberjack (after the shiver they have been warned).
func _shake_loose(k: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = k * 131 + 7
	for node in level.lumberjacks():
		var j := node as Lumberjack
		if j == null or j.bubbled or j.paused or j.global_position.x < lit_from or j.global_position.x > mouth_x - 30.0:
			continue
		var x := roundf(j.global_position.x + rng.randf_range(24.0, 44.0) * (1.0 if rng.randf() < 0.7 else -1.0))
		level.spawn_faller("stalactite", Vector2(x, j.global_position.y - 100.0), {"hang": 1.0, "max": 220.0})


func wake_point() -> Vector2:
	return Vector2(_cam_x, 60.0)


func wake_reach() -> float:
	return 260.0


func wake_level() -> float:
	return flash
