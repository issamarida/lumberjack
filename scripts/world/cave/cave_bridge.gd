class_name CaveBridge
extends StaticBody2D
## A bridge of glass that a bell crystal grows across the dark (see
## CaveBell). Asleep, it is only a ghost: a faint dotted outline in its
## bell's colour and a seed crystal at each end, so you can see where it
## will stand. When a bell of its colour rings it grows from the bell's side
## in a quarter of a second, stands solid and glowing for `hold` seconds,
## then warns you for the last WARN seconds (it flickers, cracks spread and
## it creaks) and shatters. Ring the bell again and it stands a while longer.
##
## One-way, like a branch: you can hop up through it from below. Short ones
## make a staircase.
##
## Its state is a pure function of the shared clock and the host-stamped
## moment its bell rang, so it stands and falls on the same frame for the
## whole crew.

enum State { ASLEEP, GROWING, SOLID, WARNING }

const GROW := 0.28
const WARN := 1.5
const THICK := 7
## Its own glow on the rock at each end (it wakes the glow-worms there).
const LIGHT_RADIUS := 36
const LIGHT_BANDS := [[0.5, 0.8], [1.0, 0.35]]

var level: Level
var tone := "violet"
var width := 96
## Seconds it stands once rung.
var hold := 6.0
## Level clock when its bell last rang (-INF: never).
var rung_at := -INF
var state := State.ASLEEP
var _grow_dir := 1
var _col: CollisionShape2D
var _glass: Texture2D
var _cracks: PackedVector2Array
var _light: PointLight2D
var _art: Node2D
var _seed := 0
var _was := State.ASLEEP


func _init(w := 96, bridge_tone := "violet", s := 0, opts := {}) -> void:
	width = w
	tone = bridge_tone
	_seed = s
	hold = float(opts.get("hold", hold))
	collision_layer = 1
	collision_mask = 0
	z_index = 1


func _ready() -> void:
	add_to_group("cave_bridge")
	add_to_group("cave_waker")
	_col = Branch.make_collider(width)
	_col.disabled = true
	add_child(_col)
	_glass = _bake()
	_art = Node2D.new()
	_art.material = CaveLight.unshaded()
	_art.draw.connect(_draw_art)
	add_child(_art)
	_light = CaveLight.make(LIGHT_RADIUS, LIGHT_BANDS, palette()[3])
	_light.position = Vector2(width / 2.0, 4)
	add_child(_light)


func palette() -> Array:
	return CaveArt.tone(tone)


func center_x() -> float:
	return global_position.x + width / 2.0


## A bell of its colour rang at `t` (level clock), at world x `from_x`.
func grow(t: float, from_x: float) -> void:
	var standing := state == State.SOLID or state == State.WARNING
	if not standing:
		_grow_dir = 1 if from_x <= center_x() else -1
		rung_at = t
	else:
		# Already up: it just stands a while longer (no regrowing).
		rung_at = t - GROW


func since() -> float:
	return (level.clock - rung_at) if level and not is_inf(rung_at) else INF


func state_at(dt: float) -> State:
	if dt < 0.0 or dt >= hold:
		return State.ASLEEP
	if dt < GROW:
		return State.GROWING
	if dt < hold - WARN:
		return State.SOLID
	return State.WARNING


func is_solid() -> bool:
	return state != State.ASLEEP


func surface() -> Rect2:
	return Rect2(global_position, Vector2(width, 6))


func on_stood(_player: Node2D, _landed: bool) -> void:
	pass


func _physics_process(_delta: float) -> void:
	state = state_at(since())
	_col.disabled = state == State.ASLEEP
	if state != _was:
		_on_change(_was, state)
		_was = state
	_light.enabled = state != State.ASLEEP and _near_camera()
	_light.energy = 0.0 if state == State.ASLEEP else (0.75 if _flicker_on() else 0.35)
	_art.queue_redraw()


func _near_camera() -> bool:
	var cam := get_viewport().get_camera_2d()
	return cam != null and absf(cam.get_screen_center_position().x - center_x()) < 340.0


func _on_change(from: State, to: State) -> void:
	var me := Lumberjack.local_player
	var d := me.global_position.distance_to(global_position + Vector2(width / 2.0, 0)) if me else 0.0
	var vol := -4.0 - clampf((d - 140.0) / 20.0, 0.0, 30.0)
	var p := palette()
	match to:
		State.GROWING:
			Audio.play_note("glass_grow", 0.0 if tone == "violet" else 5.0, vol)
		State.WARNING:
			Audio.play("glass_warn", vol)
		State.ASLEEP:
			if from == State.WARNING or from == State.SOLID:
				Audio.play("glass_break", vol)
				var burst := Fx.burst(get_parent(), global_position + Vector2(width / 2.0, 3), "dot", mini(28, width / 4), 0.8, [p[4], p[3], p[2]], {"spread": 60.0, "dir": Vector2.DOWN, "speed": Vector2(10, 50), "gravity": Vector2(0, 320), "extents": Vector2(width / 2.0, 2)})
				if burst:
					burst.material = CaveLight.unshaded()


## While warning, it blinks off for a tenth of a second at a time.
func _flicker_on() -> bool:
	if state != State.WARNING:
		return true
	var left := hold - since()
	var rate := 0.2 if left > WARN * 0.5 else 0.1
	return int(since() / rate) % 2 == 0


func _draw_art() -> void:
	var p := palette()
	if state == State.ASLEEP:
		_draw_ghost(p)
		return
	var dt := since()
	var shown := width
	if state == State.GROWING:
		shown = int(ceilf(dt / GROW * 6.0) / 6.0 * width)
	var from := 0 if _grow_dir > 0 else width - shown
	var tint := Color(1, 1, 1, 1.0 if _flicker_on() else 0.45)
	if state == State.GROWING:
		tint = Color(1.25, 1.25, 1.25)
	_art.draw_texture_rect_region(_glass, Rect2(from - 1, -2, shown + 2, _glass.get_height()), Rect2(from, 0, shown + 2, _glass.get_height()), tint)
	if state == State.GROWING:
		# The growing tip is white-hot.
		var tip := from + shown - 1 if _grow_dir > 0 else from
		_art.draw_rect(Rect2(tip, -2, 2, THICK + 2), p[4])
	elif state == State.WARNING:
		# Cracks spread across it as it runs out.
		var k := clampf((dt - (hold - WARN)) / WARN, 0.0, 1.0)
		var n := int(_cracks.size() * k)
		for i in n:
			_art.draw_rect(Rect2(_cracks[i], Vector2.ONE), p[0])


## Asleep: a breathing dashed outline of the slab it will be, a few of its
## points, and a seed crystal at each end.
func _draw_ghost(p: Array) -> void:
	var t := level.clock if level else 0.0
	var a := 0.4 + roundf((sin(t * 1.6 + _seed) * 0.5 + 0.5) * 2.0) * 0.1
	var c := Color(p[3], a)
	var dim := Color(p[2], a * 0.75)
	var crawl := int(t * 4.0) % 4
	for x in range(0, width):
		if (x + crawl) % 4 < 2:
			_art.draw_rect(Rect2(x, 0, 1, 1), c)
		if (x - crawl) % 6 == 0:
			_art.draw_rect(Rect2(x, THICK - 1, 1, 1), dim)
	for x in range(5, width - 4, 9):
		_art.draw_rect(Rect2(x, THICK + 1, 1, 2), dim)
	for end: int in [0, width - 3]:
		_art.draw_rect(Rect2(end, -2, 3, 2), p[2])
		_art.draw_rect(Rect2(end + 1, -3, 1, 1), p[3])
		_art.draw_rect(Rect2(end + 1, -2, 1, 1), p[4])
		_art.draw_rect(Rect2(end, 0, 3, THICK), Color(p[1], a))


## The glass: a slab of prisms lying side by side, a bright walkable top,
## and crystal points hanging from the underside.
func _bake() -> Texture2D:
	var rng := RandomNumberGenerator.new()
	rng.seed = _seed * 9311 + width
	var p := palette()
	var h := THICK + 12
	var img := Image.create_empty(width + 2, h, false, Image.FORMAT_RGBA8)
	# Facets: bands of light, mid and shadow across the slab, a ridge every
	# few pixels where two prisms meet.
	var x := 0
	while x < width + 2:
		var seg := rng.randi_range(5, 9)
		for k in seg:
			var xx := x + k
			if xx >= width + 2:
				break
			var face := 3 if k < seg / 3 else (2 if k < seg * 2 / 3 else 1)
			for y in range(2, THICK + 2):
				var c: Color = p[face] if y > 3 else p[mini(face + 1, 4)]
				if y == THICK + 1:
					c = p[0]
				img.set_pixel(xx, y, c)
			if k == 0:
				for y in range(3, THICK + 1):
					img.set_pixel(xx, y, p[4] if y < 5 else p[3])
		# A point hanging under each prism.
		var pl := rng.randi_range(2, 9)
		var px := x + seg / 2
		for k in pl:
			var wd := 1 if k > pl / 2 else 2
			for q in wd:
				Branch.put(img, px + q, THICK + 2 + k, p[2] if q == 0 else p[1])
		Branch.put(img, px, THICK + 2 + pl, p[3])
		x += seg
	# The top: a bright rim you can walk on, glints along it.
	img.fill_rect(Rect2i(0, 2, width + 2, 1), p[3])
	for xx in width + 2:
		if rng.randf() < 0.25:
			img.set_pixel(xx, 2, p[4])
	# Ink at the very ends.
	for y in range(2, THICK + 2):
		img.set_pixel(0, y, CaveArt.INK)
		img.set_pixel(width + 1, y, CaveArt.INK)
	# Where the cracks run when it starts to give.
	_cracks = PackedVector2Array()
	for i in maxi(2, width / 24):
		var cx := float(rng.randi_range(4, width - 4))
		var cy := 2.0
		while cy < THICK + 2:
			_cracks.append(Vector2(cx, cy))
			cx += rng.randi_range(-1, 1)
			cy += 1.0
	# Shuffled (the same way on every machine) so they spread from
	# everywhere at once.
	for i in range(_cracks.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp := _cracks[i]
		_cracks[i] = _cracks[j]
		_cracks[j] = tmp
	return ImageTexture.create_from_image(img)


func wake_point() -> Vector2:
	return global_position + Vector2(width / 2.0, 0)


func wake_reach() -> float:
	return width / 2.0 + 30.0


func wake_level() -> float:
	return 0.7 if state != State.ASLEEP else 0.0
