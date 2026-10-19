class_name FrostWind
extends Node2D
## The wind over the First Frost Pass, in gusts.
##
## Each stretch of the pass that the wind sweeps is a zone with a rhythm: a
## gust every `period` seconds, each from a side in turn (`dirs`: +1 from
## the west, a tailwind at the crew's backs; -1 from the north-east, a
## headwind in their faces), blowing `push` px/s for `blow` seconds.
##
## A gust is always signalled a second ahead (WARN): streaks of snow start
## whipping across the screen the way it will blow, thickening as it comes.
## Then it hits, and carries every lumberjack in the zone along on top of
## their own running and jumping: across a gap no jump could clear, or back
## toward the edge. Holding chop on the ground plants the axe (Lumberjack).
##
## Everything here is a pure function of the shared level clock, so a gust
## blows at the same moment on every screen; each machine pushes only its
## own lumberjack.

const WARN := 1.0
const RISE := 0.22
const FALL := 0.4
## How strongly the snow streaks show at the very start of the warning.
const WARN_FLOOR := 0.15

static var instance: FrostWind

var level: Level
## [{"x0", "x1", "dirs", "push", "period", "blow", "offset"}], west to east.
var zones: Array = []
## The gust around this machine's lumberjack now: direction (-1, 0, 1),
## warning 0..1 (rising over the last second), blowing 0..1.
var dir := 0
var warn := 0.0
var blow := 0.0
var _layer: CanvasLayer
var _streaks: Node2D
var _loop: AudioStreamPlayer
var _t := 0.0
var _blowing := false


func _init() -> void:
	instance = self


func _exit_tree() -> void:
	if instance == self:
		instance = null


func add_zone(x0: float, x1: float, opts: Dictionary) -> void:
	zones.append({
		"x0": x0, "x1": x1, "dirs": opts.get("dirs", [1]), "push": float(opts.get("push", 70.0)),
		"period": float(opts.get("period", 5.0)), "blow": float(opts.get("blow", 1.8)),
		"offset": float(opts.get("offset", 1.5)),
	})


func _ready() -> void:
	_layer = CanvasLayer.new()
	_layer.layer = 3
	add_child(_layer)
	_streaks = Node2D.new()
	_streaks.draw.connect(_draw_streaks)
	_layer.add_child(_streaks)
	_loop = AudioStreamPlayer.new()
	_loop.stream = FrostSounds.wind
	_loop.bus = "SFX"
	_loop.volume_db = -30.0
	add_child(_loop)
	_loop.play()


## The gust in `zone` at clock `t`: Vector3(direction, warning, blowing).
static func gust(zone: Dictionary, t: float) -> Vector3:
	var period: float = zone["period"]
	var local := t - float(zone["offset"])
	if local < 0.0:
		return Vector3.ZERO
	var k := floori(local / period)
	var u := local - k * period
	var dirs: Array = zone["dirs"]
	var d := float(dirs[k % dirs.size()])
	var span := WARN + float(zone["blow"]) + FALL
	var w := clampf(u / WARN, 0.0, 1.0) if u < WARN else 0.0
	var b := 0.0
	if u >= WARN and u < span:
		b = minf(clampf((u - WARN) / RISE, 0.0, 1.0), clampf((span - u) / FALL, 0.0, 1.0))
	return Vector3(d, w, b)


func zone_at(x: float) -> Dictionary:
	for z: Dictionary in zones:
		if x >= float(z["x0"]) and x <= float(z["x1"]):
			return z
	return {}


## The wind's push at world x now (px/s, + to the east).
func wind_at(x: float, t: float) -> float:
	var z := zone_at(x)
	if z.is_empty():
		return 0.0
	var g := FrostWind.gust(z, t)
	return g.x * float(z["push"]) * g.z


func _physics_process(_delta: float) -> void:
	if level == null:
		return
	var me := Lumberjack.local_player
	var now := level.clock
	if me == null:
		return
	# On the run down, the ride looks after the wind (it carries jumpers along).
	if FrostRide.instance and FrostRide.instance.riding():
		dir = 0
		warn = 0.0
		blow = 0.0
		return
	var z := zone_at(me.global_position.x)
	var live := level.active and not z.is_empty() and not me.bubbled and not me.fly and not me.paused
	me.in_wind = live
	if not live:
		me.wind = 0.0
		dir = 0
		warn = 0.0
		blow = 0.0
		return
	var g := FrostWind.gust(z, now)
	dir = int(g.x)
	warn = g.y
	blow = g.z
	me.wind = g.x * float(z["push"]) * g.z


func _process(delta: float) -> void:
	_t += delta
	var strength := maxf(blow, (WARN_FLOOR + (0.55 - WARN_FLOOR) * warn) if warn > 0.0 else 0.0)
	# The wind's voice: a low hiss in the zone, a roar in a gust.
	var want := -60.0
	if dir != 0 or warn > 0.0 or blow > 0.0:
		want = lerpf(-24.0, -4.0, strength)
	_loop.volume_db = move_toward(_loop.volume_db, want, delta * 40.0)
	if blow > 0.05 and not _blowing:
		_blowing = true
		Audio.play("gust", -3.0)
	elif blow <= 0.0:
		_blowing = false
	_streaks.visible = Settings.leaves or blow > 0.0 or warn > 0.0
	_streaks.queue_redraw()


## Snow whipping across the screen the way the gust will blow: a few thin
## streaks a second before it, a blizzard of them while it blows.
func _draw_streaks() -> void:
	if dir == 0 or (warn <= 0.0 and blow <= 0.0):
		return
	var strength := maxf(blow, WARN_FLOOR + (0.55 - WARN_FLOOR) * warn if warn > 0.0 else 0.0)
	var screen := View.size
	var count := int(6.0 + 54.0 * strength)
	for i in count:
		var h1 := absf(fmod(sin(i * 12.9898) * 43758.5453, 1.0))
		var h2 := absf(fmod(sin(i * 78.233) * 12543.123, 1.0))
		var y := roundf(4.0 + h1 * (screen.y - 8.0) + sin(_t * 2.0 + i) * 2.0)
		var length := roundf(6.0 + h2 * (10.0 + 16.0 * strength))
		var speed := 340.0 + h2 * 260.0
		var span := screen.x + 120.0
		var x := fmod(h2 * 1000.0 + _t * speed, span) - 60.0
		if dir < 0:
			x = screen.x - x
		var a := roundf((0.25 + 0.5 * h1) * (0.5 + 0.5 * strength) * 4.0) / 4.0
		var col := Color(0.92, 0.95, 1.0, a) if i % 3 != 0 else Color(0.74, 0.82, 1.0, a)
		var x0 := roundf(x - (length if dir > 0 else 0.0))
		_streaks.draw_rect(Rect2(x0, y, length, 1), col)
		# A fat flake at the head of the odd streak.
		if i % 4 == 0:
			_streaks.draw_rect(Rect2(x0 + (length if dir > 0 else -1.0), y - 1, 2, 2), Color(1, 1, 1, a))
