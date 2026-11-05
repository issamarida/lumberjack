class_name ThrownSpear
extends StaticBody2D
## A spear hurled across the level: by a giant, or (the Old Squall's) a lance
## of ice. Two kinds that read apart at a glance, even mid-jump:
##
##   "war"   short, red-banded, a steel leaf of a head and a red tassel. It
##           flies on a gravity arc, nose following the flight, and hurts on
##           contact. Strike it with an airborne chop in the decisive frames
##           of the swing (Lumberjack.STRIKE_AIR) and it glances away
##           harmlessly and launches you: a chop-boost, counted in the chain.
##           Meet it at the very best moment (the swing's sweet frame, give
##           or take a frame) and it is a PERFECT, a little higher. Early or
##           late, it hits you. A grounded chop in the same frames parries it
##           without a boost. If it misses everyone and bites into wood or
##           rock (stick > 0), it is a short foothold until it works loose
##           (it wobbles for its last WOBBLE seconds) and drops.
##   "ride"  long and golden, on a rope back to the hand that threw it. The
##           shaft is a one-way platform the whole time it is out: in flight,
##           bitten into a trunk for `stick` seconds, and while the rope hauls
##           it back. Riders move with it exactly (carry()), and a jump off it
##           is always a full jump (they keep its sideways speed, never its
##           rise or fall). Hauled back as far as `home`, it lets its riders
##           down there and, if the hand is further off, is reeled the rest
##           of the way in, out of sight, before it is gone.
##
## A spear never pops out of thin air: it leaves the hand off screen (see
## "enter") or behind something solid. A giant's war spear is drawn behind
## the scenery until it is clear of the hand, so one thrown from behind a
## stump or a bank comes out of it; after that it flies in front of
## everything.
##
## Its flight is a pure function of the shared Level.clock and the spec,
## worked out from the moment it passes `from` (t0), so it is in the same
## place on every machine in a room. Each machine judges only its own
## lumberjack, and a strike is judged before a hit in the same frame (war
## spears run after the crew). The one thing that is not on the clock is a
## strike: whoever lands one keeps the boost on their own screen at once; the
## host credits the first striker and every other machine sends the spear
## glancing away (two strikes at once: both keep their boosts).
##
## The spec, a Dictionary (GiantThrower adds t0, lead and shadow from its own
## settings, and gives each spear a net id):
##   kind    "war" or "ride" ("spin" is read as "war")
##   style   "giant" (default) or "ice": a pale blue crystal lance, same rules
##   from    world x where the tip leaves the hand (or a Vector2, then y is
##           ignored)
##   y       the height there: a war spear's shaft line; a riding spear's
##           standing surface (the top of its shaft)
##   to      world x where the tip meets the wood or rock (or a Vector2); with
##           stick 0 a war spear flies on past it, out of the scene
##   y_to    the height at `to` (default: y)
##   arc     px the flight bows up above the straight line at its middle;
##           gravity-shaped (a parabola on the clock), 0 is a flat line.
##           Default 16 (war), 10 (ride)
##   speed   px/s along the line from `from` to `to` (default 150 war, 84
##           ride), or
##   time    seconds of flight (overrides speed)
##   stick   seconds bitten in (default 1.6 war, 2.0 ride; a war spear with
##           0 flies on). A riding spear is then hauled back; a war spear
##           that bit in flatter than FOOTHOLD_TILT (40 degrees) is a
##           foothold meanwhile, then drops.
##   enter   where it really leaves the hand, if not at `from`: a run-up so
##           it starts out of sight. A Vector2 (it flies straight from there
##           to `from`), or px back along its first heading. It keeps its
##           speed, and the flight from `from` on is unchanged: t0 is still
##           the moment it passes `from` (GiantThrower throws it that much
##           earlier).
##   back    ride: px/s while hauled back (default 110)
##   home    ride: world x where it lets its riders down (default `from`);
##           then it is reeled in, behind the scenery, to `reel`
##   reel    ride: a Vector2 it is reeled in to past `home` (default: the
##           hand, the start of the run-up; nowhere if that is not further)
##   rope    true: trail a rope back to the hand (default: giant riding spears)
##   hand    a Vector2: the fist the rope runs back to (default: where it
##           leaves the hand, the start of the run-up)
##   by      which giant throws it, when a thrower has several (GiantFolk)
##   pose    the pose the giant flings it from (GiantFolk.from_hand)
##   t0      Level.clock when it passes `from`
##   lead    seconds of wind-up before it leaves the hand (the warning;
##           default 1.0)
##   shadow  true: a hazy giant winds up at the screen edge (ThrowSigns)
##   signs   false: no edge arrow either (default true)
## Timing to remember: a spear is in the air for |to - from| / speed seconds
## (or `time`), plus run_up() before t0; time_at_x() and tip_at() answer
## where and when for any clock.
##
## Spawn one on every machine with ThrownSpear.spawn(level, spec, id) (a host
## broadcast carrying the spec with its t0), or through a GiantThrower. Add
## spears to the level itself: riding spears must move before the crew does.
## For example, a storm hurling an ice lance that sticks in the rock:
##   # host
##   var spec := {"kind": "war", "style": "ice", "from": Vector2(980, 20),
##       "to": Vector2(740, 90), "arc": 24, "speed": 170, "stick": 2.5,
##       "t0": level.clock + 0.8, "lead": 0.8, "shadow": false}
##   level.broadcast(self, "_hurl", [n, spec])
##   # every machine
##   func _hurl(n: int, spec: Dictionary) -> void:
##       ThrownSpear.spawn(level, spec, "%s/ice%d" % [level.id_of(self), n])
## Call ThrownSpear.ensure_sounds() and prewarm_spec() while the level builds.

## A struck war spear: on every machine, once the host has named the striker.
signal struck(spear: ThrownSpear, peer: int)
signal thudded(spear: ThrownSpear)

enum State { WAITING, FLYING, STUCK, PULLED, DROPPING, DEFLECTED, REELED, DONE }

## Per kind: overall length, steel head, the front part a strike must meet,
## half the shaft's thickness, and the spec defaults.
const KINDS := {
	"war": {"len": 38.0, "head": 11.0, "front": 16.0, "half": 1.5, "arc": 16.0, "speed": 150.0, "stick": 1.6},
	"ride": {"len": 66.0, "head": 15.0, "front": 0.0, "half": 2.0, "arc": 10.0, "speed": 84.0, "stick": 2.0},
}
## Ice lances are a little longer, with a longer crystal point.
const ICE_EXTRA := 2.0
## How far the tip bites into the wood or rock.
const BITE := 5.0
## A war spear wobbles loose over the last this-many seconds of its stick.
const WOBBLE := 0.6
## Steps of rotation around the circle (2.8 degrees each). The art and the
## platform under a rider both turn in these steps.
const STEPS := 128
## A stuck war spear only makes a foothold if it sits flatter than this.
const FOOTHOLD_TILT := 0.7
## Seconds a struck spear tumbles away (an ice one shatters at once).
const TUMBLE := 1.2
## Struck away by someone else: a strike on this screen within this many
## seconds still counts (the other strike only just reached it).
const STRIKE_GRACE := 0.3
## px/s a riding spear is reeled in at once its riders are down.
const REEL := 280.0

const INK := Color("2b1a17")
const ICE_INK := Color("1d3557")

var level: Level
var kind := "war"
var style := "giant"
var from_pt := Vector2.ZERO
var to_pt := Vector2(400, 0)
## Where it really leaves the hand (from_pt unless it has a run-up).
var launch_pt := Vector2.ZERO
## Where a riding spear is reeled in to once its riders are down.
var reel_pt := Vector2.ZERO
var arc := 16.0
## Seconds from `from` to `to`.
var flight := 1.0
var stick := 1.6
var back := 110.0
var home_x := 0.0
var rope := false
## The fist the rope runs back to.
var hand_pt := Vector2.ZERO
## Which giant throws it (-1: whoever throws everything), and from what pose.
var by := -1
var throw_pose := ""
var t0 := 0.0
var lead := 1.0
var shadow := true
var signs := true
## +1 flying right (thrown from the left), -1 flying left.
var dir := 1
var state := State.WAITING
## Set by meets_blade() for the strike being judged: was it a PERFECT?
var perfect := false

var _len := 38.0
var _head := 11.0
var _half := 1.5
## The path parameter at the hand: 0, or below 0 with a run-up.
var _u0 := 0.0
var _u_stick := 1.0
var _stuck_tip := Vector2.ZERO
var _stuck_angle := 0.0
var _home_tip := Vector2.ZERO
var _idx := 0
var _shown := false
var _thud_at := -1.0
var _wobbled := false
var _twanged := false
var _hissed := false
var _credited := false
## It has already hit this machine's lumberjack (too late to strike it now).
var _hit_local := false
## Struck away by another machine's strike (see STRIKE_GRACE).
var _defl_remote := false
var _defl_t := -1.0
var _defl_c := Vector2.ZERO
var _defl_a := 0.0
var _defl_v := Vector2.ZERO
var _defl_spin := 0.0
var _col: CollisionShape2D
var _shape: RectangleShape2D
var _solid := false
var _xf_now := Transform2D.IDENTITY
var _xf_prev := Transform2D.IDENTITY
var _placed_frame := -1

## Baked art: "kind/style/step/cut" -> [texture, offset from the centre].
static var _art := {}


## Makes a spear from `spec` and adds it to the level, known by `id` in rooms
## (pass the same id on every machine, or "" if nothing needs to talk to it).
static func spawn(lvl: Level, spec: Dictionary, id := "") -> ThrownSpear:
	var s := ThrownSpear.new(spec)
	s.level = lvl
	if id != "":
		lvl.register(s, id)
		s.tree_exiting.connect(func() -> void:
			if lvl.entities.get(id) == s:
				lvl.entities.erase(id))
	lvl.add_child(s)
	return s


func _init(spec := {}) -> void:
	kind = str(spec.get("kind", "war"))
	if kind != "ride":
		kind = "war"
	style = "ice" if str(spec.get("style", "giant")) == "ice" else "giant"
	var k: Dictionary = KINDS[kind]
	_len = float(k["len"]) + (ICE_EXTRA if style == "ice" else 0.0)
	_head = float(k["head"]) + (ICE_EXTRA if style == "ice" else 0.0)
	_half = float(k["half"])
	# A riding spear's "y" is its standing surface; the path is its shaft line.
	var sink := _half if kind == "ride" else 0.0
	var y := float(spec.get("y", 100.0))
	var f: Variant = spec.get("from", 0.0)
	from_pt = f if f is Vector2 else Vector2(float(f), y + sink)
	var t: Variant = spec.get("to", 400.0)
	to_pt = t if t is Vector2 else Vector2(float(t), float(spec.get("y_to", y)) + sink)
	dir = 1 if to_pt.x >= from_pt.x else -1
	arc = maxf(float(spec.get("arc", k["arc"])), 0.0)
	var speed := maxf(float(spec.get("speed", k["speed"])), 1.0)
	flight = maxf(float(spec.get("time", from_pt.distance_to(to_pt) / speed)), 0.05)
	stick = float(spec.get("stick", k["stick"]))
	if kind == "ride":
		stick = maxf(stick, 0.05)
	back = maxf(float(spec.get("back", 110.0)), 1.0)
	home_x = float(spec.get("home", from_pt.x))
	rope = bool(spec.get("rope", kind == "ride" and style == "giant"))
	t0 = float(spec.get("t0", 0.0))
	lead = float(spec.get("lead", 1.0))
	shadow = bool(spec.get("shadow", true))
	signs = bool(spec.get("signs", true))
	# The run-up: straight in from the hand, at the same pace as the flight.
	launch_pt = from_pt
	var e: Variant = spec.get("enter", null)
	if e is Vector2:
		launch_pt = e
	elif e != null and float(e) > 0.0:
		var heading := _path_vel(0.0)
		launch_pt = from_pt - heading * (float(e) / maxf(absf(heading.x), 0.001))
	if launch_pt.distance_to(from_pt) > 0.5:
		_u0 = -launch_pt.distance_to(from_pt) / maxf(from_pt.distance_to(to_pt), 1.0)
	var r: Variant = spec.get("reel", null)
	reel_pt = r if r is Vector2 else launch_pt
	var hd: Variant = spec.get("hand", null)
	hand_pt = hd if hd is Vector2 else launch_pt
	by = int(spec.get("by", -1))
	throw_pose = str(spec.get("pose", ""))
	collision_layer = 1
	collision_mask = 0
	# Riding spears slide behind trunks, stumps and ledges (a bite disappears
	# into the wood); war spears fly in front of everything once they are
	# clear of the hand (see _place). War spears also think after the crew,
	# so a strike beats a hit.
	z_index = -1 if kind == "ride" or style == "giant" else 4
	process_physics_priority = 1 if kind == "war" else 0
	# Where it bites: the arc carried on a few pixels into the wood.
	var v_end := _path_vel(1.0)
	_u_stick = 1.0 + BITE / maxf(v_end.length() * flight, 1.0)
	_stuck_tip = _path(_u_stick)
	_stuck_angle = v_end.angle()
	var span := to_pt.x - from_pt.x
	var home_y := from_pt.y + (to_pt.y - from_pt.y) * ((home_x - from_pt.x) / span) if absf(span) > 0.5 else from_pt.y
	_home_tip = Vector2(home_x, home_y)


func _ready() -> void:
	_shape = RectangleShape2D.new()
	_col = CollisionShape2D.new()
	_col.shape = _shape
	_col.one_way_collision = true
	_col.one_way_collision_margin = 6.0 if kind == "ride" else 3.0
	_col.disabled = true
	add_child(_col)
	if kind == "ride":
		_shape.size = Vector2(_len - 7.0, _half * 2.0)
	else:
		_shape.size = Vector2(_len - BITE - 3.0, 3.0)
	ThrownSpear.ensure_sounds()
	_bake_all()
	if kind == "war":
		add_to_group("choppable")
		add_to_group("choppable_falling")
	if signs and level:
		ThrowSigns.of(level).watch(self)
	# Hidden until placed: one joining mid-flight (a late message) shows at once.
	visible = false
	_place(_now())


func _now() -> float:
	return level.clock if level else 0.0


## Seconds of run-up before t0 (0 unless it has "enter").
func run_up() -> float:
	return -_u0 * flight


## The clock time it leaves the hand.
func launch_time() -> float:
	return t0 + _u0 * flight


## Seconds of run-up a throw spec has before its t0 (see "enter").
static func run_up_of(spec: Dictionary) -> float:
	if not spec.has("enter"):
		return 0.0
	var s := ThrownSpear.new(spec)
	var r := s.run_up()
	s.free()
	return r


func _physics_process(_delta: float) -> void:
	var t := _now()
	var before := state
	_place(t)
	if state != before:
		_entered(state)
	if state == State.DONE:
		_set_solid(false)
		queue_free()
		return
	if kind == "war" and state == State.FLYING:
		_check_hit(t - get_physics_process_delta_time(), t)
		_whistle()
	if _defl_remote and t - _defl_t >= STRIKE_GRACE and is_in_group("choppable"):
		_unchoppable()
	queue_redraw()


# --- where it is ------------------------------------------------------------------

## The tip at path parameter u: 0 at `from`, 1 at `to`, below 0 on the
## run-up (_u0 at the hand).
func _path(u: float) -> Vector2:
	if u < 0.0 and _u0 < 0.0:
		return from_pt.lerp(launch_pt, u / _u0)
	return from_pt.lerp(to_pt, u) + Vector2(0.0, -4.0 * arc * u * (1.0 - u))


## The tip's velocity at path parameter u (px/s).
func _path_vel(u: float) -> Vector2:
	if u < 0.0 and _u0 < 0.0:
		return (from_pt - launch_pt) / (-_u0 * flight)
	return ((to_pt - from_pt) + Vector2(0.0, -4.0 * arc * (1.0 - 2.0 * u))) / flight


## Where the spear is at clock `t`: the one function every machine agrees
## on. {"state", "tip", "angle" (exact), "step" (the turn it is drawn at),
## "center"}. `flight_only` ignores a strike (where it would have been).
func pose_at(t: float, flight_only := false) -> Dictionary:
	var dt := t - t0
	var tip := launch_pt
	var angle := _path_vel(_u0).angle()
	if _defl_t >= 0.0 and t >= _defl_t and not flight_only:
		var k := t - _defl_t
		var c := _defl_c + _defl_v * k + Vector2(0.0, 350.0 * k * k)
		var a := _defl_a + _defl_spin * k
		# (An ice lance shatters at once; it lingers unseen through the grace.)
		var done := k >= (STRIKE_GRACE if style == "ice" else TUMBLE) or (level and c.y > level.death_y + 40.0)
		return _pose(State.DONE if done else State.DEFLECTED, c + Vector2.from_angle(a) * _len * 0.5, a, 8)
	if dt < _u0 * flight:
		return _pose(State.WAITING, tip, angle)
	var fly_for := flight * _u_stick
	if dt < fly_for or (kind == "war" and stick <= 0.0):
		var u := dt / flight
		tip = _path(u)
		angle = _path_vel(u).angle()
		if kind == "war" and stick <= 0.0:
			var gone := (tip.x - to_pt.x) * dir > 60.0 or (level and tip.y > level.death_y + 40.0)
			return _pose(State.DONE if gone else State.FLYING, tip, angle)
		return _pose(State.FLYING, tip, angle)
	dt -= fly_for
	if dt < stick:
		return _pose(State.STUCK, _stuck_tip, _stuck_angle)
	dt -= stick
	if kind == "ride":
		var way := _home_tip - _stuck_tip
		var dist := back * dt
		var level_angle := 0.0 if dir > 0 else PI
		if dist < way.length():
			var a := lerp_angle(_stuck_angle, level_angle, smoothstep(0.0, 0.35, dt))
			return _pose(State.PULLED, _stuck_tip + way.normalized() * dist, a)
		# Its riders are down: reeled in the rest of the way (if that is
		# further on), butt first along the rope, and gone.
		var reel := reel_pt - _home_tip
		if reel.x * -dir <= 1.0:
			return _pose(State.DONE, _home_tip, _stuck_angle)
		var k := (dt - way.length() / back) * REEL
		var reel_angle := reel.angle() + PI
		if k >= reel.length():
			return _pose(State.DONE, reel_pt, reel_angle)
		var a2 := lerp_angle(level_angle, reel_angle, clampf(k / 24.0, 0.0, 1.0))
		return _pose(State.REELED, _home_tip + reel.normalized() * k, a2)
	# Worked loose: it drops, the point swinging down as it goes.
	if dt < 1.2:
		var a := _stuck_angle + dir * dt * 2.6
		var c := _stuck_tip - Vector2.from_angle(_stuck_angle) * _len * 0.5 + Vector2(0.0, 300.0 * dt * dt)
		return _pose(State.DROPPING, c + Vector2.from_angle(a) * _len * 0.5, a, 4)
	return _pose(State.DONE, _stuck_tip, _stuck_angle)


func _pose(st: int, tip: Vector2, angle: float, snap := 1) -> Dictionary:
	var step := posmod(roundi(angle / TAU * STEPS / snap) * snap, STEPS)
	var c := tip - Vector2.from_angle(step * TAU / STEPS) * _len * 0.5
	return {"state": st, "tip": tip, "angle": angle, "step": step, "center": c}


## Where the tip is at clock `t`.
func tip_at(t: float) -> Vector2:
	return pose_at(t)["tip"]


## The clock time at which the tip first reaches world x (heading out), or
## INF if it never does (the moment it leaves the hand if it starts past it).
func time_at_x(x: float) -> float:
	var span := to_pt.x - from_pt.x
	if absf(span) < 0.5:
		return t0 if absf(x - from_pt.x) < 1.0 else INF
	var u := (x - from_pt.x) / span
	if u < 0.0:
		var run := from_pt.x - launch_pt.x
		if absf(run) < 0.5 or (x - launch_pt.x) * dir <= 0.0:
			return launch_time()
		return t0 + _u0 * flight * (from_pt.x - x) / run
	if (kind == "ride" or stick > 0.0) and u > _u_stick:
		return INF
	return t0 + u * flight


## The height of its path at world x (where it will cross x), or NAN.
func lane_at(x: float) -> float:
	var t := time_at_x(x)
	return NAN if is_inf(t) else tip_at(t).y


func _place(t: float) -> void:
	var frame := Engine.get_physics_frames()
	if frame == _placed_frame:
		return
	_placed_frame = frame
	var p := pose_at(t)
	state = p["state"]
	_idx = p["step"]
	# The body turns with the shaft (its "down" is always the shaft's
	# underside, so its top is the top of the shaft as drawn); the art is
	# drawn turned back (it is baked turned already).
	var a := _idx * TAU / STEPS
	var r := a if cos(a) >= 0.0 else a - PI
	var at := (p["center"] as Vector2).round()
	_xf_prev = _xf_now if _xf_now != Transform2D.IDENTITY else Transform2D(r, at)
	_xf_now = Transform2D(r, at)
	position = at
	rotation = r
	if kind == "war" and style == "giant":
		# Behind the scenery until its butt is clear of the hand (thrown from
		# behind a stump, it comes out of it), then in front of everything.
		var clear := state != State.FLYING or ((p["tip"] as Vector2).x - launch_pt.x) * dir > _len + 8.0
		z_index = 4 if clear else -1
	elif kind == "ride":
		# Reeled in behind everything, the giants too.
		z_index = -4 if state == State.REELED else -1
	var solid := false
	if kind == "ride":
		solid = state in [State.FLYING, State.STUCK, State.PULLED]
	else:
		solid = state == State.STUCK and absf(sin(_stuck_angle)) < sin(FOOTHOLD_TILT)
	if solid:
		# Along the shaft from its butt to the base of the head.
		var s_mid := -1.5 if kind == "ride" else -(BITE + 3.0) * 0.5
		var o_mid := 0.0 if kind == "ride" else 0.5
		var want := Vector2(s_mid if r == a else -s_mid, o_mid)
		if _col.position != want:
			_col.position = want
		# Riders move this very frame, before the engine's own end-of-frame
		# update: put the platform where it is now, at once.
		if is_inside_tree():
			PhysicsServer2D.body_set_state(get_rid(), PhysicsServer2D.BODY_STATE_TRANSFORM, _xf_now)
	_set_solid(solid)
	var show := state != State.WAITING and state != State.DONE
	if show != _shown:
		_shown = show
		visible = show
	if state == State.STUCK:
		var left := flight * _u_stick + stick - (t - t0)
		if kind == "ride" and left < 0.45 and not _twanged:
			_twanged = true
			if _on_screen():
				Audio.play("rope", -6.0)
		if kind == "war" and left < WOBBLE and not _wobbled:
			_wobbled = true
			if _on_screen():
				Audio.play("spear_wobble", -8.0)


func _set_solid(on: bool) -> void:
	if on != _solid and _col:
		_solid = on
		_col.disabled = not on


# --- riders -------------------------------------------------------------------

## How far the point `p` (on or above the shaft) moved since the frame before:
## the spear's own motion, turning included. A rider moves by exactly this.
func carry(p: Vector2) -> Vector2:
	return _xf_now * (_xf_prev.affine_inverse() * p) - p


## Its velocity now (px/s), unrounded: what a rider keeps when leaving it.
func carry_velocity() -> Vector2:
	var t := _now()
	var dt := 1.0 / Engine.physics_ticks_per_second
	return ((pose_at(t)["center"] as Vector2) - (pose_at(t - dt)["center"] as Vector2)) / dt


## True if boots at `p` stand on the platform now (on its top, over it).
func supports(p: Vector2) -> bool:
	if not _solid:
		return false
	var q := _xf_now.affine_inverse() * p - _col.position
	return absf(q.x) <= _shape.size.x * 0.5 + 4.0 and absf(q.y + _shape.size.y * 0.5) <= 1.5


## A world point in the spear's own frame, and back (puppets ride with these).
func local_of(p: Vector2) -> Vector2:
	return _xf_now.affine_inverse() * p


func world_of(q: Vector2) -> Vector2:
	return _xf_now * q


# --- strikes and hits -------------------------------------------------------------

## The front of the spear at clock `t` (tip, then a point `back_by` behind
## it), on its flight path.
func _front(t: float, back_by: float) -> PackedVector2Array:
	var p := pose_at(t, true)
	var tip: Vector2 = p["tip"]
	return PackedVector2Array([tip, tip - Vector2.from_angle(p["angle"]) * back_by])


## True while this machine can still strike it: in flight, or struck away
## by someone else only just now (their strike reached this screen first; a
## strike here in the same moment still counts, judged on the flight path).
func _strikeable(t: float) -> bool:
	if pose_at(t, true)["state"] != State.FLYING:
		return false
	return _defl_t < 0.0 or (_defl_remote and t - _defl_t < STRIKE_GRACE)


## Called by the axe each live frame (see Lumberjack._blade). True if the
## decisive sweep meets the front of this spear anywhere along this frame's
## motion (both his and its, in sub-steps of at most 2 px). Sets `perfect`.
func meets_blade(by: Lumberjack, blade: Dictionary) -> bool:
	perfect = false
	if kind != "war" or not blade["strike"] or level == null or (_hit_local and by.is_local):
		return false
	var t1 := level.clock
	if not _strikeable(t1):
		return false
	var dt := 1.0 / Engine.physics_ticks_per_second
	var t0f := t1 - dt
	var pos: Vector2 = blade["pos"]
	var move: Vector2 = blade["move"]
	var sa: Vector2 = blade["strike_a"]
	var sb: Vector2 = blade["strike_b"]
	var reach: float = float(blade["strike_r"]) + _half
	var front := float(KINDS["war"]["front"]) + (ICE_EXTRA if style == "ice" else 0.0)
	var rel := ((pose_at(t1, true)["tip"] as Vector2) - (pose_at(t0f, true)["tip"] as Vector2)) - move
	var n := clampi(ceili(rel.length() / 2.0), 1, 12)
	var hit := false
	for i in n + 1:
		var k := float(i) / n
		var f := _front(lerpf(t0f, t1, k), front)
		var at := pos + move * k
		if _seg_seg_dist(f[0], f[1], at + sa, at + sb) <= reach:
			hit = true
			break
	if hit:
		perfect = absf(float(blade["sweet_at"]) - _nearest_time(blade)) <= Lumberjack.PERFECT_WINDOW
	return hit


## When the middle of the head passes nearest the decisive sweep, following
## his boots frame by frame a little either side of now (blade["track"]).
func _nearest_time(blade: Dictionary) -> float:
	var now := level.clock
	var dt := 1.0 / Engine.physics_ticks_per_second
	var track: PackedVector2Array = blade["track"]
	var track_t0 := float(blade["track_t0"])
	var sa: Vector2 = blade["strike_a"]
	var sb: Vector2 = blade["strike_b"]
	var best := now
	var best_d := INF
	var zero_from := -1.0
	var zero_to := -1.0
	var steps := 96
	for i in steps + 1:
		var t := now - 0.16 + 0.32 * i / steps
		var x := (t - track_t0) / dt
		if x < 0.0 or x > track.size() - 1:
			continue
		var j := mini(int(x), track.size() - 2)
		var at := track[j].lerp(track[j + 1], x - j)
		var p := pose_at(t, true)
		if p["state"] != State.FLYING:
			continue
		var mid: Vector2 = p["tip"] - Vector2.from_angle(p["angle"]) * _head * 0.5
		var d := Geometry2D.get_closest_point_to_segment(mid, at + sa, at + sb).distance_to(mid)
		if d < 0.75:
			if zero_from < 0.0:
				zero_from = t
			zero_to = t
		if d < best_d:
			best_d = d
			best = t
	return (zero_from + zero_to) * 0.5 if zero_from >= 0.0 else best


## Struck by the axe. It glances away here at once; the host is asked for
## the credit. (Struck a moment after someone else's strike reached this
## screen: steel still rings where it would have been, and it counts.)
func chop(by: Lumberjack, facing_dir: int) -> bool:
	if kind != "war" or level == null:
		return false
	var at := level.clock
	if not _strikeable(at):
		return false
	if _defl_t >= 0.0:
		var tip: Vector2 = pose_at(at, true)["tip"]
		Fx.burst(get_parent(), tip, "dot", 10, 0.4, ["ffffff", "fff2b0", "ffd76a"] if style == "giant" else ["ffffff", "a8e4ff"], {"dir": Vector2(facing_dir, -0.8), "spread": 70.0, "speed": Vector2(50, 120), "gravity": Vector2(0, 300)})
		Audio.play("spear_clang" if style == "giant" else "ice_shatter", -4.0)
	else:
		_deflect(at, facing_dir)
	if by and by.is_local:
		level.ask_host(self, "_claim_strike", [at, facing_dir])
	return true


## Host: the first striker gets the credit, and every machine sees it go.
func _claim_strike(at: float, facing_dir: int) -> void:
	if _credited:
		return
	_credited = true
	level.broadcast(self, "_struck_by", [Net.sender, at, facing_dir])


func _struck_by(peer: int, at: float, facing_dir: int) -> void:
	_credited = true
	Run.add(Net.jack_of(peer), "chopped")
	if _defl_t < 0.0:
		# Someone else's strike: it glances away here too, but anyone here
		# striking it in the same moment still gets theirs (STRIKE_GRACE).
		_defl_remote = peer != Net.my_id()
		_deflect(at, facing_dir)
	struck.emit(self, peer)


## Off it goes: knocked up and back the way the axe swung, spinning.
func _deflect(at: float, facing_dir: int) -> void:
	if _defl_t >= 0.0:
		return
	var p := pose_at(at)
	_defl_t = at
	_defl_c = p["center"]
	_defl_a = p["angle"]
	_defl_v = Vector2(facing_dir * 70.0, -170.0)
	_defl_spin = facing_dir * 15.0
	_set_solid(false)
	if not _defl_remote:
		_unchoppable()
	var tip: Vector2 = p["tip"]
	var parent := get_parent()
	if style == "ice":
		Fx.burst(parent, tip, "plus", 8, 0.6, ["ffffff", "d6f4ff", "8fd0f5"], {"spread": 180.0, "speed": Vector2(30, 80), "gravity": Vector2(0, 200), "damping": Vector2(20, 40)})
		Fx.burst(parent, p["center"], "dot", 16, 0.7, ["f2fdff", "a8e4ff", "5fa8d8"], {"dir": Vector2(facing_dir, -1), "spread": 80.0, "speed": Vector2(40, 120), "gravity": Vector2(0, 420), "extents": Vector2(6, 2)})
		Audio.play("ice_shatter", -2.0)
	else:
		Fx.burst(parent, tip, "dot", 12, 0.45, ["ffffff", "fff2b0", "ffd76a"], {"dir": Vector2(facing_dir, -0.8), "spread": 70.0, "speed": Vector2(50, 130), "gravity": Vector2(0, 300)})
		Audio.play("spear_clang", -2.0)


## Each machine only judges its own lumberjack: the head (tip and steel)
## against his body, swept along both their paths this frame.
func _check_hit(ta: float, tb: float) -> void:
	var p := Lumberjack.local_player
	if p == null or not p.can_be_hit() or _defl_t >= 0.0:
		return
	var a := p.prev_position
	var b := p.global_position
	var rel := (tip_at(tb) - tip_at(ta)) - (b - a)
	var n := clampi(ceili(rel.length() / 2.0), 1, 12)
	for i in range(1, n + 1):
		var k := float(i) / n
		var f := _front(lerpf(ta, tb, k), _head)
		var feet := a.lerp(b, k)
		var body := Rect2(feet + Vector2(-3, -13), Vector2(6, 12)).grow(_half)
		if _seg_hits_rect(f[0], f[1], body):
			var from_dir := 1.0 if feet.x >= f[0].x else -1.0
			_hit_local = true
			p.take_hit(from_dir if absf(feet.x - f[0].x) > 1.0 else float(dir))
			return


## A war spear whistles past anyone close by.
func _whistle() -> void:
	if _hissed:
		return
	var p := Lumberjack.local_player
	if p and position.distance_to(p.global_position + Vector2(0, -8)) < 70.0:
		_hissed = true
		Audio.play("spear_hiss", -10.0, 0.08)


static func _seg_seg_dist(a: Vector2, b: Vector2, c: Vector2, d: Vector2) -> float:
	if Geometry2D.segment_intersects_segment(a, b, c, d) != null:
		return 0.0
	var best := Geometry2D.get_closest_point_to_segment(a, c, d).distance_to(a)
	best = minf(best, Geometry2D.get_closest_point_to_segment(b, c, d).distance_to(b))
	best = minf(best, Geometry2D.get_closest_point_to_segment(c, a, b).distance_to(c))
	return minf(best, Geometry2D.get_closest_point_to_segment(d, a, b).distance_to(d))


static func _seg_hits_rect(a: Vector2, b: Vector2, r: Rect2) -> bool:
	if r.has_point(a) or r.has_point(b):
		return true
	var c := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
	for i in 4:
		if Geometry2D.segment_intersects_segment(a, b, c[i], c[(i + 1) % 4]) != null:
			return true
	return false


# --- events -----------------------------------------------------------------------

func _entered(s: int) -> void:
	var parent := get_parent()
	match s:
		State.FLYING:
			if _on_screen():
				Audio.play("spear_throw" if kind == "war" else "spear_ride", -4.0)
		State.STUCK:
			_unchoppable()
			_thud_at = _now()
			var bite := _stuck_tip - Vector2.from_angle(_stuck_angle) * BITE
			if style == "ice":
				Fx.burst(parent, bite, "dot", 8, 0.5, ["f2fdff", "a8e4ff"], {"dir": Vector2(-dir, -0.6), "spread": 60.0, "speed": Vector2(20, 50), "gravity": Vector2(0, 160)})
			else:
				Fx.chips(parent, bite, Vector2(2, 3))
				Fx.burst(parent, bite, "dot", 6, 0.5, ["e8dcc4", "c9b79a"], {"dir": Vector2(-dir, -0.5), "spread": 50.0, "speed": Vector2(15, 40), "gravity": Vector2(0, 80)})
			if _on_screen():
				Audio.play("spear_thud", -1.0)
			thudded.emit(self)
		State.PULLED:
			if _on_screen():
				Audio.play("rope", -8.0)
		State.REELED:
			if _on_screen():
				Audio.play("rope", -10.0)
		State.DROPPING:
			Fx.chips(parent, _stuck_tip, Vector2(2, 2))
		State.DONE:
			_unchoppable()


func _unchoppable() -> void:
	remove_from_group("choppable")
	remove_from_group("choppable_falling")


func _on_screen() -> bool:
	var cam := get_viewport().get_camera_2d() if is_inside_tree() else null
	if cam == null:
		return true
	var c := cam.get_screen_center_position()
	return absf(position.x - c.x) < 210.0 and absf(position.y - c.y) < 130.0


# --- drawing --------------------------------------------------------------------

func _draw() -> void:
	if not _shown:
		return
	# The body is turned with the shaft; the art comes baked at its turn.
	draw_set_transform(Vector2.ZERO, -rotation)
	if style == "ice" and state == State.DEFLECTED:
		return
	var t := _now()
	var step := _idx
	var cut := kind == "war" and state == State.STUCK
	var wob := Vector2.ZERO
	if state == State.STUCK:
		var since := t - _thud_at
		var left := flight * _u_stick + stick - (t - t0)
		if since < 0.25:
			# The shudder of the bite.
			wob = Vector2(-dir, 0) * (1.0 if int(since * 40.0) % 2 == 0 else 0.0)
		elif kind == "war" and left < WOBBLE:
			# Working loose: it rocks a step either way, faster as it goes.
			var rate := lerpf(10.0, 22.0, 1.0 - left / WOBBLE)
			step = posmod(_idx + (1 if int(t * rate) % 2 == 0 else -1), STEPS)
	if rope:
		_draw_rope(t)
	if kind == "war" and state == State.FLYING:
		_draw_trail(t)
	var art := ThrownSpear.art(kind, style, step, cut)
	draw_texture(art[0], (art[1] as Vector2) + wob)
	_draw_glint(t)


## A streamer of the tassel (or frost) trailing back along the path.
func _draw_trail(t: float) -> void:
	var cols := [Color("fff1cf"), Color("ef5a3c")] if style == "giant" else [Color("ffffff"), Color("a8e4ff")]
	for k in range(1, 6):
		var p := pose_at(t - k * 0.022)
		if p["state"] != State.FLYING:
			break
		var tail: Vector2 = p["tip"] - Vector2.from_angle(p["angle"]) * (_len + 1.0)
		var at := (tail - position).round()
		var c: Color = cols[k % 2]
		draw_rect(Rect2(at, Vector2.ONE), Color(c, 0.9 - k * 0.15))


## A spark of light running along the steel (or crystal) now and then.
func _draw_glint(t: float) -> void:
	var period := 1.1 if style == "ice" else 1.6
	var u := fmod(t - t0 + (0.0 if kind == "war" else 0.4), period) / 0.25
	if u > 1.0 or state == State.DEFLECTED:
		return
	var a := _idx * TAU / STEPS
	var along := Vector2.from_angle(a)
	var s := lerpf(-_head + 2.0, -1.0, u)
	var up := Vector2(along.y, -along.x) if along.x >= 0.0 else Vector2(-along.y, along.x)
	var p := (along * (_len * 0.5 + s) + up * 0.5).round()
	draw_rect(Rect2(p, Vector2.ONE), Color(1, 1, 1, 0.95))


## The rope runs from the butt back toward the hand: trailing in flight,
## slack and sagging while the spear is bitten in, then it shivers taut just
## before the pull, and stays taut while it hauls the spear home.
func _draw_rope(t: float) -> void:
	var a := _idx * TAU / STEPS
	var start := (Vector2.from_angle(a) * -(_len * 0.5 + 1.0)).round()
	var anchor := (reel_pt if state == State.REELED else hand_pt) - position
	var span := minf(start.distance_to(anchor), 320.0)
	if span < 2.0:
		return
	var toward := (anchor - start).normalized()
	var sag := 3.0
	var shiver := 0.0
	if state == State.STUCK:
		var since := t - t0 - flight * _u_stick
		var left := stick - since
		sag = lerpf(3.0, 10.0, clampf(since / 0.4, 0.0, 1.0))
		if left < 0.45:
			sag = lerpf(0.0, sag, clampf((left - 0.15) / 0.3, 0.0, 1.0))
			shiver = 1.0 if left < 0.3 else 0.0
	elif state == State.PULLED or state == State.REELED:
		sag = 0.0
	var ca := Color("c9a27a")
	var cb := Color("7a5233")
	for i in int(span):
		var u := i / span
		var y := sag * 4.0 * u * (1.0 - u)
		if shiver > 0.0:
			y += (1.0 if (i / 3 + int(t * 30.0)) % 2 == 0 else -1.0) * (1.0 - u)
		var p := (start + toward * i + Vector2(0.0, y)).round()
		draw_rect(Rect2(p, Vector2.ONE), ca if (i / 2) % 2 == 0 else cb)


# --- art --------------------------------------------------------------------------

## Bakes every turn this flight will be drawn at (a texture made inside
## _draw() renders blank, and baking mid-flight would stutter).
func _bake_all() -> void:
	var steps := {}
	var fly_for := flight * _u_stick
	steps[pose_at(launch_time())["step"]] = true
	for i in 49:
		steps[pose_at(t0 + fly_for * i / 48.0)["step"]] = true
	var stuck: int = pose_at(t0 + fly_for + 0.01)["step"]
	if kind == "ride":
		# Hauled back level, then reeled in along the rope.
		var back_for := _home_tip.distance_to(_stuck_tip) / back
		for i in 9:
			steps[pose_at(t0 + fly_for + stick + 0.05 * i)["step"]] = true
		for i in 6:
			steps[pose_at(t0 + fly_for + stick + back_for + 0.02 * i)["step"]] = true
	for s: int in steps:
		ThrownSpear.art(kind, style, s, false)
	if kind == "war":
		for o in range(-1, 2):
			ThrownSpear.art(kind, style, posmod(stuck + o, STEPS), true)


## Bakes everything a throw from `spec` will show (levels call this for
## their throw tables while they load, so the first throw never stutters).
static func prewarm_spec(spec: Dictionary) -> void:
	var s := ThrownSpear.new(spec)
	s._bake_all()
	if s.kind == "war":
		ThrownSpear.prewarm("war", s.style)
	s.free()


## Warms the art for every fourth turn of `kind` in `style` (the turns a
## struck or loosened spear tumbles through).
static func prewarm(spear_kind: String, spear_style := "giant", every := 4) -> void:
	for i in range(0, STEPS, every):
		ThrownSpear.art(spear_kind, spear_style, i, false)


## The spear drawn at turn `step` (0 points right, a quarter of STEPS points
## down), pixel by pixel on the grid: [texture, offset of its corner from
## the spear's centre]. `cut` leaves off the bitten-in part of the point.
static func art(spear_kind: String, spear_style: String, step: int, cut: bool) -> Array:
	var key := "%s/%s/%d/%s" % [spear_kind, spear_style, step, cut]
	if _art.has(key):
		return _art[key]
	var length := float(KINDS[spear_kind]["len"]) + (ICE_EXTRA if spear_style == "ice" else 0.0)
	var head := float(KINDS[spear_kind]["head"]) + (ICE_EXTRA if spear_style == "ice" else 0.0)
	var a := step * TAU / STEPS
	var u := Vector2.from_angle(a)
	# "Down" across the shaft stays down, so the lit side is always on top.
	var v := Vector2(-u.y, u.x) if u.x >= 0.0 else Vector2(u.y, -u.x)
	var half_w := 5.0
	var ext := Vector2(absf(u.x) * length * 0.5 + absf(v.x) * half_w, absf(u.y) * length * 0.5 + absf(v.y) * half_w)
	var r := Vector2i(ceili(ext.x) + 2, ceili(ext.y) + 2)
	var img := Image.create_empty(r.x * 2, r.y * 2, false, Image.FORMAT_RGBA8)
	var ice := spear_style == "ice"
	for y in r.y * 2:
		for x in r.x * 2:
			var d := Vector2(x + 0.5 - r.x, y + 0.5 - r.y)
			var s := d.dot(u) + length * 0.5
			var o := d.dot(v)
			if s < -0.5 or s > length + 0.5 or absf(o) > half_w:
				continue
			if cut and s > length - BITE:
				continue
			var c: Color
			if spear_kind == "war":
				c = _war_ice(s, o, length, head) if ice else _war_giant(s, o, length, head)
			else:
				c = _ride_ice(s, o, length, head) if ice else _ride_giant(s, o, length, head)
			if c.a > 0.0:
				img.set_pixel(x, y, c)
	_outline(img, ICE_INK if ice else INK)
	var used := img.get_used_rect()
	var out: Array = [ImageTexture.create_from_image(img.get_region(used)), Vector2(used.position) - Vector2(r)]
	_art[key] = out
	return out


## Wraps every painted pixel in a one-pixel ink line (sides and corners).
static func _outline(img: Image, ink: Color) -> void:
	var w := img.get_width()
	var h := img.get_height()
	var src := img.duplicate() as Image
	for y in h:
		for x in w:
			if src.get_pixel(x, y).a > 0.0:
				continue
			var near := false
			for o: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var q := Vector2i(x, y) + o
				if q.x >= 0 and q.y >= 0 and q.x < w and q.y < h and src.get_pixel(q.x, q.y).a > 0.0:
					near = true
					break
			if near:
				img.set_pixel(x, y, ink)


## A leaf-shaped point: its half-width at fraction q of the way from the
## socket to the tip.
static func _leaf(q: float, widest: float) -> float:
	return maxf(widest * pow(maxf(sin(PI * clampf(q, 0.0, 1.0)), 0.0), 0.7), 0.6 if q < 0.97 else 0.0)


## The giants' war spear: a red horsehair tassel, an ash shaft wrapped in red
## bands, a steel leaf with a bright upper edge.
static func _war_giant(s: float, o: float, length: float, head: float) -> Color:
	var head0 := length - head
	if s < 5.0:
		# The tassel: red horsehair flaring back from the butt.
		var w := 1.0 + (5.0 - s) * 0.45
		if absf(o) >= w:
			return Color(0, 0, 0, 0)
		if s < 2.0 and int(floorf(o + 4.0)) % 2 == 0:
			return Color("ff8a5c")
		return Color("e8503a") if o < 0.0 else Color("a33236")
	if s < head0:
		if o < -1.0 or o >= 1.0:
			return Color(0, 0, 0, 0)
		if fposmod(s - 6.0, 5.0) < 2.0 and s < head0 - 1.0:
			return Color("f0603e") if o < 0.0 else Color("a33236")
		return Color("c08a52") if o < 0.0 else Color("7a4a26")
	var q := (s - head0) / head
	if q < 0.16:
		return (Color("8b8fa3") if o < 0.0 else Color("5c6070")) if absf(o) < 1.5 else Color(0, 0, 0, 0)
	var w := _leaf((q - 0.16) / 0.84, 3.4)
	if absf(o) >= w:
		return Color(0, 0, 0, 0)
	if o < -w + 0.9:
		return Color("ffffff")
	if o < 0.0:
		return Color("e3e4ea")
	return Color("c9ccd8") if o < w * 0.45 else Color("8b8fa3")


## The giants' riding spear: a brass butt cap with a rope ring, a long
## golden shaft (the part you stand on) with dark leather wraps, a broad
## steel head.
static func _ride_giant(s: float, o: float, length: float, head: float) -> Color:
	var head0 := length - head
	if s < 2.0:
		return (Color("ffd76a") if o < 0.0 else Color("c98a2b")) if absf(o) < 1.6 else Color(0, 0, 0, 0)
	if s < head0:
		if o < -2.0 or o >= 2.0:
			return Color(0, 0, 0, 0)
		if s < 4.0 or s >= head0 - 3.0:
			return Color("fff2b0") if o < -1.0 else (Color("ffd76a") if o < 1.0 else Color("c98a2b"))
		for wrap: float in [12.0, 30.0]:
			if s >= wrap and s < wrap + 4.0:
				if o < -1.0:
					return Color("8a5a34")
				return Color("5e3a22") if (int(s) + int(floorf(o))) % 2 == 0 else Color("4a2c16")
		if o < -1.0:
			return Color("fbe2a6")
		if o < 0.0:
			return Color("eab45a")
		if o < 1.0:
			return Color("b47a2e") if int(s) % 9 == 4 else Color("cf9440")
		return Color("8a5a28")
	var q := (s - head0) / head
	if q < 0.14:
		return (Color("8b8fa3") if o < 0.0 else Color("5c6070")) if absf(o) < 2.5 else Color(0, 0, 0, 0)
	var w := _leaf((q - 0.14) / 0.86, 4.8)
	if absf(o) >= w:
		return Color(0, 0, 0, 0)
	if o < -w + 0.9:
		return Color("ffffff")
	if o < 0.0:
		return Color("e3e4ea")
	if absf(o) < 0.5 and q > 0.3 and q < 0.85:
		return Color("8b8fa3")
	return Color("c9ccd8") if o < w * 0.45 else Color("8b8fa3")


## An ice lance (war): a frosted crystal shaft with facets, a long shard of a
## point.
static func _war_ice(s: float, o: float, length: float, head: float) -> Color:
	var head0 := length - head
	if s < 3.0:
		var w := 1.0 + (3.0 - s) * 0.6
		if absf(o) >= w:
			return Color(0, 0, 0, 0)
		return Color("f2fdff") if (int(s) + int(floorf(o + 3.0))) % 2 == 0 else Color("8fd0f5")
	if s < head0:
		if o < -1.0 or o >= 1.0:
			return Color(0, 0, 0, 0)
		if fposmod(s - o * 1.5, 5.0) < 1.0:
			return Color("5fa8d8")
		return Color("e9fbff") if o < 0.0 else Color("98d6ff")
	return _shard((s - head0) / head, o, 2.6)


## An ice lance (riding): thicker, four rows of crystal to stand on.
static func _ride_ice(s: float, o: float, length: float, head: float) -> Color:
	var head0 := length - head
	if s < 3.0:
		return (Color("bfe9ff") if o < 0.0 else Color("5fa8d8")) if absf(o) < 2.4 else Color(0, 0, 0, 0)
	if s < head0:
		if o < -2.0 or o >= 2.0:
			return Color(0, 0, 0, 0)
		if fposmod(s - o * 1.5, 7.0) < 1.0:
			return Color("5fa8d8")
		if o < -1.0:
			return Color("f2fdff")
		if o < 0.0:
			return Color("bfe9ff")
		return Color("8fd0f5") if o < 1.0 else Color("5fa8d8")
	return _shard((s - head0) / head, o, 4.2)


## A crystal point, widest at its base, tapering straight to the tip.
static func _shard(q: float, o: float, widest: float) -> Color:
	if q < 0.1:
		return Color("5fa8d8") if absf(o) < widest * 0.55 else Color(0, 0, 0, 0)
	var w := maxf(widest * pow(1.0 - (q - 0.1) / 0.9, 0.85), 0.55 if q < 0.97 else 0.0)
	if absf(o) >= w:
		return Color(0, 0, 0, 0)
	if o < -w + 0.9:
		return Color("ffffff")
	if absf(o) < 0.5:
		return Color("e9fbff")
	return Color("bfe9ff") if o < 0.0 else Color("6fb7e8")


# --- sounds -----------------------------------------------------------------------

## The spears' sounds, made once with the game's little synth (any level
## that throws spears calls this as it builds; a spear calls it too).
static func ensure_sounds() -> void:
	if Audio.has_sfx("spear_throw"):
		return
	# A thrown war spear: an airy rush with a rising whistle.
	Audio.register("spear_throw", Audio._join([Audio._noise(0.32, 0.3, 2, true), Audio._sweep("triangle", 0.28, 520.0, 880.0, 0.16)]))
	Audio.register("spear_hiss", Audio._join([Audio._noise(0.22, 0.2, 1, true), Audio._sweep("triangle", 0.2, 1240.0, 760.0, 0.1)]))
	Audio.register("spear_ride", Audio._join([Audio._noise(0.45, 0.28, 5, true), Audio._sweep("triangle", 0.4, 150.0, 210.0, 0.2)]))
	Audio.register("spear_thud", Audio._join([Audio._thump(0.26, 0.85), Audio._noise(0.12, 0.45, 6, false), Audio._sweep("square", 0.07, 160.0, 80.0, 0.2)]))
	Audio.register("spear_wobble", Audio._sweep("square", 0.3, 150.0, 110.0, 0.14, 26.0))
	# Steel on steel: a bright clang with a ring to it.
	Audio.register("spear_clang", Audio._join([Audio._sweep("square", 0.05, 1500.0, 1150.0, 0.22), Audio._sweep("triangle", 0.32, 1980.0, 1900.0, 0.22, 9.0), Audio._noise(0.06, 0.3, 2, false)]))
	Audio.register("ice_shatter", Audio._join([Audio._noise(0.3, 0.4, 1, false), Audio._sweep("triangle", 0.18, 2600.0, 1400.0, 0.18), Audio._delay(Audio._sweep("triangle", 0.12, 3100.0, 2200.0, 0.12), 0.05)]))
	# A PERFECT: a quick bright arpeggio over the chain note.
	Audio.register("perfect", Audio._arp("square", [1568.0, 2093.0, 2637.0, 3136.0], 0.04, 0.16))
	if not Audio.has_sfx("rope"):
		Audio.register("rope", Audio._sweep("triangle", 0.25, 230.0, 160.0, 0.32, 24.0))
