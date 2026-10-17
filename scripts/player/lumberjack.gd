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

## Developer flying (debug builds only, V to toggle): no gravity, no walls,
## no harm. Move left/right, jump to rise, down to sink; hold chop to go faster.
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
var chain := 0
## How far this puppet moved this frame, for anyone standing on its head.
var frame_motion := Vector2.ZERO
var head: StaticBody2D

## Synced state: written by the owner, read on every other machine.
var ns_pos := Vector2.ZERO
var ns_vel := Vector2.ZERO
var ns_bits := 0
var ns_chop := -1.0
var ns_hp := MAX_HP
var ns_t := 0.0

var _coyote := 0.0
var _buffer := 0.0
var _chop_t := -1.0
var _chop_len := CHOP_TIME
var _chop_buffer := 0.0
var _mercy := 0
var _boosted_swing := false
var _hitstop := 0
var _boost_fx_at := Vector2.ZERO
var _boost_from: Node
var _boost_time := -10.0
var _pre_boost_vy := 0.0
var _invuln := 0.0
var _knock := 0.0
var _anim_t := 0.0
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


func _physics_process(delta: float) -> void:
	if is_local:
		_drive(delta)
		_publish()
	else:
		_puppet()
	queue_redraw()


# --- the local lumberjack -------------------------------------------------------

func _drive(delta: float) -> void:
	if _hitstop > 0:
		# A beat of stillness sells the hit. Only this lumberjack stops.
		_hitstop -= 1
		if _hitstop == 0:
			_boost_burst()
		return
	if bubbled:
		_drift(delta)
		_animate(delta)
		return
	if OS.is_debug_build() and Input.is_action_just_pressed("dev_fly"):
		set_fly(not fly)
	if fly:
		_fly(delta)
		return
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
	if acting and Input.is_action_just_pressed("jump"):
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
	if acting and Input.is_action_just_released("jump") and velocity.y < 0.0 and Time.get_ticks_msec() / 1000.0 - _boost_time > 0.25:
		velocity.y *= JUMP_CUT

	var accel := ACCEL if on_floor else AIR_ACCEL
	if absf(input_x) < 0.01:
		accel = FRICTION if on_floor else AIR_ACCEL * 0.5
	velocity.x = move_toward(velocity.x, input_x * RUN_SPEED, accel * delta)
	if absf(input_x) > 0.01 and _knock <= 0.0:
		facing = 1 if input_x > 0.0 else -1

	_chop_buffer -= delta
	if acting and Input.is_action_just_pressed("chop"):
		if not _try_interact():
			_chop_buffer = 0.12
	if _chop_buffer > 0.0 and _chop_t < 0.0:
		_chop_buffer = 0.0
		_start_chop(on_floor)
	if _chop_t >= 0.0:
		_chop_t += delta
		var airborne := _chop_len < CHOP_TIME
		if _chop_t >= (0.02 if airborne else 0.04) and _chop_t <= (_chop_len if airborne else 0.2):
			_chop_hit(false)
		if _chop_t >= _chop_len:
			_chop_t = -1.0
			if airborne and not _boosted_swing:
				_mercy = MERCY_FRAMES
	elif _mercy > 0:
		_mercy -= 1
		if not is_on_floor():
			_chop_hit(true)

	# Riding on a teammate's head: move with them.
	if _riding and is_instance_valid(_riding):
		global_position += _riding.frame_motion
	_riding = null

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


func _start_chop(on_floor: bool) -> void:
	_chop_t = 0.0
	_chop_len = CHOP_TIME if on_floor else AIR_CHOP_TIME
	_boosted_swing = false
	_mercy = 0
	Audio.play("swish", -3.0)


## Talk instead of swinging when someone nearby has something to say.
func _try_interact() -> bool:
	for node in get_tree().get_nodes_in_group("interactable"):
		if node.call("can_interact", self):
			node.call("interact", self)
			return true
	return false


func _chop_hit(falling_only: bool) -> void:
	var reach := global_position + Vector2(facing * 10, -13)
	var radius := REACH * (1.5 if Run.sharp_axe else 1.0)
	var airborne := not is_on_floor()
	for node in get_tree().get_nodes_in_group("choppable"):
		var falling := node.is_in_group("choppable_falling")
		if falling_only and not falling:
			continue
		var n2 := node as Node2D
		if n2 == null or n2.global_position.distance_to(reach) >= radius + float(node.get("chop_radius") if "chop_radius" in node else 0.0):
			continue
		if not node.call("chop", self, facing):
			continue
		chopped.emit(node)
		Audio.play("tok")
		if airborne and falling and not _boosted_swing:
			_boost(node)


func _boost(from: Node) -> void:
	_boosted_swing = true
	_pre_boost_vy = velocity.y
	velocity.y = BOOST_VELOCITY
	_coyote = 0.0
	_buffer = 0.0
	_air_vy = 0.0
	_mercy = 0
	chain += 1
	_hitstop = HITSTOP_FRAMES
	_boost_from = from
	_boost_time = Time.get_ticks_msec() / 1000.0
	_boost_fx_at = (from as Node2D).global_position if from is Node2D else global_position
	_squash = Vector2(0.75, 1.25)
	Audio.play_note("boost", CHAIN_NOTES[mini(chain - 1, CHAIN_NOTES.size() - 1)], -2.0)
	Run.add(jack, "boosts")
	Run.best(jack, "chain", chain)
	boosted.emit(chain)


## The host gave that falling object to someone else first: take the boost back.
func undo_boost(from: Node) -> void:
	if from != _boost_from or Time.get_ticks_msec() / 1000.0 - _boost_time > 0.6:
		return
	_boost_from = null
	if not is_on_floor():
		velocity.y = maxf(velocity.y, _pre_boost_vy)
	chain = maxi(chain - 1, 0)


func _boost_burst() -> void:
	var parent := get_parent()
	Fx.chips(parent, _boost_fx_at, Vector2(3, 2))
	Fx.leaf_burst(parent, _boost_fx_at, 4)
	if chain >= 2:
		ChainPop.show_over(self, chain)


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
	chain = 0
	if bubbled:
		_set_bubbled(false)
	if refill:
		hp = MAX_HP
	hurt.emit(hp)
	_snaps.clear()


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
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		var other := c.get_collider()
		if other == null or seen.has(other) or c.get_normal().y > -0.5:
			continue
		seen[other] = true
		if other is StaticBody2D and (other as Node).has_meta("carrier"):
			_riding = (other as Node).get_meta("carrier")
			continue
		_on_hanging_log = _on_hanging_log or other is MovingBranch
		if other.has_method("on_stood"):
			other.call("on_stood", self, just_landed)


# --- bubbles (rooms only) -------------------------------------------------------

## Lethal damage, a fall, or straying too far behind: float to the crew as a
## glowing dandelion seed. A teammate's touch pops it (or it pops by itself
## three seconds after reaching one) and he lands at full health.
func become_bubble() -> void:
	if bubbled:
		return
	_set_bubbled(true)
	_bubble_wait = 0.0
	velocity = Vector2.ZERO
	_chop_t = -1.0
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
	for prop: String in ["ns_pos", "ns_vel", "ns_bits", "ns_chop", "ns_hp", "ns_t"]:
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
	if _hidden: bits |= B_HIDDEN
	if _rig.visible == false and not bubbled: bits |= B_BLINK
	match pose:
		"lie": bits |= B_LIE
		"sit": bits |= B_SIT
		"shake": bits |= B_SHAKE
	ns_bits = bits


func _on_synced() -> void:
	if _snaps.size() > 0 and ns_t <= float(_snaps[-1][0]):
		return
	_snaps.append([ns_t, ns_pos, ns_vel, ns_bits, ns_chop, ns_hp])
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
	global_position = pos.round()
	frame_motion = global_position - before
	velocity = a[2]
	var bits: int = a[3]
	facing = 1 if bits & B_RIGHT else -1
	paused = bits & B_PAUSED != 0
	_hidden = bits & B_HIDDEN != 0
	pose = "lie" if bits & B_LIE else ("sit" if bits & B_SIT else ("shake" if bits & B_SHAKE else ""))
	hp = a[5]
	_chop_t = a[4]
	_chop_len = CHOP_TIME
	if (bits & B_BUBBLE != 0) != bubbled:
		_set_bubbled(bits & B_BUBBLE != 0)
	(head.get_child(0) as CollisionShape2D).disabled = bubbled or _hidden or pose != ""
	_animate_puppet(bits)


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
	_body.texture = _frames[frame]
	_axe.rotation = axe_rot
	_axe.z_index = 1 if _chop_t >= 0.0 else -1
	_squash = _squash.lerp(Vector2.ONE, 1.0 - exp(-delta * 14.0))
	_rig.scale = Vector2(facing * _squash.x, _squash.y)
	_rig.rotation = 0.0
	_rig.position = Vector2.ZERO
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
