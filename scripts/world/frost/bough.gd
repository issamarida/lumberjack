class_name Bough
extends Node2D
## A pine bough heavy with snow, reaching across the sled's way at the
## height of a lumberjack's chest. Jump it, or knock it clear with the axe
## (a chop clears it for the whole crew); stand there and it sweeps you off
## the sled (a heart, and back on). Each machine judges only its own
## lumberjack against it.
##
## Origin: the snow under it, where the sled passes.

## The branch across the way, relative to the origin: from its tip (left,
## drooping) to where it leaves the trunk (right). Each column of it, as
## drawn, is also what it hits with (see column()): no more, no less.
const BRANCH := Rect2(-16, -19, 30, 6)
const TRUNK_X := 16
## Warm and dark against the snow, so it reads at speed: bark, deep needles,
## a red rag tied on (the crew mark trees they mean to fell), ink round it.
const BARK := Color("6b4424")
const BARK_HI := Color("9a6234")
const RAG := Color("e8453a")
const RAG_DK := Color("a32f2a")
const INK := Color("120c16")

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


## Column x (0 at the tip) of the branch as drawn, relative to the origin:
## its top and its height. It droops 2 px toward the tip.
static func column(x: int) -> Rect2:
	var droop := roundf((1.0 - x / BRANCH.size.x) * 2.0)
	return Rect2(BRANCH.position.x + x, BRANCH.position.y + droop, 1, BRANCH.size.y)


## True if a lumberjack's body (feet at `feet`) overlaps the branch as drawn.
func hits(feet: Vector2) -> bool:
	var body := Rect2(feet + Vector2(-3, -13), Vector2(6, 12))
	for x in int(BRANCH.size.x):
		var c := column(x)
		c.position += global_position
		if body.intersects(c):
			return true
	return false


func _physics_process(delta: float) -> void:
	_t += delta
	if _gone:
		return
	var me := Lumberjack.local_player
	if me == null or not me.can_be_hit() or me.blade_covers(self):
		return
	if hits(me.global_position):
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
		Fx.burst(get_parent(), at, "dot", 4, 0.7, ["e8453a", "a32f2a"], {"spread": 90.0, "speed": Vector2(20, 50), "gravity": Vector2(0, 200)})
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
		draw_rect(Rect2(TRUNK_X - 5, BRANCH.position.y + 1, 5, 4), INK)
		draw_rect(Rect2(TRUNK_X - 4, BRANCH.position.y + 2, 4, 2), BARK)
		return
	var bob := roundf(sin(_t * 30.0) * 2.0 * _sway)
	# Its shadow on the snow below, so you can tell where it hangs.
	for x in int(BRANCH.size.x):
		if x % 2 == 0 or x > 4:
			draw_rect(Rect2(BRANCH.position.x + x + 2, 0, 1, 1), Color(0.07, 0.08, 0.2, 0.35))
	# Ink first, a pixel round every column, then the branch over it.
	for x in range(-1, int(BRANCH.size.x) + 1):
		var c := column(clampi(x, 0, int(BRANCH.size.x) - 1))
		draw_rect(Rect2(c.position.x + (x - clampi(x, 0, int(BRANCH.size.x) - 1)), c.position.y - 1 + bob, 1, c.size.y + 2), INK)
	for x in int(BRANCH.size.x):
		var c := column(x)
		var y := c.position.y + bob
		var bx := c.position.x
		# A load of snow on top, the dark needles, the warm limb through them.
		draw_rect(Rect2(bx, y, 1, 2), FrostArt.SNOW[0] if x % 5 else FrostArt.SNOW[1])
		draw_rect(Rect2(bx, y + 2, 1, 4), FrostArt.NEEDLE[2] if x % 3 else FrostArt.NEEDLE[1])
		if x > 2:
			draw_rect(Rect2(bx, y + 3, 1, 2), BARK if x % 4 else BARK_HI)
			draw_rect(Rect2(bx, y + 3, 1, 1), BARK_HI)
		if x % 3 == 0:
			draw_rect(Rect2(bx, y + 5, 1, 1), FrostArt.NEEDLE[0])
	# The red rag tied round it, its tails fluttering.
	var rx := BRANCH.position.x + 9
	var ry := column(9).position.y + bob
	draw_rect(Rect2(rx - 1, ry + 1, 5, 5), INK)
	draw_rect(Rect2(rx, ry + 2, 3, 3), RAG)
	draw_rect(Rect2(rx, ry + 4, 3, 1), RAG_DK)
	var flap := 1 if int(_t * 6.0) % 2 == 0 else 0
	draw_rect(Rect2(rx + flap, ry + 5, 1, 2), RAG)
	draw_rect(Rect2(rx + 2, ry + 5, 1, 1 + flap), RAG_DK)
