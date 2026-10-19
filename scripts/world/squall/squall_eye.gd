class_name SquallEye
extends Node2D
## The Old Squall's eye: the knot of lightning at the heart of the cloud,
## and the one place it can be hurt. Most of the time it is buried deep in
## the chest, a dull violet throb seen through the cloud. When the storm
## stoops, the chest parts, the eye blazes white and gold inside its vortex,
## and a ring pulses round it: now. A lumberjack's chop in that window counts
## (any lumberjack's; the host decides) and bounces the chopper up off it,
## like a chop-boost.
##
## It is in "choppable" and "choppable_falling" so an airborne chop that
## lands is a boost. chop() answers false whenever the eye is shut, so a
## swing at it then passes straight through. Origin: the eye's centre.

const VIOLET := Color("9a86e6")
const WHITE := Color("fffbe8")
const GOLD := Color("ffe27a")
const ARC := Color("d8ccff")
const RING := Color("c9b8ff")

var squall: OldSquall
## Extra reach for the axe (px), on top of the blade's own.
var chop_radius := 5.0
var _asked := -1


func _init() -> void:
	z_index = -7
	z_as_relative = false
	var mat := CanvasItemMaterial.new()
	mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = mat


func _ready() -> void:
	add_to_group("choppable")
	add_to_group("choppable_falling")


## Called by this machine's lumberjack's axe.
func chop(by: Lumberjack, _dir: int) -> bool:
	if squall == null or by == null or not by.is_local or not squall.eye_open():
		return false
	if _asked == squall.stoop_id:
		return false
	_asked = squall.stoop_id
	squall.local_strike(by)
	return true


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if squall == null or squall.gone():
		return
	var now := squall.level.clock
	var open := squall.open_amount()
	var frame := Engine.get_process_frames()
	if open < 0.15:
		# Shut: a slow violet throb deep in the cloud.
		var throb := 0.25 + 0.15 * sin(now * 2.4)
		draw_texture(Sprites.glow(10, VIOLET), Vector2(-10, -10), Color(1, 1, 1, roundf(throb * 4.0) / 4.0 * squall.awake()))
		draw_rect(Rect2(-1, -1, 2, 2), Color(VIOLET, 0.6 * squall.awake()))
		return
	var k := open
	draw_texture(Sprites.glow(18, RING), Vector2(-18, -18), Color(1, 1, 1, roundf(k * 0.9 * 4.0) / 4.0))
	# Crackling arcs: short forked bolts flicking out of the knot.
	var rng := RandomNumberGenerator.new()
	rng.seed = frame / 2 * 977 + 13
	for i in int(4 + 4 * k):
		var a := rng.randf() * TAU
		var p := Vector2.ZERO
		var steps := rng.randi_range(3, 5)
		for s in steps:
			var q := (p + Vector2(cos(a), sin(a)) * rng.randf_range(2.0, 3.5) + Vector2(rng.randi_range(-1, 1), rng.randi_range(-1, 1))).round()
			_line(p, q, ARC if s < steps - 1 else Color(ARC, 0.6))
			p = q
	# The knot itself: a white-hot core in a ring of gold.
	for y in range(-3, 4):
		for x in range(-3, 4):
			var d := Vector2(x, y).length()
			if d <= 1.5:
				draw_rect(Rect2(x, y, 1, 1), WHITE)
			elif d <= 3.2 and (x + y + frame / 3) % 2 == 0:
				draw_rect(Rect2(x, y, 1, 1), GOLD)
	# While it can be struck, a ring pulses round it: now!
	if squall.eye_open():
		var pulse := fmod(now * 1.8, 1.0)
		var r := 8.0 + pulse * 5.0
		var col := Color(WHITE, roundf((1.0 - pulse) * 3.0) / 3.0)
		for i in 28:
			if i % 2 == 0:
				var a := i * TAU / 28.0 + now * 0.6
				draw_rect(Rect2((Vector2(cos(a), sin(a)) * r).round(), Vector2.ONE), col)


func _line(a: Vector2, b: Vector2, c: Color) -> void:
	var steps := int(maxf(absf(b.x - a.x), absf(b.y - a.y)))
	for s in steps + 1:
		var p := a.lerp(b, float(s) / maxf(steps, 1)).round()
		draw_rect(Rect2(p, Vector2.ONE), c)
