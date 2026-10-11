class_name Butterfly
extends Node2D
## Flits about aimlessly. Has nowhere to be. Lucky butterfly.

const COLORS := [["ef7b2f", "ffd76a"], ["5fb0b7", "d6f0e0"], ["e8534a", "fff1cf"]]

var _home := Vector2.ZERO
var _target := Vector2.ZERO
var _t := 0.0
var _rng := RandomNumberGenerator.new()
var _wing: Color
var _spot: Color


func _init(s := 0) -> void:
	_rng.seed = s * 977 + 3
	z_index = 5
	var pair: Array = COLORS[_rng.randi() % COLORS.size()]
	_wing = Color(pair[0])
	_spot = Color(pair[1])


func _ready() -> void:
	_home = position
	_target = position
	_t = _rng.randf() * 5.0


func _process(delta: float) -> void:
	_t += delta
	if position.distance_to(_target) < 2.0:
		_target = _home + Vector2(_rng.randf_range(-40.0, 40.0), _rng.randf_range(-22.0, 22.0))
	position = position.move_toward(_target, 16.0 * delta) + Vector2(0, sin(_t * 8.0) * 0.25)
	queue_redraw()


func _draw() -> void:
	var dark := Color("2b1a17")
	draw_rect(Rect2(0, -1, 1, 3), dark)
	if int(_t * 9.0) % 2 == 0:
		draw_rect(Rect2(-2, -2, 2, 2), _wing)
		draw_rect(Rect2(1, -2, 2, 2), _wing)
		draw_rect(Rect2(-2, 0, 1, 1), _spot)
		draw_rect(Rect2(2, 0, 1, 1), _spot)
	else:
		draw_rect(Rect2(-1, -3, 1, 2), _wing)
		draw_rect(Rect2(1, -3, 1, 2), _wing)
