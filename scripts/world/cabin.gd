class_name Cabin
extends Node2D
## Home. A log cabin up in the trees: smoke curling from the chimney, a warm
## window, a door that's been waiting. Origin is the middle of the floor.

signal entered(door_x: float)

const W := 72
const H := 62

var _tex: Texture2D
var _window_glow: Sprite2D
var _door_glow: Sprite2D
var _smoke: CPUParticles2D
var _home := false


func _ready() -> void:
	z_index = -1
	_tex = _bake()

	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_window_glow = Sprite2D.new()
	_window_glow.texture = Sprites.glow(16, Color("ffb85a"))
	_window_glow.material = add
	_window_glow.position = Vector2(-17, -20)
	add_child(_window_glow)
	_door_glow = Sprite2D.new()
	_door_glow.texture = Sprites.glow(22, Color("ffcf6b"))
	_door_glow.material = add
	_door_glow.position = Vector2(5, -9)
	_door_glow.visible = false
	add_child(_door_glow)

	_smoke = CPUParticles2D.new()
	_smoke.texture = Sprites.tex("puff")
	_smoke.amount = 10
	_smoke.lifetime = 3.2
	_smoke.position = Vector2(17, -58)
	_smoke.direction = Vector2(0.25, -1)
	_smoke.spread = 12.0
	_smoke.initial_velocity_min = 7.0
	_smoke.initial_velocity_max = 12.0
	_smoke.gravity = Vector2(4, -2)
	_smoke.color_initial_ramp = Fx.palette_ramp(["fff1cf", "e9d8bd", "d9c3a5"])
	var fade := Gradient.new()
	fade.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	fade.offsets = PackedFloat32Array([0.0, 0.5, 0.8])
	fade.colors = PackedColorArray([Color(1, 1, 1, 0.9), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0.25)])
	_smoke.color_ramp = fade
	add_child(_smoke)

	var door := Area2D.new()
	door.collision_layer = 0
	door.collision_mask = 2
	door.monitorable = false
	var shape := RectangleShape2D.new()
	shape.size = Vector2(12, 18)
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = Vector2(5, -9)
	door.add_child(col)
	door.body_entered.connect(_on_door)
	add_child(door)


func _on_door(body: Node2D) -> void:
	if _home or not body is Lumberjack:
		return
	_home = true
	entered.emit(global_position.x + 5)


## The door swings open and the whole cabin warms up.
func welcome() -> void:
	_door_glow.visible = true
	_window_glow.scale = Vector2(1.4, 1.4)
	_smoke.amount = 16
	queue_redraw()


func _draw() -> void:
	draw_texture(_tex, Vector2(-W / 2.0, -H))
	if _door_glow.visible:
		draw_rect(Rect2(1, -18, 9, 18), Color("ffd76a"))
		draw_rect(Rect2(1, -18, 2, 18), Color("6b3f22"))


func _bake() -> ImageTexture:
	var img := Image.create_empty(W, H, false, Image.FORMAT_RGBA8)
	var ink := Color("2b1a17")
	var log_hi := Color("c48a4f")
	var log := Color("9a6234")
	var log_dk := Color("5e3a22")
	var roof := Color("7a3b2a")
	var roof_dk := Color("5a2a1f")
	var roof_hi := Color("a3533a")
	var moss := Color("8fae3c")
	var stone := Color("9b9286")
	var stone_dk := Color("6b645c")
	# Chimney (behind the roof).
	img.fill_rect(Rect2i(50, 4, 8, 22), stone)
	for y in range(4, 26, 3):
		img.fill_rect(Rect2i(50, y, 8, 1), stone_dk)
		Branch.put(img, 50 + (y % 2) * 4, y + 1, stone_dk)
	img.fill_rect(Rect2i(49, 3, 10, 2), stone_dk)
	# Log walls.
	for y in range(28, H, 4):
		img.fill_rect(Rect2i(8, y, 56, 1), log_hi)
		img.fill_rect(Rect2i(8, y + 1, 56, 2), log)
		img.fill_rect(Rect2i(8, y + 3, 56, 1), log_dk)
		for x: int in [6, 64]:  # round log ends poke out at the corners
			img.fill_rect(Rect2i(x, y, 2, 4), Color("d9a36a"))
			Branch.put(img, x + (1 if x == 6 else 0), y + 1, log_dk)
	# Roof: stepped shingles with moss.
	for y in range(0, 30):
		var half := int(4 + y * 1.18)
		var x0 := 36 - half
		var col := roof_dk if y % 3 == 2 else roof
		img.fill_rect(Rect2i(maxi(0, x0), y + 2, mini(W, half * 2), 1), col)
		Branch.put(img, x0, y + 2, roof_hi)
		Branch.put(img, x0 + half * 2 - 1, y + 2, roof_dk)
	for x in range(2, W - 2, 7):
		Branch.put(img, x, 31, moss)
		Branch.put(img, x + 1, 31, moss)
		Branch.put(img, x + 3, 30, moss)
	# Round attic window.
	img.fill_rect(Rect2i(33, 14, 6, 6), ink)
	img.fill_rect(Rect2i(34, 15, 4, 4), Color("ffd76a"))
	# Door.
	img.fill_rect(Rect2i(36, 42, 11, 20), ink)
	img.fill_rect(Rect2i(37, 44, 9, 18), Color("6b3f22"))
	img.fill_rect(Rect2i(38, 43, 7, 1), Color("6b3f22"))
	for x in [39, 42]:
		img.fill_rect(Rect2i(x, 44, 1, 18), Color("4a2a16"))
	Branch.put(img, 44, 53, Color("ffd76a"))
	# Window with a flower box.
	img.fill_rect(Rect2i(14, 37, 12, 10), ink)
	img.fill_rect(Rect2i(15, 38, 10, 8), Color("ffd76a"))
	img.fill_rect(Rect2i(19, 38, 1, 8), ink)
	img.fill_rect(Rect2i(15, 41, 10, 1), ink)
	img.fill_rect(Rect2i(16, 39, 2, 1), Color("fff2b0"))
	img.fill_rect(Rect2i(13, 47, 14, 3), Color("8a5a34"))
	for i in 6:
		Branch.put(img, 14 + i * 2, 46, [Color("e8534a"), Color("f6c13d"), Color("fff1cf")][i % 3])
		Branch.put(img, 14 + i * 2 + 1, 46, moss)
	# Porch lantern and a welcome mat.
	img.fill_rect(Rect2i(49, 44, 3, 4), Color("ffd76a"))
	img.fill_rect(Rect2i(49, 43, 3, 1), ink)
	img.fill_rect(Rect2i(34, 61, 15, 1), Color("c8432f"))
	return ImageTexture.create_from_image(img)
