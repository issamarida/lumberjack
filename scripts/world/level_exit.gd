class_name LevelExit
extends Area2D
## The end of a level: the first lumberjack to reach it ends it for the
## whole crew (the host makes it official, see Main).

signal reached

var size := Vector2(16, 120)
var _done := false


func _init(area := Vector2(16, 120)) -> void:
	size = area
	collision_layer = 0
	collision_mask = 2
	monitorable = false


func _ready() -> void:
	var shape := RectangleShape2D.new()
	shape.size = size
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = Vector2(0, -size.y / 2.0)
	add_child(col)
	body_entered.connect(func(body: Node2D) -> void:
		var p := body as Lumberjack
		if not _done and p and p.is_local and not p.bubbled:
			_done = true
			reached.emit())
