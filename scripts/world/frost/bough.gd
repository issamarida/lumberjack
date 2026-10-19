class_name Bough
extends Node2D
## A pine bough heavy with snow, reaching across the sled's way at the
## height of a lumberjack's chest. Jump it, or knock it clear with the axe
## (a chop clears it for the whole crew); stand there and it sweeps you off
## the sled (a heart, and back on). Each machine judges only its own
## lumberjack against it.
##
## Origin: the snow under it, where the sled passes.

## The branch across the way, relative to the origin, and the trunk behind.
const BRANCH := Rect2(-16, -18, 30, 4)
const TRUNK_X := 16

var level: Level
var chop_radius := 10.0
var _pine: Texture2D
var _gone := false
var _sway := 0.0
var _t := 0.0


func _init() -> void:
	z_index = 4


func _ready() -> void:
	add_to_group("choppable")
	_pine = FrostArt.bake_pine(78, int(global_position.x))


func _physics_process(delta: float) -> void:
	_t += delta
	if _gone:
		return
	var me := Lumberjack.local_player
	if me == null or not me.can_be_hit() or me.blade_covers(self):
		return
	# It sweeps a rider at chest height; anyone already on the way up clears it.
	var chest := me.global_position + Vector2(0, -8)
	if Rect2(global_position + BRANCH.position, BRANCH.size).grow(2.0).has_point(chest):
		me.take_hit(-1.0)
		_shed(false)
		Audio.play("bough", -2.0)


## The chop contract: knock it clear (and tell the crew).
func chop(by: Lumberjack, _dir: int) -> bool:
	if _gone:
		return false
	_break()
	if level and by and by.is_local:
		level.broadcast(self, "_break")
	return true


func _break() -> void:
	if _gone:
		return
	_gone = true
	remove_from_group("choppable")
	_shed(true)
	Audio.play("bough", -4.0)
	queue_redraw()


func _shed(snapped: bool) -> void:
	var at := global_position + BRANCH.get_center()
	Fx.burst(get_parent(), at, "puff", 10, 0.9, ["f4f8ff", "dfe8f8"], {
		"spread": 120.0, "speed": Vector2(10, 40), "gravity": Vector2(0, 160), "extents": Vector2(14, 2)})
	if snapped:
		Fx.chips(get_parent(), at, Vector2(12, 1))
	_sway = 1.0


func _process(delta: float) -> void:
	if _sway > 0.0:
		_sway = maxf(_sway - delta * 1.5, 0.0)
		queue_redraw()


func _draw() -> void:
	# The pine it grows from, standing in the snow just beside the way.
	draw_texture(_pine, Vector2(TRUNK_X + 2 - floorf(_pine.get_width() / 2.0), 4 - _pine.get_height()))
	if _gone:
		# A snapped stub.
		draw_rect(Rect2(TRUNK_X - 4, BRANCH.position.y + 1, 4, 2), Color("3e3644"))
		return
	var bob := roundf(sin(_t * 30.0) * 2.0 * _sway)
	var y := BRANCH.position.y + bob
	# The branch: needles drooping under a fat load of snow.
	for x in int(BRANCH.size.x):
		var bx := BRANCH.position.x + x
		var droop := roundf((1.0 - x / BRANCH.size.x) * 2.0)
		draw_rect(Rect2(bx, y + 1 + droop, 1, 3), FrostArt.NEEDLE[1] if x % 3 else FrostArt.NEEDLE[0])
		draw_rect(Rect2(bx, y + droop, 1, 1), FrostArt.SNOW[0])
		if x % 4 == 1:
			draw_rect(Rect2(bx, y - 1 + droop, 1, 1), FrostArt.SNOW[1])
