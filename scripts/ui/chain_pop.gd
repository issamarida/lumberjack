class_name ChainPop
extends Node2D
## "X2", "X3"... pops above a lumberjack on each boost of a chop chain,
## floats up a few pixels and fades. A PERFECT strike (a war spear met at
## the very best moment) pops "PERFECT" in white gold, with a glint at each
## end, over the chain count.

const GOLD := Color("ffd76a")
const SHADOW := Color("4a2618")

var count := 2
var perfect := false
var _t := 0.0


static func show_over(who: Node2D, n: int, is_perfect := false) -> void:
	var parent := who.get_parent()
	if parent == null:
		return
	var pop := ChainPop.new()
	pop.count = n
	pop.perfect = is_perfect
	pop.position = who.global_position + Vector2(0, -Sprites.height(who.get("jack") if "jack" in who else 0) - 6)
	parent.add_child(pop)


func _ready() -> void:
	z_index = 12


func _process(delta: float) -> void:
	_t += delta
	position.y -= delta * 14.0
	if _t > (0.95 if perfect else 0.75):
		queue_free()
	queue_redraw()


func _draw() -> void:
	var flash := 0.4 if _t < 0.08 else 0.0
	var blink := _t < (0.7 if perfect else 0.5) or int(_t * 20.0) % 2 == 0
	if not blink:
		return
	var y := 0.0
	if perfect:
		# One row higher, so the chain count still fits underneath.
		var word := "PERFECT"
		var w := PixelFont.width(word)
		var at := Vector2(-w / 2.0, -7).floor()
		var shine := Color(1.0, 0.97, 0.82).lerp(Color.WHITE, flash)
		PixelFont.draw(self, word, at, shine if int(_t * 12.0) % 3 != 0 else GOLD, 1, SHADOW)
		for side: int in [-1, 1]:
			var g := Vector2(side * (w / 2.0 + 3.0), -5).floor()
			var r := 1 if int(_t * 10.0) % 2 == 0 else 2
			draw_rect(Rect2(g, Vector2.ONE), Color.WHITE)
			for o: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
				draw_rect(Rect2(g + o * r, Vector2.ONE), Color(GOLD, 0.8))
		if count < 2:
			return
	var text := "X%d" % count
	var pos := Vector2(-PixelFont.width(text) / 2.0, y).floor()
	PixelFont.draw(self, text, pos, GOLD.lerp(Color.WHITE, flash), 1, SHADOW)
