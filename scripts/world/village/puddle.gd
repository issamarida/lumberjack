class_name Puddle
extends Node2D
## A rain puddle on the cobbles, holding a sliver of sky. Rings spread on
## it while the drizzle lasts, and it dries back as the sun comes out.
## Origin is its left end, on the ground.

var width := 16
var tasks: VillageTasks
var _rings: Array = []   # [x, age]
var _drop := 0.0


func _init(w := 16, village: VillageTasks = null) -> void:
	width = w
	tasks = village
	z_index = 1


func _process(delta: float) -> void:
	var warm := _warmth()
	_drop -= delta
	if warm < 0.5 and _drop <= 0.0:
		_drop = randf_range(0.2, 0.7) / maxf(0.2, 1.0 - warm * 2.0)
		_rings.append([randi_range(2, maxi(3, _span() - 3)), 0.0])
	for r: Array in _rings:
		r[1] = float(r[1]) + delta
	_rings = _rings.filter(func(r: Array) -> bool: return float(r[1]) < 0.6)
	queue_redraw()


func _warmth() -> float:
	var level := Level.current
	return (level.def as LevelVillage).warmth if level and level.def is LevelVillage else 0.0


## How wide it still is: it dries to a third as the morning warms.
func _span() -> int:
	return maxi(3, int(roundf(width * (1.0 - _warmth() * 0.65))))


func _draw() -> void:
	var w := _span()
	var x0 := (width - w) / 2
	var warm := _warmth()
	var sky := Color("a9b8c4").lerp(Color("cfe4ee"), warm)
	draw_rect(Rect2(x0, 0, w, 1), sky)
	draw_rect(Rect2(x0 + 1, 1, w - 2, 1), sky.darkened(0.25))
	draw_rect(Rect2(x0 + 1, 0, 2, 1), Color(1, 1, 1, 0.7))
	for r: Array in _rings:
		var age := float(r[1])
		var span := int(age * 6.0) + 1
		var c := Color(1, 1, 1, 0.8 - age)
		draw_rect(Rect2(x0 + int(r[0]) - span, 0, 1, 1), c)
		draw_rect(Rect2(x0 + int(r[0]) + span, 0, 1, 1), c)
