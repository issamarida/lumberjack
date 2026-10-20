class_name MountainLodge
extends Node2D
## A lodge just over the top of the pass, a few steps down the far side:
## the giants keep it for travellers caught by the first snow. Dark logs
## under a roof heaped with new snow, icicles off the eaves, warm light in
## its window and a lantern by the door, smoke from a stone chimney, and
## its toboggan waiting at the brink just past it (the sled, FrostSled).
##
## Side-on and flat, like every house on the road. Origin: on the ground
## under its middle.

const W := 72
const H := 64
const INK := Color("120c16")
const LOG := Color("4a3428")
const LOG_HI := Color("6b4c38")
const LOG_DK := Color("2a1c16")
const END_C := Color("8a6a50")
const GLASS := Color("ffc65a")
const GLASS_HI := Color("fff0b0")
const DOOR := Color("3a2418")

var _tex: Texture2D
var _smoke: CPUParticles2D
var _glow: Sprite2D
var _lamp: Sprite2D
var _t := 0.0


func _ready() -> void:
	z_index = -1
	_tex = ImageTexture.create_from_image(paint())
	_smoke = Cabin.chimney_smoke()
	_smoke.position = Vector2(20, -H - 2)
	_smoke.amount = 10
	add_child(_smoke)
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow = Sprite2D.new()
	_glow.texture = Sprites.glow(16, Color("ffb85a"))
	_glow.material = add
	_glow.position = Vector2(-18, -18)
	add_child(_glow)
	_lamp = Sprite2D.new()
	_lamp.texture = Sprites.glow(12, Color("ffc46b"))
	_lamp.material = add
	_lamp.position = Vector2(19, -22)
	add_child(_lamp)


func _process(delta: float) -> void:
	_t += delta
	var flick := 0.8 + roundf(sin(_t * 7.0) + sin(_t * 17.0) * 0.5) * 0.08
	_glow.modulate.a = flick
	_lamp.modulate.a = flick * 0.9


func _draw() -> void:
	draw_texture(_tex, Vector2(-W / 2.0, -H))


static func paint() -> Image:
	var img := Image.create_empty(W, H, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7701
	var ground := H - 1
	var wall_top := 34
	# Log walls on a low footing of slate.
	for y in range(wall_top, ground - 2):
		for x in range(6, W - 6):
			var r := (y - wall_top) % 4
			var c := LOG if r != 0 else LOG_HI
			if r == 3:
				c = LOG_DK
			Branch.put(img, x, y, c)
	for y in range(wall_top, ground - 2, 4):
		for ex: int in [3, W - 7]:
			VillagePaint.rect(img, ex, y, 4, 4, END_C)
			Branch.put(img, ex, y, Color(0, 0, 0, 0))
			Branch.put(img, ex + 3, y + 3, LOG_DK)
			Branch.put(img, ex + 1, y + 1, Color("b08a68"))
	VillagePaint.rect(img, 4, ground - 2, W - 8, 3, FrostArt.ROCK[2])
	VillagePaint.rect(img, 4, ground - 2, W - 8, 1, FrostArt.ROCK[3])
	# A warm window and the door.
	VillagePaint.rect(img, 10, wall_top + 6, 14, 12, INK)
	VillagePaint.rect(img, 11, wall_top + 7, 12, 10, GLASS)
	VillagePaint.rect(img, 11, wall_top + 7, 2, 2, GLASS_HI)
	VillagePaint.rect(img, 17, wall_top + 7, 1, 10, INK)
	VillagePaint.rect(img, 11, wall_top + 12, 12, 1, INK)
	VillagePaint.rect(img, 9, wall_top + 18, 16, 2, FrostArt.SNOW[1])
	VillagePaint.rect(img, 40, wall_top + 5, 14, ground - 2 - wall_top - 5, INK)
	VillagePaint.rect(img, 41, wall_top + 6, 12, ground - 2 - wall_top - 6, DOOR)
	for x in range(42, 53, 3):
		VillagePaint.rect(img, x, wall_top + 6, 1, ground - 2 - wall_top - 6, Color("4e3020"))
	Branch.put(img, 51, wall_top + 15, Color("e8c060"))
	# A lantern on a bracket by the door.
	VillagePaint.rect(img, 55, wall_top + 7, 3, 1, INK)
	VillagePaint.rect(img, 54, wall_top + 8, 5, 6, INK)
	VillagePaint.rect(img, 55, wall_top + 9, 3, 4, GLASS)
	# The stone chimney, standing up through the snow.
	VillagePaint.rect(img, W / 2 + 14, 4, 10, wall_top - 2, FrostArt.ROCK[2])
	for y in range(4, wall_top, 3):
		for x in range(W / 2 + 14, W / 2 + 24, 5):
			VillagePaint.rect(img, x + (y / 3 % 2) * 2, y, 4, 2, FrostArt.ROCK[3])
	VillagePaint.rect(img, W / 2 + 13, 2, 12, 3, FrostArt.ROCK[3])
	VillagePaint.rect(img, W / 2 + 13, 1, 12, 1, FrostArt.SNOW[0])
	# The roof: dark shakes under a heavy load of snow that bellies over the
	# eaves, icicles hanging off them.
	for y in range(14, wall_top):
		var inset := int((wall_top - y) * 0.15)
		for x in range(inset, W - inset):
			var c: Color = Color("3a2c26") if (x / 4 + y / 3) % 2 else Color("2e2420")
			Branch.put(img, x, y, c)
	for x in W:
		var heap := 14 - int(roundf(4.0 * sin(PI * x / (W - 1.0)) + rng.randf_range(-0.6, 0.6)))
		var lip := wall_top - 3 + (1 if x < 2 or x > W - 3 else 0) + int(rng.randf() < 0.3)
		for y in range(heap, mini(lip, wall_top)):
			var c: Color = FrostArt.SNOW[1]
			if y <= heap + 1:
				c = FrostArt.SNOW[0]
			elif y >= lip - 2:
				c = FrostArt.SNOW[2]
			if (x > W / 2 + 13 and x < W / 2 + 25) and y < 14:
				continue
			Branch.put(img, x, y, c)
		if rng.randf() < 0.07:
			Branch.put(img, x, heap, Color.WHITE)
	for i in 9:
		var ix := rng.randi_range(2, W - 3)
		var length := rng.randi_range(2, 5)
		for k in length:
			Branch.put(img, ix, wall_top - 1 + k, FrostArt.ICE[2] if k < length - 1 else FrostArt.ICE[1])
	# Ink round the silhouette (not along the ground).
	var src := img.duplicate() as Image
	for y in ground:
		for x in W:
			if src.get_pixel(x, y).a > 0.0:
				continue
			for o: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var q := Vector2i(x, y) + o
				if q.x >= 0 and q.y >= 0 and q.x < W and q.y < H and src.get_pixel(q.x, q.y).a > 0.0:
					img.set_pixel(x, y, INK)
					break
	# Snow drifted against its foot.
	for x in W:
		var drift := 2 + int(roundf(1.5 * sin(x * 0.4))) + (2 if x < 8 or x > W - 9 else 0)
		for k in drift:
			Branch.put(img, x, ground - k, FrostArt.SNOW[0] if k == drift - 1 else FrostArt.SNOW[1])
	return img
