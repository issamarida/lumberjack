class_name Homestead
extends Node2D
## The yard in front of the cabin: a lamp post lighting the path, a little
## garden of pumpkins and sunflowers, a mailbox with its flag up, and
## stepping stones to the porch. Origin is on the ground at the path's start.

var _lamp: Sprite2D
var _t := 0.0


func _ready() -> void:
	z_index = -1
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_lamp = Sprite2D.new()
	_lamp.texture = Sprites.glow(22, Color("ffc46b"))
	_lamp.material = mat
	_lamp.position = Vector2(4, -27)
	add_child(_lamp)


func _process(delta: float) -> void:
	_t += delta
	_lamp.modulate.a = 0.8 + roundf(sin(_t * 6.0) + sin(_t * 15.0) * 0.5) * 0.08


func _draw() -> void:
	var ink := Color("2b1a17")
	var wood := Color("6b3f22")
	var wood_hi := Color("9a6234")
	# Stepping stones to the porch.
	for i in 5:
		var sx := 14 + i * 13
		draw_rect(Rect2(sx, -1, 8, 2), Color("8b8378"))
		draw_rect(Rect2(sx + 1, -2, 6, 1), Color("c2b8a8"))
	# Lamp post.
	draw_rect(Rect2(3, -24, 2, 24), ink)
	draw_rect(Rect2(1, -1, 6, 1), ink)
	draw_rect(Rect2(1, -31, 7, 7), ink)
	draw_rect(Rect2(2, -30, 5, 5), Color("ffd76a"))
	draw_rect(Rect2(3, -30, 1, 2), Color("fff2b0"))
	draw_rect(Rect2(0, -32, 9, 1), ink)
	# Mailbox with its little red flag up: a letter's come.
	draw_rect(Rect2(-14, -10, 2, 10), wood)
	draw_rect(Rect2(-17, -15, 8, 5), Color("4f6d3a"))
	draw_rect(Rect2(-17, -15, 8, 1), Color("7d9f35"))
	draw_rect(Rect2(-9, -18, 1, 5), ink)
	draw_rect(Rect2(-8, -18, 2, 2), Color("e8534a"))
	# Garden bed: tilled rows, pumpkins, cabbages, and two tall sunflowers.
	var bed := Rect2(30, -3, 34, 3)
	draw_rect(bed, Color("5e3d24"))
	for x in range(31, 64, 3):
		draw_rect(Rect2(x, -3, 1, 1), Color("7a5233"))
	for px: int in [33, 47, 57]:
		draw_rect(Rect2(px, -6, 6, 4), Color("ef7b2f"))
		draw_rect(Rect2(px + 1, -7, 4, 1), Color("ef7b2f"))
		draw_rect(Rect2(px + 2, -6, 1, 4), Color("c8432f"))
		draw_rect(Rect2(px + 2, -9, 1, 2), Color("5d7f2a"))
		draw_rect(Rect2(px + 3, -8, 2, 1), Color("8fae3c"))
	for cx: int in [41, 52]:
		draw_rect(Rect2(cx, -5, 4, 3), Color("8fae3c"))
		draw_rect(Rect2(cx + 1, -6, 2, 1), Color("a7c04a"))
	for fx: int in [38, 62]:
		draw_rect(Rect2(fx, -20, 1, 18), Color("5d7f2a"))
		draw_rect(Rect2(fx + 1, -12, 2, 1), Color("8fae3c"))
		draw_rect(Rect2(fx - 2, -9, 2, 1), Color("8fae3c"))
		draw_rect(Rect2(fx - 2, -24, 5, 5), Color("f6c13d"))
		draw_rect(Rect2(fx - 1, -25, 3, 7), Color("f6c13d"))
		draw_rect(Rect2(fx - 3, -23, 7, 3), Color("f6c13d"))
		draw_rect(Rect2(fx - 1, -23, 3, 3), Color("6b3f22"))
	# A little picket fence around the bed.
	for x in range(28, 67, 3):
		draw_rect(Rect2(x, -7, 1, 7), Color("e9d8bd"))
	draw_rect(Rect2(28, -5, 39, 1), Color("d9c3a5"))
	draw_rect(Rect2(28, -7, 1, 1), wood_hi)
