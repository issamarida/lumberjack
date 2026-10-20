class_name FrostRide
extends Node2D
## The end of the First Frost Pass: over the top of the mountain and a few
## steps down the far side stands a lodge; just past its door, the snowpack
## on the great peak behind settles with a deep thump, the shoulder lets go,
## and the crew rides the lodge's toboggan down the north face ahead of the
## avalanche.
##
##   CLIMB    nothing yet. The first lumberjack past the lodge door sets it
##            off.
##   ALARM    the slope breaks loose up on the peak and pours down over the
##            mountain they just climbed. Climb on the toboggan at the
##            brink. It sets off once everyone still standing is aboard, or
##            when the avalanche reaches the brink, whoever is left.
##   RIDING   the toboggan runs down the rail (FrostRail) on the shared
##            clock, the avalanche close behind. Jump the boughs (or chop
##            them clear), snatch the berries. A rider in the air stays over
##            the toboggan and always comes down on it again; only a bough
##            costs a heart.
##   LANDED   it buries its nose in the snowbank at the foot, the crew
##            flies off into the drifts, the avalanche spends itself
##            against the trees and its powder blows over.
##   SAFE     quiet. The way on is a few steps ahead.
##
## The host decides when it all goes (and starts it over if nobody made it:
## everyone back at the summit fire); every machine shows it the same from
## the shared clock, and looks after its own lumberjack.

enum Stage { CLIMB, ALARM, RIDING, LANDED, SAFE }

## The slope above the summit breaks this long after the thump, then pours
## down toward the brink at this speed.
const PRE_DELAY := 0.8
const PRE_SPEED := 44.0
## Everyone aboard this long, and off it goes.
const ABOARD := 0.4
## How far behind the sled the avalanche runs, start to finish.
const GAP_START := 150.0
const GAP_CLOSE := 76.0
const GAP_END := 120.0
## How long the snowbank throw carries the crew forward.
const THROW := 0.8
## The camera on the run: this far ahead of the sled, and halfway down to
## the ground twice as far ahead (less this much).
const LOOK_AHEAD := Vector2(112, 16)

static var instance: FrostRide

var level: Level
var rail: FrostRail
var sled: FrostSled
var avalanche: Avalanche
var slope: FrostSlope
## The brink (where the rail starts), where the slide breaks loose, the
## summit's campfire, and where the avalanche stops at the foot.
var brink := Vector2.ZERO
var cornice := Vector2.ZERO
## The mountain the crew climbs (the slide pours down it), and the x past
## the lodge's door that sets it all off.
var hill: FrostHill
var lodge_x := 0.0
var fire_x := 0.0
var stop_x := 0.0
## Camera bounds while climbing, and for the run down.
var climb_bounds := Rect2()
var ride_bounds := Rect2()
## Lines said along the way (Story specs), by key; the level hands them in.
var lines := {}

var stage := Stage.CLIMB
var alarm_at := INF
var launch_at := INF
var landed_at := INF
var _aboard := 0.0
var _flung := false
## Thrown off the sled into the snowbank: how long the throw still carries.
var _throw := 0.0
var _said := {}
var _reset_wait := 0.0
var _white: Node2D
var _whiteout := 0.0
var _gap_launch := GAP_START
## Where on the toboggan this machine's rider stands (x from its middle).
var _hop_dx := NAN
var _in_air := false


func _init() -> void:
	instance = self


func _exit_tree() -> void:
	if instance == self:
		instance = null


func _ready() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 6
	add_child(layer)
	_white = Node2D.new()
	_white.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_white.draw.connect(_draw_white)
	layer.add_child(_white)


func riding() -> bool:
	return stage == Stage.RIDING


# --- the host's word ------------------------------------------------------------

func _host_tick(delta: float) -> void:
	var now := level.clock
	match stage:
		Stage.CLIMB:
			if _anyone_past(lodge_x):
				level.broadcast(self, "_alarm", [now])
		Stage.ALARM:
			if sled.state == FrostSled.State.READY:
				_aboard = _aboard + delta if _all_aboard() else 0.0
				if _aboard >= ABOARD or (now > alarm_at + 2.0 and front_pre(now) >= brink.x - 26.0):
					level.broadcast(self, "_launch", [now + 0.05])
			if _all_back_at_fire() and front_pre(now) >= brink.x - 26.0:
				level.broadcast(self, "_reset", [])
		Stage.RIDING, Stage.LANDED:
			# Nobody made it: everyone is back at the summit fire.
			_reset_wait = _reset_wait + delta if _all_back_at_fire() else 0.0
			if _reset_wait > 1.0:
				_reset_wait = 0.0
				level.broadcast(self, "_reset", [])


func _anyone_past(x: float) -> bool:
	for node in level.lumberjacks():
		var j := node as Lumberjack
		if j and not j.bubbled and j.global_position.x > x:
			return true
	return false


func _all_aboard() -> bool:
	var any := false
	for node in level.lumberjacks():
		var j := node as Lumberjack
		if j == null or j.bubbled or j.paused:
			continue
		any = true
		if not sled.supports(j.global_position):
			return false
	return any


func _all_back_at_fire() -> bool:
	for node in level.lumberjacks():
		var j := node as Lumberjack
		if j == null:
			continue
		if j.bubbled or j.global_position.x > fire_x + 80.0:
			return false
	return true


# --- every machine ---------------------------------------------------------------

func _alarm(at: float) -> void:
	if stage != Stage.CLIMB:
		return
	stage = Stage.ALARM
	alarm_at = at
	Audio.play("whumpf", 0.0)
	Audio.play_music("avalanche", 0.5)
	_shake(4.0)
	# The cornice breaks away: a long crack, then a burst of powder along it.
	for k in 3:
		Fx.burst(level, cornice + Vector2(-40 + k * 40, 4 + k * 8), "puff", 18, 1.8, ["f4f8ff", "dfe8f8", "c3d0ee"], {
			"spread": 140.0, "speed": Vector2(20, 70), "gravity": Vector2(0, 50), "damping": Vector2(10, 20), "extents": Vector2(24, 6)})
	if Net.is_host():
		_say("alarm")


func _launch(at: float) -> void:
	if stage != Stage.ALARM:
		return
	var gap := sled.global_position.x - front_pre(at)
	_gap_launch = clampf(gap, GAP_CLOSE, 400.0)
	stage = Stage.RIDING
	launch_at = at
	_hop_dx = NAN
	sled.launch(at)
	level.bounds = ride_bounds
	_flung = false
	if Net.is_host():
		_say("launch")


func _reset() -> void:
	stage = Stage.CLIMB
	alarm_at = INF
	launch_at = INF
	landed_at = INF
	_aboard = 0.0
	_whiteout = 0.0
	_said.erase("alarm")
	_said.erase("launch")
	sled.reset_to_ready()
	avalanche.front = -INF
	avalanche.power = 0.0
	level.bounds = climb_bounds
	Audio.play_music("frost", 1.5)


## Where the slide's front is before the sled sets off: pouring down the
## shoulder from the cornice toward the brink.
func front_pre(t: float) -> float:
	if is_inf(alarm_at):
		return -INF
	return cornice.x + PRE_SPEED * maxf(t - alarm_at - PRE_DELAY, 0.0)


## Where it is once the sled is off: always some way behind, closing in on
## the steep middle of the run, then stopping against the trees at the foot.
func front_ride(t: float) -> float:
	var d := FrostRail.distance_at(t - launch_at)
	var f := clampf(d / rail.length, 0.0, 1.0)
	var close := exp(-pow((f - 0.62) / 0.14, 2.0))
	var want := lerpf(GAP_START, GAP_END, f) - (GAP_START - GAP_CLOSE) * close
	var gap := lerpf(_gap_launch, want, smoothstep(0.0, 2.5, t - launch_at))
	var x := rail.point_at(d).x - gap
	return minf(x, stop_x)


func _physics_process(delta: float) -> void:
	if level == null:
		return
	var now := level.clock
	if Net.is_host() and level.active:
		_host_tick(delta)
	if stage == Stage.RIDING and sled.state == FrostSled.State.LANDED:
		_land(now)
	_show_avalanche(now)
	_look_after_mine()
	if stage == Stage.LANDED and now > landed_at + 3.6:
		stage = Stage.SAFE
		Audio.play("safe", -4.0)
		Audio.play_music("frost", 3.0)
		if Net.is_host():
			_say("safe")
	if stage == Stage.ALARM or stage == Stage.RIDING:
		var r := avalanche.rumble()
		if r > 0.3 and int(now * 10.0) % 3 == 0:
			_shake(1.0 + r * 1.5)


func _land(now: float) -> void:
	stage = Stage.LANDED
	landed_at = now
	_shake(3.0)


func _show_avalanche(now: float) -> void:
	match stage:
		Stage.CLIMB:
			avalanche.power = 0.0
			avalanche.front = -INF
		Stage.ALARM:
			var fx := front_pre(now)
			avalanche.front = fx
			avalanche.power = clampf((now - alarm_at - PRE_DELAY + 0.6) / 0.8, 0.0, 1.0)
			# Down the shoulder of the peak, over the mountain they climbed
			# (whichever is higher), down to the lodge and the brink.
			var g := _pre_ground(fx)
			avalanche.ground = Vector2(fx, g)
			avalanche.slope = clampf((_pre_ground(fx + 4.0) - g) / 4.0, -0.5, 1.2)
		Stage.RIDING, Stage.LANDED, Stage.SAFE:
			var fx := front_ride(now) if stage == Stage.RIDING else stop_x
			avalanche.front = fx
			var g := rail.ground_at(fx)
			avalanche.ground = Vector2(fx, g)
			avalanche.slope = clampf((g - rail.ground_at(fx - 40.0)) / 40.0, 0.0, 1.2)
			if stage != Stage.RIDING:
				# It spends itself; its powder blows over the crew.
				var since := now - landed_at
				avalanche.power = clampf(1.0 - (since - 1.2) / 2.2, 0.0, 1.0)
				_whiteout = clampf(1.0 - absf(since - 1.4) / 1.0, 0.0, 1.0) * 0.8
			else:
				avalanche.power = 1.0
	_white.queue_redraw()


## This machine's lumberjack on the run: carried along in the air with the
## sled (so a jump comes down on it again), thrown back on if he falls off,
## and flung off into the snowbank when it stops. A seed rides along above.
func _look_after_mine() -> void:
	var me := Lumberjack.local_player
	if me == null or me.fly:
		return
	me.full_jumps = stage == Stage.RIDING
	if stage == Stage.LANDED and not _flung:
		me.in_wind = false
		me.wind = 0.0
		# Off over the nose and into the drifts: anyone on it (the frame it
		# stops they may be a step behind it), or mid-hop over it, as they
		# come down.
		var p := me.global_position
		var over := absf(p.x - sled.global_position.x) <= FrostSled.W / 2.0 + 6.0 and p.y <= sled.global_position.y + 8.0
		if over and (me.is_on_floor() or me.riding_on() == sled):
			_flung = true
			me.fling(Vector2(120.0, -190.0))
			_throw = THROW
		elif not over or me.bubbled:
			_flung = true
		return
	if _throw > 0.0:
		_throw = maxf(_throw - get_physics_process_delta_time(), 0.0)
		me.in_wind = _throw > 0.0 and not me.is_on_floor()
		me.wind = 170.0 * _throw / THROW if me.in_wind else 0.0
		return
	if stage != Stage.RIDING:
		return
	var at := sled.global_position
	if me.bubbled:
		# A seed keeps up with the sled, drifting to the crew on it.
		if me.global_position.distance_to(at) > 120.0:
			me.global_position = at + Vector2(-20, -34)
		else:
			me.global_position += sled.carry(Vector2.ZERO)
		return
	if me.riding_on() == sled:
		me.in_wind = false
		me.wind = 0.0
		if _in_air:
			# Just landed: on the very spot they left (the landing frame did
			# not carry them along with it).
			_in_air = false
			me.global_position.x = at.x + _hop_dx
		_hop_dx = clampf(me.global_position.x - at.x, -FrostSled.W / 2.0 + 3.0, FrostSled.W / 2.0 - 3.0)
		return
	_in_air = true
	# In the air over the run (a hop over a bough, a knock): kept over the
	# toboggan where they left it, so they always come down on it again.
	me.in_wind = false
	me.wind = 0.0
	if is_nan(_hop_dx):
		_hop_dx = clampf(me.global_position.x - at.x, -FrostSled.W / 2.0 + 3.0, FrostSled.W / 2.0 - 3.0)
	me.global_position.x = at.x + _hop_dx
	me.velocity.x = 0.0
	# Somehow below it (a frame's jitter on a steep bit): straight back on.
	if me.global_position.y > at.y + 6.0:
		me.seat_on(sled, at + Vector2(_hop_dx, 0))


func _sled_speed_x() -> float:
	var t := level.clock - launch_at
	var dt := 1.0 / Engine.physics_ticks_per_second
	return (rail.point_at(FrostRail.distance_at(t)).x - rail.point_at(FrostRail.distance_at(t - dt)).x) / dt


## Pre-launch: the slide has reached someone (they are buried: out).
func caught(pos: Vector2) -> bool:
	if stage == Stage.ALARM:
		var fx := front_pre(level.clock)
		return not is_inf(fx) and avalanche.power > 0.5 and pos.x < fx - 4.0 and pos.x > cornice.x
	if stage == Stage.RIDING:
		# Left behind at the summit as the sled went: the slide comes over
		# them (only up there and on the way down, never back along the pass).
		return pos.x > fire_x + 120.0 and pos.x < front_ride(level.clock) - 4.0
	return false


## The snow the slide runs on before the toboggan is off: the peak's flank,
## or the mountain's top where that stands higher.
func _pre_ground(x: float) -> float:
	var g := slope.shoulder_top(x) if x < slope.shoulder.end.x else INF
	if hill:
		g = minf(g, hill.top_at(x))
	return brink.y if is_inf(g) else g


## Where the camera looks: up at the slope as it breaks, then ahead of the
## sled all the way down, then at the snowbank as the powder settles.
func camera_focus() -> Variant:
	var now := level.clock
	match stage:
		Stage.ALARM:
			# Up at the shoulder as it breaks, then on the crew with the
			# slide in the corner of the frame, closing in.
			if now < alarm_at + 2.2:
				return Vector2(brink.x - 270.0, brink.y - 70.0)
			var me := Lumberjack.local_player
			if me and not me.bubbled:
				var fx := front_pre(now)
				var lean := clampf((me.global_position.x - fx) * 0.35, 0.0, 70.0)
				return Vector2(me.global_position.x + 20.0 - lean, me.global_position.y - 40.0)
		Stage.RIDING:
			# Well ahead and down the slope: at full speed what is coming is
			# on screen a second and a half before it arrives, and on the
			# steep runs the ground ahead is in view, not under the frame.
			# (Never so far down that the top of a hop leaves the frame:
			# the design frame is 180 high, a hop rises about 60 over it.)
			var at := sled.global_position
			var ahead := rail.ground_at(at.x + LOOK_AHEAD.x * 2.0)
			var y := minf(lerpf(at.y - 24.0, ahead - LOOK_AHEAD.y, 0.5), at.y + 2.0)
			return Vector2(at.x + LOOK_AHEAD.x, y)
		Stage.LANDED:
			return rail.end() + Vector2(90, -40)
	return null


func _say(key: String) -> void:
	if _said.has(key) or not lines.has(key) or DialogueBox.instance == null:
		return
	_said[key] = true
	DialogueBox.instance.start("frost_" + key, lines[key], {"pause": false})


func _shake(amount: float) -> void:
	var main := level.get_parent()
	if main and main.has_method("_add_shake"):
		main.call("_add_shake", amount)


## The avalanche's powder blowing over the crew at the foot: the whole
## screen whites out for a moment, in dithered steps.
func _draw_white() -> void:
	if _whiteout <= 0.0:
		return
	var level_i := clampi(roundi(_whiteout * 4.0), 0, 4)
	if level_i <= 0:
		return
	var tex: Texture2D = Sprites.dither_set()[level_i]
	_white.draw_texture_rect(tex, Rect2(Vector2.ZERO, View.size), true, Color(0.93, 0.96, 1.0, 0.9))
