class_name Lumberjack
extends CharacterBody2D
## The hero: one tired lumberjack, one trusty axe, a long way home.
## Origin is at his boots.

signal landed(impact: float)
signal hurt(hp: int)
signal fainted
signal coconut_chopped

const RUN_SPEED := 92.0
const ACCEL := 950.0
const AIR_ACCEL := 650.0
const FRICTION := 1200.0
const GRAVITY := 640.0
const JUMP_VELOCITY := -238.0
const JUMP_CUT := 0.45
const MAX_FALL := 290.0
const COYOTE := 0.1
const BUFFER := 0.12
const MAX_HP := 3
const INVULN := 1.3
const CHOP_TIME := 0.3
const AXE_REST := -0.35
const RUN_CYCLE := ["run_a", "run_b", "run_c", "run_b"]

var hp := MAX_HP
var facing := 1
var controllable := false
## When set, he walks himself to this x (used for the walk home).
var auto_walk_to := INF

var _coyote := 0.0
var _buffer := 0.0
var _chop_t := -1.0
var _invuln := 0.0
var _knock := 0.0
var _anim_t := 0.0
var _was_floor := true
var _air_vy := 0.0
var _squash := Vector2.ONE
var _on_hanging_log := false
var _rig: Node2D
var _body: Sprite2D
var _axe: Sprite2D
var _frames := {}


func _init() -> void:
	collision_layer = 2
	collision_mask = 1
	floor_snap_length = 4.0
	z_index = 2
	add_to_group("player")


func _ready() -> void:
	var shape := RectangleShape2D.new()
	shape.size = Vector2(8, 14)
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = Vector2(0, -7)
	add_child(col)

	_rig = Node2D.new()
	add_child(_rig)
	_axe = Sprite2D.new()
	_axe.texture = Sprites.tex("axe")
	_axe.centered = false
	_axe.offset = Vector2(-2, -10)
	_axe.position = Vector2(4, -7)
	_rig.add_child(_axe)
	_body = Sprite2D.new()
	_body.centered = false
	_body.offset = Vector2(-7, -18)
	_rig.add_child(_body)
	_frames = Sprites.lumberjack_frames()
	_animate(0.0)


func _physics_process(delta: float) -> void:
	var on_floor := is_on_floor()
	var input_x := 0.0
	if controllable and _knock <= 0.0:
		input_x = Input.get_axis("move_left", "move_right")
	if not is_inf(auto_walk_to):
		input_x = clampf((auto_walk_to - global_position.x) / 8.0, -0.6, 0.6)
	_knock = maxf(_knock - delta, 0.0)
	_invuln = maxf(_invuln - delta, 0.0)

	if not on_floor:
		var g := GRAVITY * (1.2 if velocity.y > 0.0 else 1.0)
		velocity.y = minf(velocity.y + g * delta, MAX_FALL)
		_air_vy = maxf(_air_vy, velocity.y)

	# Forgiving jumps: a little coyote time and an input buffer.
	_coyote = COYOTE if on_floor else _coyote - delta
	_buffer -= delta
	if controllable and Input.is_action_just_pressed("jump"):
		_buffer = BUFFER
	if _buffer > 0.0 and _coyote > 0.0:
		_buffer = 0.0
		_coyote = 0.0
		if on_floor and Input.is_action_pressed("move_down") and _on_hanging_log:
			position.y += 3.0  # drop through the one-way log
		else:
			velocity.y = JUMP_VELOCITY
			_squash = Vector2(0.8, 1.2)
			Audio.play("jump", -4.0)
	if controllable and Input.is_action_just_released("jump") and velocity.y < 0.0:
		velocity.y *= JUMP_CUT

	var accel := ACCEL if on_floor else AIR_ACCEL
	if absf(input_x) < 0.01:
		accel = FRICTION if on_floor else AIR_ACCEL * 0.5
	velocity.x = move_toward(velocity.x, input_x * RUN_SPEED, accel * delta)
	if absf(input_x) > 0.01 and _knock <= 0.0:
		facing = 1 if input_x > 0.0 else -1

	if controllable and Input.is_action_just_pressed("chop") and _chop_t < 0.0:
		_chop_t = 0.0
		Audio.play("swish", -3.0)
	if _chop_t >= 0.0:
		_chop_t += delta
		if _chop_t >= 0.04 and _chop_t <= 0.2:
			_chop_hit()
		if _chop_t >= CHOP_TIME:
			_chop_t = -1.0

	var vy_before := velocity.y
	move_and_slide()

	if is_on_floor():
		var just_landed := not _was_floor
		if just_landed:
			_land(maxf(_air_vy, vy_before))
		_air_vy = 0.0
		_notify_floor(just_landed)
	_was_floor = is_on_floor()
	_animate(delta)


func bounce(v: float) -> void:
	velocity.y = v
	_coyote = 0.0
	_squash = Vector2(0.7, 1.3)


func can_be_hit() -> bool:
	return controllable and _invuln <= 0.0


func take_hit(from_dir: float) -> void:
	if not can_be_hit():
		return
	hp -= 1
	_invuln = INVULN
	_knock = 0.25
	velocity = Vector2(from_dir * 130.0, -170.0)
	Audio.play("hurt")
	hurt.emit(hp)
	if hp <= 0:
		fainted.emit()


func respawn(at: Vector2, refill: bool) -> void:
	global_position = at + Vector2(0, -6)
	velocity = Vector2.ZERO
	_knock = 0.0
	_chop_t = -1.0
	_air_vy = 0.0
	_invuln = 1.0
	if refill:
		hp = MAX_HP
	hurt.emit(hp)


## Fades him into the cabin doorway.
func go_inside() -> void:
	var tw := create_tween()
	tw.tween_property(_rig, "modulate:a", 0.0, 0.6).set_delay(0.2)


func _land(impact: float) -> void:
	if impact < 40.0:
		return
	Fx.leaf_burst(get_parent(), global_position + Vector2(0, -1), clampi(int(impact / 30.0), 2, 10))
	var k := clampf(impact / MAX_FALL, 0.0, 1.0)
	_squash = Vector2(1.0 + 0.3 * k, 1.0 - 0.3 * k)
	Audio.play("land", lerpf(-12.0, -2.0, k))
	landed.emit(impact)


func _notify_floor(just_landed: bool) -> void:
	var seen := {}
	_on_hanging_log = false
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		var other := c.get_collider()
		if other == null or seen.has(other) or c.get_normal().y > -0.5:
			continue
		seen[other] = true
		_on_hanging_log = _on_hanging_log or other is MovingBranch
		if other.has_method("on_stood"):
			other.call("on_stood", self, just_landed)


func _chop_hit() -> void:
	var reach := global_position + Vector2(facing * 10, -13)
	for node in get_tree().get_nodes_in_group("coconut"):
		var coconut := node as Coconut
		if coconut and coconut.global_position.distance_to(reach) < 17.0 and coconut.chop(facing):
			Audio.play("tok")
			coconut_chopped.emit()


func _chop_angle(t: float) -> float:
	if t < 0.06:
		return lerpf(AXE_REST, -2.1, t / 0.06)
	if t < 0.14:
		return lerpf(-2.1, 2.0, ease((t - 0.06) / 0.08, 0.6))
	if t < 0.22:
		return 2.0
	return lerpf(2.0, AXE_REST, (t - 0.22) / 0.08)


func _animate(delta: float) -> void:
	_anim_t += delta
	var frame := "idle0"
	var axe_rot := AXE_REST
	if is_on_floor() or delta == 0.0:
		if absf(velocity.x) > 12.0:
			var i := int(_anim_t * 11.0) % 4
			frame = RUN_CYCLE[i]
			axe_rot = -0.55 + (0.12 if i % 2 == 1 else 0.0)
		elif fmod(_anim_t, 1.4) > 0.7:
			frame = "idle1"
			axe_rot = AXE_REST + 0.06
	else:
		frame = "jump" if velocity.y < 30.0 else "fall"
		axe_rot = -0.9 if velocity.y < 0.0 else -0.15
	if _chop_t >= 0.0:
		axe_rot = _chop_angle(_chop_t)
	_body.texture = _frames[frame]
	_axe.rotation = axe_rot
	_axe.z_index = 1 if _chop_t >= 0.0 else -1
	_squash = _squash.lerp(Vector2.ONE, 1.0 - exp(-delta * 14.0))
	_rig.scale = Vector2(facing * _squash.x, _squash.y)
	_rig.visible = _invuln <= 0.0 or int(_invuln * 14.0) % 2 == 0
