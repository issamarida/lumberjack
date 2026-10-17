class_name FallsPour
extends Node2D
## A spout in the cliff that gushes on a steady beat, fed by the river above.
##
## Between pours it only trickles. Then, for 0.8 s, it warns you: it drips
## harder, bulges and spits spray. Then it pours for 1.2 s, a column of white
## water down to the first rock below. Touching a pour does not hurt; it
## slams you down (and shoves you out of the stream), often onto the rock
## below, or off it. Learn the beat and jump through the gaps.
##
## Everything here is a pure function of Level.clock, so the water is in the
## same place on every machine in a room. Each machine checks only its own
## lumberjack.
##
## Origin: the spout's mouth, at the column's left edge.

const WARN := 0.8
const POUR := 1.2
## How fast the water front (and later its tail) falls, px/s.
const FALL_SPEED := 480.0
## Downward speed while you're in the stream (a fall is capped at 290).
const PUSH := 300.0
## Sideways shove out of the stream, px/s.
const SHOVE := 70.0
## A column with no rock under it breaks up into spray after this far.
const MAX_LENGTH := 260.0
const SHADER := preload("res://shaders/backdrops/falls_pour.gdshader")

var level: Level
var width := 12
var period := 3.2
var offset := 0.0
## How far the water falls before it hits a rock (measured once built).
var length := 0.0
var _column: ColorRect
var _mat: ShaderMaterial
var _lip: Texture2D
## Water welling out from under a rock needs no lip of its own.
var _under_rock := false
var _streak: Sprite2D
var _spray: CPUParticles2D
var _splash: CPUParticles2D
var _was := 0
var _soaked := 0.0
var _t := 0.0


func _init(w := 12, beat := 3.2, phase := 0.0) -> void:
	width = w
	period = maxf(beat, WARN + POUR + 0.4)
	offset = phase
	z_index = 1


func _ready() -> void:
	_lip = FallsPour.bake_lip(width, int(position.x + position.y))
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_column = ColorRect.new()
	_column.material = _mat
	_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_column.visible = false
	add_child(_column)
	_streak = Sprite2D.new()
	_streak.centered = false
	_streak.z_index = -10
	add_child(_streak)
	_spray = _drops(Vector2(width / 2.0, 1), Vector2(width / 2.0, 1), 8, 0.7, Vector2.UP, 40.0)
	_splash = _drops(Vector2(width / 2.0, 0), Vector2(width / 2.0 + 2, 1), 14, 0.6, Vector2.UP, 55.0)
	_t = position.x * 0.01


## The water's span right now as (top, bottom), measured down from the spout.
## Empty when top >= bottom.
func span(t: float) -> Vector2:
	var s := _since_pour(t)
	return Vector2(clampf((s - POUR) * FALL_SPEED, 0.0, length), clampf(s * FALL_SPEED, 0.0, length))


## 0..1 through the warning before a pour, or -1 when not warning.
func warning(t: float) -> float:
	var ph := fposmod(t + offset, period)
	var from := period - POUR - WARN
	return (ph - from) / WARN if ph >= from and ph < from + WARN else -1.0


## Seconds since the latest pour began (it may have ended long ago).
func _since_pour(t: float) -> float:
	var s := fposmod(t + offset, period) - (period - POUR)
	return s + period if s < 0.0 else s


func _physics_process(delta: float) -> void:
	if level == null:
		return
	if length <= 0.0:
		_measure()
	_t += delta
	_soaked = maxf(_soaked - delta, 0.0)
	var t := level.clock
	var sp := span(t)
	var me := Lumberjack.local_player
	if me and not me.bubbled and not me.paused and sp.y > sp.x:
		var water := Rect2(global_position + Vector2(0, sp.x), Vector2(width, sp.y - sp.x))
		var body := Rect2(me.global_position + Vector2(-4, -14), Vector2(8, 14))
		if water.intersects(body):
			_soak(me)
	_update_look(t, sp)
	queue_redraw()


## In the stream: down hard, and out to whichever side you're nearer.
func _soak(me: Lumberjack) -> void:
	me.velocity.y = maxf(me.velocity.y, PUSH)
	var out := signf(me.global_position.x - (global_position.x + width / 2.0))
	if out == 0.0:
		out = 1.0
	me.velocity.x = out * maxf(me.velocity.x * out, SHOVE)
	if _soaked <= 0.0:
		Audio.play("splash", -3.0)
		Fx.burst(get_parent(), me.global_position + Vector2(0, -10), "dot", 10, 0.5, Fx.WATER,
			{"spread": 160.0, "speed": Vector2(20, 60), "gravity": Vector2(0, 280)})
	_soaked = 0.25


func _update_look(t: float, sp: Vector2) -> void:
	var pouring := sp.y > sp.x
	_column.visible = pouring
	if pouring:
		_column.position = Vector2(0, roundf(sp.x))
		_column.size = Vector2(width, roundf(sp.y) - roundf(sp.x))
		_mat.set_shader_parameter("origin", global_position + _column.position)
		_mat.set_shader_parameter("size", _column.size)
		_mat.set_shader_parameter("front", 1.0 if sp.y < length else 0.0)
		_mat.set_shader_parameter("tail", 1.0 if sp.x > 0.0 else 0.0)
	var warn := warning(t)
	_spray.emitting = warn > 0.25
	_splash.position.y = length
	_splash.emitting = pouring and sp.y >= length and length < MAX_LENGTH
	# Sounds, for pours near this player's lumberjack.
	var state := 2 if pouring and sp.x <= 0.0 else (1 if warn >= 0.0 else 0)
	if state != _was:
		var me := Lumberjack.local_player
		var near := me != null and absf(me.global_position.y - global_position.y - length * 0.5) < 130.0
		if near and state == 1:
			Audio.play("gurgle", -8.0)
		elif near and state == 2:
			Audio.play("gush", -5.0)
		_was = state


func _measure() -> void:
	var best := INF
	for x: float in [1.0, width / 2.0, width - 1.0]:
		best = minf(best, level.surface_below(global_position.x + x, global_position.y + 2.0))
	length = minf(best - global_position.y, MAX_LENGTH) if not is_inf(best) else MAX_LENGTH
	var above := level.surface_below(global_position.x + width / 2.0, global_position.y - 34.0)
	_under_rock = above < global_position.y
	_streak.texture = FallsPour.bake_streak(width, int(length))
	queue_redraw()


func _draw() -> void:
	if not _under_rock:
		draw_texture(_lip, Vector2(-5, -6))
	if level == null:
		return
	var t := level.clock
	var warn := warning(t)
	var sp := span(t)
	var mid := floorf(width / 2.0)
	if sp.y > sp.x:
		# Its shadow on the rock (or the falls) behind, to the east.
		for y in range(int(sp.x) + 2, int(sp.y)):
			draw_rect(Rect2(width, y, 2 if y % 2 == 0 else 3, 1), Color(0.08, 0.12, 0.18, 0.35))
		# White water boiling where it lands.
		if sp.y >= length and length < MAX_LENGTH:
			for i in width + 6:
				var h := 1.0 + floorf(absf(sin(_t * 9.0 + i * 1.3)) * 3.0)
				draw_rect(Rect2(i - 3, length - h, 1, h), Color.WHITE if i % 3 != 0 else Color(0.86, 0.96, 1.0))
		return
	# Between pours, a trickle; while warning, it drips hard all the way down
	# to where the water will land, and the mouth bulges.
	var lanes := 1 if warn < 0.0 else 3
	var speed := 0.9 if warn < 0.0 else 1.8
	var reach := minf(length, 70.0) if warn < 0.0 else length
	for lane in lanes:
		var lx := mid + (lane - 1) * 3 if lanes > 1 else mid
		for k in 3:
			var ph := fmod(_t * speed + k / 3.0 + lane * 0.21, 1.0)
			var y := roundf(ph * ph * reach)
			var c := Color(0.86, 0.96, 1.0, 1.0 - ph * 0.7) if warn < 0.0 else Color(1, 1, 1, 1.0 - ph * 0.4)
			draw_rect(Rect2(lx, y, 1, 2 if warn < 0.0 else 3), c)
	if warn >= 0.0:
		var bulge := 1.0 + roundf(warn * 4.0)
		draw_rect(Rect2(2, 0, width - 4, bulge), Color(0.60, 0.82, 0.92))
		draw_rect(Rect2(3, 0, width - 6, maxf(bulge - 1.0, 1.0)), Color(0.86, 0.96, 1.0))
		if warn > 0.5:
			draw_rect(Rect2(1, bulge, width - 2, 1), Color(1, 1, 1, 0.8))


## Where the water runs, the rock is dark and wet all the way down, with a
## glint of water here and there.
static func bake_streak(w: int, h: int) -> ImageTexture:
	var img := Image.create_empty(w, maxi(h, 1), false, Image.FORMAT_RGBA8)
	var wet := Color(0.10, 0.16, 0.20, 0.32)
	for y in h:
		for x in range(1, w - 1):
			if (x + y) % 2 == 0 or (x > 2 and x < w - 3):
				img.set_pixel(x, y, wet)
		if y % 7 == 0:
			var gx := 2 + (y / 7) % maxi(w - 4, 1)
			img.set_pixel(gx, y, Color(0.8, 0.92, 1.0, 0.35))
			Branch.put(img, gx, y + 1, Color(0.8, 0.92, 1.0, 0.35))
	return ImageTexture.create_from_image(img)


func _drops(at: Vector2, extents: Vector2, amount: int, life: float, dir: Vector2, spread: float) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.texture = Sprites.tex("dot")
	p.amount = amount
	p.lifetime = life
	p.position = at
	p.local_coords = false
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = extents
	p.direction = dir
	p.spread = spread
	p.initial_velocity_min = 20.0
	p.initial_velocity_max = 55.0
	p.gravity = Vector2(0, 260)
	p.color_initial_ramp = Fx.palette_ramp(Fx.WATER)
	p.z_index = 5
	p.emitting = false
	add_child(p)
	return p


## A stubby overhang of rock with a dark mouth under it, where the water
## comes out.
static func bake_lip(w: int, s: int) -> ImageTexture:
	var rng := RandomNumberGenerator.new()
	rng.seed = s
	var iw := w + 10
	var img := Image.create_empty(iw, 8, false, Image.FORMAT_RGBA8)
	var rock := Ledge.rock_tile()
	var ox := rng.randi_range(0, 150)
	for y in 6:
		var inset := 0 if y < 3 else (y - 2) * 2
		for x in range(inset, iw - inset):
			img.set_pixel(x, y, rock.get_pixel((x + ox) % Ledge.ROCK_TILE, (y + ox) % Ledge.ROCK_TILE))
		img.set_pixel(inset, y, Ledge.STONE_LIT)
		img.set_pixel(iw - 1 - inset, y, Ledge.STONE_DK)
	for x in range(1, iw - 1):
		img.set_pixel(x, 0, Ledge.GRASS[0] if rng.randf() < 0.7 else Ledge.GRASS[1])
		if rng.randf() < 0.4:
			Branch.put(img, x, 1, Ledge.GRASS[2])
	# The mouth: a dark slot the width of the stream, wet below.
	img.fill_rect(Rect2i(5, 4, w, 2), Color("1c2228"))
	img.fill_rect(Rect2i(5, 6, w, 1), Color("3d5566"))
	img.fill_rect(Rect2i(6, 5, w - 2, 1), Color("2a3f4d"))
	return ImageTexture.create_from_image(img)
