class_name Hud
extends Node2D
## Three hearts in one corner, mangoes in the other. That's all.

const SHADOW := Color("4a2618")

var hp := 3
var max_hp := 3
var mangoes := 0
var mango_total := 0
var _pulse := 0.0


func set_hp(value: int) -> void:
	hp = value
	queue_redraw()


func set_mangoes(value: int, total: int) -> void:
	if value > mangoes:
		_pulse = 0.3
	mangoes = value
	mango_total = total
	queue_redraw()


func _process(delta: float) -> void:
	if _pulse > 0.0:
		_pulse -= delta
		queue_redraw()


func _draw() -> void:
	for i in max_hp:
		draw_texture(Sprites.tex("heart" if i < hp else "heart_empty"), Vector2(6 + i * 9, 6))
	var label := "%d/%d" % [mangoes, mango_total]
	var x := 320 - 6 - PixelFont.width(label)
	PixelFont.draw(self, label, Vector2(x, 7), Color("fff1cf"), 1, SHADOW)
	var lift := -1 if _pulse > 0.0 else 0
	draw_texture(Sprites.tex("mango"), Vector2(x - 10, 4 + lift))
