class_name ThrowSigns
extends CanvasLayer
## The warning before every thrown axe, worked out for this machine's own
## screen: a hazy giant rises in the background at the edge the axe will come
## from and winds up; 0.75 s before the axe flies into view, a glint flashes
## and an arrow lights up at that edge, at the axe's height.
##
## The arrow says which kind is coming: a red double chevron for a spinning
## axe (dodge it), a golden bar with a point for a riding axe (hop on).
##
## One per level, made on first use by ThrowSigns.of(level).

const WARN := 0.75
const VIEW := Vector2(320, 180)
const INK := Color("2b1a17")

const ARROW_SPIN := [
	"KK...KK....",
	"KRK..KRK...",
	"KRRK.KRRK..",
	"KRRRKKRRRK.",
	"KRRRRKRRRRK",
	"KRRRKKRRRK.",
	"KRRK.KRRK..",
	"KRK..KRK...",
	"KK...KK....",
]

const ARROW_RIDE := [
	"........KK...",
	"........KYK..",
	"KKKKKKKKKYYK.",
	"KYYYYYYYYYYYK",
	"KhhhhhhhhhhK.",
	"KKKKKKKKKhK..",
	"........KK...",
]

var level: Level
var _axes: Array[ThrownAxe] = []
var _ui: Node2D
var _shadows: Node2D
var _top_left := Vector2.ZERO
## The silhouette frames for each side, once painted: [from the left, right].
var _shadow_art: Array = [{}, {}]
static var _tex := {}


static func of(lvl: Level) -> ThrowSigns:
	var existing := lvl.get_node_or_null("ThrowSigns") as ThrowSigns
	if existing:
		return existing
	var signs := ThrowSigns.new()
	signs.name = "ThrowSigns"
	signs.level = lvl
	lvl.add_child(signs)
	return signs


func _ready() -> void:
	layer = 6
	# Bake up front (textures made inside _draw() render blank); the
	# silhouettes are painted in the background and used once ready.
	GiantArt.prefetch.call_deferred(["shadow/true", "shadow/false"])
	for spin: bool in [true, false]:
		for right: bool in [true, false]:
			ThrowSigns._arrow(spin, right)
	_ui = Node2D.new()
	_ui.draw.connect(_draw_ui)
	add_child(_ui)
	# The silhouettes live in the world: in front of the far cottages, behind
	# the village giants and everything you can stand on.
	_shadows = Node2D.new()
	_shadows.name = "ThrowShadows"
	_shadows.z_index = -5
	_shadows.draw.connect(_draw_shadows)
	level.add_child.call_deferred(_shadows)


func watch(axe: ThrownAxe) -> void:
	_axes.append(axe)
	axe.tree_exiting.connect(func() -> void: _axes.erase(axe))


func _process(_delta: float) -> void:
	# Pick up the painted silhouettes here, never inside a draw call (a
	# texture made while drawing comes out blank).
	for i in 2:
		if (_shadow_art[i] as Dictionary).is_empty():
			_shadow_art[i] = GiantArt.peek("shadow/%s" % (i == 0))
	var cam := get_viewport().get_camera_2d()
	if cam:
		_top_left = (cam.get_screen_center_position() - VIEW / 2.0).round()
	if is_instance_valid(_shadows):
		_shadows.position = _top_left
		_shadows.queue_redraw()
	_ui.queue_redraw()


## When (on the shared clock) this axe first shows on this machine's screen,
## or INF if it never will.
func enters_view(axe: ThrownAxe) -> float:
	var sy := axe.lane - _top_left.y
	if sy < -12.0 or sy > VIEW.y + 6.0:
		return INF
	var reach := 11.0 if axe.kind == "spin" else 0.0
	if axe.dir > 0:
		var edge := _top_left.x - reach
		if axe.from_x >= edge:
			return axe.t0 if axe.from_x <= _top_left.x + VIEW.x else INF
		return axe.time_at_x(edge)
	var edge_r := _top_left.x + VIEW.x + reach
	if axe.from_x <= edge_r:
		return axe.t0 if axe.from_x >= _top_left.x else INF
	return axe.time_at_x(edge_r)


func _draw_ui() -> void:
	var now := level.clock
	for axe in _axes:
		if not is_instance_valid(axe) or axe.state > ThrownAxe.State.FLYING:
			continue
		var t_in := enters_view(axe)
		if is_inf(t_in) or now < t_in - WARN or now > t_in:
			continue
		var k := clampf((now - (t_in - WARN)) / WARN, 0.0, 1.0)
		var y := clampf(roundf(axe.lane - _top_left.y + (5.0 if axe.kind == "ride" else 0.0)), 22.0, VIEW.y - 8.0)
		var from_left := axe.dir > 0
		var edge_x := 0.0 if from_left else VIEW.x - 1.0
		# The glint: the blade catching the light just out of sight.
		var since := now - (t_in - WARN)
		var big := since < 0.14
		if big or fmod(since, 0.24) < 0.08:
			_star(Vector2(edge_x + (1 if from_left else -1), y), 3 if big else 1)
		# The arrow nudges inward as the axe gets close; spinning ones blink.
		var spin := axe.kind == "spin"
		if spin and k > 0.55 and fmod(since, 0.12) < 0.05:
			continue
		var tex := _arrow(spin, from_left)
		var nudge := roundf(k * 3.0)
		var ax := 4.0 + nudge if from_left else VIEW.x - 4.0 - nudge - tex.get_width()
		_ui.draw_texture(tex, Vector2(ax, y - floorf(tex.get_height() / 2.0)))


func _star(at: Vector2, size: int) -> void:
	var c := Color(1, 1, 0.94)
	_ui.draw_rect(Rect2(at, Vector2.ONE), c)
	for i in range(1, size + 1):
		var a := Color(c, 1.0 - (i - 1) * 0.3)
		for o: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			_ui.draw_rect(Rect2(at + o * i, Vector2.ONE), a)


static func _arrow(spin: bool, pointing_right: bool) -> Texture2D:
	var key := "%s%s" % ["s" if spin else "r", "r" if pointing_right else "l"]
	if _tex.has(key):
		return _tex[key]
	var pal := {"K": INK, "R": Color("ef5a3c"), "Y": Color("ffd76a"), "h": Color("c98a2b")}
	var rows: Array = ARROW_SPIN if spin else ARROW_RIDE
	if not pointing_right:
		var flipped: Array = []
		for row: String in rows:
			flipped.append(row.reverse())
		rows = flipped
	_tex[key] = Sprites.make(rows, pal)
	return _tex[key]


# --- the giants winding up in the background ------------------------------------

## For each side, the throw whose wind-up should show now: a giant rises out
## of the mist, swings the axe back over its head, lets fly, and sinks away.
func _draw_shadows() -> void:
	var now := level.clock
	var best := {}  # side -> [axe, t_in]
	for axe in _axes:
		if not is_instance_valid(axe) or not axe.shadow or axe.state > ThrownAxe.State.FLYING:
			continue
		var t_in := enters_view(axe)
		if is_inf(t_in) or now < t_in - axe.lead or now > t_in + 0.6:
			continue
		var side := -1 if axe.dir > 0 else 1
		if not best.has(side) or t_in < float(best[side][1]):
			best[side] = [axe, t_in]
	for side: int in best:
		var axe: ThrownAxe = best[side][0]
		var t_in: float = best[side][1]
		var u := now - (t_in - axe.lead)
		var rise := clampf(u / 0.28, 0.0, 1.0)
		var frame := 1
		var sink := 0.0
		if u < 0.28:
			frame = 0
		elif now > t_in - 0.18 and now < t_in + 0.12:
			frame = 2
		elif now >= t_in + 0.12:
			frame = 3
			sink = clampf((now - t_in - 0.12) / 0.48, 0.0, 1.0)
		# Baked facing into the screen from the left; mirrored for the right.
		var art: Dictionary = _shadow_art[0 if side < 0 else 1]
		if art.is_empty():
			continue
		var tex: Texture2D = (art["frames"] as Array)[frame]
		var w := tex.get_width()
		var shake := (1.0 if int(now * 22.0) % 2 == 0 else 0.0) if frame == 1 and u > 0.5 else 0.0
		# Head just inside the edge, the rest of him out of sight and in the mist.
		var head := GiantArt.SHADOW_HEAD
		var y := roundf(44.0 - head.y + (1.0 - rise) * 80.0 + sink * 90.0)
		var x := 4.0 - head.x + shake if side < 0 else VIEW.x - 4.0 - (w - head.x) + shake
		_shadows.draw_texture(tex, Vector2(x, y), Color(1, 1, 1, rise * (1.0 - sink)))
