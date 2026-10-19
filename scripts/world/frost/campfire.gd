class_name Campfire
extends Area2D
## A campfire in the snow: the pass's checkpoints, and the only warm colour
## on the whole mountain. Brush past a cold one and it catches; tumble into
## the gorge and this is where you'll wake, by the fire. Shared by the crew,
## like every checkpoint.
##
## A ring of snow-capped stones, two crossed logs, flames that flicker in
## four hard frames and never take the night's blue tint, embers drifting
## up, a little smoke, and a warm banded light (PixelLight) that turns the
## snow around it gold.

signal lit(fire: Campfire)

const LIGHT_BANDS := [[0.28, 0.8], [0.6, 0.48], [1.0, 0.22]]
const LIGHT_COLOR := Color(1.0, 0.56, 0.26)
const FLAME := [Color("fff2b0"), Color("ffd76a"), Color("ff9a3c"), Color("e8602c"), Color("a8341f")]
const STONE := [Color("2c3352"), Color("414b72"), Color("5a6596")]
const LOG := Color("2e211d")
const LOG_HI := Color("4a332a")
const EMBER := Color("ff7a3a")

var is_lit := false
var _t := 0.0
var _light: PointLight2D
var _flames: Node2D
var _sparks: CPUParticles2D
var _smoke: CPUParticles2D
var _pop := 2.0


func _init(start_lit := false) -> void:
	is_lit = start_lit
	collision_layer = 0
	collision_mask = 2
	monitorable = false
	z_index = -1


func _ready() -> void:
	var shape := RectangleShape2D.new()
	shape.size = Vector2(22, 26)
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = Vector2(0, -13)
	add_child(col)
	body_entered.connect(_on_body_entered)
	_light = PixelLight.make(64, LIGHT_BANDS, LIGHT_COLOR, 0.7)
	_light.position = Vector2(0, -6)
	add_child(_light)
	_flames = Node2D.new()
	_flames.material = PixelLight.unshaded()
	_flames.z_index = 1
	_flames.draw.connect(_draw_flames)
	add_child(_flames)
	_sparks = CPUParticles2D.new()
	_sparks.texture = Sprites.tex("dot")
	_sparks.material = PixelLight.unshaded()
	_sparks.amount = 8
	_sparks.lifetime = 1.4
	_sparks.local_coords = false
	_sparks.position = Vector2(0, -8)
	_sparks.direction = Vector2.UP
	_sparks.spread = 25.0
	_sparks.initial_velocity_min = 14.0
	_sparks.initial_velocity_max = 30.0
	_sparks.gravity = Vector2(0, -6)
	_sparks.tangential_accel_min = -10.0
	_sparks.tangential_accel_max = 10.0
	_sparks.color_initial_ramp = Fx.palette_ramp(["fff2b0", "ffd76a", "ff9a3c"])
	_sparks.color_ramp = Fx._fade_ramp()
	_sparks.z_index = 2
	add_child(_sparks)
	_smoke = CPUParticles2D.new()
	_smoke.texture = Sprites.tex("puff")
	_smoke.amount = 6
	_smoke.lifetime = 2.6
	_smoke.local_coords = false
	_smoke.position = Vector2(0, -14)
	_smoke.direction = Vector2.UP
	_smoke.spread = 12.0
	_smoke.initial_velocity_min = 8.0
	_smoke.initial_velocity_max = 14.0
	_smoke.gravity = Vector2(3, -2)
	_smoke.color_initial_ramp = Fx.palette_ramp(["5a6596", "414b72"])
	_smoke.color_ramp = Fx._fade_ramp()
	add_child(_smoke)
	_apply()
	_t = randf() * 10.0


func _on_body_entered(body: Node2D) -> void:
	var p := body as Lumberjack
	if is_lit or p == null or not p.is_local or p.bubbled:
		return
	_light_up()
	if Level.current:
		Level.current.claim(self, "light")


func on_granted(what: String, _peer: int) -> void:
	if what == "light":
		_light_up()


func _light_up() -> void:
	if is_lit:
		return
	is_lit = true
	_apply()
	Audio.play("fire_light", -2.0)
	Fx.burst(get_parent(), global_position + Vector2(0, -8), "dot", 14, 0.9, ["fff2b0", "ffd76a", "ff9a3c"], {
		"spread": 50.0, "speed": Vector2(30, 70), "gravity": Vector2(0, 60)})
	lit.emit(self)


func _apply() -> void:
	_light.enabled = is_lit
	_sparks.emitting = is_lit and Settings.leaves
	_smoke.emitting = is_lit and Settings.leaves
	queue_redraw()


func _process(delta: float) -> void:
	_t += delta
	if not is_lit:
		return
	# A flicker that pops between steps, and now and then a log pops.
	_light.energy = 0.7 + roundf(sin(_t * 8.0) + sin(_t * 19.0) * 0.6) * 0.05
	_pop -= delta
	if _pop <= 0.0:
		_pop = randf_range(1.6, 4.0)
		var me := Lumberjack.local_player
		if me and me.global_position.distance_to(global_position) < 120.0:
			Audio.play("fire_pop", -14.0, 0.2)
	_flames.queue_redraw()


func _draw() -> void:
	# Two crossed logs, charred, glowing along the bottom when lit.
	for i in 2:
		var dir := 1 if i == 0 else -1
		for k in 13:
			var x := -6 + k
			var y := -2 - roundi(k * 0.3) if dir > 0 else -2 - roundi((12 - k) * 0.3)
			draw_rect(Rect2(x, y, 1, 3), LOG)
			draw_rect(Rect2(x, y, 1, 1), LOG_HI)
			if is_lit and k % 3 == 1:
				draw_rect(Rect2(x, y + 2, 1, 1), EMBER)
	# The stones, with snow on their backs (or a sprinkle in the cold fire).
	var stones := [Vector2(-10, -3), Vector2(-7, -1), Vector2(-2, 0), Vector2(3, 0), Vector2(8, -1), Vector2(10, -3)]
	for s: Vector2 in stones:
		draw_rect(Rect2(s.x - 1, s.y - 2, 3, 3), STONE[0])
		draw_rect(Rect2(s.x - 1, s.y - 2, 2, 1), STONE[2])
		draw_rect(Rect2(s.x - 1, s.y - 3, 2, 1), FrostArt.SNOW[1] if not is_lit else FrostArt.SNOW[2])
	if not is_lit:
		draw_rect(Rect2(-3, -4, 6, 1), FrostArt.SNOW[0])
		draw_rect(Rect2(-1, -5, 3, 1), FrostArt.SNOW[1])


## The flames: a tall tongue and two small ones, four hard frames.
func _draw_flames() -> void:
	if not is_lit:
		return
	var f := int(_t * 9.0) % 4
	var heights := [[9, 6, 5], [10, 5, 6], [8, 7, 4], [11, 5, 5]]
	var h: Array = heights[f]
	_tongue(0, h[0], 3)
	_tongue(-3, h[1], 2)
	_tongue(3, h[2], 2)


func _tongue(x: int, h: int, half: int) -> void:
	for y in h:
		var k := float(y) / h
		var w := maxi(0, roundi(half * (1.0 - k * k)))
		var col: Color = FLAME[clampi(int(k * 4.0), 0, 3)]
		_flames.draw_rect(Rect2(x - w, -3 - y, w * 2 + 1, 1), col)
		if k < 0.45 and w > 0:
			_flames.draw_rect(Rect2(x, -3 - y, 1, 1), FLAME[0])
	_flames.draw_rect(Rect2(x, -3 - h, 1, 1), FLAME[4])
