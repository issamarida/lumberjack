class_name CaveRock
extends StaticBody2D
## A column of wet slate rising out of the dark: the cave's footing. Solid
## on every side, like the pillars outside. In the dark you only see as much
## of it as your lantern reaches; the crystals show the rest for a moment,
## and the glow-worms on its lip keep its edges marked a moment longer (see
## CaveLights).

const LIP := 2
const NUB := 5

var width: int
var seed_id: int
var _h := 0.0
var _tex: Texture2D
var _worms := PackedVector2Array()


func _init(w := 60, s := 0) -> void:
	width = w
	seed_id = s
	collision_layer = 1
	collision_mask = 0
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED


func _ready() -> void:
	_h = Ledge.depth() - position.y
	var shape := RectangleShape2D.new()
	shape.size = Vector2(width, _h)
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = Vector2(width / 2.0, _h / 2.0)
	add_child(col)
	_tex = CaveArt.pillar(width, int(_h), seed_id, LIP, NUB)
	add_to_group("cave_footing")
	for p in CaveArt.worm_spots(width, seed_id):
		_worms.append(global_position + p)


func _draw() -> void:
	draw_texture(_tex, Vector2(-LIP, -NUB))
	draw_texture_rect(CaveArt.depth_fade(), Rect2(-LIP, 0, width + LIP * 2, _h), true)


func is_solid() -> bool:
	return true


func surface() -> Rect2:
	return Rect2(global_position, Vector2(width, 6))


func on_stood(_player: Node2D, _landed: bool) -> void:
	pass


## Its glow-worms (global pixels) and the stretch of lip they live on.
func worm_spots() -> PackedVector2Array:
	return _worms


func worm_span() -> Rect2:
	return Rect2(global_position + Vector2(-LIP, 0), Vector2(width + LIP * 2, 4))
