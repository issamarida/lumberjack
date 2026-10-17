class_name FallsBirds
extends Node2D
## A few swifts wheeling in the spray. They keep to their own height, so as
## the crew climbs past them they are left circling far below.

var count := 4
var radius := Vector2(70, 12)
var _t := 0.0
var _phase := 0.0


func _init(n := 4, s := 0, r := Vector2(70, 12)) -> void:
	count = n
	radius = r
	_phase = s * 1.7
	z_index = -6


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var ink := Color("3b302c")
	for i in count:
		var a := _t * 0.55 + i * TAU / count + _phase
		var r := radius * (0.75 + 0.3 * sin(i * 2.3 + _phase))
		var p := Vector2(cos(a) * r.x, sin(a) * r.y + sin(_t * 1.3 + i) * 3.0).round()
		# Flap on the climb, glide on the way down.
		var climbing := cos(a) * (1.0 if i % 2 == 0 else -1.0) > 0.0
		var wing := 0
		if climbing:
			wing = -1 if int(_t * 9.0 + i * 1.7) % 2 == 0 else 1
		draw_rect(Rect2(p + Vector2(-1, 0), Vector2(3, 1)), ink)
		draw_rect(Rect2(p + Vector2(-2, wing), Vector2.ONE), ink)
		draw_rect(Rect2(p + Vector2(2, wing), Vector2.ONE), ink)
