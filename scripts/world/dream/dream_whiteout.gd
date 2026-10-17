class_name DreamWhiteout
extends Node2D
## The end of the dream: over the last stretch everything fades to white,
## one ordered-dither step at a time, until only the crew is left walking
## into the light (each screen judges by its own lumberjack). Drawn in the
## world just above the scenery and below the lumberjacks; Level 5 also
## lifts the world tint to white as it grows.

var from_x := 0.0
var to_x := 1.0
## 0..1 on this machine's screen.
var amount := 0.0
var _dither: Array[Texture2D] = []


func _init(start_x: float, end_x: float) -> void:
	from_x = start_x
	to_x = end_x
	z_index = 1
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED


func _ready() -> void:
	_dither = Sprites.dither_set()


func _process(_delta: float) -> void:
	# Each screen follows its own lumberjack into the light.
	var me := Lumberjack.local_player
	var x := me.global_position.x if me else -get_viewport().get_canvas_transform().origin.x + 160.0
	amount = clampf((x - from_x) / (to_x - from_x), 0.0, 1.0)
	queue_redraw()


func _draw() -> void:
	var level := clampi(roundi(amount * 4.0), 0, 4)
	if level == 0:
		return
	# Anchored to the world grid so the dither never crawls as the view moves.
	var top_left := (-get_viewport().get_canvas_transform().origin / 4.0).floor() * 4.0 - Vector2(8, 8)
	draw_texture_rect(_dither[level], Rect2(top_left, Vector2(340, 200)), true, Color(1, 0.98, 1.0))
