class_name SquallIce
extends Node2D
## Ice the Old Squall sheds, in two kinds told apart at a glance:
##
##   "icicle"  a glassy spike that grows out of the cloud's belly, shivers
##             there while a cold glint on the rock below shows exactly where
##             it will land, then drops like a stone. It hurts. Struck in
##             mid-air it gives a chop-boost, like a coconut.
##   "flake"   a big snowflake drifting slowly down out of the eye while the
##             storm stoops. Harmless. Chop one in mid-air to rise; a chain
##             of them is the ladder up to the eye.
##
## Both glow faintly (they are unshaded), so they read in the dark of the
## tempest too. Both are in "choppable_falling".
##
## The host decides when and where (OldSquall); every machine then plays the
## same fall from the same numbers as a pure function of the shared level
## clock, and judges only its own lumberjack. A chop is claimed from the host:
## the first chopper wins, and anyone who boosted off it too late has the
## boost taken back (exactly as Faller does).

signal gone

enum State { HANG, FALL, DONE }

const ICICLE_GRAVITY := 460.0
const ICICLE_MAX := 260.0
const ICICLE_LEN := 14
const FLAKE_SPEED := 30.0
const FLAKE_LIFE := 7.0
## Cold glow colours: dark edge, body, core.
const EDGE := Color("4f74b0")
const BODY := Color("b8e2ff")
const CORE := Color("ffffff")
const MARK := Color("9fd4ff")

const FLAKE_A := [
	"....#....",
	".#..#..#.",
	"..#.#.#..",
	"...#o#...",
	"####o####",
	"...#o#...",
	"..#.#.#..",
	".#..#..#.",
	"....#....",
]
const FLAKE_B := [
	"#...#...#",
	".#..#..#.",
	"..##o##..",
	"..#ooo#..",
	"####o####",
	"..#ooo#..",
	"..##o##..",
	".#..#..#.",
	"#...#...#",
]

static var _flakes: Array[Texture2D] = []

var level: Level
var kind := "icicle"
## Where it forms (world).
var start := Vector2.ZERO
## Level clock it appears.
var t0 := 0.0
## Level clock an icicle lets go (it hangs from t0 until then).
var drop_at := 0.0
var state := State.HANG
var harmful := true
var chop_radius := 2.0
## World y of whatever it will land on (INF: falls into the void).
var land_y := INF
var _phase := 0.0


func _init(ice_kind := "icicle", at := Vector2.ZERO, appear := 0.0, drop := 0.0, seed_value := 0) -> void:
	kind = ice_kind
	start = at
	t0 = appear
	drop_at = drop
	harmful = kind == "icicle"
	_phase = float(seed_value % 997) / 997.0 * TAU
	position = at
	z_index = 4
	var mat := CanvasItemMaterial.new()
	mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = mat


func _ready() -> void:
	add_to_group("choppable")
	add_to_group("choppable_falling")
	add_to_group("squall_ice")
	if level:
		land_y = level.surface_below(start.x, start.y + 4.0)
	if kind == "flake" and _flakes.is_empty():
		var pal := {"#": Color("dff2ff"), "o": CORE}
		_flakes = [Sprites.make(FLAKE_A, pal), Sprites.make(FLAKE_B, pal)]
	var me := Lumberjack.local_player
	if me == null or me.global_position.distance_to(start) < 280.0:
		if kind == "icicle":
			Audio.play("sq_ice", -12.0, 0.15)
	_place(_now())


func _now() -> float:
	return level.clock if level else 0.0


## Where it is at level clock `t` (the same on every machine).
func pos_at(t: float) -> Vector2:
	if kind == "flake":
		var age := maxf(t - t0, 0.0)
		return Vector2(roundf(start.x + sin(age * 2.2 + _phase) * 5.0), roundf(start.y + age * FLAKE_SPEED))
	var fall := maxf(t - drop_at, 0.0)
	var reach := ICICLE_MAX / ICICLE_GRAVITY
	var dy := 0.5 * ICICLE_GRAVITY * fall * fall if fall < reach else 0.5 * ICICLE_MAX * reach + ICICLE_MAX * (fall - reach)
	return Vector2(start.x, roundf(start.y + dy))


func _physics_process(_delta: float) -> void:
	if state == State.DONE:
		return
	var now := _now()
	_place(now)
	if kind == "icicle" and state == State.HANG and now >= drop_at:
		state = State.FALL
	if not is_inf(land_y) and position.y + _bottom() >= land_y:
		position.y = land_y - _bottom()
		_land()
		return
	if kind == "flake" and now - t0 > FLAKE_LIFE:
		_melt()
		return
	if level and position.y > level.death_y:
		_finish()
		return
	_check_player()
	queue_redraw()


func _place(now: float) -> void:
	position = pos_at(now)


func _bottom() -> float:
	return ICICLE_LEN / 2.0 if kind == "icicle" else 4.0


## Seconds until an icicle lets go (0 once falling).
func hang_left() -> float:
	return maxf(drop_at - _now(), 0.0) if kind == "icicle" else 0.0


func is_live() -> bool:
	return state != State.DONE


# --- chopping -------------------------------------------------------------------

func chop(by: Lumberjack, dir: int) -> bool:
	if state == State.DONE:
		return false
	_split(dir)
	if level and by and by.is_local:
		level.claim(self, "chop")
	return true


func on_granted(what: String, peer: int) -> void:
	if what != "chop":
		return
	if state != State.DONE:
		_split(1)
	Run.add(Net.jack_of(peer), "chopped")


func on_denied(what: String) -> void:
	if what == "chop" and Lumberjack.local_player:
		Lumberjack.local_player.undo_boost(self)


## Someone else's lumberjack ran into it: burst it here too.
func remote_burst() -> void:
	if state != State.DONE:
		_shatter(false)


func _check_player() -> void:
	if not harmful or state != State.FALL:
		return
	var p := Lumberjack.local_player
	if p == null or not p.can_be_hit():
		return
	var body := p.global_position + Vector2(0, -8)
	if absf(position.x - body.x) < 6.5 and absf(position.y - body.y) < 12.0:
		p.take_hit(1.0 if body.x >= position.x else -1.0)
		_shatter(true)
		if level:
			level.broadcast(self, "remote_burst")


func _split(_dir: int) -> void:
	state = State.DONE
	var parent := get_parent()
	if kind == "flake":
		Fx.burst(parent, position, "dot", 10, 0.7, ["ffffff", "dff2ff", "9fd4ff"], {
			"spread": 180.0, "speed": Vector2(20, 55), "gravity": Vector2(0, 40), "damping": Vector2(30, 60)})
		Fx.burst(parent, position, "plus", 2, 0.4, ["ffffff"], {"spread": 180.0, "speed": Vector2(10, 20), "gravity": Vector2.ZERO})
	else:
		_burst_ice(parent, position, 12)
	_finish()


func _land() -> void:
	if kind == "flake":
		_melt()
	else:
		_shatter(true)


func _melt() -> void:
	state = State.DONE
	Fx.burst(get_parent(), position, "dot", 4, 0.6, ["dff2ff", "9fd4ff"], {
		"spread": 60.0, "speed": Vector2(4, 12), "gravity": Vector2(0, -6), "damping": Vector2(10, 20)})
	_finish()


func _shatter(sound: bool) -> void:
	state = State.DONE
	_burst_ice(get_parent(), position + Vector2(0, 4), 16)
	if sound:
		var me := Lumberjack.local_player
		var far := absf(me.global_position.x - position.x) if me else 0.0
		Audio.play("sq_shatter", lerpf(-6.0, -18.0, clampf(far / 320.0, 0.0, 1.0)), 0.12)
	_finish()


static func _burst_ice(parent: Node, at: Vector2, amount: int) -> void:
	Fx.burst(parent, at, "dot", amount, 0.7, ["ffffff", "dff2ff", "b8e2ff", "7fb0e0"], {
		"spread": 75.0, "speed": Vector2(30, 90), "gravity": Vector2(0, 420), "extents": Vector2(3, 1)})


## Out of play at once, but kept (hidden) a moment so the host's ruling on a
## chop still finds it on every machine.
func _finish() -> void:
	state = State.DONE
	visible = false
	remove_from_group("choppable")
	remove_from_group("choppable_falling")
	set_physics_process(false)
	gone.emit()
	get_tree().create_timer(1.5, false).timeout.connect(queue_free)


# --- drawing ------------------------------------------------------------------

func _draw() -> void:
	if state == State.DONE:
		return
	if kind == "flake":
		var tex: Texture2D = _flakes[int((_now() - t0) * 2.5 + _phase) % 2]
		draw_texture(Sprites.glow(7, MARK), Vector2(-7, -7), Color(1, 1, 1, 0.55))
		draw_texture(tex, Vector2(-4, -4))
		return
	var now := _now()
	_draw_marker(now)
	# Growing out of the cloud over its first moments, then shivering.
	var grown := clampf((now - t0) / 0.35, 0.0, 1.0)
	var length := maxi(3, int(ICICLE_LEN * grown))
	var shake := 0.0
	if state == State.HANG:
		var left := drop_at - now
		if left < 0.5:
			shake = 1.0 if int(now * 30.0) % 2 == 0 else -1.0
	draw_texture(Sprites.glow(6, MARK), Vector2(-6 + shake, -6), Color(1, 1, 1, 0.5))
	var top := -ICICLE_LEN / 2
	for i in length:
		# Wide at the top, tapering to a point at the bottom.
		var half := 2 if i < 4 else (1 if i < length - 3 else 0)
		var y := float(top + i)
		if half == 0:
			draw_rect(Rect2(shake, y, 1, 1), CORE if i == length - 1 else BODY)
			continue
		draw_rect(Rect2(shake - half, y, half * 2 + 1, 1), BODY)
		draw_rect(Rect2(shake - half, y, 1, 1), EDGE)
		draw_rect(Rect2(shake + half, y, 1, 1), EDGE)
		draw_rect(Rect2(shake - half + 1, y, 1, 1), CORE)
	if state == State.FALL:
		# A short streak of cold air behind it.
		draw_rect(Rect2(0, top - 4, 1, 3), Color(MARK, 0.5))


## A cold glint on the rock where it will land, brighter as the drop nears.
func _draw_marker(now: float) -> void:
	if is_inf(land_y):
		return
	var k := clampf(1.0 - (drop_at - now) / 1.2, 0.25, 1.0) if state == State.HANG else 1.0
	var y := roundf(land_y - position.y) - 1.0
	var half := 4 if k > 0.7 else 3
	var a := roundf(k * 3.0) / 3.0
	for x in range(-half, half + 1):
		if k > 0.7 or (x + int(y)) % 2 == 0:
			draw_rect(Rect2(x, y, 1, 1), Color(MARK, a * 0.85))
	if fmod(now * 6.0, 1.0) < 0.5:
		draw_rect(Rect2(0, y - 1, 1, 1), Color(CORE, a))
