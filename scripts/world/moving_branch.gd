class_name MovingBranch
extends AnimatableBody2D
## A short log slung on two vines, drifting lazily back and forth. Its swing
## follows the level's shared clock, so it is in the same place on every
## machine in a room.

var width: int
var travel: Vector2
var period: float
var seed_id: int
var _origin := Vector2.ZERO
var _t := 0.0
var _tex: Texture2D


func _init(w := 44, move := Vector2(100, 0), seconds := 4.0, s := 0) -> void:
	width = w
	travel = move
	period = seconds
	seed_id = s
	collision_layer = 1
	collision_mask = 0
	sync_to_physics = true


func _ready() -> void:
	_origin = position
	add_child(Branch.make_collider(width))
	_tex = Branch.bake(width, seed_id, false)


func _physics_process(delta: float) -> void:
	_t = Level.current.clock if Level.current else _t + delta
	var k := 0.5 - 0.5 * cos(_t * TAU / period)
	position = (_origin + travel * k).round()


func is_solid() -> bool:
	return true


func surface() -> Rect2:
	return Rect2(global_position, Vector2(width, 6))


func on_stood(_player: Node2D, _landed: bool) -> void:
	pass


func _draw() -> void:
	# Vines climb out of sight into the canopy.
	var vine := Color("5d7f2a")
	var vine_hi := Color("8fae3c")
	for vx: int in [4, width - 5]:
		draw_rect(Rect2(vx, -220, 1, 220), vine)
		for y in range(-216, 0, 9):
			var side := 1 if (y / 9 + vx) % 2 == 0 else -2
			draw_rect(Rect2(vx + side, y, 2, 1), vine_hi)
		draw_rect(Rect2(vx - 1, 0, 3, 2), Color("3e2618"))
	draw_texture(_tex, Vector2(-Branch.MARGIN, -Branch.MARGIN))
