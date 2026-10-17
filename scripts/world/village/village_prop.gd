class_name VillageProp
extends Node2D
## The village's odds and ends, each baked once into a texture: solid ones
## you can stand on (crates, a chimney stack), one-way boards (balconies,
## shelves, the loft floor), and pure scenery (the south gate, the well, the
## bunting, the storehouse, trees and the vegetable patch).
##
## Make them with solid(), ledge() or decor(). Origin is the top-left of a
## walkable top, or on the ground for scenery.

var kind := ""
var size := Vector2i(16, 16)
var tasks: VillageTasks
var _tex: Texture2D
var _offset := Vector2.ZERO
var _t := 0.0


## Something solid on every side: "crate" (crates and barrels), "chimney".
static func solid(look: String, w: int, h: int) -> StaticBody2D:
	var body := PropBody.new()
	body.kind = look
	body.size = Vector2i(w, h)
	var shape := RectangleShape2D.new()
	shape.size = Vector2(w, h)
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = Vector2(w / 2.0, h / 2.0)
	body.add_child(col)
	return body


## A one-way board to hop up onto: "plank", "balcony".
static func ledge(look: String, w: int) -> StaticBody2D:
	var body := PropBody.new()
	body.kind = look
	body.size = Vector2i(w, 6)
	body.add_child(Branch.make_collider(w))
	return body


static func decor(look: String, e: Array, village: VillageTasks) -> Node2D:
	var p := VillageProp.new()
	p.kind = look
	p.tasks = village
	p.size = Vector2i(e[3] if e.size() > 3 else 0, 0)
	return p


func _ready() -> void:
	z_index = -4 if kind in ["orchard", "barn", "cellar", "house", "henhouse"] else -2
	if kind == "bunting":
		z_index = -1
	var baked: Array = VillageProps.bake(kind, size.x, int(position.x), 0)
	_tex = baked[0]
	_offset = baked[1]
	if kind == "southgate":
		# A lantern left burning on the gatepost all night for travellers.
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		var glow := Sprite2D.new()
		glow.texture = Sprites.glow(18, Color("ffcf6b"))
		glow.material = mat
		glow.position = Vector2(31, -31)
		add_child(glow)


func _process(delta: float) -> void:
	if kind == "bunting":
		_t += delta
		queue_redraw()


func _draw() -> void:
	if kind == "bunting":
		VillageProps.draw_bunting(self, tasks, _t)
		return
	if _tex:
		draw_texture(_tex, _offset)
	if kind == "southgate":
		PixelFont.draw(self, "WILLOWMERE", _offset + Vector2(10, 19), Color("4a2618"))
		draw_rect(Rect2(27, -38, 6, 1), Color("6b4a35"))
		draw_rect(Rect2(30, -37, 1, 2), Color("2b1a17"))
		draw_texture(Sprites.tex("lantern_lit"), Vector2(28, -36))


## The walkable kind: crates, a chimney stack, boards.
class PropBody extends StaticBody2D:
	var kind := ""
	var size := Vector2i(16, 16)
	var _tex: Texture2D
	var _offset := Vector2.ZERO

	func _init() -> void:
		collision_layer = 1
		collision_mask = 0
		z_index = -1

	func _ready() -> void:
		var baked: Array = VillageProps.bake(kind, size.x, int(position.x), size.y)
		_tex = baked[0]
		_offset = baked[1]

	func is_solid() -> bool:
		return true

	func surface() -> Rect2:
		return Rect2(global_position, Vector2(size.x, 6))

	func _draw() -> void:
		draw_texture(_tex, _offset)
