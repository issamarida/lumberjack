class_name CragShelf
extends StaticBody2D
## A slab of granite jutting from the crag face, hung with icicles: one-way,
## like a branch (hop up through it, drop down with down + jump).

const THICK := 7

var width: int
var seed_id: int
var _tex: Texture2D


func _init(w := 40, s := 0) -> void:
	width = w
	seed_id = s
	collision_layer = 1
	collision_mask = 0
	z_index = -1


func _ready() -> void:
	add_child(Branch.make_collider(width))
	_tex = CragShelf.bake(width, seed_id)


func is_solid() -> bool:
	return true


func surface() -> Rect2:
	return Rect2(global_position, Vector2(width, 6))


func _draw() -> void:
	draw_texture(_tex, Vector2(-2, -2))


static func bake(w: int, s: int) -> ImageTexture:
	var rng := RandomNumberGenerator.new()
	rng.seed = s * 313 + w
	var iw := w + 4
	var img := Image.create_empty(iw, THICK + 16, false, Image.FORMAT_RGBA8)
	for x in iw:
		var under := THICK - absi(x - iw / 2) * 2 / maxi(iw / 4, 1)
		under = clampi(under + rng.randi_range(-1, 1), 3, THICK + 2)
		for y in range(1, 2 + under):
			var col: Color = CragRock.ROCK_RAMP[2] if y < 3 else CragRock.ROCK_RAMP[1 if (x + y) % 5 else 0]
			img.set_pixel(x, y, col)
		img.set_pixel(x, 1, CragRock.LIT)
		if rng.randf() < 0.25:
			img.set_pixel(x, 1, CragRock.RIME)
		img.set_pixel(x, 1 + under, CragRock.DARK_EDGE)
		if rng.randf() < 0.3:
			Branch.put(img, x, 0, CragRock.HEATHER[rng.randi() % 3])
		# Icicles beneath.
		if rng.randf() < 0.22 and x > 1 and x < iw - 2:
			var length := rng.randi_range(2, 7)
			for k in length:
				Branch.put(img, x, 2 + under + k, SquallScenery.ICE if k < length - 1 else SquallScenery.ICE_DK)
	return ImageTexture.create_from_image(img)
