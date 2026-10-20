class_name ThrowSigns
extends CanvasLayer
## The warning before every thrown spear, worked out for this machine's own
## screen: a hazy giant rises in the background at the edge the spear will
## come from and winds up; 0.75 s before the spear flies into view, a glint
## flashes and an arrow lights up at that edge, at the height its arc will
## cross it. The giant's throwing arm swings through at that same height,
## and the spear slides out past his hand. A spear thrown from behind
## something already in view (a stump, a bank) gets its glint and arrow
## where it will come out instead, and no giant.
##
## The arrow says which kind is coming: a red double chevron for a war spear
## (strike it or get out of the way), a golden bar with a point for a riding
## spear (hop on). Ice lances get the same arrows in frost colours.
##
## One per level, made on first use by ThrowSigns.of(level).

const WARN := 0.75
const INK := Color("2b1a17")
## How far inside the edge the hazy giant's hand lets go.
const HAND_IN := 76.0
## The hazy giants are mist, not solid: this see-through.
const SHADOW_ALPHA := 0.7

const ARROW_WAR := [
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
var _spears: Array[ThrownSpear] = []
var _ui: Node2D
var _shadows: Node2D
var _top_left := Vector2.ZERO
## The silhouette frames for each side, once painted: [from the left, right].
var _shadow_art: Array = [{}, {}]
## Where (and when) each spear first shows: the hand, or the face of the
## stump or bank it was thrown from behind. spear -> [t, world point].
var _emerge := {}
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
	for war: bool in [true, false]:
		for right: bool in [true, false]:
			for ice: bool in [false, true]:
				ThrowSigns._arrow(war, right, ice)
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


func watch(spear: ThrownSpear) -> void:
	_spears.append(spear)
	spear.tree_exiting.connect(func() -> void:
		_spears.erase(spear)
		_emerge.erase(spear))


func _process(_delta: float) -> void:
	# Pick up the painted silhouettes here, never inside a draw call (a
	# texture made while drawing comes out blank).
	for i in 2:
		if (_shadow_art[i] as Dictionary).is_empty():
			_shadow_art[i] = GiantArt.peek("shadow/%s" % (i == 0))
	var cam := get_viewport().get_camera_2d()
	if cam:
		_top_left = (cam.get_screen_center_position() - View.size / 2.0).round()
	for spear in _spears:
		if is_instance_valid(spear) and not _emerge.has(spear):
			_emerge[spear] = _emergence(spear)
	if is_instance_valid(_shadows):
		_shadows.position = _top_left
		_shadows.queue_redraw()
	_ui.queue_redraw()


## When (on the shared clock) this spear's tip first shows on this machine's
## screen, coming in from the side it is thrown from (the moment it leaves
## the hand if that is already in view), or INF if it never will.
func enters_view(spear: ThrownSpear) -> float:
	var t := INF
	var left := _top_left.x
	var right := _top_left.x + View.size.x
	if thrown_in_view(spear):
		t = _emerged(spear)[0]
	elif spear.dir > 0 and spear.launch_pt.x < left:
		t = spear.time_at_x(left)
	elif spear.dir < 0 and spear.launch_pt.x > right:
		t = spear.time_at_x(right)
	if is_inf(t):
		return INF
	var sy := spear.tip_at(t).y - _top_left.y
	return t if sy > -12.0 and sy < View.size.y + 6.0 else INF


## True if it first shows on this screen (it comes out from behind
## something there, rather than in at an edge).
func thrown_in_view(spear: ThrownSpear) -> bool:
	var x := (_emerged(spear)[1] as Vector2).x
	return x >= _top_left.x and x <= _top_left.x + View.size.x


func _emerged(spear: ThrownSpear) -> Array:
	return _emerge[spear] if _emerge.has(spear) else [spear.launch_time(), spear.launch_pt]


## Steps along the flight from the hand until the point is out of anything
## solid it was thrown from behind.
func _emergence(spear: ThrownSpear) -> Array:
	var space := level.get_world_2d().direct_space_state
	var q := PhysicsPointQueryParameters2D.new()
	q.collision_mask = 1
	var t := spear.launch_time()
	for i in 90:
		var p := spear.tip_at(t)
		q.position = p
		var inside := false
		for hit: Dictionary in space.intersect_point(q, 4):
			if not (hit["collider"] is ThrownSpear):
				inside = true
				break
		if not inside:
			return [t, p]
		t += 1.0 / 60.0
	return [spear.launch_time(), spear.launch_pt]


func _draw_ui() -> void:
	var now := level.clock
	for spear in _spears:
		if not is_instance_valid(spear) or spear.state > ThrownSpear.State.FLYING:
			continue
		var t_in := enters_view(spear)
		if is_inf(t_in) or now < t_in - WARN or now > t_in:
			continue
		var k := clampf((now - (t_in - WARN)) / WARN, 0.0, 1.0)
		var war := spear.kind == "war"
		var y := clampf(roundf(spear.tip_at(t_in).y - _top_left.y), 22.0, View.size.y - 8.0)
		var from_left := spear.dir > 0
		var side := 1.0 if from_left else -1.0
		# At the edge it comes in from, or where it will come out from behind
		# something on screen.
		var edge_x := 0.0 if from_left else View.size.x - 1.0
		if thrown_in_view(spear):
			edge_x = roundf((_emerged(spear)[1] as Vector2).x - _top_left.x + side)
		# The glint: the point catching the light just out of sight.
		var since := now - (t_in - WARN)
		var big := since < 0.14
		if big or fmod(since, 0.24) < 0.08:
			_star(Vector2(edge_x + side, y), 3 if big else 1)
		# The arrow nudges inward as the spear gets close; war spears blink.
		if war and k > 0.55 and fmod(since, 0.12) < 0.05:
			continue
		var tex := _arrow(war, from_left, spear.style == "ice")
		var nudge := roundf(k * 3.0)
		var ax := edge_x + 4.0 + nudge if from_left else edge_x - 3.0 - nudge - tex.get_width()
		_ui.draw_texture(tex, Vector2(ax, y - floorf(tex.get_height() / 2.0)))


func _star(at: Vector2, size: int) -> void:
	var c := Color(1, 1, 0.94)
	_ui.draw_rect(Rect2(at, Vector2.ONE), c)
	for i in range(1, size + 1):
		var a := Color(c, 1.0 - (i - 1) * 0.3)
		for o: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			_ui.draw_rect(Rect2(at + o * i, Vector2.ONE), a)


static func _arrow(war: bool, pointing_right: bool, ice := false) -> Texture2D:
	var key := "%s%s%s" % ["w" if war else "r", "r" if pointing_right else "l", "i" if ice else ""]
	if _tex.has(key):
		return _tex[key]
	var pal := {"K": INK, "R": Color("ef5a3c"), "Y": Color("ffd76a"), "h": Color("c98a2b")}
	if ice:
		pal = {"K": Color("1d3557"), "R": Color("a8e4ff"), "Y": Color("e9fbff"), "h": Color("5fa8d8")}
	var rows: Array = ARROW_WAR if war else ARROW_RIDE
	if not pointing_right:
		var flipped: Array = []
		for row: String in rows:
			flipped.append(row.reverse())
		rows = flipped
	_tex[key] = Sprites.make(rows, pal)
	return _tex[key]


# --- the giants winding up in the background ------------------------------------

## For each side, the throw whose wind-up should show now: a giant rises out
## of the mist, draws the spear back over its head, swings it through at the
## height it will fly, follows through as it slides out past his hand, and
## sinks away.
func _draw_shadows() -> void:
	var now := level.clock
	var best := {}  # side -> [spear, t_in]
	for spear in _spears:
		if not is_instance_valid(spear) or not spear.shadow or spear.state > ThrownSpear.State.FLYING:
			continue
		if thrown_in_view(spear):
			continue
		var t_in := enters_view(spear)
		if is_inf(t_in) or now < t_in - spear.lead or now > t_in + 1.4:
			continue
		var side := -1 if spear.dir > 0 else 1
		if not best.has(side) or t_in < float(best[side][1]):
			best[side] = [spear, t_in]
	for side: int in best:
		var spear: ThrownSpear = best[side][0]
		var t_in: float = best[side][1]
		# Baked facing into the screen from the left; mirrored for the right.
		var art: Dictionary = _shadow_art[0 if side < 0 else 1]
		if art.is_empty():
			continue
		# His hand lets go HAND_IN inside the edge: the swing through lasts
		# until the point is past it.
		var hand_x := HAND_IN if side < 0 else View.size.x - HAND_IN
		var t_hand := spear.time_at_x(_top_left.x + hand_x)
		if is_inf(t_hand):
			t_hand = t_in + 0.3
		var t_out := t_hand + 0.08
		var u := now - (t_in - spear.lead)
		var rise := clampf(u / 0.28, 0.0, 1.0)
		var frame := 1
		var sink := 0.0
		if u < 0.28:
			frame = 0
		elif now > t_in - 0.12 and now < t_out:
			frame = 2
		elif now >= t_out:
			frame = 3
			sink = clampf((now - t_out - 0.1) / 0.5, 0.0, 1.0)
		if sink >= 1.0:
			continue
		var tex: Texture2D = (art["frames"] as Array)[frame]
		var w := tex.get_width()
		var shake := (1.0 if int(now * 22.0) % 2 == 0 else 0.0) if frame == 1 and u > 0.5 else 0.0
		# The swing comes through at the height the spear crosses the edge
		# (his head kept on screen for the highest throws).
		var hand := GiantArt.SHADOW_HAND
		var lane := spear.tip_at(t_in).y - _top_left.y
		var y := roundf(maxf(lane - hand.y, 30.0 - GiantArt.SHADOW_HEAD.y) + (1.0 - rise) * 80.0 + sink * 90.0)
		var x := hand_x - hand.x + shake if side < 0 else hand_x - (w - hand.x) + shake
		_shadows.draw_texture(tex, Vector2(x, y), Color(1, 1, 1, SHADOW_ALPHA * rise * (1.0 - sink)))
