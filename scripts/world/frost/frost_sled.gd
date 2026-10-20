class_name FrostSled
extends StaticBody2D
## The crew's way off the mountain: the lodge's toboggan, waiting at the
## brink just past its door. Long ash slats on two runners, the prow curled
## up and lashed, a rope along each side to hang on to. The crew stands on
## it and it carries them down the rail (FrostRail) ahead of the avalanche,
## pixel for pixel, like a riding spear (the same carry()/supports()
## /local_of()/world_of() contract, so puppets in a room ride it too).
##
## Origin: the middle of its walking surface. Its whole run is a pure
## function of the shared clock from the moment it set off (`launch_at`).

enum State { READY, RIDING, LANDED }

## Length of the toboggan, and how far its top stands above the snow.
const W := 46
const H := 6

const WOOD := [Color("6b4424"), Color("9a6234"), Color("c48a4f"), Color("e0b07a")]
const ROPE := Color("c9a27a")
const IRON := Color("1b1614")

var rail: FrostRail
var level: Level
var state := State.READY
var launch_at := INF
var _col: CollisionShape2D
var _prev := Vector2.ZERO
var _now := Vector2.ZERO
var _was_air := false
var _spray: CPUParticles2D
var _hiss: AudioStreamPlayer
var _t := 0.0


func _init() -> void:
	collision_layer = 1
	collision_mask = 0
	z_index = 3


func _ready() -> void:
	_col = Branch.make_collider(W)
	_col.position.x = 0.0
	add_child(_col)
	_spray = CPUParticles2D.new()
	_spray.texture = Sprites.tex("dot")
	_spray.amount = 18
	_spray.lifetime = 0.6
	_spray.local_coords = false
	_spray.position = Vector2(-W / 2.0, H)
	_spray.direction = Vector2(-1, -1.2)
	_spray.spread = 25.0
	_spray.initial_velocity_min = 40.0
	_spray.initial_velocity_max = 90.0
	_spray.gravity = Vector2(0, 260)
	_spray.color_initial_ramp = Fx.palette_ramp(["ffffff", "dfe8f8", "c3d0ee"])
	_spray.emitting = false
	add_child(_spray)
	_hiss = AudioStreamPlayer.new()
	_hiss.stream = FrostSounds.hiss
	_hiss.bus = "SFX"
	_hiss.volume_db = -60.0
	add_child(_hiss)
	_place(rail.start())


## At the brink, waiting for its riders.
func reset_to_ready() -> void:
	state = State.READY
	launch_at = INF
	_was_air = false
	_spray.emitting = false
	_hiss.stop()
	_place(rail.start())
	queue_redraw()


# --- the run ----------------------------------------------------------------------

## Every machine: off it goes at level clock `at`.
func launch(at: float) -> void:
	state = State.RIDING
	launch_at = at
	_hiss.play()


func distance() -> float:
	if state == State.RIDING and level:
		return FrostRail.distance_at(level.clock - launch_at)
	return rail.length if state == State.LANDED else 0.0


func in_air() -> bool:
	return state == State.RIDING and rail.in_air(distance())


func _physics_process(delta: float) -> void:
	_t += delta
	if state != State.RIDING or level == null:
		_prev = _now
		return
	var d := FrostRail.distance_at(level.clock - launch_at)
	if d >= rail.length:
		_place(rail.end())
		state = State.LANDED
		_spray.emitting = false
		_hiss.stop()
		Fx.burst(get_parent(), global_position + Vector2(W / 2.0, 0), "puff", 18, 1.2, ["f4f8ff", "dfe8f8", "c3d0ee"], {
			"dir": Vector2(1, -1), "spread": 60.0, "speed": Vector2(30, 90), "gravity": Vector2(0, 120), "damping": Vector2(20, 40)})
		Audio.play("sled_land", 0.0)
		queue_redraw()
		return
	_place(rail.point_at(d))
	var air := rail.in_air(d)
	if air != _was_air:
		_was_air = air
		Audio.play("sled_jump" if air else "sled_land", -4.0 if air else -2.0)
		if not air:
			Fx.burst(get_parent(), global_position + Vector2(0, H), "puff", 10, 0.8, ["f4f8ff", "dfe8f8"], {
				"spread": 80.0, "speed": Vector2(20, 50), "gravity": Vector2(0, 160), "extents": Vector2(W / 2.0, 1)})
	_spray.emitting = not air and Settings.leaves
	_hiss.volume_db = -60.0 if air else -9.0
	queue_redraw()


## Stands the sled with its runners on rail point `p`, now, physics included.
func _place(p: Vector2) -> void:
	_prev = _now if _now != Vector2.ZERO else (p + Vector2(0, -H)).round()
	_now = (p + Vector2(0, -H)).round()
	position = _now
	if is_inside_tree():
		PhysicsServer2D.body_set_state(get_rid(), PhysicsServer2D.BODY_STATE_TRANSFORM, Transform2D(0.0, _now))


# --- riders (the riding spear's contract) -------------------------------------------

func carry(p: Vector2) -> Vector2:
	return _now - _prev


## Leaving it keeps none of its speed: on the run the level carries anyone
## in the air along with it instead (see FrostRide).
func carry_velocity() -> Vector2:
	return Vector2.ZERO


func supports(p: Vector2) -> bool:
	var half := W / 2.0
	return absf(p.x - _now.x) <= half + 3.0 and absf(p.y - _now.y) <= 1.5


func local_of(p: Vector2) -> Vector2:
	return p - _now


func world_of(q: Vector2) -> Vector2:
	return q + _now


## Where a rider's boots go on it (re-seating someone who came off).
func seat(i: int) -> Vector2:
	return _now + Vector2(-14 + (i % 4) * 9, 0)


func is_solid() -> bool:
	return true


func surface() -> Rect2:
	return Rect2(_now - Vector2(W / 2.0, 0), Vector2(W, 6))


# --- drawing ------------------------------------------------------------------------

func _draw() -> void:
	var bob := 0.0 if state != State.RIDING or in_air() else (1.0 if int(_t * 14.0) % 2 == 0 else 0.0)
	var x0 := -W / 2.0
	# Ink under it all, then the slats the crew stands on, lit along the top.
	draw_rect(Rect2(x0 - 1, bob - 1, W + 2, 5), IRON)
	draw_rect(Rect2(x0, bob, W, 1), WOOD[3])
	draw_rect(Rect2(x0, 1 + bob, W, 2), WOOD[2])
	for x in range(0, W, 6):
		draw_rect(Rect2(x0 + x, bob, 1, 3), WOOD[1])
	# A rope along its side, tied off at the cross-bars.
	for x in range(2, W - 4, 2):
		draw_rect(Rect2(x0 + x, 2 + bob + (1 if (x / 2) % 3 == 0 else 0), 1, 1), ROPE)
	# The runners underneath, and the prow curled up and lashed.
	draw_rect(Rect2(x0 + 2, 3 + bob, W - 6, 1), WOOD[0])
	draw_rect(Rect2(x0 + 3, 4 + bob, W - 9, 1), IRON)
	for k in 5:
		draw_rect(Rect2(-x0 - 2 + (1 if k > 2 else 0), bob - k, 2, 1), WOOD[2] if k < 4 else WOOD[3])
	draw_rect(Rect2(-x0 - 1, bob - 5, 2, 2), WOOD[1])
	draw_rect(Rect2(-x0 - 2, bob - 2, 1, 1), ROPE)
	if state == State.RIDING and not in_air():
		draw_rect(Rect2(-x0 + 1, 3 + bob, 3, 2), FrostArt.SNOW[0])
