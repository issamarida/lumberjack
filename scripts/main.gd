extends Node2D
## Wires the game together: backdrop, world, crew, camera, light, menus, and
## the campaign's flow from one level to the next.
##
## Layers, back to front:
##   -10  backdrop shader (each level's sky and parallax scenery)
##     0  world (the level, the crew, falling things, particles, ferns)
##     5  god rays (additive)
##     7  the film grade (FilmGrade: colour, vignette, grain), over everything
##        drawn so far and under all text
##     8  cutscenes and dialogue
##    10  HUD, the cinema letterbox and menus
##
## The picture is drawn on a 320x180 grid at a whole-number scale (View); a
## window of another shape shows a little more world instead of black bars.
## The camera only ever stands on whole pixels, so the world, the backdrop
## and every sprite move together, one game pixel at a time.
##
## Solo play is a room of one that never touches the network. In a room the
## host runs the flow: it tells every machine which level to load, waits
## until all of them have built it, then says go. Each machine drives its
## own lumberjack and its own camera; everyone else is a puppet.

enum State { TITLE, LOADING, CUTSCENE, PLAYING, PAUSED, CARD, HOME }

const BACKDROP := preload("res://shaders/backdrop.gdshader")
const GOD_RAYS := preload("res://shaders/god_rays.gdshader")
const LOOK := Vector2(22, -26)
## How quickly the camera catches up, across and up and down (per second).
const CAM_EASE := Vector2(6.0, 4.2)
## Turning around pans the look-ahead across at this speed (px/s).
const LOOK_TURN := 64.0
## In the air the camera keeps its height while he stays within this band
## of it (px above, px below), so a hop doesn't bob the whole world. Falls
## and big launches still carry it along.
const AIR_BAND := Vector2(30, 14)
## A level opens on the way ahead, then settles on the crew.
const ESTABLISH := 2.2
## Rooms: everyone a seed this long means the crew regroups at the checkpoint.
const REGROUP_AFTER := 0.5

var state := State.TITLE
var level: Level
var def: LevelDef
## This machine's lumberjack.
var player: Lumberjack
## peer id -> Lumberjack, for everyone in the run.
var crew := {}
var camera: Camera2D
var hud: Hud
var overlay: Overlay

var _backdrop: ShaderMaterial
var _rays: ShaderMaterial
var _rays_rect: ColorRect
var _grade: FilmGrade
var _ambient: Node2D
var _fireflies: CPUParticles2D
var _tint: CanvasModulate
var _foreground: Foreground
var _crew_root: Node2D
var _ui: CanvasLayer
var _story: Cutscene
var _checkpoint := Vector2.ZERO
var _shake := 0.0
var _busy := false
var _progress := 0.0
var _serial := 0
## Host: who has finished loading the current level, and whether its opening
## cutscene is over.
var _loaded := {}
var _opening_done := true
var _finishing := false
var _all_bubbled := 0.0
## The camera: where it is (smoothed, before rounding), its eased look-ahead,
## the height it settles at, and the establishing move at a level's start.
var _cam := Vector2.ZERO
var _look_x := 0.0
var _cam_y := 0.0
var _establish := 0.0
var _establish_from := Vector2.ZERO
var _cinema: Cinema
## The idle Barnaby on the title screen belongs to no run; a run starts
## with a fresh crew (he was built before any room existed).
var _title_crew := false


func _ready() -> void:
	# Network diagnostics from the command line (-- --net-check, or the probe
	# it starts): no world, just the check, then quit with its exit code.
	if NetCheck.from_command_line(self):
		set_process(false)
		set_physics_process(false)
		set_process_unhandled_input(false)
		return
	_backdrop = _fullscreen_layer(-10, BACKDROP).material as ShaderMaterial
	_crew_root = Node2D.new()
	_crew_root.name = "Crew"
	add_child(_crew_root)

	View.refresh(get_tree())
	camera = Camera2D.new()
	# Smoothed here instead (see _follow_camera), so it can land on whole pixels.
	camera.position_smoothing_enabled = false
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	add_child(camera)
	_fireflies = _make_fireflies()
	camera.add_child(_fireflies)
	_tint = CanvasModulate.new()
	add_child(_tint)

	_rays_rect = _fullscreen_layer(5, GOD_RAYS)
	_rays = _rays_rect.material as ShaderMaterial
	var film := CanvasLayer.new()
	film.layer = 7
	add_child(film)
	_grade = FilmGrade.new()
	film.add_child(_grade)

	_ui = CanvasLayer.new()
	_ui.layer = 10
	add_child(_ui)
	hud = Hud.new()
	hud.visible = false
	_ui.add_child(hud)
	_cinema = Cinema.new()
	_ui.add_child(_cinema)
	overlay = Overlay.new()
	_ui.add_child(overlay)
	add_child(DialogueBox.new())
	Settings.view_changed.connect(_on_window)
	_on_window()

	overlay.solo_requested.connect(_on_solo_requested)
	overlay.chapter_requested.connect(_on_chapter_requested)
	overlay.start_requested.connect(_host_start)
	overlay.resume_requested.connect(_resume)
	overlay.checkpoint_requested.connect(_back_to_checkpoint)
	overlay.title_requested.connect(_back_to_title)
	overlay.lobby_requested.connect(_back_to_lobby)
	Net.message.connect(_on_message)
	Net.peer_gone.connect(_on_peer_gone)
	Net.left.connect(_on_left_room)
	Settings.changed.connect(_apply_settings)

	_title_world()
	_apply_settings()
	overlay.open(Overlay.Screen.TITLE)
	overlay.reveal()


func _physics_process(delta: float) -> void:
	_follow_camera(delta)
	if _shake > 0.0:
		_shake = maxf(_shake - delta * 6.0, 0.0)
		camera.offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)).round() * ceilf(_shake)
	else:
		camera.offset = Vector2.ZERO
	if state == State.PLAYING or state == State.PAUSED:
		_watch_crew(delta)


func _process(delta: float) -> void:
	if level == null:
		return
	# Every place is laid out on the 320x180 design frame around the camera's
	# centre; a larger window just sees past its edges (View.margin).
	var top_left := camera.get_screen_center_position() - View.DESIGN / 2.0
	_backdrop.set_shader_parameter("cam", top_left)
	_rays.set_shader_parameter("cam_x", top_left.x)
	if _foreground:
		_foreground.follow(top_left.x)
	_progress = def.progress(top_left)
	_tint.color = def.sky(_backdrop, _rays, _progress, top_left)
	_grade.set_grade(def.grade, def.grade_mix)
	var flies := def.fireflies(_progress)
	_fireflies.modulate.a = flies
	_fireflies.emitting = Settings.leaves and flies > 0.05
	if state == State.PLAYING:
		Run.time += delta
	_update_hud()


func _unhandled_input(event: InputEvent) -> void:
	if state == State.PLAYING and event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		_pause()
	elif state == State.PLAYING and event.is_action_pressed("checkpoint") and not (player and player.paused):
		get_viewport().set_input_as_handled()
		_back_to_checkpoint()


## The window changed shape or size: the grid follows it (View), and the
## layers that are laid out on the design frame stay centred.
func _on_window() -> void:
	View.refresh(get_tree())
	_ui.offset = View.margin
	hud.queue_redraw()
	overlay.queue_redraw()
	_cinema.queue_redraw()
	if level:
		_snap_camera()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and state == State.PLAYING and not Net.online:
		_pause()


# --- the campaign flow ----------------------------------------------------------

func _on_solo_requested(fresh: bool) -> void:
	Net.leave("")
	_host_start(fresh)


## Solo: replay one level of the road, and on from there (the campaign
## save is left alone).
func _on_chapter_requested(n: int) -> void:
	Net.leave("")
	Run.start_chapter(n)
	Net.admit_waiting()
	Net.set_in_run(true)
	_host_load(n, "")


## Host (or solo): begin the run, from Level 1 or the saved level.
func _host_start(fresh: bool) -> void:
	if not Net.is_host():
		return
	if fresh:
		Run.reset()
	else:
		Run.continue_saved()
	Net.admit_waiting()
	Net.set_in_run(true)
	_host_load(Run.level, "intro" if fresh and Run.level == 1 else "")


## Host: tell every machine to load level `n` (with an opening cutscene).
func _host_load(n: int, story: String) -> void:
	Net.set_in_run(true)
	Net.admit_waiting()
	_serial += 1
	_loaded.clear()
	_finishing = false
	var opening := story if story != "" else Campaign.make(n).opening
	_opening_done = opening == ""
	Run.level = n
	Run.note_reached(n)
	Net.broadcast("load", [n, _serial, Run.snapshot(), opening])


func _on_message(kind: String, args: Array) -> void:
	match kind:
		"load":
			_on_load(args[0], args[1], args[2], args[3])
		"loaded":
			if Net.is_host() and int(args[0]) == _serial:
				_loaded[Net.sender] = true
				_maybe_go()
		"go":
			if int(args[0]) == _serial:
				_on_go()
		"exit":
			if Net.is_host() and int(args[0]) == _serial and state == State.PLAYING and not _finishing:
				_finishing = true
				Net.broadcast("finish", [_serial])
		"finish":
			if int(args[0]) == _serial:
				_on_finish()
		"home":
			if int(args[0]) == _serial and state == State.PLAYING:
				_on_home(args[1])
		"regroup":
			if int(args[0]) == _serial:
				_regroup()
		"to_lobby":
			_return_to_lobby()


func _on_load(n: int, serial: int, snapshot: Dictionary, opening: String) -> void:
	_serial = serial
	if not Net.is_host():
		Run.apply_snapshot(snapshot)
	Run.playing = true
	state = State.LOADING
	hud.visible = false
	overlay.open(Overlay.Screen.NONE)
	get_tree().paused = false
	overlay.curtain(func() -> void:
		_build_level(n)
		_build_crew()
		Net.report_built()
		if opening != "":
			_play_story(opening)
		Net.to_host("loaded", [serial]))


## Host: once everyone has the level (and the opening has played), go.
func _maybe_go() -> void:
	if not Net.is_host() or state not in [State.LOADING, State.CUTSCENE] or not _opening_done:
		return
	for peer: int in Net.players():
		if not _loaded.has(peer):
			return
	Net.broadcast("go", [_serial])


func _on_go() -> void:
	if _story:
		_story.queue_free()
		_story = null
		overlay.reveal()
	state = State.PLAYING
	hud.visible = true
	level.clock = 0.0
	level.active = true
	_checkpoint = level.start_for(_crew_index())
	_open_shot()
	var wait := def.begin(level)
	if wait > 0.0:
		get_tree().create_timer(wait, false).timeout.connect(func() -> void:
			if player and state == State.PLAYING:
				player.controllable = true)
	elif player:
		player.controllable = true


func _on_finish() -> void:
	state = State.CARD
	if player:
		player.controllable = false
		# A few more steps on the way out, as the frame closes in (only where
		# there is ground to walk on).
		var ahead := player.global_position.x + 36.0 * player.facing
		var ground := level.surface_below(ahead, player.global_position.y - 4.0)
		if player.is_on_floor() and not player.bubbled and absf(ground - player.global_position.y) < 3.0:
			player.auto_walk_to = ahead
	hud.visible = false
	_cinema.close_level()
	Audio.duck(-6.0, 1.0)
	var n := def.number
	get_tree().create_timer(0.8, false).timeout.connect(func() -> void:
		if state == State.CARD and def and def.number == n:
			_show_card(n))


func _show_card(n: int) -> void:
	Audio.play("card")
	overlay.show_card({
		"number": n, "title": def.title,
		"carvings": "%d/%d" % [Run.carvings_in(n), level.carving_total],
		"mangoes": str(Run.mangoes),
		"next": Campaign.title_of(n + 1) if n < Campaign.LEVELS else "",
	})
	if Net.is_host():
		Run.save_progress(n)
		get_tree().create_timer(3.4, false).timeout.connect(func() -> void:
			if state == State.CARD and n < Campaign.LEVELS:
				_host_load(n + 1, ""))


func _play_story(story: String) -> void:
	state = State.CUTSCENE
	# (Never two films at once: an old one left behind would keep its last,
	# black frame over everything.)
	if _story:
		_story.queue_free()
	_story = Cutscene.new(story)
	add_child(_story)
	_story.finished.connect(func() -> void:
		if Net.is_host():
			_opening_done = true
			_maybe_go())


# --- building a level -----------------------------------------------------------

func _build_level(n: int) -> void:
	if DialogueBox.instance:
		DialogueBox.instance.dismiss()
	if level:
		level.queue_free()
		remove_child(level)
	if _foreground:
		_foreground.queue_free()
		_foreground = null
	for child in get_children():
		if child is Faller or child is CPUParticles2D:
			child.queue_free()
	def = Campaign.make(n)
	# Every level starts from the shafts' usual thresholds (its sky() may set
	# its own).
	_rays.set_shader_parameter("glow", Vector2(0.55, 0.88))
	_rays.set_shader_parameter("wash", 0.7)
	_rays.set_shader_parameter("veil", 0.8)
	_backdrop.set_shader_parameter("night", 0.0)
	level = Level.new(def, _serial)
	add_child(level)
	move_child(level, _crew_root.get_index())
	level.checkpoint_reached.connect(func(pos: Vector2) -> void: _checkpoint = pos)
	level.mango_collected.connect(_on_mango)
	level.carving_found.connect(func(_jack: int, _i: int) -> void: hud.pulse_carving())
	level.exit_reached.connect(func() -> void: Net.to_host("exit", [_serial]))
	level.home_reached.connect(func(x: float) -> void: Net.broadcast("home", [_serial, x]))
	level.crew_moved.connect(_on_crew_moved)
	if def.foreground in ["jungle", "ferns"]:
		_foreground = Foreground.new(level.width, def.foreground == "jungle", def.forest_clear)
		add_child(_foreground)
	_backdrop.shader = def.backdrop
	_reset_backdrop_params()
	_backdrop.set_shader_parameter("margin", View.margin)
	_grade.snap()
	_set_ambient()
	_apply_settings()
	Audio.play_music(def.music)
	Audio.duck(0.0, 0.6)
	_cinema.reset()
	camera.limit_left = int(level.bounds.position.x)
	camera.limit_right = int(level.bounds.end.x)
	camera.limit_top = int(level.bounds.position.y)
	camera.limit_bottom = int(level.bounds.end.y)


## Everyone in the run gets a lumberjack, standing at the start in crew order.
func _build_crew() -> void:
	if _title_crew:
		_clear_crew()
		_title_crew = false
	var peers := Net.players()
	for peer: int in crew.keys():
		if peer not in peers:
			_drop(crew[peer])
			crew.erase(peer)
	for i in peers.size():
		var peer: int = peers[i]
		var jack := Net.jack_of(peer)
		var j: Lumberjack = crew.get(peer)
		if j == null or j.jack != jack or j.is_local != (peer == Net.my_id()):
			if j:
				_drop(j)
			j = Lumberjack.new(peer, jack, peer == Net.my_id())
			j.name = "P%d" % peer
			j.position = level.start_for(i)
			_crew_root.add_child(j)
			crew[peer] = j
			if j.is_local:
				_wire_player(j)
		j.respawn(level.start_for(i), true)
		j.controllable = false
		j.auto_walk_to = INF
		j.pose = ""
		j.set_hidden(false)
	player = crew.get(Net.my_id())
	_snap_camera()


func _wire_player(j: Lumberjack) -> void:
	j.hurt.connect(_on_hurt)
	j.fainted.connect(_on_fainted)
	j.landed.connect(func(impact: float) -> void:
		if impact > 250.0:
			_add_shake(1.2))


func _clear_crew() -> void:
	for peer: int in crew:
		_drop(crew[peer])
	crew.clear()
	player = null


## Out of the tree at once, so a newcomer can take the same name (network
## sync finds lumberjacks by their path, /Main/Crew/P<peer>).
func _drop(j: Node) -> void:
	if j.get_parent():
		j.get_parent().remove_child(j)
	j.queue_free()


## The title screen sits over Level 1 with Barnaby waiting at the start.
func _title_world() -> void:
	_serial += 1
	_build_level(1)
	_clear_crew()
	var j := Lumberjack.new(1, Crew.BARNABY, true)
	j.name = "P1"
	j.position = level.start
	_crew_root.add_child(j)
	crew[1] = j
	player = j
	_title_crew = true
	_wire_player(j)
	_snap_camera()
	# The menu sits over the first sign; the title keeps the scenery clear.
	for child in level.get_children():
		if child is Signpost:
			(child as Signpost).visible = false


func _crew_index() -> int:
	return maxi(Net.players().find(Net.my_id()), 0)


# --- watching over the crew -----------------------------------------------------

func _watch_crew(delta: float) -> void:
	if player == null or level == null:
		return
	if state == State.PLAYING and not _busy and not player.bubbled and not player.fly and def.is_out(player.global_position, _checkpoint):
		_fell()
	# Rooms: straying too far behind the crew makes you a seed that floats to them.
	if Net.online and def.leash > 0.0 and state == State.PLAYING and not player.bubbled and not player.fly and player.controllable:
		var mine := def.distance_along(player.global_position)
		for j: Lumberjack in crew.values():
			if j != player and not j.bubbled and def.distance_along(j.global_position) - mine > def.leash:
				player.become_bubble()
				break
	# Host: if every lumberjack is a seed at once, the crew regroups.
	if Net.online and Net.is_host() and state == State.PLAYING:
		var all := crew.size() > 0
		for j: Lumberjack in crew.values():
			all = all and j.bubbled
		_all_bubbled = _all_bubbled + delta if all else 0.0
		if _all_bubbled > REGROUP_AFTER:
			_all_bubbled = -10.0
			Net.broadcast("regroup", [_serial])


func _on_crew_moved(to: Vector2, new_bounds: Rect2) -> void:
	_busy = true
	overlay.curtain(func() -> void:
		# New bounds only once the screen is dark, so the place never flashes up.
		level.bounds = new_bounds
		if player:
			player.respawn(to + level.def.start_offset(_crew_index()), false)
		_snap_camera()
		_busy = false)


func _regroup() -> void:
	_busy = true
	overlay.curtain(func() -> void:
		if player:
			player.respawn(_checkpoint + Vector2(_crew_index() * 12, 0), true)
		_snap_camera()
		_all_bubbled = 0.0
		_busy = false)


## Out of the level (into the void, the river, the falling forest): it
## costs a heart, and back he goes to the last checkpoint (in a room, as a
## seed to the crew). The last heart is a faint, as from any other hurt.
func _fell() -> void:
	_add_shake(2.5)
	if player.lose_heart():
		return  # fainted: _on_fainted takes it from here
	if Net.is_solo():
		_respawn(false)
	else:
		player.become_bubble()


## Back to the last checkpoint on request (the pause menu, or R / Select):
## no heart lost, nothing else reset. For a lumberjack who is stuck, lost or
## just wants another run at a jump.
func _back_to_checkpoint() -> void:
	if state == State.PAUSED or (player and player.paused):
		_resume()
	if state != State.PLAYING or _busy or player == null or player.bubbled or player.fly or not player.controllable:
		return
	Audio.play("seed", -6.0)
	_respawn(false)


func _respawn(refill: bool) -> void:
	_busy = true
	player.controllable = false
	overlay.curtain(func() -> void:
		player.respawn(_checkpoint, refill)
		_snap_camera()
		Fx.puff(self, _checkpoint + Vector2(0, -6))
		player.controllable = state == State.PLAYING
		_busy = false)


func _on_hurt(hp: int) -> void:
	hud.set_hp(hp)
	if hp < Lumberjack.MAX_HP:
		_add_shake(2.0)


func _on_fainted() -> void:
	if not Net.is_solo():
		player.become_bubble()
		return
	_busy = true
	player.controllable = false
	get_tree().create_timer(0.6, false).timeout.connect(_respawn.bind(true))


func _on_mango(jack: int) -> void:
	Run.mangoes += 1
	Run.add(jack, "mangoes")
	hud.pulse_mango()


func _on_peer_gone(peer: int, _jack: int) -> void:
	# Host: whoever left can no longer hold up a level that is loading.
	_maybe_go()
	var j: Lumberjack = crew.get(peer)
	if j == null:
		return
	# A puff of leaves, and they are gone. The run carries on.
	Fx.leaf_burst(self, j.global_position + Vector2(0, -8), 10)
	Fx.puff(self, j.global_position + Vector2(0, -8), 10)
	Audio.play("pop")
	_drop(j)
	crew.erase(peer)


# --- home -----------------------------------------------------------------------

func _on_home(door_x: float) -> void:
	state = State.HOME
	for j: Lumberjack in crew.values():
		j.controllable = false
	if player:
		player.auto_walk_to = door_x
	var tw := create_tween()
	tw.tween_interval(0.7)
	tw.tween_callback(func() -> void:
		if player:
			player.go_inside()
		level.cabin.welcome()
		Audio.play("home"))
	tw.tween_interval(1.6)
	tw.tween_callback(func() -> void:
		overlay.curtain(func() -> void:
			hud.visible = false
			Run.save_progress(Campaign.LEVELS)
			var ending := Cutscene.new("ending")
			add_child(ending)
			_story = ending
			ending.finished.connect(func() -> void:
				overlay.show_home(_end_stats()))))


func _end_stats() -> Dictionary:
	var t := int(Run.time)
	var rows: Array = []
	for peer: int in Net.players():
		var jack := Net.jack_of(peer)
		var s := Run.ensure(jack)
		rows.append({"jack": jack, "name": Net.name_of(peer) if Net.online else Crew.name_of(jack),
			"mangoes": int(s["mangoes"]), "chopped": int(s["chopped"]), "carvings": int(s["carvings"]),
			"chain": int(s["chain"]), "bubbles": int(s["bubbles"]), "joined": int(s["joined"])})
	return {"time": "%d:%02d" % [t / 60, t % 60], "players": rows, "carvings": Run.carvings_total(), "mangoes": Run.mangoes}


# --- menus ----------------------------------------------------------------------

func _pause() -> void:
	if _busy or player == null:
		return
	if Net.online:
		# A room never stops: only this player steps aside, safe and still.
		player.paused = true
		overlay.open(Overlay.Screen.PAUSE)
		return
	state = State.PAUSED
	get_tree().paused = true
	Audio.muffle(true)
	overlay.open(Overlay.Screen.PAUSE)


func _resume() -> void:
	if player:
		player.paused = false
	if state == State.PAUSED:
		state = State.PLAYING
	get_tree().paused = false
	Audio.muffle(false)
	overlay.open(Overlay.Screen.NONE)


func _back_to_title(message := "") -> void:
	overlay.curtain(func() -> void:
		get_tree().paused = false
		Audio.muffle(false)
		if Net.online:
			Net.leave("")
		Run.playing = false
		if _story:
			_story.queue_free()
			_story = null
		for child in get_children():
			if child is Cutscene:
				child.queue_free()
		state = State.TITLE
		hud.visible = false
		_title_world()
		overlay.open(Overlay.Screen.TITLE)
		if message != "":
			overlay.show_message(message))


## Host, at the end card: everyone back to the lobby, room still open.
func _back_to_lobby() -> void:
	if Net.online and Net.is_host():
		Net.broadcast("to_lobby", [])
	else:
		_back_to_title()


func _return_to_lobby() -> void:
	overlay.curtain(func() -> void:
		get_tree().paused = false
		if _story:
			_story.queue_free()
			_story = null
		Net.set_in_run(false)
		Run.playing = false
		state = State.TITLE
		hud.visible = false
		_title_world()
		overlay.open(Overlay.Screen.LOBBY))


func _on_left_room(reason: String) -> void:
	if state == State.TITLE and not Run.playing:
		return  # the menus show it
	_back_to_title(reason)


# --- camera, light, odds and ends -------------------------------------------------

## The camera eases after its target and then stands on the nearest whole
## pixel. It looks ahead the way he faces (turning pans across rather than
## jumping), holds its height through ordinary hops and settles on each new
## footing, and at a level's start opens on the way ahead (_open_shot).
func _follow_camera(delta: float) -> void:
	if level == null:
		return
	var b := level.bounds
	camera.limit_left = int(b.position.x)
	camera.limit_right = int(b.end.x)
	camera.limit_top = int(b.position.y)
	camera.limit_bottom = int(b.end.y)
	var target := _camera_target(delta)
	if _establish > 0.0:
		_establish = maxf(_establish - delta / ESTABLISH, 0.0)
		target = target.lerp(_establish_from, smoothstep(0.0, 1.0, _establish))
	var k := Vector2(1.0 - exp(-CAM_EASE.x * delta), 1.0 - exp(-CAM_EASE.y * delta))
	if delta <= 0.0:
		_cam = target
	else:
		_cam += (target - _cam) * k
	_cam = _clamp_to_bounds(_cam)
	camera.position = _cam.round()


func _camera_target(delta: float) -> Vector2:
	var at := player.position if player else level.start
	var focus: Variant = def.camera_focus(level)
	if focus != null:
		return focus
	if def.camera == "vertical":
		return Vector2(def.camera_x, at.y - 30.0)
	var facing := player.facing if player else 1
	_look_x = move_toward(_look_x, LOOK.x * facing, LOOK_TURN * delta) if delta > 0.0 else LOOK.x * facing
	var y := at.y + LOOK.y
	var grounded := player == null or player.is_on_floor() or player.bubbled or delta <= 0.0
	if grounded:
		_cam_y = y
	elif y < _cam_y - AIR_BAND.x:
		_cam_y = y + AIR_BAND.x
	elif y > _cam_y + AIR_BAND.y:
		_cam_y = y - AIR_BAND.y
	return Vector2(at.x + _look_x, _cam_y - 52.0 * def.camera_tilt(_progress))


## Keeps the view inside the level's bounds (centred if it is the wider).
func _clamp_to_bounds(c: Vector2) -> Vector2:
	var b := level.bounds
	var half := View.size / 2.0
	var x := b.get_center().x if b.size.x <= View.size.x else clampf(c.x, b.position.x + half.x, b.end.x - half.x)
	var y := b.get_center().y if b.size.y <= View.size.y else clampf(c.y, b.position.y + half.y, b.end.y - half.y)
	return Vector2(x, y)


func _snap_camera() -> void:
	_establish = 0.0
	_follow_camera(0.0)


## A level opens on the way ahead and settles on the crew over a couple of
## seconds, under the letterbox and the level's name.
func _open_shot() -> void:
	_snap_camera()
	var ahead := Vector2(0, -70) if def.camera == "vertical" else Vector2(96, -34)
	if def.camera_focus(level) == null:
		_establish_from = _clamp_to_bounds(_cam + ahead)
		_establish = 1.0
		_cam = _establish_from
		camera.position = _cam.round()
	_cinema.open_level(def.number, def.title, def.subtitle)


func _update_hud() -> void:
	if not hud.visible or player == null:
		return
	hud.hp = player.hp
	hud.mangoes = Run.mangoes
	hud.carvings = Run.carvings_in(def.number)
	hud.carving_total = level.carving_total
	var marks: Array = []
	var center := camera.get_screen_center_position()
	for j: Lumberjack in crew.values():
		if j == player or not j.visible:
			continue
		# In the HUD's own frame: the 320x180 design, centred on the screen.
		var rel := j.global_position + Vector2(0, -9) - (center - View.DESIGN / 2.0)
		if View.rect().grow(-4).has_point(rel):
			continue
		marks.append([rel, Crew.color_of(j.jack)])
	hud.marks = marks
	hud.queue_redraw()


func _add_shake(amount: float) -> void:
	if Settings.shake:
		_shake = maxf(_shake, amount)


func _apply_settings() -> void:
	_rays_rect.visible = Settings.sun_rays and (def == null or def.rays)
	if _ambient:
		_ambient.visible = Settings.leaves
	_fireflies.visible = Settings.leaves


func _set_ambient() -> void:
	if _ambient:
		_ambient.queue_free()
		_ambient = null
	_ambient = def.make_ambient()
	if _ambient == null and def.ambient == "leaves":
		_ambient = _make_ambient_leaves()
	if _ambient:
		camera.add_child(_ambient)


func _reset_backdrop_params() -> void:
	for p: String in ["storm", "flash", "hills", "front", "aurora"]:
		_backdrop.set_shader_parameter(p, 0.0)


func _fullscreen_layer(layer_index: int, shader: Shader) -> ColorRect:
	var canvas := CanvasLayer.new()
	canvas.layer = layer_index
	add_child(canvas)
	var rect := ColorRect.new()
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = shader
	rect.material = mat
	canvas.add_child(rect)
	View.cover(rect)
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
