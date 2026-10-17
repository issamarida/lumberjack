class_name VillageCarry
extends Node2D
## What a lumberjack is carrying in the storm village, drawn on them: willow
## logs stacked on their back, a sack of found food that fattens with every
## lot, or Smudge the cat held up in their arms. It rides along as a child
## of the lumberjack (on every machine, puppets too) and reads what they
## carry from VillageTasks, so everyone sees the same loads.

var tasks: VillageTasks
var _t := 0.0


func _init(village: VillageTasks = null) -> void:
	tasks = village
	z_index = 1


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var j := get_parent() as Lumberjack
	if j == null or tasks == null or j.bubbled or not j.visible:
		return
	var c: Dictionary = tasks.carried.get(j.jack, {})
	if c.is_empty():
		return
	var f := j.facing
	var h := Sprites.height(j.jack)
	# Logs: a bundle lashed across the back, cut ends showing their rings.
	var logs := int(c.get("logs", 0))
	for i in logs:
		var y := -h + 9 - i * 3
		var x0 := -f * 4 - 7 + (i % 2) * f
		draw_rect(Rect2(x0 - 1, y - 1, 15, 5), Color("2b1a17"))
		draw_rect(Rect2(x0, y, 13, 3), Color("8a6240"))
		draw_rect(Rect2(x0, y, 13, 1), Color("b07e52"))
		var end := x0 + (12 if f < 0 else 0)
		draw_rect(Rect2(end, y, 1, 3), Color("e8c890"))
		draw_rect(Rect2(end, y + 1, 1, 1), Color("a8703a"))
	if logs > 0:
		draw_rect(Rect2(-f * 4 - 1, -h + 9 - (logs - 1) * 3, 1, logs * 3), Color("c9a27a"))
	# Food: a sack slung over the shoulder, bulging more with each lot.
	var food := int(c.get("food", 0))
	if food > 0:
		var r := 2 + mini(food, 10) / 3
		var cx := -f * 6
		var cy := -h + 10 - r
		for yy in range(-r, r + 1):
			var half := int(roundf(sqrt(maxf(0.0, r * r - yy * yy)) * 1.15))
			draw_rect(Rect2(cx - half, cy + yy, half * 2 + 1, 1), Color("c9b896") if yy < r / 2 else Color("a8957a"))
		draw_rect(Rect2(cx - 1, cy - r - 2, 3, 2), Color("8a6240"))
		draw_rect(Rect2(cx + f * 1, cy - r - 3, 1, 1), Color("d8463a"))
	# The cat: held up in both arms, tail swinging.
	if bool(c.get("cat", false)):
		var cat := Sprites.tex("cat_a" if fmod(_t, 1.2) < 0.6 else "cat_b")
		draw_set_transform(Vector2(f * 9, -h - 4), 0.0, Vector2(-f, 1))
		draw_texture(cat, Vector2(-6, -6))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
