class_name ChainPop
extends Node2D
## "X2", "X3"... pops above a lumberjack on each boost of a chop chain,
## floats up a few pixels and fades.

const GOLD := Color("ffd76a")
const SHADOW := Color("4a2618")

var count := 2
var _t := 0.0


static func show_over(who: Node2D, n: int) -> void:
	var parent := who.get_parent()
	if parent == null:
		return
	var pop := ChainPop.new()
	pop.count = n
	pop.position = who.global_position + Vector2(0, -Sprites.height(who.get("jack") if "jack" in who else 0) - 6)
	parent.add_child(pop)


func _ready() -> void:
	z_index = 12


func _process(delta: float) -> void:
	_t += delta
	position.y -= delta * 14.0
	if _t > 0.75:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var text := "X%d" % count
	var pos := Vector2(-PixelFont.width(text) / 2.0, 0).floor()
	if _t < 0.5 or int(_t * 20.0) % 2 == 0:
		PixelFont.draw(self, text, pos, GOLD.lerp(Color.WHITE, 0.4 if _t < 0.08 else 0.0), 1, SHADOW)
