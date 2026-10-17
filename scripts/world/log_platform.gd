class_name LogPlatform
extends StaticBody2D
## A sound fallen log wedged across the path. One-way, like a branch: hop up
## through it, drop down with down + jump. Unlike a snapping log it has no
## crack, so it never gives way.

var width: int
var seed_id: int
var _tex: Texture2D


func _init(w := 60, s := 0) -> void:
	width = w
	seed_id = s
	collision_layer = 1
	collision_mask = 0


func _ready() -> void:
	add_child(Branch.make_collider(width))
	_tex = BrittleBranch.bake_log(width, seed_id, false)


func is_solid() -> bool:
	return true


func surface() -> Rect2:
	return Rect2(global_position, Vector2(width, 6))


func _draw() -> void:
	draw_texture(_tex, Vector2(-Branch.MARGIN, -Branch.MARGIN))
