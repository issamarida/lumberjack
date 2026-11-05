class_name OldSquall
extends Node2D
## The Old Squall: the great autumn storm, hunkered over the crew's lake on
## the last ridge home, and the boss of Level 8. A mountain of cloud with a
## grumpy face and a knot of lightning at its heart (its eye), which is the
## only place it can be hurt, and only when it stoops low to glare at the
## crew. It is not wicked, only a storm that has forgotten how to stop.
##
## Three rounds, each adding one idea to the last:
##   1 the squall    it hurls lances of ice at the crew from its mouth, on
##                   arcs (step aside, or strike one in mid-air: a boost),
##                   rings a lumberjack with lances that all fire at where
##                   he stands, and drops a curtain of icicles; then it
##                   stoops, the eye
##                   opens and a column of snowflakes drifts down from it:
##                   one chop-boost off a flake reaches it.
##   2 the gale      gusts that push (lean into them) with lightning on the
##                   scorch marks while they blow, and rakes of lances flat
##                   across the crag, low and high; the eye stoops higher, so
##                   it takes a chain of two flakes, or a lance it has flung
##                   low into the crag under itself, stood on, and one.
##   3 the tempest   black dark between regular flashes, the edges of the crag
##                   tearing away, everything at once; then the final strike.
## Then it sighs, rains itself out soft and warm, the sun breaks through, and
## the wall of storm it leaned on the path down lifts away.
##
## Every attack is telegraphed on its face first (a breath in, a glare) and
## in sound and light, and every lance shows where it comes from before it
## flies: it forms right there, a ghost of ice pointing the way, with its
## whole flight traced out ahead of it in blinking frost (Marks), flashing
## white the moment before it goes. It is hard, never a surprise: between
## attacks there is room to breathe, and every stoop gives a fair window. Three hits break round 1, four each break rounds 2
## and 3, one per stoop. The crew size scales the targets (ice aimed at each
## lumberjack, one strike mark per lumberjack, flakes for everyone), never
## the hits needed.
##
## Networking: the host runs the brain (_host_*) and every decision goes out
## as a message with the level-clock time it takes effect; every machine
## then animates the same storm as a pure function of the shared clock
## (keyframed tracks for where the eye is, how low, how open). Each machine
## judges only its own lumberjack (ice, bolts, wind). A chop on the eye is
## any lumberjack's: it asks the host, and the host counts at most one hit
## per stoop. Fainting (solo) or the whole crew down (rooms) starts the
## current round over from the arena lantern; the walk-in is never replayed.

enum Stage { ASLEEP, WAKING, FIGHT, FINALE, DONE }

## Per round: how high the eye rests and stoops (px above the crag), the
## stoop window (s), hits to break it, seconds between flakes (for one
## lumberjack), and its cycle of beats.
const ROUNDS := [
	{},
	{"rest": 116.0, "low": 96.0, "window": 4.4, "hits": 3, "flakes": 0.9,
		"cycle": [["volley", "aimed"], ["ring"], ["volley", "sweep"], ["rest", 0.8], ["stoop"]]},
	{"rest": 130.0, "low": 121.0, "window": 5.6, "hits": 4, "flakes": 0.56,
		"cycle": [["gust", 0], ["rest", 0.6], ["stoop"], ["rake"], ["volley", "aimed"], ["gust", 0], ["ring"], ["rest", 0.6], ["stoop"]]},
	{"rest": 124.0, "low": 104.0, "window": 4.8, "hits": 4, "flakes": 0.75,
		"cycle": [["flurry"], ["ring"], ["rest", 0.6], ["stoop"], ["gust", 0], ["rake"], ["flurry"], ["rest", 0.6], ["stoop"]]},
]
## How long each round's lances show before they fly (the tell, s): the
## ghost of the lance where it will come from and its whole path traced out.
## Shorter each round; never none.
const TELL := [0.0, 0.85, 0.72, 0.6]
## The ring: lances forming in a fan this far round where someone stands,
## every one aimed at that spot, fired one after another this fast (px/s)
## and this far apart (s).
const RING_RADIUS := 92.0
const RING_SPEED := 300.0
const RING_STAGGER := 0.11
## The rake: lances forming at one edge of the crag and flung flat across
## it, at a lumberjack's chest (jump it, or parry) or over his hat (stay
## down, or jump and strike it), one after another this far apart (s).
const RAKE_GAP := [0.0, 0.5, 0.48, 0.36]
const RAKE_SPEED := 225.0
const RAKE_LOW := 8.0
const RAKE_HIGH := 30.0
## Waking is a short scene of its own: everyone stops where they stand, it
## glides to the middle of the arena, low enough that its whole face and the
## crew on the crag both fit between the letterbox and the dialogue bar, the
## camera settles on it, and only then does it speak. The fight starts when
## the talking is done (or WAKE_TIMEOUT later at the most).
const WAKE_H := 68.0
const WAKE_GLIDE := 1.2
## Seconds from waking to its first word: the camera has arrived by then.
const WAKE_LINES := 1.5
const WAKE_TIMEOUT := 16.0
## Asleep before the fight: hunkered low over the crag, brooding, its face
## in plain sight of the crew coming up the ridge.
const BROOD_H := 72.0
## Seconds: drifting over its target, sinking, and rising again.
const DRIFT := 1.0
const SINK := 0.9
const RISE := 0.9
const RECOIL := 2.6
const ROUND_INTRO := 4.2
## Icicles form this high over the crag and hang this long.
const ICE_Y := 92.0
const ICE_HANG := 0.95
## Its lances of ice (ThrownSpear, style "ice"): the wind-up at the mouth
## (a lance forming there, a glint on the rock where it will land), how high
## the throw bows, its flight time (s), and how long one quivers in the rock.
const LANCE_LEAD := 0.85
const LANCE_ARC := 20.0
const LANCE_TIME := Vector2(0.5, 0.8)
const LANCE_STICK := 0.7
## Round 2's footholds: lances flung low and flat out of its side, from this
## far back along the crag and this high, to bite into the rock just short
## of where it stoops. Flatter than ThrownSpear.FOOTHOLD_TILT, they hold.
const FOOTHOLD_FROM := Vector2(190, 58)
const FOOTHOLD_ARC := 6.0
## Rounds 2 and 3: as the eye opens, a lance flung flat across the crag
## under it, above the crew's heads (it can only meet someone who jumps into
## it): strike it in the air and ride the boost up toward the eye, or let it
## pass and then climb.
const LADDER_Y := 56.0
const LADDER_SPEED := 150.0
## Gusts: the breath in, then the blow, and how hard it pushes (px/s; a
## lumberjack runs at 92).
const GUST_WARN := 1.25
const GUST_BLOW := 3.0
const GUST_PUSH := 54.0
## The tempest flashes on a steady beat (s).
const FLASH_EVERY := 2.2
const FLASH_LONG := 0.5
## Flakes form in lanes either side of the eye.
const LANES := [-11.0, 11.0, -21.0, 21.0, 0.0]
const FLAKE_MAX := 7
const SPOT_REACH := 64.0
const SPOT_REST := 2.6
const WHITE_LAYER := 6

const CLOUD_SHADER := preload("res://shaders/backdrops/squall_cloud.gdshader")

var level: Level
var stage := Stage.ASLEEP
var round_n := 0
var hp := 0
var stoop_id := 0
## The arena: its span (the camera holds it), the crag top, where waking it
## starts the fight, the lantern there, how far the eye may stoop either way,
## and where the wall of storm stands on the path down.
var x0 := 0.0
var x1 := 320.0
var floor_y := 120.0
var gate_x := 0.0
var lantern := Vector2.ZERO
var stoop_range := Vector2(80, 240)
var wall_x := 320.0
var spots: Array[SquallStrike] = []
var crumbles: Array[CragRock] = []
## The carving it drops when it rains out (hidden until then).
var gift: Carving
## Face (see SquallFace): the mood, the one before, and when it changed.
var mood := "brood"
var mood_prev := "brood"
var mood_at := -10.0
## Lightning light, 1 the instant a bolt lands (this machine), and where.
var flash := 0.0
var flash_x := 0.0
## Level clock the tempest's dark came down (INF: not yet), and the finale.
var dark_from := INF
var finale_at := INF

var _kx: Array = []   # keyframes [clock, value]: the eye's x
var _kh: Array = []   # height over the crag
var _ko: Array = []   # chest open 0..1
var _vuln := Vector2(INF, -INF)
var _struck_id := -1
var _hurt_at := -10.0
var _charge_until := -10.0
var _gale := [0, INF, INF, INF]   # dir, breath-in at, blow at, until
var _ice_n := 0
var _lance_n := 0
## Lances (and icicles) on their way, for their telegraphs: [from, to,
## wind-up at, t0, lands at, bites the rock, arc, an icicle].
var lances: Array = []
var _marks: Marks
static var _glow_mat: CanvasItemMaterial
var _body: ColorRect
var _body_mat: ShaderMaterial
var _wall: ColorRect
var _wall_mat: ShaderMaterial
var _wall_body: StaticBody2D
var _face: SquallFace
var _eye: SquallEye
var _bubbles: SquallBubbles
var _white: ColorRect
var _white_frames := 0
var _howl: AudioStreamPlayer
var _rims := {}
var _watched: Lumberjack
var _gift_at := INF
var _gift_from := Vector2.ZERO
var _gift_to := Vector2.ZERO
## Things to show on this machine at given level-clock times.
var _later: Array = []

# Host only.
var _plan: Array = []    # [clock, generation, Callable]
var _gen := 0
var _beat := 0
var _rest := {}
var _said := {}
var _seeds := 0.0
var _next_far := 6.0
var _flake_k := 0
var _wake_waiting := false


func _init(opts := {}) -> void:
	x0 = float(opts.get("x0", x0))
	x1 = float(opts.get("x1", x1))
	floor_y = float(opts.get("floor", floor_y))
	gate_x = float(opts.get("gate", x0))
	lantern = opts.get("lantern", Vector2(x0 + 20.0, floor_y))
	stoop_range = opts.get("stoop", Vector2(x0 + 80.0, x1 - 80.0))
	wall_x = float(opts.get("wall", x1))
	name = "Squall"


func _ready() -> void:
	level.register(self, "squall")
	SquallSounds.register_all()
	_kx = [[0.0, x0 + 60.0]]
	_kh = [[0.0, BROOD_H]]
	_ko = [[0.0, 0.0]]
	# The cloud, behind the crag.
	_body = _cloud_quad(Rect2(x0 - 150.0, floor_y - 420.0, x1 - x0 + 300.0, 440.0), 0)
	_body.z_index = -9
	_body_mat = _body.material
	# The wall of storm on the path down: in front of the crew, who can't get through.
	_wall = _cloud_quad(Rect2(wall_x - 50.0, floor_y - 230.0, 110.0, 250.0), 1)
	_wall.z_index = 3
	_wall_mat = _wall.material
	_wall_mat.set_shader_parameter("wall_at", Vector2(48.0, 236.0))
	_wall_body = StaticBody2D.new()
	_wall_body.collision_layer = 1
	var shape := RectangleShape2D.new()
	shape.size = Vector2(10, 600)
	var col := CollisionShape2D.new()
	col.shape = shape
	_wall_body.add_child(col)
	_wall_body.position = Vector2(wall_x + 4.0, floor_y - 200.0)
	level.add_child.call_deferred(_wall_body)
	_face = SquallFace.new()
	_face.squall = self
	add_child(_face)
	_eye = SquallEye.new()
	_eye.squall = self
	level.register(_eye, "squall_eye")
	add_child(_eye)
	_bubbles = SquallBubbles.new()
	_bubbles.squall = self
	add_child(_bubbles)
	_marks = Marks.new()
	_marks.squall = self
	add_child(_marks)
	ThrownSpear.ensure_sounds()
	for to: Vector2 in [Vector2(60, 120), Vector2(-60, 120)]:
		ThrownSpear.prewarm_spec({"kind": "war", "style": "ice", "from": Vector2.ZERO, "to": to, "arc": LANCE_ARC})
	for side: float in [1.0, -1.0]:
		ThrownSpear.prewarm_spec({"kind": "war", "style": "ice", "from": Vector2.ZERO, "to": FOOTHOLD_FROM * Vector2(side, 1.0), "arc": FOOTHOLD_ARC})
	# A frame of white when a bolt lands close, over everything but the menus.
	var top := CanvasLayer.new()
	top.layer = WHITE_LAYER
	add_child(top)
	_white = ColorRect.new()
	_white.color = Color(0.95, 0.94, 1.0, 0.9)
	_white.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_white.visible = false
	top.add_child(_white)
	View.cover(_white)
	_howl = AudioStreamPlayer.new()
	_howl.stream = SquallSounds.howl
	_howl.bus = "SFX"
	_howl.volume_db = -40.0
	add_child(_howl)
	if DialogueBox.instance:
		DialogueBox.instance.add_faces({SquallText.SQUALL: OldSquall.portrait()})
		DialogueBox.instance.closed.connect(_on_dialogue_closed)


func _exit_tree() -> void:
	if DialogueBox.instance and DialogueBox.instance.closed.is_connected(_on_dialogue_closed):
		DialogueBox.instance.closed.disconnect(_on_dialogue_closed)


func _cloud_quad(r: Rect2, mode: int) -> ColorRect:
	var rect := ColorRect.new()
	rect.position = r.position
	rect.size = r.size
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.z_as_relative = false
	var mat := ShaderMaterial.new()
	mat.shader = CLOUD_SHADER
	mat.set_shader_parameter("size", r.size)
	mat.set_shader_parameter("mode", mode)
	var heap := OldSquall.billows()
	mat.set_shader_parameter("billows", heap)
	mat.set_shader_parameter("count", heap.size())
	rect.material = mat
	level.add_child.call_deferred(rect)
	return rect


func add_spot(spot: SquallStrike) -> void:
	spot.index = spots.size()
	spot.level = level
	spot.squall = self
	spots.append(spot)


func add_crumble(rock: CragRock) -> void:
	crumbles.append(rock)


# --- the pose, on every machine -------------------------------------------------------

## A keyframed track at time t: holds before the first key and after the last,
## eases between the two around t.
static func track(keys: Array, t: float) -> float:
	if keys.is_empty():
		return 0.0
	if t <= float(keys[0][0]):
		return float(keys[0][1])
	for i in range(1, keys.size()):
		var b: Array = keys[i]
		if t < float(b[0]):
			var a: Array = keys[i - 1]
			var k := (t - float(a[0])) / maxf(float(b[0]) - float(a[0]), 0.001)
			return lerpf(float(a[1]), float(b[1]), smoothstep(0.0, 1.0, k))
	return float(keys[-1][1])


## Where the eye is at level clock t.
func heart_at(t: float) -> Vector2:
	var bob := sin(t * 1.3) * 2.0 + sin(t * 0.47) * 1.0
	var shake := 0.0
	if t - _hurt_at < 0.5:
		shake = (1.0 if int(t * 30.0) % 2 == 0 else -1.0) * 2.0
	return Vector2(track(_kx, t) + shake, floor_y - track(_kh, t) + bob).round()


func heart_now() -> Vector2:
	return heart_at(level.clock)


## How high the eye is over the crag right now (px).
func height_now() -> float:
	return track(_kh, level.clock)


func open_amount() -> float:
	return track(_ko, level.clock)


## True while a chop on the eye counts.
func eye_open() -> bool:
	var now := level.clock
	return stage == Stage.FIGHT and now >= _vuln.x and now <= _vuln.y and _struck_id != stoop_id


## Seconds left in the open window (0 when shut).
func window_left() -> float:
	return maxf(_vuln.y - level.clock, 0.0) if eye_open() else 0.0


func gone() -> bool:
	return stage == Stage.DONE and fade_amount() >= 0.99


func awake() -> float:
	return 0.5 if stage == Stage.ASLEEP else 1.0


## The wind's push right now (px/s, + is to the right).
func wind_at(t: float) -> float:
	var dir: int = _gale[0]
	if t < float(_gale[2]) or t > float(_gale[3]) + 0.4:
		return 0.0
	var up := clampf((t - float(_gale[2])) / 0.3, 0.0, 1.0)
	var down := clampf((float(_gale[3]) + 0.4 - t) / 0.4, 0.0, 1.0)
	return dir * GUST_PUSH * minf(up, down)


func gust_dir() -> int:
	return int(_gale[0])


## 0..1: how far the tempest's dark has come down.
func darkness() -> float:
	if is_inf(dark_from):
		return 0.0
	var d := clampf((level.clock - dark_from) / 1.5, 0.0, 1.0)
	if not is_inf(finale_at):
		d *= 1.0 - clampf((level.clock - finale_at) / 1.2, 0.0, 1.0)
	return d


## The tempest's steady flash (1 at each beat, gone in FLASH_LONG s).
func beat_flash() -> float:
	if is_inf(dark_from) or level.clock < dark_from + 0.8 or not is_inf(finale_at):
		return 0.0
	var since := fmod(level.clock - dark_from, FLASH_EVERY)
	return clampf(1.0 - since / FLASH_LONG, 0.0, 1.0)


## All the light in the sky right now: bolts and the tempest's beat.
func light() -> float:
	return maxf(flash, beat_flash())


## The finale, 0..1 for each part: the sky cracking, the sun breaking
## through, the cloud thinning away, the rain stopping, the rainbow.
func crack_amount() -> float:
	return smoothstep(finale_at, finale_at + 2.2, level.clock) if not is_inf(finale_at) else 0.0


func sun_amount() -> float:
	return smoothstep(finale_at + 2.0, finale_at + 8.0, level.clock) if not is_inf(finale_at) else 0.0


func fade_amount() -> float:
	return smoothstep(finale_at + 3.0, finale_at + 11.0, level.clock) if not is_inf(finale_at) else 0.0


func rain_amount() -> float:
	return 1.0 - smoothstep(finale_at + 3.0, finale_at + 13.0, level.clock) if not is_inf(finale_at) else 1.0


func rainbow_amount() -> float:
	return smoothstep(finale_at + 6.0, finale_at + 10.5, level.clock) if not is_inf(finale_at) else 0.0


func wall_amount() -> float:
	return 1.0 - smoothstep(finale_at + 4.0, finale_at + 8.0, level.clock) if not is_inf(finale_at) else 1.0


## Which way its eyes are turned: toward the nearest lumberjack.
func look_dir() -> Vector2:
	var h := heart_now() + Vector2(0, -34)
	var best := Vector2.ZERO
	var bd := INF
	for node in level.lumberjacks():
		var p := node as Lumberjack
		if p == null or p.bubbled:
			continue
		var d := p.global_position.distance_squared_to(h)
		if d < bd:
			bd = d
			best = p.global_position + Vector2(0, -10) - h
	if bd == INF:
		return Vector2(0, 1)
	return Vector2(clampf(best.x / 90.0, -1.0, 1.0), clampf(best.y / 90.0, -1.0, 1.0))


## Should this lumberjack's camera hold the arena?
func holds_camera(me: Lumberjack) -> bool:
	if me == null or me.fly or stage == Stage.DONE:
		return false
	return me.global_position.x >= x0 - 6.0 and me.global_position.x <= x1 + 40.0


# --- every frame ---------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	_watch_local()
	if level.active:
		_push_local(delta)
		if Net.is_host():
			_host_tick(delta)


func _process(delta: float) -> void:
	var now := level.clock
	while not _later.is_empty() and float(_later[0][0]) <= now:
		(_later.pop_front()[1] as Callable).call()
	flash = maxf(flash - delta * 3.0, 0.0)
	_white.visible = _white_frames > 0
	if _white_frames > 0:
		_white_frames -= 1
	var heart := heart_at(now)
	_eye.position = heart
	_face.position = heart
	_update_cloud(now, heart)
	_update_howl(delta)
	_update_music()
	_keep_rims()
	_update_gift(now)
	if stage == Stage.FINALE:
		_finale_moods(now)
	CragRock.wet = rain_amount()


## The fight's music follows the fight (Audio's "squall" stems): the storm
## alone as it wakes; its theme once the fight is on; its fury from the gale
## of round two (and whenever a gust is up); the tempest's howl in round
## three's dark; and whenever the eye is open, the theme steps back and the
## home theme's sparkle breaks through: now.
func _update_music() -> void:
	if Audio.track != "squall":
		return
	var off := Audio.LAYER_OFF
	if stage == Stage.WAKING or stage == Stage.ASLEEP:
		Audio.set_layers({"theme": off, "fury": off, "tempest": off, "eye": off}, 1.0)
		return
	if stage != Stage.FIGHT:
		Audio.set_layers({"fury": off, "tempest": off, "eye": off}, 2.0)
		return
	var open := eye_open()
	var gale := wind_at(level.clock) != 0.0 or (level.clock >= float(_gale[1]) and level.clock <= float(_gale[3]))
	Audio.set_layers({
		"theme": -7.0 if open else 0.0,
		"fury": 0.0 if round_n >= 2 or gale else off,
		"tempest": 0.0 if round_n >= 3 else (-8.0 if gale else off),
	}, 1.5)
	# The eye's sparkle comes in quick (it is the cue to go) and lingers out.
	Audio.set_layers({"eye": 0.0 if open else off}, 0.35 if open else 1.6)


func _update_cloud(now: float, heart: Vector2) -> void:
	var m := _body_mat
	m.set_shader_parameter("heart", heart - _body.position)
	m.set_shader_parameter("clock", now)
	m.set_shader_parameter("open", open_amount())
	var breath := 0.0
	if now >= float(_gale[1]) and now < float(_gale[2]):
		breath = clampf((now - float(_gale[1])) / GUST_WARN, 0.0, 1.0)
	if stage == Stage.ASLEEP:
		# Asleep, it breathes slow and deep.
		breath = 0.35 + 0.35 * sin(now * 0.9)
	m.set_shader_parameter("puff", breath)
	m.set_shader_parameter("lean", float(_gale[0]) * clampf(wind_at(now) / GUST_PUSH * float(_gale[0]), 0.0, 1.0))
	m.set_shader_parameter("inner", 1.0 if now < _charge_until else (0.35 if stage == Stage.FIGHT else 0.1))
	m.set_shader_parameter("awake", awake())
	var lit := light()
	m.set_shader_parameter("flash", roundf(lit * 4.0) / 4.0)
	m.set_shader_parameter("flash_x", flash_x - _body.position.x)
	m.set_shader_parameter("dark", darkness())
	m.set_shader_parameter("hurt", clampf(1.0 - (now - _hurt_at) / 0.6, 0.0, 1.0))
	m.set_shader_parameter("sun", sun_amount())
	m.set_shader_parameter("fade", fade_amount())
	m.set_shader_parameter("crack", crack_amount())
	m.set_shader_parameter("rain", rain_amount())
	_body.visible = fade_amount() < 0.995
	var w := _wall_mat
	w.set_shader_parameter("clock", now)
	w.set_shader_parameter("flash", roundf(lit * 4.0) / 4.0)
	w.set_shader_parameter("dark", darkness())
	w.set_shader_parameter("sun", sun_amount())
	w.set_shader_parameter("wall", wall_amount())
	_wall.visible = wall_amount() > 0.01


## The wind howls while a gale blows (and a little all the time up here).
func _update_howl(delta: float) -> void:
	var w := absf(wind_at(level.clock)) / GUST_PUSH
	var want := -40.0
	if level.active and stage != Stage.DONE:
		want = lerpf(-24.0, -6.0, w) if stage != Stage.ASLEEP else -26.0
		want -= (1.0 - rain_amount()) * 30.0
	if want > -39.0 and not _howl.playing and _howl.stream:
		_howl.play()
	_howl.volume_db = move_toward(_howl.volume_db, want, delta * 40.0)
	if _howl.volume_db <= -39.5 and _howl.playing:
		_howl.stop()


## This machine's lumberjack leans into the gale or is pushed along by it.
func _push_local(delta: float) -> void:
	var me := Lumberjack.local_player
	if me == null or me.fly or me.bubbled or me.paused or not me.visible:
		return
	var w := wind_at(level.clock)
	if absf(w) < 0.5:
		return
	var x := me.global_position.x
	if x < x0 - 40.0 or x > x1 + 40.0:
		return
	me.move_and_collide(Vector2(w * delta, 0))


func _watch_local() -> void:
	var me := Lumberjack.local_player
	if me != _watched:
		_watched = me
		if me and not me.fainted.is_connected(_on_local_fainted):
			me.fainted.connect(_on_local_fainted)


## Solo: fainting in the fight starts the round over from the arena lantern.
func _on_local_fainted() -> void:
	if Net.is_solo() and stage == Stage.FIGHT:
		level.ask_host(self, "_down")


# --- the host's brain ------------------------------------------------------------------

func _host_tick(delta: float) -> void:
	var now := level.clock
	# The plan: things to do at given times, dropped if the round moved on.
	while not _plan.is_empty() and float(_plan[0][0]) <= now:
		var step: Array = _plan.pop_front()
		if int(step[1]) == _gen:
			(step[2] as Callable).call()
	match stage:
		Stage.ASLEEP:
			for p: Lumberjack in _crew_here(false):
				if p.global_position.x >= gate_x:
					_host_wake()
					break
				# Someone coming up the ridge: one eye opens, and follows them.
				if mood == "brood" and p.global_position.x >= gate_x - 230.0:
					level.broadcast(self, "set_mood", ["look", level.clock])
		Stage.FIGHT:
			# Rooms: the whole crew down at once starts the round over.
			if Net.online:
				var all := not level.lumberjacks().is_empty()
				for node in level.lumberjacks():
					all = all and (node as Lumberjack).bubbled
				_seeds = _seeds + delta if all else 0.0
				# (Before Main regroups them at the lantern, at 0.5 s.)
				if _seeds > 0.4:
					_seeds = -20.0
					_down()
	if stage != Stage.DONE and stage != Stage.ASLEEP and now >= _next_far and is_inf(finale_at):
		_next_far = now + randf_range(4.0, 8.0)
		level.broadcast(self, "_far", [randf_range(x0 - 60.0, x1 + 60.0)])


func _after(seconds: float, what: Callable) -> void:
	_plan.append([level.clock + seconds, _gen, what])
	_plan.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))


## Lumberjacks in play; with `arena`, only those on the arena's crag.
func _crew_here(arena := true) -> Array:
	var out: Array = []
	for node in level.lumberjacks():
		var p := node as Lumberjack
		if p == null or p.bubbled or p.paused or not p.visible:
			continue
		if arena and (p.global_position.x < x0 - 4.0 or p.global_position.x > x1 + 4.0):
			continue
		out.append(p)
	return out


func _crew_size() -> int:
	return clampi(_crew_here(true).size(), 1, 4)


func _host_wake() -> void:
	# The broadcast moves the stage on (here too, at once).
	level.broadcast(self, "_wake", [level.clock])
	_wake_waiting = true
	# It speaks once it is in the middle of the frame and the camera is on it.
	_after(WAKE_LINES, func() -> void:
		if _wake_waiting and DialogueBox.instance:
			DialogueBox.instance.start("squall_wake", SquallText.WAKE, {"pause": false, "film": true}))
	# However the talking goes, the fight starts within a while.
	_after(WAKE_TIMEOUT, func() -> void:
		if _wake_waiting:
			_wake_waiting = false
			_start_round(1))


func _on_dialogue_closed(key: String) -> void:
	if not Net.is_host():
		return
	match key:
		"squall_wake":
			if _wake_waiting:
				_wake_waiting = false
				_after(0.4, _start_round.bind(1))


func _start_round(n: int) -> void:
	_gen += 1
	_beat = 0
	level.broadcast(self, "_begin_round", [n, level.clock])
	_after(ROUND_INTRO, _next_beat)
	if n == 3:
		if crumbles.size() > 0:
			_after(5.5, func() -> void:
				level.broadcast(self, "_crumble", [0, level.clock + CragRock.WARN])
				_crew_bark("crumble"))
		if crumbles.size() > 1:
			_after(12.0, func() -> void: level.broadcast(self, "_crumble", [1, level.clock + CragRock.WARN]))


func _next_beat() -> void:
	if stage != Stage.FIGHT:
		return
	# Nobody on the crag (all respawning, or wandered back): hold fire.
	if _crew_here(true).is_empty():
		_after(0.5, _next_beat)
		return
	var cycle: Array = ROUNDS[round_n]["cycle"]
	var b: Array = cycle[_beat % cycle.size()]
	_beat += 1
	var dur := 0.5
	match str(b[0]):
		"volley":
			dur = _host_volley(str(b[1]))
		"ring":
			dur = _host_ring()
		"rake":
			dur = _host_rake()
		"gust":
			dur = _host_gust(int(b[1]))
		"flurry":
			dur = _host_flurry()
		"rest":
			dur = float(b[1])
		"stoop":
			dur = _host_stoop()
	_after(dur, _next_beat)


## A volley of ice. "aimed": one at each lumberjack and a few between;
## "sweep": a line right across the crag, falling in a wave, with one gap.
## Returns how long the beat lasts.
func _host_volley(pattern: String, fast := false) -> float:
	var now := level.clock
	var lo := x0 + 16.0
	var hi := x1 - 16.0
	var xs: Array = []
	var stagger := 0.2
	if pattern == "sweep":
		var dir := 1 if randf() < 0.5 else -1
		var n := int((hi - lo) / 30.0) + 1
		var gap := randi_range(2, n - 3)
		for i in n:
			if i == gap or i == gap + 1:
				continue
			xs.append(lo + i * (hi - lo) / float(n - 1))
		if dir < 0:
			xs.reverse()
		stagger = 0.13
	else:
		var crew := _crew_here(true)
		for p: Lumberjack in crew:
			xs.append(clampf(p.global_position.x, lo, hi))
		var fill := 2 + crew.size() + (1 if round_n >= 2 or fast else 0)
		var tries := 0
		while fill > 0 and tries < 60:
			tries += 1
			var x := randf_range(lo, hi)
			var ok := true
			for p: Lumberjack in crew:
				ok = ok and absf(p.global_position.x - x) > 24.0
			for other: float in xs:
				ok = ok and absf(other - x) > 18.0
			if ok:
				xs.append(x)
				fill -= 1
		xs.shuffle()
		stagger = 0.15 if fast else 0.22
	var volley: Array = []
	for i in xs.size():
		volley.append({"x": roundf(float(xs[i])), "at": now + 0.3 + ICE_HANG + i * stagger})
	level.broadcast(self, "set_mood", ["fling", now])
	level.broadcast(self, "_charge", [now + 0.3 + ICE_HANG])
	if pattern == "sweep":
		_drop_icicles(volley)
	else:
		_hurl_ice(volley, heart_now() + Vector2(0, -17))
		if not _said.has("lances"):
			_said["lances"] = true
			_after(0.4, _crew_bark.bind("lances"))
	_after(0.3 + ICE_HANG + xs.size() * stagger + 0.3, func() -> void: level.broadcast(self, "set_mood", ["glare", level.clock]))
	return 0.3 + ICE_HANG + xs.size() * stagger + 0.9


## Hurls a volley of ice lances at the crag from `from` (its mouth), one per
## entry, {"x": where it lands, "at": level clock it lands}: war spears of
## ice (ThrownSpear) on arcs. Each one forms at the mouth through its
## wind-up while a glint shows on the rock where it will land; then it flies.
## Dodge it, parry it with a chop on the ground, or strike it in mid-air for
## a boost. It stabs into the crag (steeply, so it is no foothold), quivers
## and falls away.
func _hurl_ice(volley: Array, from: Vector2) -> void:
	var entries: Array = []
	for v: Dictionary in volley:
		var to := Vector2(float(v["x"]), floor_y + 3.0)
		var flight := clampf(from.distance_to(to) / 190.0, LANCE_TIME.x, LANCE_TIME.y)
		entries.append(_lance_spec(from, to, float(v["at"]), flight, LANCE_ARC, LANCE_STICK))
	level.broadcast(self, "_hurl", [entries])


## One lance's spec (see ThrownSpear), landing at `at`.
func _lance_spec(from: Vector2, to: Vector2, at: float, flight: float, arc: float, stick: float, lead := LANCE_LEAD) -> Array:
	_lance_n += 1
	return [_lance_n, {"kind": "war", "style": "ice", "from": from.round(), "to": to.round(), "arc": arc,
		"time": flight, "stick": stick, "t0": at - flight, "lead": lead, "shadow": false, "signs": false}]


## The ring: round each lumberjack on the crag, lances form in a fan over
## his head and either side, every one pointing at the spot he stands on,
## its path traced through that spot down into the rock. Then they fire one
## after another, fast. Standing still is the one wrong answer.
func _host_ring(fast := false) -> float:
	var now := level.clock
	var crew := _crew_here(true)
	var tell: float = TELL[round_n] - (0.1 if fast else 0.0)
	var per := 3 + round_n - (1 if crew.size() > 2 else 0)
	var entries: Array = []
	var last := now
	for ci in crew.size():
		var p: Lumberjack = crew[ci]
		var aim := Vector2(clampf(p.global_position.x, x0 + 12.0, x1 - 12.0), floor_y - 8.0)
		var spin := randf_range(-0.25, 0.25)
		var order: Array = range(per)
		order.shuffle()
		for i in per:
			var ang := lerpf(deg_to_rad(-152.0), deg_to_rad(-28.0), (i + 0.5) / per) + spin
			var from := aim + Vector2.from_angle(ang) * RING_RADIUS
			from.x = clampf(from.x, x0 + 4.0, x1 - 4.0)
			from.y = maxf(from.y, floor_y - 150.0)
			var d := (aim - from).normalized()
			# On through the spot and into the rock beyond it.
			var to := from + d * ((floor_y + 3.0 - from.y) / maxf(d.y, 0.25))
			var flight := from.distance_to(to) / RING_SPEED
			var fire := now + tell + ci * 0.3 + int(order[i]) * RING_STAGGER
			entries.append(_lance_spec(from, to, fire + flight, flight, 0.0, LANCE_STICK, fire - now))
			last = maxf(last, fire + flight)
	if entries.is_empty():
		return 0.5
	level.broadcast(self, "set_mood", ["fling", now])
	level.broadcast(self, "_charge", [now + tell])
	level.broadcast(self, "_hurl", [entries])
	if not _said.has("ring"):
		_said["ring"] = true
		_after(0.2, _crew_bark.bind("ring"))
	_after(last - now, func() -> void: level.broadcast(self, "set_mood", ["glare", level.clock]))
	return last - now + 0.7


## The rake: lances form one at a time at one edge of the crag, a line of
## frost drawn right across it from each, and are flung flat along it, low
## at a lumberjack's chest or high over his hat, one after another.
func _host_rake(fast := false) -> float:
	var now := level.clock
	var side := 1 if randf() < 0.5 else -1
	var from_x := x0 + 6.0 if side < 0 else x1 - 6.0
	var to_x := x1 + 40.0 if side < 0 else x0 - 40.0
	var lines := ["low", "high", "low", "low", "high", "low", "high", "high", "low", "low"]
	var n := 5 + round_n
	var gap: float = RAKE_GAP[round_n] * (0.85 if fast else 1.0)
	var tell: float = TELL[round_n]
	var entries: Array = []
	var last := now
	for i in n:
		var y := floor_y - (RAKE_LOW if lines[i] == "low" else RAKE_HIGH)
		var from := Vector2(from_x, y)
		var to := Vector2(to_x, y)
		var flight := from.distance_to(to) / RAKE_SPEED
		var fire := now + tell + i * gap
		entries.append(_lance_spec(from, to, fire + flight, flight, 2.0, 0.0, tell))
		last = fire
	level.broadcast(self, "set_mood", ["fling", now])
	level.broadcast(self, "_charge", [now + tell])
	level.broadcast(self, "_hurl", [entries])
	if not _said.has("rake"):
		_said["rake"] = true
		_after(0.2, _crew_bark.bind("rake"))
	_after(last - now + 0.4, func() -> void: level.broadcast(self, "set_mood", ["glare", level.clock]))
	return last - now + 1.4


## A lance flung flat from one side of the cloud to fly on past the other,
## at LADDER_Y over the crag, passing under the eye (at x) at `cross`.
func _host_ladder(x: float, cross: float) -> void:
	var side := -1 if randf() < 0.5 else 1
	var y := floor_y - LADDER_Y
	var from := Vector2(x + side * 200.0, y - 6.0)
	var to := Vector2(x - side * 200.0, y + 6.0)
	var flight := from.distance_to(to) / LADDER_SPEED
	var entry := _lance_spec(from, to, cross + flight / 2.0, flight, 4.0, 0.0)
	level.broadcast(self, "_hurl", [[entry]])


## A curtain of icicles: each grows out of the cloud right over its x and
## drops so that it lands at its time (SquallIce).
func _drop_icicles(volley: Array) -> void:
	var entries: Array = []
	var fall := sqrt(2.0 * ICE_Y / SquallIce.ICICLE_GRAVITY)
	for v: Dictionary in volley:
		_ice_n += 1
		var drop := float(v["at"]) - fall
		entries.append(["sqi%d" % _ice_n, "icicle", Vector2(float(v["x"]), floor_y - ICE_Y), drop - ICE_HANG, drop, randi()])
	level.broadcast(self, "_ice", [entries])


## Round 2: lances flung low and flat out of its side into the crag just
## short of where it is about to stoop, so they bite in as footholds and hold
## until the eye shuts. Each comes from the side with nobody in its way.
func _host_footholds(target: float, lands_at: float, until: float) -> void:
	var crew := _crew_here(true)
	var count := 1 if crew.size() < 3 else 2
	var sides: Array = []
	for side: int in [-1, 1]:
		var land := target + side * 16.0
		# Its butt end, the part to stand on, must be on the crag in reach
		# (not behind the wall of storm, not off the edge).
		var butt := land + side * 36.0
		if butt < x0 + 14.0 or butt > wall_x - 14.0:
			continue
		var crowd := 0.0
		for p: Lumberjack in crew:
			var dx := (land - p.global_position.x) * side
			if dx > -6.0 and dx < 80.0:
				crowd += 1.0
		sides.append([crowd + randf() * 0.5, side])
	sides.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	var entries: Array = []
	for i in mini(count, sides.size()):
		var side: int = sides[i][1]
		var land := Vector2(target + side * 16.0, floor_y + 3.0)
		var from := land + Vector2(side * FOOTHOLD_FROM.x, -FOOTHOLD_FROM.y)
		var flight := from.distance_to(land) / 170.0
		var stick := maxf(until - lands_at, 1.0)
		entries.append(_lance_spec(from, land, lands_at, flight, FOOTHOLD_ARC, stick))
	level.broadcast(self, "_hurl", [entries])


## A gale: a breath in, then wind across the crag one way, and lightning on
## the marks while it blows. dir 0 picks a side.
func _host_gust(dir: int) -> float:
	var now := level.clock
	if dir == 0:
		dir = 1 if randf() < 0.5 else -1
	level.broadcast(self, "_gust", [dir, now, now + GUST_WARN, now + GUST_WARN + GUST_BLOW])
	_after(GUST_WARN + 0.25, _arm_strikes)
	_after(GUST_WARN + 1.75, _arm_strikes)
	return GUST_WARN + GUST_BLOW + 0.7


## The tempest's everything-at-once: ice at everyone and bolts on the marks.
func _host_flurry() -> float:
	var dur := _host_volley("aimed", true)
	_after(0.5, _arm_strikes)
	_after(2.0, _arm_strikes)
	return maxf(dur, 3.4)


## One strike mark near each lumberjack on the crag (never aimed at anyone).
func _arm_strikes() -> void:
	var now := level.clock
	var used := {}
	for p: Lumberjack in _crew_here(true):
		var near: Array = []
		for s in spots:
			if used.has(s.index) or now < float(_rest.get(s.index, -INF)):
				continue
			if absf(s.global_position.x - p.global_position.x) < SPOT_REACH and _on_solid(s.global_position.x):
				near.append(s.index)
		if near.is_empty():
			continue
		var pick: int = near[randi() % near.size()]
		used[pick] = true
		_rest[pick] = now + StrikeSpot.WARN + SPOT_REST
		level.broadcast(self, "_arm", [pick, now + StrikeSpot.WARN])
	level.broadcast(self, "_charge", [now + StrikeSpot.WARN])


func _on_solid(x: float) -> bool:
	return not is_inf(level.surface_below(x, floor_y - 2.0))


## It drifts over someone, sinks, opens its chest and glares down: the eye
## is open for the round's window, while flakes drift down from it.
func _host_stoop() -> float:
	var now := level.clock
	var r: Dictionary = ROUNDS[round_n]
	var crew := _crew_here(true)
	var target := (x0 + x1) / 2.0
	if not crew.is_empty():
		target = (crew[randi() % crew.size()] as Lumberjack).global_position.x
	var lo := stoop_range.x
	var hi := stoop_range.y
	if round_n == 3 and crumbles.size() >= 2:
		# Over the crag that is still standing.
		lo = maxf(lo, crumbles[0].global_position.x + crumbles[0].width + 10.0)
		hi = minf(hi, crumbles[1].global_position.x - 10.0)
	target = clampf(target, lo, hi)
	# More lumberjacks, a slightly shorter window (never shorter than 80%).
	var window: float = float(r["window"]) * lerpf(1.0, 0.8, (_crew_size() - 1) / 3.0)
	stoop_id += 1
	var x_now := track(_kx, now)
	var h_now := track(_kh, now)
	level.broadcast(self, "_stoop", [stoop_id, now, x_now, target, h_now, float(r["rest"]), float(r["low"]), window])
	var open_at := now + DRIFT + SINK * 0.75
	var shut_at := now + DRIFT + SINK + window
	# Round 2: footholds in the crag under the eye, landing as it settles.
	if round_n == 2:
		_host_footholds(target, now + DRIFT + SINK * 0.5, shut_at + 0.4)
		# The first time, how to use them; the next, the other way up.
		if not _said.has("foothold"):
			_said["foothold"] = true
			_after(DRIFT + SINK, _crew_bark.bind("foothold"))
		elif not _said.has("chain"):
			_said["chain"] = true
			_after(DRIFT + SINK + 0.4, _crew_bark.bind("chain"))
	# Rounds 2 and 3: a lance to strike on the way up, across under the eye
	# just as it opens (then it is gone, and the window is the crew's).
	if round_n >= 2:
		_host_ladder(target, open_at + 0.35)
	# Flakes for everyone while it is open.
	var every: float = float(r["flakes"]) / pow(float(_crew_size()), 0.6)
	var t := open_at - 0.25
	while t < shut_at - 0.6:
		_after(t - now, _spawn_flake)
		t += every
	if not _said.has("stoop"):
		_said["stoop"] = true
		_after(DRIFT + SINK, _crew_bark.bind("stoop"))
	return DRIFT + SINK + window + RISE + 0.3


## Host: one icicle from an overhang (SquallDrip), hanging `hang` s.
func drip(at: Vector2, hang: float) -> void:
	_ice_n += 1
	var now := level.clock
	level.broadcast(self, "_ice", [[["sqd%d" % _ice_n, "icicle", at, now, now + hang, randi()]]])


func _spawn_flake() -> void:
	if not eye_open():
		return
	var live := 0
	for node in get_tree().get_nodes_in_group("squall_ice"):
		var ice := node as SquallIce
		if ice and ice.kind == "flake" and ice.is_live():
			live += 1
	if live >= FLAKE_MAX:
		return
	var h := heart_now()
	var lane: float = LANES[_flake_k % LANES.size()]
	_flake_k += 1
	_ice_n += 1
	var at := Vector2(roundf(h.x + lane), h.y + 12.0)
	level.broadcast(self, "_ice", [[["sqf%d" % _ice_n, "flake", at, level.clock, level.clock, randi()]]])


## A chop on the eye, asked by anyone (Net.sender). One hit per stoop.
func _ask_hit(sid: int) -> void:
	if stage != Stage.FIGHT or sid != stoop_id or _struck_id == sid:
		return
	# A little grace for a chop that was in flight as the window shut.
	var now := level.clock
	if now < _vuln.x - 0.1 or now > _vuln.y + 0.25:
		return
	_struck_id = sid
	_gen += 1
	hp -= 1
	level.broadcast(self, "_struck", [sid, hp, Net.sender, now])
	if hp > 0:
		_after(0.25, _bark.bind("hit"))
		if not _said.has("first_hit"):
			_said["first_hit"] = true
			_after(1.0, _crew_bark.bind("first_hit"))
		# On through its cycle from where it was (the next attack, not the
		# first one again), so every round shows all it has.
		_after(RECOIL, _next_beat)
	elif round_n < 3:
		_after(RECOIL, _start_round.bind(round_n + 1))
	else:
		level.broadcast(self, "_final", [now, Net.sender])
		_after(4.2, func() -> void:
			if DialogueBox.instance:
				DialogueBox.instance.start("squall_sigh", SquallText.SIGH, {"pause": false}))
		_after(9.0, func() -> void: level.broadcast(self, "_done"))
		# As the last of the cloud thins, something small falls out of it.
		_after(5.6, func() -> void: level.broadcast(self, "_drop_gift", [level.clock]))
		if gift and not Run.carving_found(level.def.number, gift.index):
			_after(9.2, _crew_bark.bind("gift"))


## The crew is down: the round starts over (the hits it took this round heal).
func _down() -> void:
	if stage != Stage.FIGHT or not Net.is_host():
		return
	_gen += 1
	_beat = 0
	level.broadcast(self, "_restart", [round_n, level.clock])
	_after(0.8, _bark.bind("again"))
	_after(3.4, _next_beat)
	if round_n == 3:
		if crumbles.size() > 0:
			_after(5.0, func() -> void: level.broadcast(self, "_crumble", [0, level.clock + CragRock.WARN]))
		if crumbles.size() > 1:
			_after(11.0, func() -> void: level.broadcast(self, "_crumble", [1, level.clock + CragRock.WARN]))


func _bark(key: String) -> void:
	var list: Array = SquallText.BARKS[key]
	level.broadcast(self, "_say", [key, randi() % list.size()])


func _crew_bark(key: String) -> void:
	level.broadcast(self, "_crew_say", [key])


# --- the host's word, on every machine ----------------------------------------------------

func _wake(at: float) -> void:
	if stage != Stage.ASLEEP:
		return
	stage = Stage.WAKING
	set_mood("look", at)
	# To the middle of the arena, low over the crag, for the scene.
	_kh = [[at, track(_kh, at)], [at + WAKE_GLIDE, WAKE_H]]
	_kx = [[at, track(_kx, at)], [at + WAKE_GLIDE, (x0 + x1) / 2.0]]
	# Everyone stops where they stand until the fight begins.
	var me := Lumberjack.local_player
	if me:
		me.controllable = false
		me.velocity.x = 0.0
	_charge_until = at + 1.2
	flash = 1.0
	flash_x = heart_at(at).x
	Audio.play("sq_thunder", -2.0)
	Audio.play("sq_grumble", 0.0)
	Audio.play_music("squall", 1.0)
	# The arena lantern is everyone's checkpoint from here on.
	level.checkpoint_reached.emit(lantern)


func _begin_round(n: int, at: float) -> void:
	if stage == Stage.WAKING:
		var me := Lumberjack.local_player
		if me and not me.bubbled:
			me.controllable = true
	round_n = n
	hp = int(ROUNDS[n]["hits"])
	stage = Stage.FIGHT
	_vuln = Vector2(INF, -INF)
	var rest: float = ROUNDS[n]["rest"]
	_kh = [[at, track(_kh, at)], [at + 1.4, rest]]
	_kx = [[at, track(_kx, at)], [at + 1.4, (x0 + x1) / 2.0]]
	_ko = [[at, track(_ko, at)], [at + 0.3, 0.0]]
	_charge_until = at + 1.5
	flash = 1.0
	flash_x = heart_at(at).x
	_white_frames = 1 if n > 1 else 0
	Audio.play("sq_roar" if n > 1 else "sq_grumble", -1.0)
	Audio.play("sq_thunder", -4.0)
	set_mood("dizzy" if n > 1 else "glare", at)
	if n > 1:
		_mood_later("roar", at + 1.4)
		_mood_later("glare", at + 3.0)
	_bubbles.say(_spec("phase%d" % n, 0), 3.2)
	if n == 2:
		_crew_say_later("phase2", 2.0)
	if n == 3:
		dark_from = at + 1.0
		_crew_say_later("phase3", 2.4)
	_shake(2.5)


func _mood_later(m: String, at: float) -> void:
	_at(at, func() -> void:
		if stage == Stage.FIGHT or stage == Stage.WAKING:
			set_mood(m, at))


func _crew_say_later(key: String, seconds: float) -> void:
	_at(level.clock + seconds, func() -> void:
		if stage == Stage.FIGHT:
			_crew_say(key))


func set_mood(m: String, at: float) -> void:
	if m == mood:
		return
	mood_prev = mood
	mood = m
	mood_at = at


## Lightning gathers inside it until `until` (the cloud flickers).
func _charge(until: float) -> void:
	_charge_until = maxf(_charge_until, until)


func _ice(entries: Array) -> void:
	for e: Array in entries:
		var id := str(e[0])
		if level.entities.has(id):
			continue
		var ice := SquallIce.new(str(e[1]), e[2], float(e[3]), float(e[4]), int(e[5]))
		if str(e[1]) == "icicle":
			# Its line straight down to the rock, from the moment it forms.
			var top: Vector2 = e[2]
			var fall := sqrt(2.0 * (floor_y - top.y) / SquallIce.ICICLE_GRAVITY)
			lances.append([top, Vector2(top.x, floor_y), float(e[3]), float(e[4]), float(e[4]) + fall, true, 0.0, true])
		ice.level = level
		level.register(ice, id)
		ice.tree_exiting.connect(func() -> void: level.entities.erase(id))
		level.add_child(ice)
		if ice.kind == "flake" and randf() < 0.5:
			Audio.play("sq_flake", -14.0, 0.2)


## A volley of lances (every machine): [n, spec] each (ThrownSpear).
func _hurl(entries: Array) -> void:
	if _glow_mat == null:
		_glow_mat = CanvasItemMaterial.new()
		_glow_mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	for e: Array in entries:
		var id := "squall/ice%d" % int(e[0])
		if level.entities.has(id):
			continue
		var spec: Dictionary = e[1]
		var s := ThrownSpear.spawn(level, spec, id)
		# Lit from inside like all its ice, so it reads in the tempest's dark.
		s.material = _glow_mat
		var t0 := float(spec["t0"])
		lances.append([spec["from"], spec["to"], t0 - float(spec["lead"]), t0, t0 + float(spec["time"]), float(spec["stick"]) > 0.0, float(spec["arc"]), false])
	Audio.play("sq_ice", -8.0, 0.15)


## Every lance of its still about, gone in a burst of frost (a round over).
func _shatter_lances() -> void:
	lances.clear()
	for child in level.get_children():
		if child is ThrownSpear and (child as ThrownSpear).style == "ice":
			SquallIce._burst_ice(level, (child as Node2D).position, 10)
			child.queue_free()


func _gust(dir: int, warn_at: float, blow_at: float, until: float) -> void:
	_gale = [dir, warn_at, blow_at, until]
	# It leans down over the crag to blow, then rises again.
	var r: Dictionary = ROUNDS[maxi(round_n, 1)]
	var low := float(r["low"])
	_kh = [[warn_at, track(_kh, warn_at)], [warn_at + 0.8, low], [until, low], [until + 0.9, float(r["rest"])]]
	set_mood("inhale", warn_at)
	_mood_at_time("blow", blow_at)
	_mood_at_time("glare", until + 0.3)
	Audio.play("sq_inhale", -4.0)
	_at(blow_at, func() -> void: Audio.play("sq_gust", -1.0))


func _mood_at_time(m: String, at: float) -> void:
	_at(at, func() -> void:
		if stage == Stage.FIGHT and mood_at <= at:
			set_mood(m, at))


func _arm(index: int, at: float) -> void:
	if index >= 0 and index < spots.size():
		spots[index].arm(at)


func _crumble(index: int, at: float) -> void:
	if index >= 0 and index < crumbles.size():
		crumbles[index].crumble_at(at)


func _stoop(sid: int, at: float, x_from: float, x_to: float, h_from: float, h_rest: float, h_low: float, window: float) -> void:
	stoop_id = sid
	var open_at := at + DRIFT + SINK * 0.75
	var low_at := at + DRIFT + SINK
	var shut_at := low_at + window
	_vuln = Vector2(open_at, shut_at)
	_kx = [[at, x_from], [at + DRIFT, x_to]]
	_kh = [[at, h_from], [at + DRIFT, h_rest], [low_at, h_low], [shut_at, h_low], [shut_at + RISE, h_rest]]
	_ko = [[open_at - 0.35, 0.0], [open_at, 1.0], [shut_at, 1.0], [shut_at + 0.3, 0.0]]
	_mood_at_time("stoop", at + DRIFT)
	_mood_at_time("glare", shut_at + 0.2)
	_at(at + DRIFT, func() -> void:
		if stoop_id == sid:
			Audio.play("sq_stoop", -2.0))
	_at(open_at, func() -> void:
		if stoop_id == sid and _struck_id != sid:
			Audio.play("sq_open", -3.0))


## Someone's chop counted (every machine).
func _struck(sid: int, hp_left: int, by_peer: int, at: float) -> void:
	_struck_id = sid
	hp = hp_left
	_hurt_at = at
	var h := track(_kh, at)
	_kh = [[at, h], [at + 0.25, h + 10.0], [at + 1.0, float(ROUNDS[maxi(round_n, 1)]["rest"])]]
	_ko = [[at, track(_ko, at)], [at + 0.25, 0.0]]
	_kx = [[at, track(_kx, at)]]
	set_mood("hurt", at)
	_mood_at_time("glare", at + 1.4)
	flash = 1.0
	flash_x = heart_at(at).x
	_white_frames = 1
	Audio.play("sq_eye", 0.0)
	Run.add(Net.jack_of(by_peer), "chopped")
	var heart := heart_at(at)
	Fx.burst(level, heart, "dot", 24, 0.8, ["ffffff", "fffbe8", "ffe27a", "c9b8ff"], {
		"spread": 180.0, "speed": Vector2(40, 120), "gravity": Vector2(0, 120), "damping": Vector2(20, 50)})
	Fx.burst(level, heart, "plus", 6, 0.6, ["ffffff", "ffe27a"], {"spread": 180.0, "speed": Vector2(30, 70), "gravity": Vector2.ZERO})
	_shake(2.5 if hp_left > 0 else 3.5)


## This machine's chop met the open eye: show it at once, ask the host.
func local_strike(by: Lumberjack) -> void:
	var heart := heart_now()
	Fx.burst(level, heart, "dot", 10, 0.5, ["ffffff", "ffe27a"], {"spread": 180.0, "speed": Vector2(30, 80), "gravity": Vector2(0, 100)})
	Audio.play("zap", -6.0)
	if by:
		level.ask_host(self, "_ask_hit", [stoop_id])


func _restart(n: int, at: float) -> void:
	round_n = n
	hp = int(ROUNDS[n]["hits"])
	stage = Stage.FIGHT
	_vuln = Vector2(INF, -INF)
	_struck_id = -1
	_gale = [0, INF, INF, INF]
	for node in get_tree().get_nodes_in_group("squall_ice"):
		var ice := node as SquallIce
		if ice and ice.is_live():
			ice._melt()
	_shatter_lances()
	for s in spots:
		s.disarm()
	for c in crumbles:
		c.restore()
	var rest: float = ROUNDS[n]["rest"]
	_kh = [[at, track(_kh, at)], [at + 1.2, rest]]
	_kx = [[at, track(_kx, at)], [at + 1.2, (x0 + x1) / 2.0]]
	_ko = [[at, track(_ko, at)], [at + 0.3, 0.0]]
	set_mood("hoo", at)
	_mood_at_time("glare", at + 2.6)
	Audio.play("sq_hoo", -2.0)
	if n == 3:
		dark_from = at + 1.0


func _say(key: String, i: int) -> void:
	_bubbles.say(_spec(key, i))
	Audio.play("sq_grumble", -6.0, 0.1)


func _spec(key: String, i: int) -> Variant:
	var list: Array = SquallText.BARKS[key]
	return list[clampi(i, 0, list.size() - 1)]


func _crew_say(key: String) -> void:
	var list: Array = SquallText.CREW_BARKS[key]
	_bubbles.say(list[0], 3.4)


func _far(world_x: float) -> void:
	flash = maxf(flash, 0.45)
	flash_x = world_x
	_at(level.clock + randf_range(0.5, 1.2), func() -> void: Audio.play("thunder", -10.0, 0.1))


## A bolt landed at world x (every machine): light the storm.
func lightning(world_x: float, distance: float) -> void:
	flash = maxf(flash, lerpf(1.0, 0.5, clampf(distance / 300.0, 0.0, 1.0)))
	flash_x = world_x
	if distance < 200.0:
		_white_frames = 1


# --- the end ---------------------------------------------------------------------------

## The final strike (every machine): a frozen beat, a white sky, the cloud
## splitting with gold; then the sigh, the warm rain and the sunbreak.
func _final(at: float, by_peer: int) -> void:
	_struck_id = stoop_id
	stage = Stage.FINALE
	finale_at = at
	hp = 0
	_hurt_at = at
	_vuln = Vector2(INF, -INF)
	_gale = [0, INF, INF, INF]
	# Struck, it jolts, then slumps lower with a long sigh as it rains out.
	var h := track(_kh, at)
	_kh = [[at, h], [at + 0.3, h + 5.0], [at + 3.2, h - 10.0], [at + 12.0, h + 24.0]]
	_ko = [[at, 1.0], [at + 2.5, 1.0], [at + 4.0, 0.0]]
	_kx = [[at, track(_kx, at)]]
	set_mood("shock", at)
	Run.add(Net.jack_of(by_peer), "chopped")
	flash = 1.0
	flash_x = heart_at(at).x
	_white_frames = 3
	_bubbles.clear()
	_bubbles.say(_spec("final", 0), 2.0)
	Audio.play("sq_eye", 2.0)
	Audio.play("sq_crack", 0.0)
	_shake(5.0)
	var heart := heart_at(at)
	for k in 3:
		Fx.burst(level, heart, "dot", 30, 1.2, ["ffffff", "fff2c0", "ffe27a", "ffb050"], {
			"spread": 180.0, "speed": Vector2(60, 200), "gravity": Vector2(0, 60), "damping": Vector2(30, 60)})
	for node in get_tree().get_nodes_in_group("squall_ice"):
		var ice := node as SquallIce
		if ice and ice.is_live():
			ice._melt()
	_shatter_lances()
	# A frozen beat: the world holds its breath (this machine's clock slows
	# with everyone else's; the level clocks agree again a moment later).
	Engine.time_scale = 0.08
	get_tree().create_timer(0.45, true, false, true).timeout.connect(func() -> void: Engine.time_scale = 1.0)
	_at(at + 2.6, func() -> void:
		Audio.play("sq_sigh", 0.0)
		Audio.play_music("canopy", 5.0))
	_at(at + 6.0, func() -> void: _wall_body.get_child(0).set_deferred("disabled", true))


func _finale_moods(now: float) -> void:
	var t := now - finale_at
	if t > 6.5:
		set_mood("content", finale_at + 6.5)
	elif t > 2.4:
		set_mood("sigh", finale_at + 2.4)


func _done() -> void:
	stage = Stage.DONE
	dark_from = INF
	_wall_body.get_child(0).set_deferred("disabled", true)


## Out of the last of the cloud, one small thing falls: a carving the storm
## swept off the raft and carried all this way.
func _drop_gift(at: float) -> void:
	if gift == null or gift.visible:
		return
	_gift_at = at
	_gift_to = gift.position
	_gift_from = _gift_to + Vector2(-30, -170)
	gift.visible = true
	gift.position = _gift_from
	Audio.play("chime", -6.0)


func _update_gift(now: float) -> void:
	if gift == null or is_inf(_gift_at):
		return
	var k := clampf((now - _gift_at) / 3.2, 0.0, 1.0)
	var e := 1.0 - pow(1.0 - k, 2.0)
	gift.position = _gift_from.lerp(_gift_to, e) + Vector2(sin(k * 9.0) * 6.0 * (1.0 - k), 0)
	gift.position = gift.position.round()
	if fmod(now, 0.12) < 0.02 and k < 1.0:
		Fx.sparkle(level, gift.position)
	if k >= 1.0:
		_gift_at = INF
		gift.position = _gift_to
		gift.set_deferred("monitoring", true)
		Fx.sparkle(level, _gift_to)
		Audio.play("carving", -6.0)


## Does `what` on this machine when the level clock reaches `at`.
func _at(at: float, what: Callable) -> void:
	_later.append([at, what])
	_later.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))


func _shake(amount: float) -> void:
	var main := level.get_parent()
	if main and main.has_method("_add_shake"):
		main.call("_add_shake", amount)


# --- lumberjacks in the storm -------------------------------------------------------------

## Every lumberjack gets a rim of the storm's light: faint in the gloom,
## strong in the tempest's dark so the crew can always find each other.
func _keep_rims() -> void:
	for node in level.lumberjacks():
		var p := node as Lumberjack
		if p and not _rims.has(p):
			var rim := Rim.new(p, null)
			rim.squall = self
			level.add_child(rim)
			_rims[p] = rim
	for p: Variant in _rims.keys():
		if not is_instance_valid(p) or not (p as Node).is_inside_tree():
			(_rims[p] as Node).queue_free()
			_rims.erase(p)


## The lances' telegraphs, Undertale-plain: each lance forms right where it
## will be thrown from, a ghost of ice pointing the way, and its whole flight
## is traced out ahead of it in frost that blinks and marches toward where it
## goes; the moment before it flies, ghost and trace flash white. In flight,
## what is left of the trace stays faintly in front of it, and a cold glint
## on the rock marks where it will land. Icicles get their line straight down.
class Marks extends Node2D:
	const ICE := Color("bfe9ff")
	const CORE := Color("ffffff")
	## The last this-many seconds of the tell flash white.
	const FLASH := 0.2
	var squall: OldSquall

	func _init() -> void:
		z_index = 5
		z_as_relative = false
		var mat := CanvasItemMaterial.new()
		mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		material = mat
		Sprites.glow(7, ICE)

	func _process(_delta: float) -> void:
		var now := squall.level.clock
		squall.lances = squall.lances.filter(func(l: Array) -> bool: return float(l[4]) + 0.2 > now)
		queue_redraw()

	static func _path(from: Vector2, to: Vector2, arc: float, u: float) -> Vector2:
		return from.lerp(to, u) + Vector2(0.0, -4.0 * arc * u * (1.0 - u))

	func _draw() -> void:
		var now := squall.level.clock
		for l: Array in squall.lances:
			var from: Vector2 = l[0]
			var to: Vector2 = l[1]
			var wind := float(l[2])
			var t0 := float(l[3])
			var land := float(l[4])
			var sticks := bool(l[5])
			var arc := float(l[6]) if l.size() > 6 else 0.0
			var icicle := bool(l[7]) if l.size() > 7 else false
			if now < wind:
				continue
			var flash := now < t0 and now > t0 - FLASH
			var blink := int(now * 9.0) % 2 == 0
			# Its whole flight, traced in frost: to where it bites, or on past
			# the crag for one that flies on.
			var u_end := 1.0 if sticks else 1.6
			var u_from := 0.0
			var a := 0.85
			if now >= t0:
				u_from = clampf((now - t0) / maxf(land - t0, 0.01), 0.0, u_end)
				a = 0.35
			var length := from.distance_to(to) * u_end + absf(arc) * 2.0
			var steps := maxi(int(length / 3.0), 2)
			var march := int(now * 24.0)
			for i in range(steps + 1):
				var u := float(i) / steps * u_end
				if u < u_from:
					continue
				if not flash and (i + march) % 3 == 0:
					continue
				var c := CORE if flash else (ICE if blink or now >= t0 else Color(ICE, 0.55))
				draw_rect(Rect2(_path(from, to, arc, u).round(), Vector2.ONE), Color(c, a))
			if now < t0 and not icicle:
				# The ghost of the lance, forming where it will come from and
				# pointed along its first heading.
				var k := clampf((now - wind) / maxf(t0 - wind, 0.01), 0.0, 1.0)
				var dirv := (_path(from, to, arc, 0.02) - from).normalized()
				draw_texture(Sprites.glow(7, ICE), from - Vector2(7, 7), Color(1, 1, 1, roundf(k * 3.0) / 3.0 * 0.8))
				var n := int(4 + k * 14.0)
				for i in n:
					var c2 := CORE if flash or i < 3 else (ICE if i % 3 else CORE)
					draw_rect(Rect2((from - dirv * i).round(), Vector2.ONE), c2)
					if flash or k > 0.6:
						draw_rect(Rect2((from - dirv * i + Vector2(dirv.y, -dirv.x)).round(), Vector2.ONE), Color(c2, 0.6))
				if int(now * 20.0) % 3 == 0:
					draw_rect(Rect2((from + Vector2(randi_range(-4, 4), randi_range(-4, 4))).round(), Vector2.ONE), CORE)
			if not sticks:
				continue
			# Where it lands: a cold glint on the rock, brighter as it comes.
			var near := clampf(1.0 - (land - now) / maxf(land - wind, 0.01), 0.2, 1.0)
			var half := 3 if near < 0.7 else 4
			var ga := roundf(near * 3.0) / 3.0
			for x in range(-half, half + 1):
				if near > 0.7 or (x + int(to.y)) % 2 == 0:
					draw_rect(Rect2(roundf(to.x) + x, roundf(squall.floor_y) - 1.0, 1, 1), Color(ICE, ga * 0.85))
			if fmod(now * 6.0, 1.0) < 0.5:
				draw_rect(Rect2(roundf(to.x), roundf(squall.floor_y) - 2.0, 1, 1), Color(CORE, ga))


class Rim extends RimLight:
	const STORM := Color(0.78, 0.72, 1.0)
	const GOLDEN := Color(1.0, 0.84, 0.56)
	var squall: OldSquall
	var _glow: Sprite2D

	func _ready() -> void:
		super()
		# A small warm light about each of them in the dark, so the crew
		# can always find one another.
		_glow = Sprite2D.new()
		_glow.texture = Sprites.glow(12, Color("ffcf8a"))
		_glow.centered = false
		_glow.top_level = true
		_glow.z_index = 1
		_glow.z_as_relative = false
		var add := CanvasItemMaterial.new()
		add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		add.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		_glow.material = add
		add_child(_glow)

	func _process(_delta: float) -> void:
		if not is_instance_valid(target) or squall == null:
			return
		global_position = target.global_position
		var dark := squall.darkness()
		var lit := squall.light()
		var sun := squall.sun_amount()
		var col := STORM.lerp(Color.WHITE, lit).lerp(GOLDEN, sun)
		var a := lerpf(0.25, 1.0, maxf(dark, lit * 0.6)) * (1.0 - sun * 0.4)
		(material as ShaderMaterial).set_shader_parameter("rim", Color(col, roundf(a * 4.0) / 4.0))
		_glow.visible = dark > 0.05 and not target.bubbled
		_glow.modulate.a = roundf(dark * 0.6 * 4.0) / 4.0
		_glow.global_position = target.global_position + Vector2(-12, -21)
		queue_redraw()


# --- art ------------------------------------------------------------------------------

## The heap of billows it is made of, around the eye, back to front:
## (dx, dy, radius, kind), kind 0 mass, 1 cheek, 2 chest, 3 brow. Big ones
## fill the mountain; smaller ones heap up along its outline and hang in a
## ragged hem under it, so it reads as one great boiling cumulus.
static func billows() -> PackedVector4Array:
	var out := PackedVector4Array()
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	for b: Array in [[0, -150, 64], [-72, -112, 58], [74, -110, 60], [-124, -52, 50], [126, -48, 52], [-44, -74, 54],
			[46, -72, 54], [0, -104, 56], [-150, -6, 40], [152, -4, 42], [-96, -18, 40], [98, -16, 40]]:
		out.append(Vector4(b[0], b[1], b[2], 0))
	var edge := [Vector2(-206, 20), Vector2(-196, -24), Vector2(-168, -84), Vector2(-126, -144), Vector2(-74, -192),
		Vector2(0, -218), Vector2(74, -194), Vector2(126, -146), Vector2(168, -86), Vector2(198, -26), Vector2(210, 22)]
	var core := Vector2(0, -70)
	for i in range(1, edge.size()):
		var a: Vector2 = edge[i - 1]
		var b: Vector2 = edge[i]
		var steps := maxi(1, int(a.distance_to(b) / 24.0))
		for k in steps:
			var p := a.lerp(b, (k + rng.randf_range(0.0, 0.5)) / steps)
			var r := rng.randf_range(16.0, 30.0)
			p += (core - p).normalized() * r * 0.4
			out.append(Vector4(roundf(p.x), roundf(p.y), roundf(r), 0))
	for x: int in [-178, -128, -84, 88, 134, 180]:
		out.append(Vector4(x + rng.randi_range(-6, 6), 12 + rng.randi_range(-4, 6), rng.randi_range(18, 26), 0))
	out.append(Vector4(0, -58, 42, 0))
	out.append(Vector4(-46, -14, 20, 1))
	out.append(Vector4(46, -14, 20, 1))
	out.append(Vector4(-24, 6, 19, 2))
	out.append(Vector4(24, 8, 19, 2))
	out.append(Vector4(0, 16, 16, 2))
	out.append(Vector4(-34, -47, 16, 3))
	out.append(Vector4(0, -53, 15, 3))
	out.append(Vector4(34, -47, 16, 3))
	return out


## Its face for the dialogue bar: a scowl of cloud with lightning eyes.
static func portrait() -> ImageTexture:
	var rows := [
		"....cccccccc....",
		"..cCCCCCCCCCCc..",
		".cCCCCCCCCCCCCc.",
		"cCCCKKKCCKKKCCCc",
		"cCCKYWWKKWWYKCCc",
		"cCCCKYYCCYYKCCCc",
		"cCCCCKKCCKKCCCCc",
		"cCCCCCCCCCCCCCCc",
		".cCCCKKKKKKCCCc.",
		".cCCKkvvvvkKCCc.",
		"..cCCKKKKKKCCc..",
		"...ccCCCCCCcc...",
		".....cccccc.....",
	]
	var pal := {"c": Color("433f58"), "C": Color("6b6580"), "K": Color("120e1e"), "Y": Color("ffe27a"),
		"W": Color("fffbe8"), "k": Color("3d3356"), "v": Color("4a3f86")}
	return Sprites.make(rows, pal)
