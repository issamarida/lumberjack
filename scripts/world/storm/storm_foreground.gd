class_name StormForeground
extends Node2D
## Dark shapes right up against the lens, scrolling faster than the world:
## torn boughs sagging into the top of the view. Depth candy at the edge,
## clear of the path. None past the treeline.

const PARALLAX := 0.3
const INK := Color("17141c")
const RIM := Color("3a3448")

var width := 4000.0
var clear_from := 3800.0
var _items: Array = []   # [Texture2D, Vector2]


func _init(w := 4000.0, open_x := 3800.0) -> void:
	width = w
	clear_from = open_x
	z_index = 20


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7171
	var limit := clear_from * (1.0 + PARALLAX)
	var x := 80.0
	while x < limit:
		_items.append([_bake_bough(rng), Vector2(x, -140 + rng.randi_range(0, 14))])
		x += rng.randf_range(220.0, 400.0)
	queue_redraw()


func _process(_delta: float) -> void:
	var cam := get_viewport().get_camera_2d()
	if cam:
		position.x = -roundf((cam.get_screen_center_position().x - 160.0) * PARALLAX)


func _draw() -> void:
	for item: Array in _items:
		draw_texture(item[0], item[1])


## A heavy bough torn half off its tree, sagging into view.
func _bake_bough(rng: RandomNumberGenerator) -> ImageTexture:
	var img := Image.create_empty(90, 120, false, Image.FORMAT_RGBA8)
	var dir := 1.0 if rng.randf() < 0.5 else -1.0
	var x := 45.0 - dir * 30.0
	var y := 0.0
	var thick := 7.0
	while y < 100.0 and thick > 1.0:
		for k in int(thick):
			Branch.put(img, int(x) + k - int(thick / 2.0), int(y), INK)
		Branch.put(img, int(x) - int(thick / 2.0) - 1, int(y), RIM)
		x += dir * rng.randf_range(0.2, 0.9)
		y += 1.0
		thick -= 0.06
		if rng.randf() < 0.06:
			# A twig, and a few clinging leaves.
			var s := -dir if rng.randf() < 0.5 else dir
			for k in rng.randi_range(5, 12):
				Branch.put(img, int(x + s * k), int(y + k * 0.6), INK)
			for k in rng.randi_range(3, 8):
				img.fill_rect(Rect2i(int(x + s * rng.randi_range(4, 14)), int(y + rng.randi_range(2, 10)), 2, 2), INK)
	return ImageTexture.create_from_image(img)
