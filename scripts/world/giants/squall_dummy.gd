class_name SquallDummy
extends Node2D
## What the giants throw at on moot day: the Old Squall, made of straw and
## grey fleece and lashed to a stout post, with a scowl daubed on in soot.
## A thunderhead of fleece heaped from a lumberjack's knees to over his hat
## (the low spears go in at his chest, the high ones over his hat), old
## spear holes all over it, and a scrap of red cloth for each one that went
## home.
##
## Scenery: it stands behind the path and the crew walk past it. Spears
## bite into it like wood. Origin: on the ground under the post.

const W := 40
const H := 58
const INK := Color("2b1a17")
const FLEECE := [Color("c9ccd8"), Color("a3a7b8"), Color("7c8096"), Color("595c72")]
const STRAW := [Color("e2c278"), Color("c9a35a"), Color("9c763a")]
const POST := [Color("6b4a35"), Color("4a3022"), Color("8a6446")]
const SOOT := Color("2a2430")
const RAG := Color("c0392f")
const CHALK := Color("f2efe4")

var seed_id := 0
## -1: its face turned to the left (toward giants throwing from the left).
var face := 1
var _tex: Texture2D
var _t := 0.0


func _init(s := 0, facing := 1) -> void:
	seed_id = s
	face = facing
	z_index = -1


func _ready() -> void:
	_tex = SquallDummy.bake(seed_id)


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	# It sways a pixel in the breeze off the range.
	var sway := 1.0 if fmod(_t + seed_id * 0.7, 3.4) < 1.2 else 0.0
	draw_set_transform(Vector2(sway, 0), 0.0, Vector2(face, 1))
	draw_texture(_tex, Vector2(-W / 2, -H))
	draw_set_transform(Vector2.ZERO)


static func bake(s: int) -> ImageTexture:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9100 + s
	var w := W
	var img := Image.create_empty(w, H, false, Image.FORMAT_RGBA8)
	var cx := w / 2
	# The post, driven into the ground.
	for y in range(10, H):
		for x in range(cx - 2, cx + 2):
			img.set_pixel(x, y, POST[1] if x == cx - 2 else (POST[2] if x == cx + 1 else POST[0]))
		if y % 5 == 0:
			img.set_pixel(cx - 1, y, POST[1])
	# The cloud: lumps of grey fleece heaped into a thunderhead, flat
	# underneath, from a lumberjack's knees to over his hat.
	var lumps := [
		[Vector2(cx - 7, H - 22), Vector2(10, 12)],
		[Vector2(cx + 6, H - 24), Vector2(11, 13)],
		[Vector2(cx, H - 36), Vector2(10, 9)],
		[Vector2(cx - 13, H - 16), Vector2(6, 7)],
		[Vector2(cx + 14, H - 15), Vector2(6, 7)],
		[Vector2(cx - 5, H - 42), Vector2(6, 5)],
	]
	for l: Array in lumps:
		_puff(img, rng, l[0], l[1])
	# Flat underneath, where the rope ties it to the post.
	for y in range(H - 8, H):
		for x in w:
			if y > H - 6 and absf(x - cx) > 2:
				img.set_pixel(x, y, Color(0, 0, 0, 0))
	# Straw sticking out from under the fleece.
	for i in 16:
		var x := rng.randi_range(cx - 17, cx + 17)
		var y := H - 7
		while y > 0 and img.get_pixel(x, y).a == 0.0:
			y -= 1
		VillagePaint.put(img, x, y + 1, STRAW[rng.randi() % 3])
		VillagePaint.put(img, x + (1 if i % 2 == 0 else -1), y + 2, STRAW[2])
	# Rope round its middle.
	for x in w:
		if img.get_pixel(x, H - 20).a > 0.0:
			img.set_pixel(x, H - 20, STRAW[2] if x % 2 == 0 else POST[1])
	# The scowl, daubed in soot and chalk: brows crashing down to the middle,
	# white eyes glaring out from under them, a mouth turned right down.
	var fy := H - 33
	for k in 5:
		VillagePaint.put(img, cx - 7 + k, fy - 3 + k / 2, SOOT)
		VillagePaint.put(img, cx - 7 + k, fy - 2 + k / 2, SOOT)
		VillagePaint.put(img, cx + 6 - k, fy - 3 + k / 2, SOOT)
		VillagePaint.put(img, cx + 6 - k, fy - 2 + k / 2, SOOT)
	for ex: int in [cx - 5, cx + 3]:
		VillagePaint.rect(img, ex, fy + 1, 3, 2, CHALK)
		VillagePaint.put(img, ex + 1, fy + 1, SOOT)
	for k in 8:
		VillagePaint.put(img, cx - 4 + k, fy + 6 - (0 if k == 0 or k == 7 else 1), SOOT)
	VillagePaint.put(img, cx - 5, fy + 7, SOOT)
	VillagePaint.put(img, cx + 4, fy + 7, SOOT)
	# Old spear holes, and red rags for the hits that went home.
	for i in 9:
		var p := Vector2(cx + rng.randi_range(-14, 14), H - 22 + rng.randi_range(-10, 10))
		if img.get_pixel(int(p.x), int(p.y)).a > 0.0 and absf(p.y - fy - 2) > 6:
			VillagePaint.rect(img, int(p.x), int(p.y), 2, 1, FLEECE[3])
	for i in 3:
		var p := Vector2(cx + rng.randi_range(-13, 13), H - 16 + rng.randi_range(-4, 3))
		VillagePaint.rect(img, int(p.x), int(p.y), 2, 3, RAG)
		VillagePaint.put(img, int(p.x) + 1, int(p.y) + 3, RAG.darkened(0.3))
	# Ink round it.
	var src := img.duplicate() as Image
	for y in H:
		for x in w:
			if src.get_pixel(x, y).a > 0.0:
				continue
			for o: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var q := Vector2i(x, y) + o
				if q.x >= 0 and q.y >= 0 and q.x < w and q.y < H and src.get_pixel(q.x, q.y).a > 0.0:
					img.set_pixel(x, y, INK)
					break
	return ImageTexture.create_from_image(img)


static func _puff(img: Image, rng: RandomNumberGenerator, c: Vector2, r: Vector2) -> void:
	# A lump of fleece, lit from the upper left, a dither of shade under it.
	for y in range(int(c.y - r.y), int(c.y + r.y) + 1):
		for x in range(int(c.x - r.x), int(c.x + r.x) + 1):
			var d := Vector2((x - c.x) / r.x, (y - c.y) / r.y)
			if d.length() > 1.0:
				continue
			var lit := -d.x * 0.35 - d.y * 0.65 + rng.randf_range(-0.1, 0.1)
			var k := 0 if lit > 0.5 else (1 if lit > 0.05 else (2 if lit > -0.4 else 3))
			if k < 3 and lit < -0.3 and Sprites.bayer(x, y) < 0.5:
				k += 1
			VillagePaint.put(img, x, y, FLEECE[k])
