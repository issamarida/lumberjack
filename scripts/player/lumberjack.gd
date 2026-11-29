class_name Lumberjack
extends CharacterBody2D
## One of the crew: a tired lumberjack, a trusty axe, a long way home.
## Origin is at the boots.
##
## Each machine drives only its own lumberjack (`is_local`). Everyone else's
## is a puppet that replays its owner's synced state a tenth of a second
## behind, interpolated and then rounded to whole pixels so it never shimmers
## off the grid.
##
## Chop-boost: an airborne chop that meets something falling (the
## "choppable_falling" group) launches him upward. The velocity is replaced,
## not added to, so every boost in a chain is the same height.
##
## Every press of chop is a swing, and none is ever lost: a press during the
## freeze frames of a boost is kept, a press during a swing waits for its
## live part to end (or goes at once if that swing already connected, or is
## only recovering), and talking to someone only happens with both boots on
## the ground. A swing that launched him leaves the next falling thing for
## the next press (and its boost). Each frame the blade is swept along its
## path and checked against each target's path, so nothing slips between two
## frames, and a live swing always beats a falling thing that reaches him in
## the same frame. A boost that landed on his own screen is his to keep.
##
## War spears (ThrownSpear) are struck only in the decisive frames of a
## swing (STRIKE_AIR, STRIKE_GROUND); on the sweet frame (give or take
## PERFECT_WINDOW) it is a PERFECT, which launches him a little higher.
##
## The chop contract, for anything that can be chopped: be in the
## "choppable" group (and "choppable_falling" to launch an airborne chop),
## have chop(by: Lumberjack, facing: int) -> bool, and optionally a
## `chop_radius` (extra reach around it). Something that judges contact for
## itself (a thrown spear only meets the decisive frames of a swing) also has
## meets_blade(by: Lumberjack, blade: Dictionary) -> bool; see _blade().
##
## Wind (the First Frost Pass): a level sets `wind` (px/s, + to the east)
## and `in_wind` on this machine's lumberjack each frame. A gust carries him
## along on top of his own running and jumping, at his back or in his face.
## Holding chop with both boots on the ground plants the axe in the snow:
## then he stays put, whatever blows.
##
## Moving floors that report their own exact motion carry him exactly, pixel
## for pixel (riding spears: carry(point) -> how far that point moved this
## frame, carry_velocity(), supports(point), and local_of()/world_of() so
## puppets in rooms are drawn on the same floor at this machine's own clock).

signal landed(impact: float)
signal hurt(hp: int)
signal fainted
signal chopped(target: Node)
signal boosted(chain: int)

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

## Locked after playtesting Level 1. A full jump is -238 (about 44 px of
## rise); -192 rises about 29 px, two thirds of a jump, from any height.
const BOOST_VELOCITY := -192.0
## Airborne swings recover faster so chains feel responsive.
const AIR_CHOP_TIME := 0.2
## Extra physics frames after an airborne swing in which a falling object
## that drifts into the blade still counts.
const MERCY_FRAMES := 5
## The blade's reach: a point 10 px ahead at chest height, this radius around
## it. The giants' whetstone (Level 6) makes it 50% wider.
const REACH := 17.0
## The chopper alone freezes this many frames on a boost. Nothing else does.
const HITSTOP_FRAMES := 2
## Jump the moment you land on a bounce pad to go this much faster (about
## 40% higher).
const TIMED_BOUNCE := 1.18
## Rising notes (semitones) for each boost in a chain before landing.
const CHAIN_NOTES := [0, 2, 4, 7, 9, 12, 14, 16, 19, 21, 24]
## A press waits at most this long for the swing before it to free up.
const CHOP_QUEUE := 0.32
## The decisive part of a swing, in frames from the press (1 = the press
## frame): only here can the edge strike something that judges its own
## contact (a war spear). The rest of the swing still chops falling things.
const STRIKE_AIR := Vector2i(3, 6)
const STRIKE_GROUND := Vector2i(4, 8)
## The frame the blade sweeps level through the strike zone: a strike whose
## spear passes nearest the edge on this frame (give or take PERFECT_WINDOW
## seconds) is a PERFECT.
const SWEET_AIR := 5
const SWEET_GROUND := 7
const PERFECT_WINDOW := 0.021
## A PERFECT strike launches him this much higher (-206 px/s, about 33 px).
const PERFECT_LIFT := 1.075
## The decisive sweep, relative to the boots (facing right): from over his
## hat to the front of his belt, this far around it. A sharp axe reaches
## further.
const STRIKE_FROM := Vector2(4, -18)
const STRIKE_TO := Vector2(10, -6)
const STRIKE_REACH := 7.0
const SHARP_STRIKE_REACH := 9.0

## Physics layer for the one-way platform on top of every head.
const HEAD_LAYER := 4
const BUBBLE_SPEED := 72.0
const BUBBLE_LINGER := 3.0
## Puppets replay their owner this far in the past (seconds).
const LAG := 0.1

const B_RIGHT := 1
const B_FLOOR := 2
const B_BUBBLE := 4
const B_PAUSED := 8
const B_HIDDEN := 16
const B_BLINK := 32
const B_LIE := 64
const B_SIT := 128
const B_SHAKE := 256
const B_PLANT := 512
## Holding chop this long on the ground in the wind plants the axe.
const PLANT_HOLD := 0.12

## Developer flying (V to toggle; see dev_tools()): no gravity, no walls, no
## harm. Move left/right, jump to rise, down to sink; hold chop to go faster.
const FLY_SPEED := 120.0
const FLY_FAST := 3.0

## The lumberjack this machine drives.
static var local_player: Lumberjack

var peer := 1
var jack := Crew.BARNABY
var is_local := true
var hp := MAX_HP
var facing := 1
var controllable := false
## Every jump is a full one, however short the press (riding a toboggan).
var full_jumps := false
## When set, he walks himself to this x (used for the walk home).
var auto_walk_to := INF
## A teammate carried along as a dandelion seed (rooms only).
var bubbled := false
## This player has their pause menu open (rooms only): still and unhurtable.
var paused := false
## Scripted poses: "lie", "sit", "shake" or "" for normal play.
var pose := ""
## Developer flying is on (see FLY_SPEED).
var fly := false
## The wind on him right now (px/s, + to the east), and whether he stands
## somewhere the wind blows at all (only there does holding chop plant the
## axe). Set each frame by the level, on the local lumberjack only.
var wind := 0.0
var in_wind := false
## His axe is planted in the snow: he holds his ground.
var planted := false
var chain := 0
## How far this puppet moved this frame, for anyone standing on its head.
var frame_motion := Vector2.ZERO
## Where he stood when this frame began (things that sweep a hit along his
## path this frame read it).
var prev_position := Vector2.ZERO
var head: StaticBody2D

## Synced state: written by the owner, read on every other machine.
var ns_pos := Vector2.ZERO
var ns_vel := Vector2.ZERO
var ns_bits := 0
var ns_chop := -1.0
var ns_hp := MAX_HP
var ns_t := 0.0
## The net id of the moving floor he stands on ("" if none) and his boots in
## its own frame, so puppets can be drawn riding it without lag.
var ns_ride := ""
var ns_ride_at := Vector2.ZERO

var _coyote := 0.0
var _buffer := 0.0
var _chop_t := -1.0
var _chop_len := CHOP_TIME
var _chop_queue := 0.0
## Presses seen this frame (kept through the freeze frames of a boost).
var _chop_pressed := false
var _jump_pressed := false
## Frames since the press that started this swing (1 = the press frame),
## and the level clock on that frame.
var _swing_f := 0
var _press_clock := 0.0
## This swing has chopped something: a new press may cut it short.
var _swing_hit := false
var _mercy := 0
var _boosted_swing := false
var _hitstop := 0
var _boost_fx_at := Vector2.ZERO
var _boost_from: Node
var _boost_perfect := false
var _since_boost := 10.0
## Off a moving floor into the air (a hop off a riding spear): its sideways
## speed, which the air keeps him moving at rather than bleeding it away, so
## a hop straight up comes down where it left (until he lands anywhere).
var _carried_vx := 0.0
## Where each nearby choppable was at the end of last frame ({instance id:
## [physics frame, position]}), to sweep its path.
var _seen := {}
## Where his boots were at the end of each of the last few frames.
var _history := PackedVector2Array()
## The moving floor carrying him (a riding spear), if any.
var _carrier: Node2D
var _ride_w := 0.0
var _ride_last := Vector2.ZERO
var _invuln := 0.0
var _knock := 0.0
var _anim_t := 0.0
var _plant_t := 0.0
var _was_floor := true
var _air_vy := 0.0
var _squash := Vector2.ONE
var _on_hanging_log := false
var _riding: Lumberjack
var _bubble_wait := 0.0
var _hidden := false
var _rig: Node2D
var _body: Sprite2D
var _axe: Sprite2D
var _frames := {}
var _snaps: Array = []  # [t, pos, vel, bits, chop, hp]
var _sync: MultiplayerSynchronizer


func _init(owner_peer := 1, crew_member := Crew.BARNABY, local := true) -> void:
	peer = owner_peer
	jack = crew_member
	is_local = local
	collision_layer = 2
	collision_mask = 1 | HEAD_LAYER if local else 0
	floor_snap_length = 4.0
	z_index = 2
	add_to_group("player")
	add_to_group("local_player" if local else "puppet")
	if local:
		local_player = self


func _ready() -> void:
	var shape := RectangleShape2D.new()
	shape.size = Vector2(8, 14)
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = Vector2(0, -7)
	add_child(col)

	var h := Sprites.height(jack)
	_rig = Node2D.new()
	add_child(_rig)
	_axe = Sprite2D.new()
	_axe.texture = Sprites.axe(jack, Run.sharp_axe)
	_axe.centered = false
	_axe.offset = Vector2(-2, -10 if jack != Crew.PIP else -12)
	_axe.position = Vector2(4, -7 if jack != Crew.PIP else -6)
	_rig.add_child(_axe)
	_body = Sprite2D.new()
	_body.centered = false
	_body.offset = Vector2(-7, -h)
	_rig.add_child(_body)
	_frames = Sprites.lumberjack_frames(jack)

	# A one-way ledge on top of his hat, so teammates can stand on him.
	head = StaticBody2D.new()
	head.collision_layer = HEAD_LAYER
	head.collision_mask = 0
	head.position = Vector2(-5, -h)
	head.set_meta("carrier", self)
	var top := Branch.make_collider(10)
	top.disabled = is_local
	head.add_child(top)
	add_child(head)
	add_collision_exception_with(head)

	if Net.online:
		_make_sync()
	ns_pos = global_position
	_animate(0.0)
	Run.changed.connect(_refresh_axe)


func _exit_tree() -> void:
	if local_player == self:
		local_player = null


## Developer tools (flying) are on when running from the editor or a debug
## export, or in any build started with `-- --dev`. Off for players, and off
## when Play.bat runs the game from a clone (`-- --player`).
static func dev_tools() -> bool:
	var args := OS.get_cmdline_user_args()
	return "--dev" in args or (OS.is_debug_build() and not "--player" in args)


func _physics_process(delta: float) -> void:
	if is_local:
		_drive(delta)
		_history.append(global_position)
		if _history.size() > 12:
			_history.remove_at(0)
		_publish()
	else:
		_puppet()
	queue_redraw()


# --- the local lumberjack -------------------------------------------------------

func _drive(delta: float) -> void:
	prev_position = global_position
	if _hitstop > 0:
		# A beat of stillness sells the hit. Only this lumberjack stops, and
		# a press in the meantime is kept for the moment it ends.
		_read_presses()
		_track_choppables()
		_hitstop -= 1
		if _hitstop == 0:
			_boost_burst()
		return
	if bubbled:
		_drift(delta)
		_animate(delta)
		return
	if dev_tools() and Input.is_action_just_pressed("dev_fly"):
		set_fly(not fly)
	if fly:
		_fly(delta)
		return
	_read_presses()
	_since_boost += delta
	var on_floor := is_on_floor()
	var can_move := controllable and not paused and _knock <= 0.0 and pose == ""
	var input_x := Input.get_axis("move_left", "move_right") if can_move else 0.0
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
	var acting := controllable and not paused and pose == ""
	if _jump_pressed:
		_jump_pressed = false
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
	if acting and Input.is_action_just_released("jump") and velocity.y < 0.0 and _since_boost > 0.25 and not full_jumps:
		velocity.y *= JUMP_CUT

	# In the wind, holding chop on the ground plants the axe: he holds still.
	var holding := acting and in_wind and on_floor and velocity.y >= 0.0 and Input.is_action_pressed("chop")
	_plant_t = _plant_t + delta if holding else 0.0
	var was_planted := planted
	planted = _plant_t >= PLANT_HOLD
	if planted:
		input_x = 0.0
		velocity.x = 0.0
		if not was_planted:
			Audio.play("plant", -4.0)
			Fx.burst(get_parent(), global_position + Vector2(facing * 9, -1), "dot", 5, 0.5, ["ffffff", "dfe8f4", "b8c8e8"], {
				"dir": Vector2(facing, -1.0), "spread": 50.0, "speed": Vector2(20, 50), "gravity": Vector2(0, 220)})

	var accel := ACCEL if on_floor else AIR_ACCEL
	if absf(input_x) < 0.01:
		accel = FRICTION if on_floor else AIR_ACCEL * 0.5
	if on_floor:
		_carried_vx = 0.0
	velocity.x = move_toward(velocity.x, input_x * RUN_SPEED + _carried_vx, accel * delta)
	if absf(input_x) > 0.01 and _knock <= 0.0:
		facing = 1 if input_x > 0.0 else -1

	_swing(on_floor, delta)

	# Riding on a teammate's head: move with them.
	if _riding and is_instance_valid(_riding):
		global_position += _riding.frame_motion
	_riding = null
	# Riding a moving floor that reports its own motion (a riding spear):
	# first move exactly as the point under his boots moved, then walk.
	var carried := _carrier if _carrier and is_instance_valid(_carrier) and _was_floor else null
	if carried:
		_ride(carried, carried.call("carry", global_position))

	var vy_before := velocity.y
	# The wind carries him on top of his own motion (never while planted).
	var push := 0.0 if planted or not in_wind else wind
	var vx_own := velocity.x
	velocity.x += push
	move_and_slide()
	if push != 0.0:
		velocity.x = 0.0 if is_on_wall() and signf(vx_own) != signf(push) else vx_own

	if is_on_floor():
		var just_landed := not _was_floor
		if just_landed:
			_land(maxf(_air_vy, vy_before))
		_air_vy = 0.0
		_notify_floor(just_landed)
	else:
		_carrier = null
	if carried and _carrier != carried and not is_on_floor():
		# Off the end or jumped: keep the floor's sideways speed (never its
		# rise or fall, so a jump off it is always a full jump).
		_carried_vx = (carried.call("carry_velocity") as Vector2).x
		velocity.x += _carried_vx
	_was_floor = is_on_floor()
	_animate(delta)


## Notes this frame's presses; they are kept until they can be used (through
## the freeze frames of a boost, or until the swing before frees up).
func _read_presses() -> void:
	if not controllable or paused or pose != "":
		return
	if Input.is_action_just_pressed("jump"):
		_jump_pressed = true
	if Input.is_action_just_pressed("chop"):
		# Talking needs both boots on the ground: in the air it is a swing.
		if not (_hitstop == 0 and is_on_floor() and _try_interact()):
			_chop_pressed = true


## Starts a waiting press as soon as the swing before allows, runs the swing
## and the mercy frames after it, and keeps track of what is in reach.
func _swing(on_floor: bool, delta: float) -> void:
	_chop_queue -= delta
	if _chop_pressed:
		_chop_pressed = false
		_chop_queue = CHOP_QUEUE
	if _chop_queue > 0.0 and _swing_free():
		_chop_queue = 0.0
		_start_chop(on_floor)
	if _chop_t >= 0.0:
		_chop_t += delta
		_swing_f += 1
		var airborne := _chop_len < CHOP_TIME
		if _falls_live(_swing_f):
			_chop_hit(false)
		if _swing_f >= _swing_len():
			_chop_t = -1.0
			if airborne and not _boosted_swing:
				_mercy = MERCY_FRAMES
	elif _mercy > 0:
		_mercy -= 1
		if not is_on_floor():
			_chop_hit(true)
	_track_choppables()


func _start_chop(on_floor: bool) -> void:
	_chop_t = 0.0
	_swing_f = 0
	_chop_len = CHOP_TIME if on_floor else AIR_CHOP_TIME
	_boosted_swing = false
	_swing_hit = false
	_mercy = 0
	_press_clock = Level.current.clock if Level.current else 0.0
	Audio.play("swish", -3.0)


## Frames in this swing.
func _swing_len() -> int:
	return roundi(_chop_len * Engine.physics_ticks_per_second)


## Swing frame `f` chops falling things: an airborne swing from its second
## frame to its last; a grounded one through its sweep and follow-through.
## (The levels' chains are tuned to these: a boost a frame after the press.)
func _falls_live(f: int) -> bool:
	if _chop_len >= CHOP_TIME:
		return f >= 3 and f <= 12
	return f >= 2 and f <= _swing_len()


## True when a new press may start a swing now: none is running, the one
## running already chopped something, or it is only recovering.
func _swing_free() -> bool:
	if _chop_t < 0.0 or _swing_hit:
		return true
	return _chop_len >= CHOP_TIME and _swing_f >= 12


## Talk instead of swinging when someone nearby has something to say.
func _try_interact() -> bool:
	for node in get_tree().get_nodes_in_group("interactable"):
		if node.call("can_interact", self):
			node.call("interact", self)
			return true
	return false


## Where the blade reaches for falling things, with his boots at `at`.
func _reach_point(at: Vector2) -> Vector2:
	return at + Vector2(facing * 10, -13)


## The blade this frame, from where he stands to where he is heading by the
## end of it. Things that judge contact for themselves get this:
##   reach_from, reach_to   the reach point at both ends of the frame
##   radius                 reach around it (wider with a sharp axe)
##   pos, move              his boots now, and this frame's motion
##   facing                 1 or -1
##   strike                 true in the decisive frames of the swing
##   strike_a, strike_b     the decisive sweep, relative to the boots (a
##                          segment from over his hat to his belt, in front)
##   strike_r               reach around that sweep
##   sweet_at               the clock time of the swing's sweet frame
##   air                    airborne
##   track, track_t0        his boots frame by frame around now (the last
##                          few frames, then on as he will fall or rise),
##                          the first at clock track_t0 (to time a PERFECT)
func _blade(falling_only: bool) -> Dictionary:
	var dt := get_physics_process_delta_time()
	var ground_swing := _chop_len >= CHOP_TIME
	var frames := STRIKE_GROUND if ground_swing else STRIKE_AIR
	var sweet := SWEET_GROUND if ground_swing else SWEET_AIR
	var move := velocity * dt
	var air := not is_on_floor()
	var now := Level.current.clock if Level.current else 0.0
	var track := PackedVector2Array()
	if not _history.is_empty() and _history[-1].distance_to(global_position) < 0.01:
		track = _history.duplicate()
	else:
		track.append(global_position)
	var track_t0 := now - dt * track.size()
	var p := global_position
	var v := velocity
	for i in 10:
		p += v * dt
		track.append(p)
		if air:
			v.y = minf(v.y + GRAVITY * (1.2 if v.y > 0.0 else 1.0) * dt, MAX_FALL)
	return {
		"reach_from": _reach_point(global_position),
		"reach_to": _reach_point(global_position + move),
		"radius": REACH * (1.5 if Run.sharp_axe else 1.0),
		"pos": global_position,
		"move": move,
		"facing": facing,
		"strike": not falling_only and _chop_t >= 0.0 and _swing_f >= frames.x and _swing_f <= frames.y,
		"strike_a": Vector2(STRIKE_FROM.x * facing, STRIKE_FROM.y),
		"strike_b": Vector2(STRIKE_TO.x * facing, STRIKE_TO.y),
		"strike_r": SHARP_STRIKE_REACH if Run.sharp_axe else STRIKE_REACH,
		"sweet_at": _press_clock + (sweet - 1) * dt,
		"air": air,
		"track": track,
		"track_t0": track_t0,
	}


func _chop_hit(falling_only: bool) -> void:
	var blade := _blade(falling_only)
	var airborne: bool = blade["air"]
	for node in get_tree().get_nodes_in_group("choppable"):
		var falling := node.is_in_group("choppable_falling")
		if falling_only and not falling:
			continue
		var n2 := node as Node2D
		if n2 == null:
			continue
		# A swing that already launched him is spent for falling things: the
		# next one in a chain waits for the next press (and its boost).
		if falling and _boosted_swing:
			continue
		var judges := node.has_method("meets_blade")
		var met: bool = node.call("meets_blade", self, blade) if judges else _reaches(n2, blade)
		if not met or not node.call("chop", self, facing):
			continue
		_swing_hit = true
		chopped.emit(node)
		if not judges:
			Audio.play("tok")
		if airborne and falling and not _boosted_swing:
			_boost(node, bool(node.get("perfect")) if "perfect" in node else false)


## The plain contact test: the target's path this frame against the reach
## point's path, as one relative segment, so a fast pass between two frames
## still counts.
func _reaches(n: Node2D, blade: Dictionary) -> bool:
	var r: float = float(blade["radius"]) + (float(n.get("chop_radius")) if "chop_radius" in n else 0.0)
	var now := n.global_position
	var before := now
	var rec: Array = _seen.get(n.get_instance_id(), [])
	if rec.size() == 2 and int(rec[0]) == Engine.get_physics_frames() - 1:
		before = rec[1]
	var a := before - (blade["reach_from"] as Vector2)
	var b := now - (blade["reach_to"] as Vector2)
	return Geometry2D.get_closest_point_to_segment(Vector2.ZERO, a, b).length() < r


## Remembers where everything choppable nearby is this frame.
func _track_choppables() -> void:
	var frame := Engine.get_physics_frames()
	if _seen.size() > 96:
		_seen.clear()
	for node in get_tree().get_nodes_in_group("choppable"):
		var n2 := node as Node2D
		if n2 and n2.global_position.distance_squared_to(global_position) < 160.0 * 160.0:
			_seen[n2.get_instance_id()] = [frame, n2.global_position]


## True if his swing chops `node` this frame. Anything about to hurt him
## asks first (it moves before he does), so a live swing wins a tie.
func blade_covers(node: Node2D) -> bool:
	if not is_local or fly or bubbled or _hitstop > 0:
		return false
	var live := (_chop_t >= 0.0 and _falls_live(_swing_f + 1)) or (_mercy > 0 and not is_on_floor())
	if not live or (_mercy > 0 and not node.is_in_group("choppable_falling")):
		return false
	if _boosted_swing and node.is_in_group("choppable_falling"):
		return false
	return _reaches(node, _blade(true))


func _boost(from: Node, perfect := false) -> void:
	_boosted_swing = true
	velocity.y = BOOST_VELOCITY * (PERFECT_LIFT if perfect else 1.0)
	_coyote = 0.0
	_buffer = 0.0
	_air_vy = 0.0
	_mercy = 0
	chain += 1
	_hitstop = HITSTOP_FRAMES
	_boost_from = from
	_boost_perfect = perfect
	_since_boost = 0.0
	_boost_fx_at = (from as Node2D).global_position if from is Node2D else global_position
	_squash = Vector2(0.75, 1.25) if not perfect else Vector2(0.7, 1.3)
	Audio.play_note("boost", CHAIN_NOTES[mini(chain - 1, CHAIN_NOTES.size() - 1)], -2.0)
	if perfect:
		Audio.play("perfect", -3.0, 0.0)
		Run.add(jack, "perfects")
	Run.add(jack, "boosts")
	Run.best(jack, "chain", chain)
	boosted.emit(chain)


func _boost_burst() -> void:
	var parent := get_parent()
	# Wood chips and leaves off a falling thing; a spear throws its own sparks.
	var own := is_instance_valid(_boost_from) and _boost_from.has_method("meets_blade")
	if not own:
		Fx.chips(parent, _boost_fx_at, Vector2(3, 2))
		Fx.leaf_burst(parent, _boost_fx_at, 4)
	if _boost_perfect:
		var at := global_position + Vector2(facing * 6, -10)
		Fx.burst(parent, at, "plus", 10, 0.6, ["ffffff", "fff2b0", "ffd76a", "ffb050"], {"spread": 180.0, "speed": Vector2(30, 70), "gravity": Vector2(0, 40), "damping": Vector2(40, 80)})
		Fx.burst(parent, at, "dot", 12, 0.45, ["ffffff", "ffd76a"], {"dir": Vector2(facing, -0.6), "spread": 70.0, "speed": Vector2(60, 130), "gravity": Vector2(0, 260)})
	if chain >= 2 or _boost_perfect:
		ChainPop.show_over(self, chain, _boost_perfect)


## Moves him with the floor under his boots: up and down exactly, sideways
## unless a wall is in the way (the floor slides out from under him then).
func _ride(floor_node: Node2D, d: Vector2) -> void:
	if d.y != 0.0:
		global_position.y += d.y
	if d.x != 0.0:
		add_collision_exception_with(floor_node)
		move_and_collide(Vector2(d.x, 0.0))
		remove_collision_exception_with(floor_node)


## A bounce pad launched him. Jumping just as he lands on it (a well-timed
## bounce) sends him higher still.
func bounce(v: float) -> void:
	if bubbled:
		return
	var timed := is_local and (_buffer > 0.0 or (controllable and Input.is_action_pressed("jump") and Input.is_action_just_pressed("jump")))
	velocity.y = v * (TIMED_BOUNCE if timed else 1.0)
	_buffer = 0.0
	_coyote = 0.0
	_squash = Vector2(0.65, 1.35) if timed else Vector2(0.7, 1.3)
	if timed:
		Fx.sparkle(get_parent(), global_position + Vector2(0, -2))


## Developer tool: turns flying on or off for this lumberjack.
func set_fly(on: bool) -> void:
	fly = on
	collision_mask = 0 if on else (1 | HEAD_LAYER)
	velocity = Vector2.ZERO
	_air_vy = 0.0
	Audio.play("seed" if on else "land", -6.0)
	Fx.puff(get_parent(), global_position + Vector2(0, -8), 6)


func _fly(delta: float) -> void:
	var dir := Vector2.ZERO
	if not paused:
		dir = Vector2(Input.get_axis("move_left", "move_right"), Input.get_axis("jump", "move_down"))
	var boost := FLY_FAST if Input.is_action_pressed("chop") else 1.0
	velocity = dir * FLY_SPEED * boost
	global_position += velocity * delta
	if absf(dir.x) > 0.01:
		facing = 1 if dir.x > 0.0 else -1
	_invuln = 0.0
	_animate(delta)


func can_be_hit() -> bool:
	return not fly and is_local and controllable and _invuln <= 0.0 and not bubbled and not paused and pose == ""


func take_hit(from_dir: float) -> void:
	if not can_be_hit():
		return
	hp -= 1
	_invuln = INVULN
	_knock = 0.25
	_carried_vx = 0.0
	velocity = Vector2(from_dir * 130.0, -170.0)
	Audio.play("hurt")
	hurt.emit(hp)
	if hp <= 0:
		fainted.emit()


## A fall out of the level: one heart gone, no knockback. True if that was
## the last one (he faints, as from any other hurt).
func lose_heart() -> bool:
	if fly or bubbled or not is_local:
		return false
	hp = maxi(hp - 1, 0)
	velocity = Vector2.ZERO
	Audio.play("hurt")
	hurt.emit(hp)
	if hp <= 0:
		fainted.emit()
		return true
	return false


func respawn(at: Vector2, refill: bool) -> void:
	global_position = at + Vector2(0, -6)
	velocity = Vector2.ZERO
	planted = false
	_plant_t = 0.0
	# Whatever was blowing where he was is not blowing here.
	wind = 0.0
	in_wind = false
	_knock = 0.0
	_carried_vx = 0.0
	_chop_t = -1.0
	_chop_queue = 0.0
	_chop_pressed = false
	_mercy = 0
	_carrier = null
	_history.clear()
	_air_vy = 0.0
	_invuln = 1.0
	chain = 0
	if bubbled:
		_set_bubbled(false)
	if refill:
		hp = MAX_HP
	hurt.emit(hp)
	_snaps.clear()


## The moving floor he stands on right now (a riding spear, a sled), or null.
func riding_on() -> Node2D:
	return _carrier if _carrier and is_instance_valid(_carrier) and _was_floor else null


## Throws him off whatever he stands on with velocity `v` (off the nose of
## a sled into the snow): he leaves the floor this frame, carried by nothing.
func fling(v: Vector2) -> void:
	velocity = v
	# (A throw, not a jump: letting go of jump does not cut it short.)
	_since_boost = 0.0
	_carrier = null
	_was_floor = false
	global_position.y -= 2.0


## Puts him straight onto a moving floor at `at` (back on the sled after a
## tumble): he stands there and rides it from this frame on.
func seat_on(carrier: Node2D, at: Vector2) -> void:
	global_position = at
	velocity = Vector2.ZERO
	_carrier = carrier
	_was_floor = true
	_air_vy = 0.0
	_knock = 0.0
	chain = 0
	_history.clear()


## Still blinking from the last hurt (nothing can hurt him yet).
func is_invulnerable() -> bool:
	return _invuln > 0.0


## Fades him into the cabin doorway.
func go_inside() -> void:
	var tw := create_tween()
	tw.tween_property(_rig, "modulate:a", 0.0, 0.6).set_delay(0.2)
	tw.tween_callback(func() -> void: _hidden = true)


func set_hidden(on: bool) -> void:
	_hidden = on
	_rig.modulate.a = 0.0 if on else 1.0


func _land(impact: float) -> void:
	if chain > 0:
		chain = 0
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
	# Snapped down onto the floor without sliding into it, nothing reports it:
	# still on the same moving floor if his boots are still on it.
	var kept: Node2D = _carrier if _carrier and is_instance_valid(_carrier) and _carrier.call("supports", global_position) else null
	_carrier = null
	var floors := 0
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		var other := c.get_collider()
		if other == null or seen.has(other) or c.get_normal().y > -0.5:
			continue
		seen[other] = true
		floors += 1
		if other is StaticBody2D and (other as Node).has_meta("carrier"):
			_riding = (other as Node).get_meta("carrier")
			continue
		if other.has_method("carry"):
			_carrier = other as Node2D
		_on_hanging_log = _on_hanging_log or other is MovingBranch
		if other.has_method("on_stood"):
			other.call("on_stood", self, just_landed)
	if floors == 0 and kept:
		_carrier = kept


# --- bubbles (rooms only) -------------------------------------------------------

## Lethal damage, a fall, or straying too far behind: float to the crew as a
## glowing dandelion seed. A teammate's touch pops it (or it pops by itself
## three seconds after reaching one); after a faint he lands at full health.
func become_bubble() -> void:
	if bubbled:
		return
	_set_bubbled(true)
	_bubble_wait = 0.0
	velocity = Vector2.ZERO
	_chop_t = -1.0
	_carrier = null
	chain = 0
	Audio.play("seed", -2.0)
	Run.add(jack, "bubbles")


func _set_bubbled(on: bool) -> void:
	bubbled = on
	collision_mask = 0 if on else (1 | HEAD_LAYER)
	_rig.visible = not on


func _drift(delta: float) -> void:
	var target := _nearest_teammate()
	_anim_t += delta
	if target == null:
		global_position.y -= 4.0 * delta
		return
	var goal := target.global_position + Vector2(0, -30)
	var to := goal - global_position
	var step := minf(BUBBLE_SPEED * delta * (1.0 if to.length() > 40.0 else 0.6), to.length())
	if to.length() > 0.5:
		global_position += to.normalized() * step
	global_position.y += sin(_anim_t * 3.0) * 0.15
	if to.length() < 24.0:
		_bubble_wait += delta
	for mate in get_tree().get_nodes_in_group("puppet"):
		var m := mate as Lumberjack
		if m and not m.bubbled and m.visible and (m.global_position + Vector2(0, -8)).distance_to(global_position) < 13.0:
			_bubble_wait = BUBBLE_LINGER
	if _bubble_wait >= BUBBLE_LINGER:
		pop()


func pop() -> void:
	if not bubbled:
		return
	_set_bubbled(false)
	# A seed that fainted lands with full hearts; one that only fell or
	# straggled keeps what it had (a fall already cost its heart).
	if hp <= 0:
		hp = MAX_HP
	_invuln = 1.0
	velocity = Vector2(0, -150)
	_was_floor = false
	hurt.emit(hp)
	Fx.seed_pop(get_parent(), global_position + Vector2(0, -8), Crew.color_of(jack))
	Audio.play("pop")


func _nearest_teammate() -> Lumberjack:
	var best: Lumberjack
	var best_d := INF
	for mate in get_tree().get_nodes_in_group("puppet"):
		var m := mate as Lumberjack
		if m == null or m.bubbled or not m.visible:
			continue
		var d := m.global_position.distance_squared_to(global_position)
		if d < best_d:
			best_d = d
			best = m
	return best


# --- network sync -------------------------------------------------------------

func _make_sync() -> void:
	var cfg := SceneReplicationConfig.new()
	for prop: String in ["ns_pos", "ns_vel", "ns_bits", "ns_chop", "ns_hp", "ns_t", "ns_ride", "ns_ride_at"]:
		var path := NodePath(".:" + prop)
		cfg.add_property(path)
		cfg.property_set_spawn(path, false)
		cfg.property_set_replication_mode(path, SceneReplicationConfig.REPLICATION_MODE_ALWAYS)
	_sync = MultiplayerSynchronizer.new()
	_sync.name = "Sync"
	_sync.replication_config = cfg
	_sync.root_path = NodePath("..")
	_sync.replication_interval = 0.0
	var since := Net.roster_version
	_sync.add_visibility_filter(func(p: int) -> bool: return Net.can_sync_to(p, since))
	_sync.synchronized.connect(_on_synced)
	add_child(_sync)
	set_multiplayer_authority(peer, true)


func _publish() -> void:
	ns_pos = global_position
	ns_vel = velocity
	ns_chop = _chop_t / _chop_len * CHOP_TIME if _chop_t >= 0.0 else -1.0
	ns_hp = hp
	ns_t = Net.clock()
	var bits := 0
	if facing > 0: bits |= B_RIGHT
	if is_on_floor(): bits |= B_FLOOR
	if bubbled: bits |= B_BUBBLE
	if paused: bits |= B_PAUSED
	if planted: bits |= B_PLANT
	if _hidden: bits |= B_HIDDEN
	if _rig.visible == false and not bubbled: bits |= B_BLINK
	match pose:
		"lie": bits |= B_LIE
		"sit": bits |= B_SIT
		"shake": bits |= B_SHAKE
	ns_bits = bits
	ns_ride = ""
	if _carrier and is_instance_valid(_carrier) and is_on_floor() and Level.current:
		var id: Variant = Level.current.id_of(_carrier)
		if typeof(id) == TYPE_STRING:
			ns_ride = id
			ns_ride_at = _carrier.call("local_of", global_position)


func _on_synced() -> void:
	if _snaps.size() > 0 and ns_t <= float(_snaps[-1][0]):
		return
	_snaps.append([ns_t, ns_pos, ns_vel, ns_bits, ns_chop, ns_hp, ns_ride, ns_ride_at])
	if _snaps.size() > 30:
		_snaps.pop_front()


## Puppets: replay the owner LAG seconds ago, then snap to the pixel grid.
func _puppet() -> void:
	var before := global_position
	if _snaps.is_empty():
		return
	var t := Net.clock() - LAG
	while _snaps.size() > 2 and float(_snaps[1][0]) <= t:
		_snaps.pop_front()
	var a: Array = _snaps[0]
	var pos: Vector2 = a[1]
	if _snaps.size() > 1:
		var b: Array = _snaps[1]
		var span := float(b[0]) - float(a[0])
		var k := clampf((t - float(a[0])) / span, 0.0, 1.0) if span > 0.0 else 1.0
		pos = (a[1] as Vector2).lerp(b[1], k) if (b[1] as Vector2).distance_to(a[1]) < 48.0 else (b[1] if k > 0.5 else a[1])
		if k >= 1.0:
			a = b
	elif t > float(a[0]):
		pos += (a[2] as Vector2) * minf(t - float(a[0]), 0.1)
	global_position = _riding_pos(a, pos).round()
	frame_motion = global_position - before
	velocity = a[2]
	var bits: int = a[3]
	facing = 1 if bits & B_RIGHT else -1
	paused = bits & B_PAUSED != 0
	planted = bits & B_PLANT != 0
	_hidden = bits & B_HIDDEN != 0
	pose = "lie" if bits & B_LIE else ("sit" if bits & B_SIT else ("shake" if bits & B_SHAKE else ""))
	hp = a[5]
	_chop_t = a[4]
	_chop_len = CHOP_TIME
	if (bits & B_BUBBLE != 0) != bubbled:
		_set_bubbled(bits & B_BUBBLE != 0)
	(head.get_child(0) as CollisionShape2D).disabled = bubbled or _hidden or pose != ""
	_animate_puppet(bits)


## A puppet standing on a moving floor (a riding spear) is drawn on it as it
## is on this screen now, not where it was a tenth of a second ago (the floor
## runs on the shared clock, so it is in the same place everywhere). It eases
## in and out of the lagged replay as its owner boards and leaves.
func _riding_pos(snap: Array, lagged: Vector2) -> Vector2:
	var dt := get_physics_process_delta_time()
	var on: Variant = null
	if snap.size() > 7 and str(snap[6]) != "" and Level.current:
		on = Level.current.entities.get(str(snap[6]))
	if on != null and is_instance_valid(on) and (on as Node).has_method("world_of"):
		_ride_last = (on as Node).call("world_of", snap[7])
		_ride_w = minf(_ride_w + dt / 0.12, 1.0)
	else:
		_ride_w = maxf(_ride_w - dt / 0.12, 0.0)
	return lagged.lerp(_ride_last, _ride_w) if _ride_w > 0.0 else lagged


func _animate_puppet(bits: int) -> void:
	_anim_t += get_physics_process_delta_time()
	_draw_frame(bits & B_FLOOR != 0, get_physics_process_delta_time())
	_rig.visible = not bubbled and bits & B_BLINK == 0
	_rig.modulate.a = 0.0 if _hidden else 1.0


# --- drawing ------------------------------------------------------------------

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
	_draw_frame(is_on_floor() or delta == 0.0, delta)
	_rig.visible = not bubbled and (_invuln <= 0.0 or int(_invuln * 14.0) % 2 == 0)


func _draw_frame(on_floor: bool, delta: float) -> void:
	var frame := "idle0"
	var axe_rot := AXE_REST
	if on_floor:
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
		axe_rot = _chop_angle(_chop_t * (CHOP_TIME / _chop_len) if is_local else _chop_t)
	elif planted and on_floor:
		# Axe driven into the snow in front, leaning on the haft.
		frame = "idle1"
		axe_rot = 2.15
	_body.texture = _frames[frame]
	_axe.rotation = axe_rot
	_axe.z_index = 1 if _chop_t >= 0.0 or planted else -1
	_squash = _squash.lerp(Vector2.ONE, 1.0 - exp(-delta * 14.0))
	_rig.scale = Vector2(facing * _squash.x, _squash.y)
	_rig.rotation = 0.0
	_rig.position = Vector2.ZERO
	if planted and on_floor and _chop_t < 0.0:
		# Braced against it: a pixel lower, his weight on the axe.
		_rig.position = Vector2(0, 1)
	match pose:
		"lie":
			_body.texture = _frames["idle0"]
			_rig.rotation = -PI / 2.0 * facing
			_rig.position = Vector2(-5 * facing, -4)
			_axe.rotation = 0.6
		"sit":
			_body.texture = _frames["fall"]
			_rig.scale = Vector2(facing, 0.8)
			_axe.rotation = 0.9
		"shake":
			_body.texture = _frames["idle1"]
			_rig.position.x = 1.0 if int(_anim_t * 18.0) % 2 == 0 else -1.0
			if int(_anim_t * 10.0) % 6 == 0 and delta > 0.0:
				Fx.drip(get_parent(), global_position + Vector2(randf_range(-5, 5), -10))


func _draw() -> void:
	if fly and is_local:
		PixelFont.draw(self, "FLY", Vector2(-5, -Sprites.height(jack) - 8), Color("9fe8ff"), 1, Color("2b1a17"))
	if bubbled:
		_draw_seed()
	elif paused and not _hidden:
		var c := Crew.color_of(jack)
		var y := -Sprites.height(jack) - 7
		draw_rect(Rect2(-3, y - 1, 7, 7), Color("2b1a17"))
		draw_rect(Rect2(-2, y, 2, 5), c)
		draw_rect(Rect2(1, y, 2, 5), c)


## A dandelion seed: a soft fluff of pixels around a tiny portrait.
func _draw_seed() -> void:
	var c := Crew.color_of(jack)
	var spin := _anim_t * 1.5
	for i in 14:
		var a := spin + i * TAU / 14.0
		var tip := (Vector2(cos(a), sin(a)) * 10.0).round()
		draw_rect(Rect2(tip, Vector2.ONE), Color(1, 1, 1, 0.85))
		draw_rect(Rect2((tip * 0.7).round(), Vector2.ONE), Color(1, 0.97, 0.88, 0.5))
	draw_texture(Sprites.glow(12, c), Vector2(-12, -12), Color(1, 1, 1, 0.8))
	var face := Sprites.portrait(jack)
	draw_texture(face, -(face.get_size() / 2.0).floor())
	draw_rect(Rect2(0, 9, 1, 6), Color(1, 1, 1, 0.7))


func _refresh_axe() -> void:
	if _axe:
		_axe.texture = Sprites.axe(jack, Run.sharp_axe)
