class_name GiantTrunk
extends Node2D
## A living giant tree, its trunk broader than a cabin, standing on the path
## and rising out of sight into the canopy. Not solid: the crew walks past in
## front of it. Riding axes thud into it and their blades vanish into the
## wood, so a stuck axe hangs off its face like a step.
##
## Origin is where it meets the ground, at its left edge. Its faces are at
## x and x + width.

const ROOT := 16

var width := 40
var seed_id := 0
var _tex: Texture2D
var _height := 0


func _init(w := 40, s := 0) -> void:
	width = w
	seed_id = s
	z_index = 1


func _ready() -> void:
	_height = int(position.y + 300.0)
	_tex = GiantTrunk.bake(width, _height, seed_id)


func _draw() -> void:
	draw_texture(_tex, Vector2(-ROOT, -_height))


static func bake(w: int, h: int, s: int) -> ImageTexture:
	var rng := RandomNumberGenerator.new()
	rng.seed = s * 977 + w
	var iw := w + ROOT * 2
	var img := Image.create_empty(iw, h + 4, false, Image.FORMAT_RGBA8)
	GiantStump.paint_bark(img, rng, 0, h + 4, func(y: int) -> Vector2i:
		var f := int(roundf(ROOT * pow(smoothstep(float(h - 34), float(h + 2), y), 1.6)))
		return Vector2i(ROOT - f, ROOT + w + f))
	# Moss up the sunny side, ivy trailing down.
	for i in h / 6:
		var my := rng.randi_range(0, h)
		var mx := ROOT + rng.randi_range(0, 4)
		for k in rng.randi_range(2, 6):
			Branch.put(img, mx + k % 2, my + k, GiantStump.MOSS[rng.randi() % 3])
	for v in 2:
		var vx := ROOT + rng.randi_range(4, w - 6)
		var vy := rng.randi_range(0, h / 2)
		for k in rng.randi_range(30, 80):
			var x := vx + int(roundf(sin(k * 0.15 + v) * 2.0))
			Branch.put(img, x, vy + k, Color("4f6d24"))
			if k % 5 == 0:
				Branch.leaf(img, x + (1 if k % 10 == 0 else -3), vy + k, Color(Branch.LEAF_COLORS[rng.randi() % 6]))
	# Roots splaying into the moss at its foot.
	for side: int in [-1, 1]:
		var x0 := ROOT if side < 0 else ROOT + w - 1
		for k in ROOT:
			var y := h + 2 - int(k * 0.35)
			Branch.put(img, x0 + side * k, y, GiantStump.BARK_LIT if side < 0 else GiantStump.BARK_DK)
	return ImageTexture.create_from_image(img)
