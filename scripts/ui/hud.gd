class_name Hud
extends Node2D
## Three hearts in one corner; mangoes and this level's carvings in the
## other. In a room, a small arrow at the screen edge points to each
## teammate who is out of view, in the colour of their flannel.

const SHADOW := Color("4a2618")
const TEXT := Color("fff1cf")
const INK := Color("2b1a17")
const VIEW := Vector2(320, 180)

var hp := 3
var max_hp := 3
var mangoes := 0
var carvings := 0
var carving_total := 0
## [[screen position, colour], ...] for teammates out of view.
var marks: Array = []
var _mango_pulse := 0.0
var _carving_pulse := 0.0


func set_hp(value: int) -> void:
	hp = value
	queue_redraw()


func pulse_mango() -> void:
	_mango_pulse = 0.3


func pulse_carving() -> void:
	_carving_pulse = 0.6


func _process(delta: float) -> void:
	_mango_pulse = maxf(_mango_pulse - delta, 0.0)
	_carving_pulse = maxf(_carving_pulse - delta, 0.0)


func _draw() -> void:
	for i in max_hp:
		draw_texture(Sprites.tex("heart" if i < hp else "heart_empty"), Vector2(6 + i * 9, 6))
	var label := str(mangoes)
	var x := 320 - 6 - PixelFont.width(label)
	PixelFont.draw(self, label, Vector2(x, 7), TEXT, 1, SHADOW)
	draw_texture(Sprites.tex("mango"), Vector2(x - 10, 4 + (-1 if _mango_pulse > 0.0 else 0)))
	if carving_total > 0:
		var c_label := "%d/%d" % [carvings, carving_total]
		var cx := x - 16 - PixelFont.width(c_label)
		var col := TEXT if _carving_pulse <= 0.0 or int(_carving_pulse * 12.0) % 2 == 0 else Color("ffd76a")
		PixelFont.draw(self, c_label, Vector2(cx, 7), col, 1, SHADOW)
		draw_texture(Sprites.tex("carving_bear"), Vector2(cx - 10, 4 + (-1 if _carving_pulse > 0.0 else 0)))
	for m: Array in marks:
		_draw_mark(m[0], m[1])


## A little triangle hugging the screen edge, pointing toward a teammate
## out of view, outlined in ink so it reads over any sky.
func _draw_mark(rel: Vector2, color: Color) -> void:
	var center := VIEW / 2.0
	var dir := rel - center
	if dir.length() < 1.0:
		return
	var kx := (center.x - 6.0) / absf(dir.x) if absf(dir.x) > 0.01 else INF
	var ky := (center.y - 6.0) / absf(dir.y) if absf(dir.y) > 0.01 else INF
	var at := (center + dir * minf(kx, ky)).round().clamp(Vector2(6, 20), VIEW - Vector2(6, 6))
	var horizontal := kx <= ky
	var s := signf(dir.x) if horizontal else signf(dir.y)
	for pass_i in 2:
		var col := INK if pass_i == 0 else color
		var o := Vector2(1, 1) if pass_i == 0 else Vector2.ZERO
		for k in 3:
			var span := 5 - k * 2
			if horizontal:
				draw_rect(Rect2(at + o + Vector2(k * s, -(span / 2)), Vector2(1, span)), col)
			else:
				draw_rect(Rect2(at + o + Vector2(-(span / 2), k * s), Vector2(span, 1)), col)
