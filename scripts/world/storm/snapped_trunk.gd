class_name SnappedTrunk
extends StaticBody2D
## What the storm left of a great tree: a trunk snapped off at the top,
## standing like a pillar you can climb along. The break is a ring of pale,
## splintered heartwood with taller spikes at the rim, and down the middle
## runs a split where lightning went in; embers still glow in it. Wet bark,
## a little moss, and a shelf fungus or two on the shady side.
##
## Solid, like a ledge. Origin at the top-left of the walkable break.

const ABOVE := 12   ## room above the break for the splinters
const SIDE := 4     ## room at each side for fungus and bark ridges
const BARK := Color("5a4038")
const BARK_LIT := Color("806456")
const BARK_DK := Color("33262a")
const SEAM := Color("442f2b")
const WOOD := Color("e8c99a")
const WOOD_DK := Color("b48a5e")
const RING := Color("c9a27a")
const CHAR := Color("1e1618")

var width: int
var seed_id: int
var _h := 0.0
var _tex: Texture2D
var _embers: Array[Vector2] = []
var _glow: Node2D
var _t := 0.0


func _init(w := 26, s := 0) -> void:
	width = w
	seed_id = s
	collision_layer = 1
	collision_mask = 0


func _ready() -> void:
	_h = Ledge.depth() - position.y
	var shape := RectangleShape2D.new()
	shape.size = Vector2(width, _h)
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = Vector2(width / 2.0, _h / 2.0)
	add_child(col)
	_tex = SnappedTrunk.bake(width, int(_h), seed_id, _embers)
	_glow = Node2D.new()
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_glow.material = mat
	_glow.draw.connect(_draw_glow)
	add_child(_glow)
	_t = seed_id * 0.9


func _process(delta: float) -> void:
	_t += delta
	_glow.queue_redraw()


func is_solid() -> bool:
	return true


func surface() -> Rect2:
	return Rect2(global_position, Vector2(width, 6))


func on_stood(_player: Node2D, _landed: bool) -> void:
	pass


func _draw() -> void:
	draw_texture(_tex, Vector2(-SIDE, -ABOVE))
	draw_texture_rect(Ledge.depth_fade(), Rect2(-1, 0, width + 2, _h), true)


## The embers in the split breathe, each at its own pace.
func _draw_glow() -> void:
	for i in _embers.size():
		var e := _embers[i] + Vector2(-SIDE, -ABOVE)
		var heat := 0.5 + 0.5 * sin(_t * (1.7 + i * 0.37) + i * 1.9)
		var c := Color("ffcf6b") if heat > 0.75 else (Color("ff9a3c") if heat > 0.35 else Color("c4502a"))
		_glow.draw_rect(Rect2(e, Vector2.ONE), c)
	if not _embers.is_empty():
		var mid := _embers[0] + Vector2(-SIDE, -ABOVE)
		var a := 0.45 + 0.2 * sin(_t * 1.3)
		_glow.draw_texture(Sprites.glow(7, Color("ff8a3d")), mid - Vector2(7, 7), Color(1, 1, 1, roundf(a * 4.0) / 4.0))


static func bake(w: int, h: int, s: int, embers: Array[Vector2]) -> ImageTexture:
	var rng := RandomNumberGenerator.new()
	rng.seed = s * 2713 + w
	var iw := w + SIDE * 2
	var ih := h + ABOVE
	var img := Image.create_empty(iw, mini(ih, 400), false, Image.FORMAT_RGBA8)
	var top := ABOVE
	var x0 := SIDE
	# Bark: vertical plates with dark seams, lit on the left, shaded right.
	var seams: Array[int] = []
	var sx := rng.randi_range(2, 4)
	while sx < w - 2:
		seams.append(sx)
		sx += rng.randi_range(3, 6)
	for y in range(top, img.get_height()):
		for x in w:
			var c := BARK
			if x == 0:
				c = BARK_LIT
			elif x == 1 and (y / 3) % 2 == 0:
				c = BARK_LIT
			elif x >= w - 2:
				c = BARK_DK
			img.set_pixel(x0 + x, y, c)
		for seam in seams:
			var wob := seam + int(roundf(sin(y * 0.21 + seam) * 0.8))
			if wob > 0 and wob < w - 1:
				img.set_pixel(x0 + wob, y, SEAM)
	# Moss in the cracks and a shelf fungus or two on the shady side.
	for i in w / 3:
		var mx := rng.randi_range(1, w - 2)
		var my := top + rng.randi_range(4, 60)
		for k in rng.randi_range(1, 4):
			Branch.put(img, x0 + mx, my + k, Color("4a5a34") if k % 2 else Color("5c6c3c"))
	for i in rng.randi_range(1, 2):
		var fy := top + rng.randi_range(14, 50)
		var side := 1 if i % 2 == 0 else -1
		var fx := x0 + (w if side > 0 else -1)
		for k in 4:
			Branch.put(img, fx + side * k, fy, Color("e89a4a") if k < 3 else Color("b8702a"))
		for k in 3:
			Branch.put(img, fx + side * k, fy + 1, Color("b8702a"))
		Branch.put(img, fx + side * 1, fy - 1, Color("f6c07a"))
	# The break: a band of pale heartwood with a growth ring or two.
	for x in w:
		img.set_pixel(x0 + x, top, WOOD)
		img.set_pixel(x0 + x, top + 1, RING if x % 4 else WOOD_DK)
		img.set_pixel(x0 + x, top + 2, BARK_DK)
	# Splinters: tall at the rim, stubby over the middle where you stand.
	for x in w:
		var edge := mini(x, w - 1 - x)
		var tall := rng.randi_range(4, 11) if edge < 4 else (rng.randi_range(0, 2) if rng.randf() < 0.4 else 0)
		for k in tall:
			var c := WOOD if k < tall - 1 or tall < 3 else WOOD_DK
			if x == 0 or x == w - 1 or (k == tall - 1 and tall > 3):
				c = CHAR if k > tall / 2 else WOOD_DK
			Branch.put(img, x0 + x, top - 1 - k, c)
		if tall > 2:
			Branch.put(img, x0 + x, top - tall, CHAR)
	# The lightning's split down the middle, glowing inside.
	var cx := w / 2 + rng.randi_range(-2, 2)
	var depth := rng.randi_range(10, 18)
	for y in depth:
		var jag := int(roundf(sin(y * 0.9 + s) * 1.2))
		Branch.put(img, x0 + cx + jag - 1, top + 2 + y, CHAR)
		Branch.put(img, x0 + cx + jag, top + 2 + y, CHAR)
		Branch.put(img, x0 + cx + jag + 1, top + 2 + y, CHAR if y % 3 else BARK_DK)
		if y % 3 == 1 and y < depth - 2:
			embers.append(Vector2(x0 + cx + jag, top + 2 + y))
	embers.insert(0, Vector2(x0 + cx, top + 3))
	return ImageTexture.create_from_image(img)
