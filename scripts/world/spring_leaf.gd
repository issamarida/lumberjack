class_name SpringLeaf
extends StaticBody2D
## A giant, rubbery jungle leaf on a springy stalk. Land on it: boing.

const LAUNCH := -372.0

var width: int
var _tex: Texture2D
var _squish := 0.0


func _init(w := 30) -> void:
	width = w
	collision_layer = 1
	collision_mask = 0


func _ready() -> void:
	add_child(Branch.make_collider(width))
	_tex = _bake()


func is_solid() -> bool:
	return true


func surface() -> Rect2:
	return Rect2(global_position, Vector2(width, 6))


func on_stood(player: Node2D, _landed: bool) -> void:
	if player.has_method("bounce"):
		player.call("bounce", LAUNCH)
		_squish = 0.25
		Audio.play("boing", -1.0)
		Fx.leaf_burst(get_parent(), global_position + Vector2(width / 2.0, 0), 7)


func _process(delta: float) -> void:
	if _squish > 0.0:
		_squish -= delta
		queue_redraw()


func _draw() -> void:
	var dy := 0
	if _squish > 0.12:
		dy = 3
	elif _squish > 0.0:
		dy = -1
	draw_texture(_tex, Vector2(-4, -3 + dy))


func _bake() -> ImageTexture:
	var w := width + 8
	var img := Image.create_empty(w, 140, false, Image.FORMAT_RGBA8)
	var light := Color("a7c04a")
	var mid := Color("7d9f35")
	var dark := Color("4f6d24")
	var vein := Color("d4dc7a")
	var cx := w / 2
	# Stalk curling up from the depths.
	for y in range(9, 140):
		var x := cx + int(roundf(sin(y * 0.06) * 2.0))
		img.fill_rect(Rect2i(x - 1, y, 3, 1), dark)
		Branch.put(img, x - 1, y, mid)
	# The leaf: a shallow bowl, lit along its rim.
	for x in w:
		var u := (x - cx) / (w / 2.0)
		var lift := int(roundf(u * u * 3.0))
		var depth := int(roundf((1.0 - u * u) * 6.0)) + 2
		for k in depth:
			var col := mid if k > 1 else light
			if k == depth - 1:
				col = dark
			Branch.put(img, x, 3 - lift + k, col)
	# Midrib and veins.
	for x in range(2, w - 2):
		Branch.put(img, x, 5, vein if x % 5 != 0 else mid)
	for x in range(4, w - 4, 5):
		Branch.put(img, x + 1, 6, vein)
		Branch.put(img, x - 1, 4, vein)
	return ImageTexture.create_from_image(img)
