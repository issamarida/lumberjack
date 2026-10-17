class_name StormDirector
extends Node2D
## Runs the storm over the Destroyed Forest: where the lightning lands, the
## wall of toppling trees at the end, and the dawn that ends it all.
##
## Lightning: on a steady beat the host picks one active lumberjack at
## random (among those with a scorch mark nearby) and arms one of the marks
## near them. The rate never changes with the size of the crew, and the
## storm never aims at anyone: it only ever strikes the fixed marks.
##
## The chase: the moment the first lumberjack steps past the last stand of
## old trunks, the host says when, and from then on the wall's x is a pure
## function of the shared level clock, so it is in the same place on every
## screen. In a room, anyone it catches becomes a seed and floats to the
## crew; if it catches everyone, the crew regroups at the lantern before the
## chase and the wall starts over. Solo, being caught sends Barnaby back to
## that lantern and the wall waits for him again.

const STRIKE_EVERY := 2.1
## A mark this close (x) to the chosen lumberjack can be struck.
const SPOT_REACH := 150.0
## A mark rests this long after a strike before it can be armed again.
const SPOT_REST := 2.4
const FAR_FLASH_EVERY := Vector2(5.0, 9.0)
const EDGE_SHADER := preload("res://shaders/backdrops/storm_edge.gdshader")

var level: Level
var storm: LevelStorm
var spots: Array[StrikeSpot] = []
var wall: TopplingWall
## Level clock when the wall set off (INF while it waits).
var chase_from := INF
## Lightning light: 1 the instant a bolt lands, fading fast (this machine).
var flash := 0.0
## Where the last flash lit the clouds (screen x).
var flash_x := 160.0
## A distant flash inside the clouds (cosmetic, every screen together).
var far_flash := 0.0
var far_x := 160.0
var _next_strike := 2.5
var _next_far := 4.0
var _rest := {}
var _said := {}
var _all_seeds := 0.0
var _last_x := {}
var _white: ColorRect
var _white_frames := 0
var _edge: ColorRect
var _rumble: AudioStreamPlayer
var _rims := {}
var _resolved := false
var _watched: Lumberjack
var _groan_t := 0.0


func _init(level_ref: Level, def_ref: LevelStorm) -> void:
	level = level_ref
	storm = def_ref
	name = "Storm"


func _ready() -> void:
	level.register(self, "storm")
	level.child_entered_tree.connect(_on_level_child)
	wall = TopplingWall.new(storm.CHASE_X - storm.WALL_LEAD, storm.WALL_STOP)
	wall.director = self
	level.add_child(wall)
	# One frame of white when a bolt lands, over everything but the menus.
	var top := CanvasLayer.new()
	top.layer = 6
	add_child(top)
	_white = ColorRect.new()
	_white.size = Vector2(320, 180)
	_white.color = Color(1.0, 0.97, 0.9, 0.9)
	_white.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_white.visible = false
	top.add_child(_white)
	# The wall's dust darkening the left edge of the screen when it is close
	# behind but out of view.
	var under := CanvasLayer.new()
	under.layer = 4
	add_child(under)
	_edge = ColorRect.new()
	_edge.size = Vector2(320, 180)
	_edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var edge_mat := ShaderMaterial.new()
	edge_mat.shader = EDGE_SHADER
	_edge.material = edge_mat
	_edge.visible = false
	under.add_child(_edge)
	_rumble = AudioStreamPlayer.new()
	_rumble.stream = StormSounds.rumble
	_rumble.bus = "SFX"
	_rumble.volume_db = -40.0
	add_child(_rumble)


## Storm debris gets its warm rim as it comes into the world.
func _on_level_child(node: Node) -> void:
	if node is Faller and (node as Faller).kind == "debris":
		_rim_faller.call_deferred(node)


func _rim_faller(f: Faller) -> void:
	if is_instance_valid(f) and f._sprite:
		f.add_child(StormDropper.Rim.new(f._sprite))


func add_spot(spot: StrikeSpot) -> void:
	spot.index = spots.size()
	spot.level = level
	spot.director = self
	spots.append(spot)


## The wall's leading edge (world x), the same on every machine.
func wall_x() -> float:
	if is_inf(chase_from):
		return -INF
	var run := maxf(level.clock - chase_from, 0.0)
	return minf(storm.CHASE_X - storm.WALL_LEAD + storm.WALL_SPEED * run, storm.WALL_STOP)


func chasing() -> bool:
	return not is_inf(chase_from)


# --- every frame ----------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if not level.active:
		return
	_watch_local()
	if Net.is_host():
		_host_tick(delta)


func _process(delta: float) -> void:
	_white.visible = _white_frames > 0
	if _white_frames > 0:
		_white_frames -= 1
	flash = maxf(flash - delta * 3.2, 0.0)
	far_flash = maxf(far_flash - delta * 2.4, 0.0)
	wall.front = wall_x()
	_creak(delta)
	_keep_rims()
	_update_rumble(delta)
	_update_edge()


## Before the chase, the old trunks ahead sway and groan as the crew nears
## them: fair warning of what is coming.
func _creak(delta: float) -> void:
	var me := Lumberjack.local_player
	var near := 0.0
	if me and not chasing():
		near = smoothstep(storm.CHASE_X - 360.0, storm.CHASE_X, me.global_position.x)
		if me.global_position.x > storm.TREELINE:
			near = 0.0
	wall.unease = near
	_groan_t -= delta
	if near > 0.15 and _groan_t <= 0.0:
		_groan_t = randf_range(2.2, 4.0) - near * 1.2
		Audio.play("groan" if randf() < 0.6 else "creak", lerpf(-16.0, -5.0, near), 0.1)


func _host_tick(delta: float) -> void:
	var runners := _runners()
	# Lightning, on a steady beat whatever the size of the crew.
	if level.clock >= _next_strike:
		_next_strike = level.clock + STRIKE_EVERY
		_pick_strike(runners)
	if level.clock >= _next_far:
		_next_far = level.clock + randf_range(FAR_FLASH_EVERY.x, FAR_FLASH_EVERY.y)
		level.broadcast(self, "_far", [randf_range(30.0, 290.0)])
	var lead := -INF
	var crossed := false
	for p: Lumberjack in runners:
		var x := p.global_position.x
		lead = maxf(lead, x)
		# Only walking past the old trunks counts (not a fall, not a respawn).
		var was: float = _last_x.get(p, x)
		crossed = crossed or (was < storm.CHASE_X and x >= storm.CHASE_X and x - was < 8.0)
		_last_x[p] = x
	# The crew's words, said once as the first of them gets there.
	for cue: Array in storm.CUES:
		if lead >= float(cue[0]) and not _said.has(cue[1]):
			_said[cue[1]] = true
			_say(cue[1], cue[2])
	# The first lumberjack past the old trunks sets the wall going.
	if not chasing() and crossed:
		level.broadcast(self, "_begin_chase", [level.clock])
	# Rooms: if the wall has everyone, the crew regroups and it starts over.
	if chasing() and Net.online:
		var all := not level.lumberjacks().is_empty()
		for node in level.lumberjacks():
			all = all and (node as Lumberjack).bubbled
		_all_seeds = _all_seeds + delta if all else 0.0
		if _all_seeds > 0.25:
			_all_seeds = -10.0
			level.broadcast(self, "_reset_chase")


## The lumberjacks who can be struck or set things off: here, awake, not seeds.
func _runners() -> Array:
	var out: Array = []
	for node in level.lumberjacks():
		var p := node as Lumberjack
		if p and not p.bubbled and not p.paused and p.visible:
			out.append(p)
	return out


func _pick_strike(runners: Array) -> void:
	var front := wall_x()
	var choices: Array = []   # [lumberjack, [spot indices]]
	for p: Lumberjack in runners:
		var near: Array = []
		for s in spots:
			var dx := absf(s.global_position.x - p.global_position.x)
			if dx < SPOT_REACH and level.clock >= float(_rest.get(s.index, -INF)) and s.global_position.x > front + 30.0:
				near.append(s.index)
		if not near.is_empty():
			choices.append(near)
	if choices.is_empty():
		return
	var near: Array = choices[randi() % choices.size()]
	var pick: int = near[randi() % near.size()]
	_rest[pick] = level.clock + StrikeSpot.WARN + SPOT_REST
	level.broadcast(self, "_arm", [pick, level.clock + StrikeSpot.WARN])


func _say(key: String, specs: Array) -> void:
	if DialogueBox.instance:
		DialogueBox.instance.start("l2_" + key, specs)


# --- the host's word, on every machine --------------------------------------------

func _arm(index: int, at: float) -> void:
	if index >= 0 and index < spots.size():
		spots[index].arm(at)


func _far(screen_x: float) -> void:
	far_flash = 1.0
	far_x = screen_x
	get_tree().create_timer(randf_range(0.6, 1.4), false).timeout.connect(func() -> void:
		Audio.play("thunder", -12.0, 0.1))


func _begin_chase(at: float) -> void:
	if chasing():
		return
	chase_from = at
	wall.restart()
	flash = 1.0
	flash_x = 60.0
	_white_frames = 1
	Audio.play("strike", -2.0)
	Audio.play("groan", 0.0)
	if Net.is_host():
		var again := _said.has("run")
		_said["run"] = true
		_say("run" if not again else "run_again", StormText.RUN if not again else StormText.RUN_AGAIN)


func _reset_chase() -> void:
	chase_from = INF
	_all_seeds = 0.0
	wall.restart()


## A bolt landed at world x (every machine): light the scene.
func lightning(world_x: float, distance: float) -> void:
	flash = maxf(flash, lerpf(1.0, 0.45, clampf(distance / 400.0, 0.0, 1.0)))
	var cam := get_viewport().get_camera_2d()
	var left := cam.get_screen_center_position().x - 160.0 if cam else 0.0
	flash_x = world_x - left
	if distance < 330.0:
		_white_frames = 1


# --- this machine's lumberjack ----------------------------------------------------

## Solo: caught by the wall (or lost in the chase some other way), Barnaby
## goes back to the lantern before the chase and the wall waits for him.
## Returns true if the wall has him.
func caught(pos: Vector2) -> bool:
	if not chasing() or pos.x >= wall_x():
		return false
	if Net.is_solo():
		_solo_retry()
	return true


## Solo: a fall or a faint during the chase also starts it over.
func lost_in_chase() -> void:
	if chasing() and Net.is_solo():
		_solo_retry()


func _solo_retry() -> void:
	_reset_chase()
	level.checkpoint_reached.emit(storm.CHASE_LANTERN)


func _watch_local() -> void:
	var me := Lumberjack.local_player
	if me != _watched:
		_watched = me
		if me and not me.fainted.is_connected(lost_in_chase):
			me.fainted.connect(lost_in_chase)
	if me == null:
		return
	# Out through the treeline: the storm breaks and the music settles.
	if not _resolved and me.global_position.x > storm.TREELINE:
		_resolved = true
		Audio.play_music("village", 3.5)


func _update_rumble(delta: float) -> void:
	var me := Lumberjack.local_player
	var want := -40.0
	if chasing() and me:
		var behind := me.global_position.x - wall_x()
		want = lerpf(-4.0, -22.0, clampf(behind / 500.0, 0.0, 1.0))
		if wall_x() >= storm.WALL_STOP:
			want = -40.0
	if want > -39.0 and not _rumble.playing and _rumble.stream:
		_rumble.play()
	_rumble.volume_db = move_toward(_rumble.volume_db, want, delta * 30.0)
	if _rumble.volume_db <= -39.5 and _rumble.playing:
		_rumble.stop()


## Every lumberjack in the run gets a warm rim of light while they are here.
func _keep_rims() -> void:
	for node in level.lumberjacks():
		var p := node as Lumberjack
		if p and not _rims.has(p):
			var rim := RimLight.new(p, self)
			level.add_child(rim)
			_rims[p] = rim
	for p: Variant in _rims.keys():
		if not is_instance_valid(p) or not (p as Node).is_inside_tree():
			(_rims[p] as Node).queue_free()
			_rims.erase(p)


## A dusty darkness creeping in at the left edge while the wall is close
## behind but out of view, pulsing faster the closer it gets.
func _update_edge() -> void:
	var me := Lumberjack.local_player
	var cam := get_viewport().get_camera_2d()
	var k := 0.0
	if chasing() and me and cam and wall_x() < storm.WALL_STOP:
		var gap := cam.get_screen_center_position().x - 160.0 - wall_x()
		if gap > 0.0 and gap < 280.0:
			k = 1.0 - gap / 280.0
	_edge.visible = k > 0.0
	var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 1000.0 * lerpf(4.0, 12.0, k))
	(_edge.material as ShaderMaterial).set_shader_parameter("amount", k * (0.75 + 0.25 * pulse))
