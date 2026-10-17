class_name GiantBoot
extends StaticBody2D
## A giant's boot, left out on the green to air: a leather tower with laces
## like ship's rope and a knitted sock flopping over the top. Climb the toe,
## then the shaft. Origin: on the ground, under the tip of the toe.

const W := 98
const H := 62
const TOE_H := 26
const SHAFT_X := 46

var _tex: Texture2D


func _init() -> void:
	collision_layer = 1
	collision_mask = 0


func _ready() -> void:
	for r: Rect2 in [Rect2(0, -TOE_H, SHAFT_X, TOE_H), Rect2(SHAFT_X, -H, W - SHAFT_X - 2, H)]:
		var shape := RectangleShape2D.new()
		shape.size = r.size
		var col := CollisionShape2D.new()
		col.shape = shape
		col.position = r.get_center()
		add_child(col)
	_tex = GiantBoot.bake()


func is_solid() -> bool:
	return true


func surface() -> Rect2:
	return Rect2(global_position + Vector2(SHAFT_X, -H), Vector2(W - SHAFT_X - 2, 6))


func _draw() -> void:
	draw_texture(_tex, Vector2(-2, -H - 12))


static func bake() -> ImageTexture:
	var img := Image.create_empty(W + 4, H + 14, false, Image.FORMAT_RGBA8)
	var ox := 2
	var oy := 12
	var ink := Color("2b1a17")
	var leather := Color("6b3f22")
	var lit := Color("8f5a34")
	var dark := Color("4a2a16")
	var stitch := Color("e9c48f")
	# The sole, thick and studded.
	for x in range(0, W - 2):
		for k in 6:
			img.set_pixel(ox + x, oy + H - 6 + k, Color("3e2618") if k > 0 else Color("5e3a22"))
		if x % 9 == 4:
			img.set_pixel(ox + x, oy + H - 1, Color("8b8378"))
	# The foot: a rounded toe rising into the shaft.
	for x in range(0, SHAFT_X + 4):
		var top := TOE_H - int(sqrt(maxf(0.0, 1.0 - pow(1.0 - x / 22.0, 2.0))) * TOE_H) if x < 22 else 0
		for yy in range(H - TOE_H + top, H - 6):
			var v := float(yy - (H - TOE_H + top)) / TOE_H
			var c := lit if v < 0.25 else (leather if v < 0.75 else dark)
			if x < 22 and yy == H - TOE_H + top:
				c = lit.lightened(0.2)
			img.set_pixel(ox + x, oy + yy, c)
	# The shaft, with a scuffed lit edge and a darker back.
	for x in range(SHAFT_X, W - 2):
		var u := float(x - SHAFT_X) / (W - 2 - SHAFT_X)
		for yy in range(0, H - 6):
			var c := leather
			if u < 0.12:
				c = lit
			elif u > 0.82:
				c = dark
			if (x * 5 + yy * 3) % 29 == 0:
				c = c.darkened(0.15)
			img.set_pixel(ox + x, oy + yy, c)
	# Stitching along the seams.
	for yy in range(4, H - 8, 3):
		img.set_pixel(ox + SHAFT_X + 3, oy + yy, stitch)
	for x in range(4, SHAFT_X, 3):
		img.set_pixel(ox + x, oy + H - 9, stitch)
	# Laces criss-crossing up the front of the shaft.
	for i in 6:
		var yy := 8 + i * 8
		for k in 12:
			Branch.put(img, ox + SHAFT_X + 6 + k, oy + yy + k / 3, Color("d9c4a0"))
			Branch.put(img, ox + SHAFT_X + 17 - k, oy + yy + k / 3, Color("bfa880"))
		Branch.put(img, ox + SHAFT_X + 5, oy + yy, Color("8b8378"))
		Branch.put(img, ox + SHAFT_X + 18, oy + yy, Color("8b8378"))
	# A knitted sock flopping over the rim, red and cream.
	for x in range(SHAFT_X - 4, W):
		for k in 12:
			var c := Color("c0392f") if (k / 3) % 2 == 0 else Color("f2e6cc")
			if (x + k) % 4 == 0:
				c = c.darkened(0.12)
			Branch.put(img, ox + x, oy - 10 + k + int(2.0 * sin(x * 0.2)), c)
	for x in range(SHAFT_X - 4, W):
		Branch.put(img, ox + x, oy - 11 + int(2.0 * sin(x * 0.2)), ink)
	# Outline.
	var src := img.duplicate() as Image
	for yy in img.get_height():
		for x in img.get_width():
			if src.get_pixel(x, yy).a > 0.0:
				continue
			for o: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var q := Vector2i(x, yy) + o
				if q.x >= 0 and q.y >= 0 and q.x < img.get_width() and q.y < img.get_height() and src.get_pixel(q.x, q.y).a > 0.0:
					img.set_pixel(x, yy, ink)
					break
	return ImageTexture.create_from_image(img)
