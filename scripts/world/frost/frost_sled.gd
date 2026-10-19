class_name FrostSled
extends StaticBody2D
## The crew's way off the mountain: a fallen trunk at the brink of the
## summit. One stroke of a giant-sharpened axe splits it lengthwise, and the
## half that lands bark-down is a sled. The crew stands on its flat top and
## it carries them down the rail (FrostRail) ahead of the avalanche, pixel
## for pixel, like a riding spear (the same carry()/supports()/local_of()
## /world_of() contract, so puppets in a room ride it too).
##
## Origin: the middle of its walking surface. Its whole run is a pure
## function of the shared clock from the moment it set off (`launch_at`).

signal split_done

enum State { LOG, READY, RIDING, LANDED }

## Length of the sled, and how far its top stands above the snow.
const W := 46
const H := 6
## The whole trunk before it is split.
const LOG_W := 52
const LOG_H := 10

const BARK := [Color("1e1a26"), Color("2e2834"), Color("3e3644")]
const HEART := [Color("8e8494"), Color("b0a6b4"), Color("d0c8d0")]

var rail: FrostRail
var level: Level
var state := State.LOG
var launch_at := INF
## Reach for the axe: the trunk is long, chop it anywhere along it.
var chop_radius := LOG_W / 2.0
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
	_col = Branch.make_collider(LOG_W)
	_col.position.x = 0.0
	add_child(_col)
	add_to_group("choppable")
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


## Back at the brink as a whole trunk (the ride starts over).
func reset_to_log() -> void:
	state = State.LOG
	launch_at = INF
	_was_air = false
	_spray.emitting = false
	_hiss.stop()
	_col.shape.size.x = LOG_W
	if not is_in_group("choppable"):
		add_to_group("choppable")
	_place(rail.start())
	queue_redraw()


## At the brink, split and waiting for its riders.
func reset_to_ready() -> void:
	state = State.READY
	launch_at = INF
	_was_air = false
	_spray.emitting = false
	_hiss.stop()
	_place(rail.start())
	queue_redraw()


# --- the split ------------------------------------------------------------------

func chop(by: Lumberjack, _dir: int) -> bool:
	if state != State.LOG:
		return false
	_split()
	if level and by and by.is_local:
		level.claim(self, "split")
	return true


func on_granted(what: String, _peer: int) -> void:
	if what == "split":
		_split()


func _split() -> void:
	if state != State.LOG:
		return
	state = State.READY
	remove_from_group("choppable")
	(_col.shape as RectangleShape2D).size.x = W
	Audio.play("split", -1.0)
	var parent := get_parent()
	Fx.chips(parent, global_position + Vector2(0, 2), Vector2(LOG_W / 2.0, 2))
	Fx.burst(parent, global_position, "puff", 12, 0.9, ["f4f8ff", "dfe8f8"], {
		"spread": 90.0, "speed": Vector2(15, 45), "gravity": Vector2(0, 80), "extents": Vector2(LOG_W / 2.0, 2)})
	# The other half rolls away over the brink.
	Fx.burst(parent, global_position + Vector2(LOG_W / 2.0, 4), "dot", 10, 1.2, ["2e2834", "8e8494"], {
		"dir": Vector2(1, 0.4), "spread": 20.0, "speed": Vector2(60, 110), "gravity": Vector2(0, 300)})
	queue_redraw()
	split_done.emit()


# --- the run ----------------------------------------------------------------------

## Every machine: off it goes at level clock `at`.
func launch(at: float) -> void:
	if state == State.LOG:
		_split()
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
		if state == State.LOG:
			queue_redraw()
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
	var half := (LOG_W if state == State.LOG else W) / 2.0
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
	if state == State.LOG:
		_draw_log()
		return
	var bob := 0.0 if state != State.RIDING or in_air() else (1.0 if int(_t * 14.0) % 2 == 0 else 0.0)
	var x0 := -W / 2.0
	# The flat, pale heartwood the crew stands on, rings at the prow end.
	draw_rect(Rect2(x0, bob, W, 1), HEART[2])
	draw_rect(Rect2(x0, 1 + bob, W, 1), HEART[1])
	# The bark hull, rounded under.
	for x in W:
		var u := float(x) / (W - 1)
		var depth := roundi(2.0 + 2.0 * sin(PI * u))
		draw_rect(Rect2(x0 + x, 2 + bob, 1, depth), BARK[1] if x % 5 else BARK[0])
		draw_rect(Rect2(x0 + x, 2 + bob, 1, 1), BARK[2])
	# The prow end: rings in the cut, a lip of snow kicked up before it.
	draw_rect(Rect2(-x0 - 2, bob, 2, 3), HEART[0])
	draw_rect(Rect2(-x0 - 1, 1 + bob, 1, 1), HEART[2])
	if state == State.RIDING and not in_air():
		draw_rect(Rect2(-x0, 3 + bob, 3, 2), FrostArt.SNOW[0])


## The whole trunk lying at the brink, snow along its back.
func _draw_log() -> void:
	var x0 := -LOG_W / 2.0
	for x in LOG_W:
		for y in LOG_H:
			var c: Color = BARK[1]
			if y == 0:
				c = BARK[2]
			elif y == LOG_H - 1:
				c = BARK[0]
			elif (x * 7 + y * 3) % 11 == 0:
				c = BARK[0]
			draw_rect(Rect2(x0 + x, y, 1, 1), c)
	# Snow along its back, and a cut end showing rings.
	draw_rect(Rect2(x0 + 1, -1, LOG_W - 2, 1), FrostArt.SNOW[0])
	draw_rect(Rect2(x0 + 4, -2, LOG_W - 11, 1), FrostArt.SNOW[1])
	draw_rect(Rect2(-x0 - 3, 1, 3, 7), HEART[1])
	draw_rect(Rect2(-x0 - 2, 3, 1, 3), HEART[0])
	# A glint along its length now and then: one good stroke would split it.
	if int(_t * 2.0) % 3 == 0:
		draw_rect(Rect2(-6 + int(_t * 2.0) % 9, 4, 3, 1), FrostArt.ICE[2])
