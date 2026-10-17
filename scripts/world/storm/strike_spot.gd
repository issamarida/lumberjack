class_name StrikeSpot
extends Node2D
## A scorch mark where the lightning keeps coming down: blackened ground,
## a ring of embers and a thread of smoke. The storm never aims at anyone;
## it only ever strikes these marks (the host picks which one, see
## StormDirector), and always gives a second of warning first: sparks
## crackle up out of the mark in a flickering column while the cloud above
## glows. Then the bolt lands. Anyone standing in the column, or jumping
## through it, takes a hit.
##
## Origin is on the ground at the centre of the mark. Every machine draws
## the same bolt (it grows from a seed) at the same moment on the shared
## level clock, and judges only its own lumberjack.

const WARN := 1.0
## Half the width of the column the bolt fills.
const HALF := 7.0
const BOLT_TIME := 0.24
const AFTERGLOW := 2.2
const EMBER := Color("ffb347")
const EMBER_HOT := Color("ffe9a8")
const SPARK := [Color("fff6d8"), Color("ffd76a"), Color("ffb347")]

var level: Level
var director: StormDirector
var index := 0
## Level clock the armed strike lands at (-INF: nothing armed).
var strike_at := -INF
var _fired := true
var _last_hit := -INF
var _bolt: Array[PackedVector2Array] = []
var _tex: Texture2D
var _light: Node2D
var _smoke: CPUParticles2D


func _init(i := 0) -> void:
	index = i
	z_index = 1


func _ready() -> void:
	_tex = StrikeSpot.bake(index)
	_light = Node2D.new()
	_light.z_index = 7
	_light.z_as_relative = false
	var mat := CanvasItemMaterial.new()
	mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_light.material = mat
	_light.draw.connect(_draw_light)
	add_child(_light)
	_smoke = CPUParticles2D.new()
	_smoke.texture = Sprites.tex("dot")
	_smoke.amount = 5
	_smoke.lifetime = 2.6
	_smoke.preprocess = 2.6
	_smoke.position = Vector2(0, -2)
	_smoke.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_smoke.emission_rect_extents = Vector2(4, 1)
	_smoke.direction = Vector2.UP
	_smoke.spread = 12.0
	_smoke.initial_velocity_min = 5.0
	_smoke.initial_velocity_max = 9.0
	_smoke.gravity = Vector2(-3, -2)
	_smoke.color_initial_ramp = Fx.palette_ramp(["6e6a72", "8a8490", "56525c"])
	var fade := Gradient.new()
	fade.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	fade.offsets = PackedFloat32Array([0.0, 0.5, 0.8])
	fade.colors = PackedColorArray([Color(1, 1, 1, 0.7), Color(1, 1, 1, 0.45), Color(1, 1, 1, 0.2)])
	_smoke.color_ramp = fade
	_smoke.z_index = -1
	add_child(_smoke)


## Arms a strike that lands at level clock `at` (on every machine).
func arm(at: float) -> void:
	strike_at = at
	_fired = false
	_bolt = StrikeSpot.grow_bolt(index * 7919 + int(at * 100.0))
	var near := _near_me()
	if near < 260.0:
		Audio.play("warn", lerpf(-4.0, -16.0, near / 260.0), 0.08)


## 0 while nothing is coming; rises to 1 over the second before the bolt.
func warning() -> float:
	if _fired or level == null:
		return 0.0
	return clampf(1.0 - (strike_at - level.clock) / WARN, 0.0, 1.0)


func _physics_process(_delta: float) -> void:
	if level == null:
		return
	if not _fired and level.clock >= strike_at:
		_fire()
	# The bolt is a column of light for a few frames: anyone who steps or
	# falls into it in that instant is hit too.
	if _fired and level.clock - strike_at < 0.08:
		_check_hit()


func _process(_delta: float) -> void:
	_light.queue_redraw()


func _fire() -> void:
	_fired = true
	_check_hit()
	var parent := get_parent()
	Fx.burst(parent, position + Vector2(0, -2), "dot", 18, 0.7, ["fff6d8", "ffd76a", "ffb347"], {
		"spread": 70.0, "speed": Vector2(40, 110), "gravity": Vector2(0, 300), "extents": Vector2(4, 1)})
	Fx.burst(parent, position + Vector2(0, -3), "puff", 6, 0.9, ["4a4650", "6e6a72", "8a8490"], {
		"spread": 60.0, "speed": Vector2(8, 22), "gravity": Vector2(0, -20), "damping": Vector2(10, 20)})
	var near := _near_me()
	Audio.play("strike", lerpf(0.0, -14.0, clampf(near / 420.0, 0.0, 1.0)), 0.06)
	if director:
		director.lightning(global_position.x, near)


## Each machine judges only its own lumberjack.
func _check_hit() -> void:
	var p := Lumberjack.local_player
	if p == null or not p.can_be_hit() or level.clock - _last_hit < 0.5:
		return
	var at := p.global_position
	if absf(at.x - global_position.x) < HALF + 4.0 and at.y <= global_position.y + 3.0 and at.y > global_position.y - 260.0:
		_last_hit = level.clock
		p.take_hit(1.0 if at.x >= global_position.x else -1.0)


## How far this mark is from this machine's lumberjack (for loudness).
func _near_me() -> float:
	var p := Lumberjack.local_player
	return absf(p.global_position.x - global_position.x) if p else 999.0


# --- drawing ------------------------------------------------------------------

func _draw() -> void:
	draw_texture(_tex, Vector2(-12, -11))


func _draw_light() -> void:
	if level == null:
		return
	var now := level.clock
	var frame := Engine.get_process_frames()
	var since := now - strike_at if _fired else INF
	var heat := 0.0
	if since < AFTERGLOW:
		heat = 1.0 - since / AFTERGLOW
	var warn := warning()
	# The mark smoulders: a low glow on the ground, so it can be read from
	# afar in the dark, and a live ember at the tip of the burnt stake.
	var breathe := 0.28 + 0.1 * sin(now * 2.2 + index)
	_light.draw_texture(Sprites.glow(7, EMBER), Vector2(-7, -6), Color(1, 1, 1, roundf((breathe + heat * 0.5) * 4.0) / 4.0))
	_light.draw_rect(Rect2(0, -9, 1, 1), EMBER_HOT if fmod(now * 3.0 + index, 1.0) < 0.6 or warn > 0.0 else EMBER)
	# Embers smouldering in the scorch, hotter just after a strike.
	for i in 6:
		var ex: int = [-7, -4, -1, 2, 5, 8][i]
		var ey: int = [1, 0, 1, 0, 1, 1][i]
		var flick := sin(now * (3.0 + i * 1.3) + i * 2.1)
		var a := clampf(0.35 + flick * 0.3 + heat * 0.7 + warn * 0.6, 0.0, 1.0)
		if a > 0.15:
			_light.draw_rect(Rect2(ex, ey, 1, 1), Color(EMBER_HOT if heat > 0.5 or warn > 0.6 else EMBER, roundf(a * 3.0) / 3.0))
	if warn > 0.0:
		_draw_warning(warn, frame)
	if since < BOLT_TIME:
		_draw_bolt(since, frame)
	elif heat > 0.0:
		# The ground still glowing where it hit.
		_light.draw_texture(Sprites.glow(9, EMBER), Vector2(-9, -9), Color(1, 1, 1, roundf(heat * 3.0) / 3.0 * 0.8))


## Sparks crackling up out of the mark, taller and thicker as the bolt nears.
func _draw_warning(k: float, frame: int) -> void:
	var tall := 18.0 + 70.0 * k
	if frame % 3 != 0:
		# A faint, flickering shaft of charged air over the mark.
		var col := Color(1.0, 0.85, 0.55, 0.1 + 0.16 * k)
		for y in int(tall):
			for x in range(-3, 4):
				if (x + y + frame) % 2 == 0 and absi(x) < 2 + int(k * 2.0):
					_light.draw_rect(Rect2(x, -y - 1, 1, 1), col)
	var rng := RandomNumberGenerator.new()
	rng.seed = frame / 2 * 131 + index * 17
	for i in int(6 + 18 * k):
		var y := -rng.randf() * tall
		var x := roundf(rng.randf_range(-HALF + 2.0, HALF - 2.0) * (0.5 + 0.5 * k))
		var c: Color = SPARK[rng.randi() % SPARK.size()]
		_light.draw_rect(Rect2(x, roundf(y) - 1.0, 1, 1 + rng.randi() % 2), c)
	_light.draw_texture(Sprites.glow(8, EMBER), Vector2(-8, -10), Color(1, 1, 1, 0.3 + 0.5 * k))


func _draw_bolt(t: float, frame: int) -> void:
	if t > 0.07 and frame % 3 == 1:
		return  # it flickers
	var core := Color("fffaf0") if t < 0.1 else Color("ffe9b0")
	var outer := Color(1.0, 0.72, 0.36, 0.8 if t < 0.1 else 0.5)
	for i in _bolt.size():
		var line := _bolt[i]
		for j in line.size() - 1:
			_pixel_line(line[j], line[j + 1], outer, 1 if i == 0 else 0)
		for j in line.size() - 1:
			_pixel_line(line[j], line[j + 1], core, 0)
	_light.draw_texture(Sprites.glow(22, Color("ffd9a0")), Vector2(-22, -24), Color(1, 1, 1, 0.9))


## A chunky line, one pixel at a time (thick > 0 fattens it sideways).
func _pixel_line(a: Vector2, b: Vector2, c: Color, thick: int) -> void:
	var steps := int(maxf(absf(b.x - a.x), absf(b.y - a.y)))
	for s in steps + 1:
		var p := a.lerp(b, float(s) / maxf(steps, 1)).round()
		_light.draw_rect(Rect2(p.x - thick, p.y, 1 + thick * 2, 1), c)


## The bolt's path from far above the treetops down to the mark, with two
## little forks. The same seed grows the same bolt on every machine.
static func grow_bolt(seed_value: int) -> Array[PackedVector2Array]:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var main := PackedVector2Array()
	var p := Vector2(rng.randi_range(-14, 14), -250)
	main.append(p)
	while p.y < -14.0:
		var drop := rng.randi_range(7, 15)
		# Wander freely up high, then home in on the mark.
		var pull := -p.x * (1.0 - clampf(-p.y / 120.0, 0.0, 1.0)) * 0.6
		p = Vector2(roundf(p.x + rng.randi_range(-6, 6) + pull), minf(p.y + drop, -14.0))
		main.append(p)
	main.append(Vector2(0, -6))
	main.append(Vector2(0, 0))
	var out: Array[PackedVector2Array] = [main]
	for f in 2:
		var from := main[rng.randi_range(2, maxi(3, main.size() - 5))]
		var fork := PackedVector2Array([from])
		var dir := -1.0 if rng.randf() < 0.5 else 1.0
		var q := from
		for k in rng.randi_range(2, 4):
			q = Vector2(roundf(q.x + dir * rng.randi_range(3, 8)), q.y + rng.randi_range(5, 10))
			fork.append(q)
		out.append(fork)
	return out


## Blackened ground with cracks running out from where the bolts land, and
## the burnt, split stub of a sapling the lightning keeps finding.
static func bake(s: int) -> ImageTexture:
	var rng := RandomNumberGenerator.new()
	rng.seed = s * 811 + 3
	var img := Image.create_empty(25, 14, false, Image.FORMAT_RGBA8)
	var g := 11   # ground row in the image
	var char_c := Color("1c1618")
	var ash := Color("4a4448")
	var ash_hi := Color("7a7280")
	# A charred blotch, widest at the surface.
	for x in range(-9, 10):
		var depth := 3 - absi(x) / 4
		for y in depth:
			Branch.put(img, 12 + x, g + y, char_c if (x + y) % 5 else ash)
		if absi(x) < 7:
			Branch.put(img, 12 + x, g - 1, ash if rng.randf() < 0.6 else char_c)
	# Cracks fanning out along the ground.
	for side: int in [-1, 1]:
		var x := 12 + side * 9
		for k in rng.randi_range(2, 4):
			Branch.put(img, x + side * k, g + (k % 2), char_c)
	# Ash flecks.
	for i in 6:
		Branch.put(img, rng.randi_range(4, 20), g - rng.randi_range(1, 2), ash_hi)
	# The burnt stub: split down the middle, its tip still glowing.
	for y in range(2, g):
		Branch.put(img, 11, y, char_c)
		Branch.put(img, 12, y, ash if y % 3 == 0 else char_c)
		Branch.put(img, 13, y, char_c if y > 4 else Color.TRANSPARENT)
	Branch.put(img, 10, g - 1, char_c)
	Branch.put(img, 14, g - 1, char_c)
	Branch.put(img, 11, 1, char_c)
	Branch.put(img, 13, 3, char_c)
	return ImageTexture.create_from_image(img)
