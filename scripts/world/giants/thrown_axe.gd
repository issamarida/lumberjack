class_name ThrownAxe
extends AnimatableBody2D
## A giant's axe, hurled flat across the level. Two kinds, made to be told
## apart at a glance, even mid-jump:
##
##   "spin"  tumbles end over end in a red-wrapped blur, whistling. One hit
##           knocks you back: jump the low ones, stay down under the high ones.
##   "ride"  flies flat and slow, blade first, with a long golden handle on
##           top and a rope trailing back to the giant who threw it. The
##           handle is a moving one-way platform: stand on it and it carries
##           you. At the end of its flight it thuds into a trunk and holds
##           there as a ledge for `stick` seconds; then the rope twangs taut
##           and the giant pulls it back the way it came, riders and all.
##
## Its whole flight is a pure function of the shared Level.clock, worked out
## from the moment it leaves the giant's hand (`t0`), so it is in the same
## place on every machine in a room. Each machine only checks its own
## lumberjack for hits.
##
## Make one with a Dictionary (GiantThrower does this from its throw table):
##   kind    "spin" or "ride"
##   y       the lane: a spinning axe's centre, a riding axe's handle top
##   from    world x where it leaves the hand
##   to      world x where it stops: the face of a trunk or stump it thuds
##           into (stick > 0), or where it sails out of the scene (stick 0)
##   speed   px/s on the way out (default 160 spin, 84 ride)
##   stick   seconds lodged in the trunk (default 0.6 spin, 2.0 ride; 0 =
##           a spinning axe that never hits anything and flies on)
##   back    ride only: px/s while being pulled back (default 110)
##   home    ride only: world x where the giant catches it (default `from`)
##   t0      Level.clock when it leaves the hand
##   lead    seconds of wind-up before t0 (the warning; default 1.0)
##   shadow  true: a hazy giant winds up at the edge of the screen it comes
##           from (false when a giant is already standing in view)

signal thudded(axe: ThrownAxe)

enum State { WAITING, FLYING, STUCK, PULLED, DROPPING, DONE }

## The riding axe: handle length (the platform) and the steel head in front.
const HANDLE := 46
const HEAD := 13
## How far the blade sinks into the wood when it hits.
const BITE := 6
## Spinning axes: hit radius around the centre (the art is a little bigger,
## so near misses feel like near misses).
const HIT_RADIUS := 8.5
const SPIN_RATE := 3.2
const FRAMES := 8

var level: Level
var kind := "spin"
var lane := 100.0
var from_x := 0.0
var to_x := 0.0
var speed := 160.0
var stick := 0.6
var back := 110.0
var home_x := 0.0
var t0 := 0.0
var lead := 1.0
var shadow := true
## +1 flying right (thrown from the left), -1 flying left.
var dir := 1
var state := State.WAITING

var _stop_x := 0.0
var _fly := 0.0
var _col: CollisionShape2D
var _shown := false
var _rot := 0.0
var _whirl := 0.0
var _thud_at := -1.0
var _rope_twang := false
var _glow: Sprite2D

static var _spin_frames: Array[Texture2D] = []
static var _ride_tex: Array[Texture2D] = []


func _init(spec := {}) -> void:
	kind = str(spec.get("kind", "spin"))
	lane = float(spec.get("y", 100.0))
	from_x = float(spec.get("from", 0.0))
	to_x = float(spec.get("to", 400.0))
	dir = 1 if to_x >= from_x else -1
	speed = float(spec.get("speed", 160.0 if kind == "spin" else 84.0))
	stick = float(spec.get("stick", 0.6 if kind == "spin" else 2.0))
	back = float(spec.get("back", 110.0))
	home_x = float(spec.get("home", from_x))
	t0 = float(spec.get("t0", 0.0))
	lead = float(spec.get("lead", 1.0))
	shadow = bool(spec.get("shadow", true))
	collision_layer = 1
	collision_mask = 0
	sync_to_physics = kind == "ride"
	# Riding axes slide behind trunks, stumps and ledges (so a blade that bites
	# into one disappears into the wood); spinning ones stay in front, always.
	z_index = -1 if kind == "ride" else 4
	if kind == "spin":
		_stop_x = to_x - dir * 8.0
	else:
		_stop_x = to_x + dir * BITE
	_fly = absf(_stop_x - from_x) / maxf(speed, 1.0)


func _ready() -> void:
	if kind == "ride":
		var shape := RectangleShape2D.new()
		shape.size = Vector2(HANDLE + HEAD, 6)
		_col = CollisionShape2D.new()
		_col.shape = shape
		_col.position = Vector2(-dir * (HANDLE + HEAD) / 2.0, 3)
		_col.one_way_collision = true
		_col.disabled = true
		add_child(_col)
	else:
		var add := CanvasItemMaterial.new()
		add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		_glow = Sprite2D.new()
		_glow.texture = Sprites.glow(13, Color("ff6a4a"))
		_glow.material = add
		_glow.show_behind_parent = true
		add_child(_glow)
	# Bake the art now: a texture made inside _draw() renders blank.
	if kind == "spin":
		ThrownAxe.spin_frames()
	else:
		ThrownAxe.ride_texture(dir)
	ThrowSigns.of(level).watch(self)
	# Hidden until placed: an axe joining mid-flight (a late message) shows at once.
	visible = false
	_place(_now())


func _now() -> float:
	return level.clock if level else 0.0


func _physics_process(_delta: float) -> void:
	var t := _now()
	var before := state
	_place(t)
	if state != before:
		_entered(state)
	if state == State.DONE:
		queue_free()
		return
	if kind == "spin" and state == State.FLYING:
		_check_hit()
		_whirl -= get_physics_process_delta_time()
		if _whirl <= 0.0 and _on_screen():
			_whirl = 0.17
			Audio.play("axe_whirl", -9.0, 0.06)
	queue_redraw()


## Where the axe is at clock `t`: the one function every machine agrees on.
func pose_at(t: float) -> Dictionary:
	var dt := t - t0
	if dt < 0.0:
		return {"state": State.WAITING, "x": from_x, "y": lane}
	if dt < _fly or stick <= 0.0:
		var x := from_x + dir * speed * dt
		if stick <= 0.0 and (x - to_x) * dir > 40.0:
			return {"state": State.DONE, "x": x, "y": lane}
		return {"state": State.FLYING, "x": x, "y": lane}
	dt -= _fly
	if dt < stick:
		return {"state": State.STUCK, "x": _stop_x, "y": lane}
	dt -= stick
	if kind == "ride":
		var x := _stop_x - dir * back * dt
		if (x - home_x) * -dir >= 0.0:
			return {"state": State.DONE, "x": home_x, "y": lane}
		return {"state": State.PULLED, "x": x, "y": lane}
	if dt < 1.3:
		return {"state": State.DROPPING, "x": _stop_x, "y": lane + 260.0 * dt * dt}
	return {"state": State.DONE, "x": _stop_x, "y": lane}


## The clock time at which it first reaches world x (heading out), or INF.
func time_at_x(x: float) -> float:
	var d := (x - from_x) * dir
	if d < 0.0:
		return t0
	if stick > 0.0 and d > absf(_stop_x - from_x):
		return INF
	return t0 + d / speed


func _place(t: float) -> void:
	var p := pose_at(t)
	state = p["state"]
	position = Vector2(roundf(p["x"]), roundf(p["y"]))
	if kind == "spin":
		if state == State.FLYING:
			_rot = (t - t0) * SPIN_RATE * TAU * dir
		elif state == State.DROPPING:
			_rot = PI * 0.5 * dir + (t - t0 - _fly - stick) * 6.0 * dir
		elif state == State.STUCK:
			_rot = PI * 0.5 * dir
	var solid := kind == "ride" and state in [State.FLYING, State.STUCK, State.PULLED]
	if _col and _col.disabled == solid:
		_col.set_deferred("disabled", not solid)
	var show := state != State.WAITING and state != State.DONE
	if show != _shown:
		_shown = show
		visible = show
	if kind == "ride" and state == State.STUCK:
		var left := _fly + stick - (t - t0)
		if left < 0.45 and not _rope_twang:
			_rope_twang = true
			if _on_screen():
				Audio.play("rope", -6.0)


func _entered(s: int) -> void:
	match s:
		State.FLYING:
			if _on_screen():
				Audio.play("axe_throw" if kind == "spin" else "axe_ride", -4.0)
		State.STUCK:
			_thud_at = _now()
			var bite := Vector2(_stop_x if kind == "ride" else to_x, lane + (5.0 if kind == "ride" else 0.0))
			Fx.chips(get_parent(), bite, Vector2(2, 3))
			Fx.burst(get_parent(), bite, "dot", 6, 0.5, ["e8dcc4", "c9b79a"], {"dir": Vector2(-dir, -0.5), "spread": 50.0, "speed": Vector2(15, 40), "gravity": Vector2(0, 80)})
			if _on_screen():
				Audio.play("axe_thud", -1.0)
			thudded.emit(self)
		State.PULLED:
			if _on_screen():
				Audio.play("rope", -8.0)
		State.DROPPING:
			Fx.chips(get_parent(), position, Vector2(2, 2))


## Each machine only judges its own lumberjack.
func _check_hit() -> void:
	var p := Lumberjack.local_player
	if p == null or not p.can_be_hit():
		return
	var body := p.global_position + Vector2(0, -8)
	if position.distance_to(body) < HIT_RADIUS:
		p.take_hit(float(dir))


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
	if kind == "spin":
		_draw_spin()
	else:
		_draw_ride()


func _draw_spin() -> void:
	var frames := ThrownAxe.spin_frames()
	var i := posmod(int(roundf(_rot / TAU * FRAMES)), FRAMES)
	var tex: Texture2D = frames[i]
	var wob := Vector2.ZERO
	if state == State.STUCK and _now() - _thud_at < 0.25:
		wob.x = (1.0 if int((_now() - _thud_at) * 40.0) % 2 == 0 else -1.0)
	draw_texture(tex, (-tex.get_size() / 2.0).floor() + wob)
	if _glow:
		_glow.visible = state == State.FLYING
	if state != State.FLYING:
		return
	# A swirl of air around the blur, and streaks trailing behind it.
	var air := Color(1.0, 0.97, 0.9, 0.85)
	for k in 7:
		var a := _rot - dir * (0.35 + k * 0.28)
		var r := 12.0
		var p := (Vector2(cos(a), sin(a)) * r).round()
		draw_rect(Rect2(p, Vector2.ONE), Color(air, air.a * (1.0 - k / 7.0)))
	for k in 3:
		var y := -4 + k * 4
		var length := 6 + (k % 2) * 4
		var x0 := -dir * (13 + k * 2)
		draw_rect(Rect2(Vector2(x0 - (length if dir > 0 else 0), y), Vector2(length, 1)), Color(1, 0.95, 0.85, 0.45))


func _draw_ride() -> void:
	var tex: Texture2D = ThrownAxe.ride_texture(dir)
	var wob := Vector2.ZERO
	if state == State.STUCK and _now() - _thud_at < 0.3:
		wob.y = (1.0 if int((_now() - _thud_at) * 36.0) % 2 == 0 else 0.0)
	# The texture's origin is the blade's front edge at the handle's top.
	var at := Vector2(-(HANDLE + HEAD) if dir > 0 else 0.0, -3.0) + wob
	_draw_rope(wob)
	draw_texture(tex, at)
	if state == State.STUCK and fmod(_now() - _thud_at, 1.2) < 0.12:
		var g := Vector2(-dir * 9, 4)
		draw_rect(Rect2(g, Vector2.ONE), Color(1, 1, 0.92))
		for o: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			draw_rect(Rect2(g + o, Vector2.ONE), Color(1, 1, 0.92, 0.6))


## The rope runs from the end of the handle back toward the giant: slack and
## sagging while the axe is lodged, then it shivers taut just before the pull.
func _draw_rope(wob: Vector2) -> void:
	var start := Vector2(-dir * (HANDLE + HEAD) - dir, 2) + wob
	var span := 300.0
	var t := _now()
	var sag := 2.0
	var shiver := 0.0
	if state == State.STUCK:
		var since := t - t0 - _fly
		var left := stick - since
		sag = lerpf(2.0, 9.0, clampf(since / 0.4, 0.0, 1.0))
		if left < 0.45:
			sag = lerpf(0.0, sag, clampf((left - 0.15) / 0.3, 0.0, 1.0))
			shiver = 1.0 if left < 0.3 else 0.0
	elif state == State.PULLED:
		sag = 0.0
	var a := Color("c9a27a")
	var b := Color("7a5233")
	for i in int(span):
		var u := i / span
		var y := sag * 4.0 * u * (1.0 - u) * 2.0
		if shiver > 0.0:
			y += (1.0 if (i / 3 + int(t * 30.0)) % 2 == 0 else -1.0) * (1.0 - u)
		var p := start + Vector2(-dir * i, roundf(y))
		draw_rect(Rect2(p, Vector2.ONE), a if (i / 2) % 2 == 0 else b)


## Eight turns of the tumbling axe, rotated pixel by pixel so it stays on the
## grid. The blade is wrapped in red at the grip: the colour of "dodge me".
static func spin_frames() -> Array[Texture2D]:
	if not _spin_frames.is_empty():
		return _spin_frames
	var rows := [
		".......KKKKK..",
		"......KAAAAAK.",
		".....KA#AAAAAK",
		"....KKa#AAAAAK",
		"...KWKaa#AAAAK",
		"...KWKKaa#AAK.",
		"..KWwK.KKaaK..",
		"..KWwK...KK...",
		".KrRK.........",
		".KRrK.........",
		"KrRK..........",
		"KRrK..........",
		"KwK...........",
		".K............",
	]
	var pal := Sprites.PAL.duplicate()
	pal["R"] = Color("d0463b")
	pal["r"] = Color("7a2730")
	var src := Image.create_empty((rows[0] as String).length(), rows.size(), false, Image.FORMAT_RGBA8)
	for y in rows.size():
		for x in (rows[y] as String).length():
			var ch: String = (rows[y] as String)[x]
			if ch != ".":
				src.set_pixel(x, y, pal[ch])
	var size := 22
	for f in FRAMES:
		var img := Image.create_empty(size, size, false, Image.FORMAT_RGBA8)
		var a := -f * TAU / FRAMES
		var c := Vector2(size, size) / 2.0
		var sc := Vector2(src.get_width(), src.get_height()) / 2.0
		for y in size:
			for x in size:
				var d := Vector2(x + 0.5, y + 0.5) - c
				var s := d.rotated(a) + sc
				var sx := int(floorf(s.x))
				var sy := int(floorf(s.y))
				if sx >= 0 and sy >= 0 and sx < src.get_width() and sy < src.get_height():
					var col := src.get_pixel(sx, sy)
					if col.a > 0.0:
						img.set_pixel(x, y, col)
		_spin_frames.append(ImageTexture.create_from_image(img))
	return _spin_frames


## The riding axe side-on: a long golden handle (the bit you stand on) with
## leather wraps, and a broad steel head in front, its edge bright. Origin is
## the top of the handle at the blade's front edge; dir picks which way it faces.
static func ride_texture(facing: int) -> Texture2D:
	if not _ride_tex.is_empty():
		return _ride_tex[0 if facing > 0 else 1]
	var w := HANDLE + HEAD
	var img := Image.create_empty(w, 18, false, Image.FORMAT_RGBA8)
	var ink := Color("2b1a17")
	var top := 3
	# The handle: lit top edge, warm grain, a darker belly, wraps and a knob.
	for x in HANDLE:
		img.set_pixel(x, top, Color("f0c98c"))
		img.set_pixel(x, top + 1, Color("d9a36a"))
		img.set_pixel(x, top + 2, Color("b07a42") if x % 7 != 3 else Color("9a6234"))
		img.set_pixel(x, top + 3, Color("8a5a34"))
		img.set_pixel(x, top + 4, ink)
		if x % 11 == 5:
			img.set_pixel(x, top + 2, Color("8a5a34"))
	for wx: int in [8, 9, 10, 26, 27, 28]:
		for y in range(top, top + 4):
			img.set_pixel(wx, y, Color("5e3a22") if (wx + y) % 2 == 0 else Color("74471f"))
	img.fill_rect(Rect2i(0, top - 1, 3, 7), ink)
	img.fill_rect(Rect2i(1, top, 2, 4), Color("8a5a34"))
	img.set_pixel(1, top, Color("b07a42"))
	# The head: a broad bearded blade, steel with a bright edge at the front.
	var hx := HANDLE
	for x in HEAD:
		var down := 9 + int(roundf(4.0 * pow(x / float(HEAD - 1), 1.6)))
		for y in range(top - 2, top + down):
			var c := Color("8b8fa3")
			if y < top + 2:
				c = Color("c9ccd8")
			if x >= HEAD - 3:
				c = Color("e3e4ea") if x < HEAD - 1 else Color("ffffff")
			img.set_pixel(hx + x, y, c)
		img.set_pixel(hx + x, top - 3, ink)
		img.set_pixel(hx + x, top + down, ink)
	img.fill_rect(Rect2i(hx, top - 3, 1, 14), ink)
	img.fill_rect(Rect2i(hx + 2, top + 4, 3, 2), Color("5c6070"))   # the eye where the handle goes through
	img.set_pixel(hx + 2, top + 3, Color("ffffff"))
	var right := ImageTexture.create_from_image(img)
	var flipped := img.duplicate() as Image
	flipped.flip_x()
	_ride_tex = [right, ImageTexture.create_from_image(flipped)]
	return _ride_tex[0 if facing > 0 else 1]
