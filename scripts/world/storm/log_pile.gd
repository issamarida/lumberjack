class_name LogPile
extends StaticBody2D
## Trunks the storm brought down across the trail, piled where they fell,
## seen end-on: round cut faces with their growth rings, wet bark, a splash
## of moss. Each row is solid, so you hop up and over. Safe: a pile never
## gives way (only cracked logs do).
##
## Origin on the ground at the pile's left foot. `rows` 1..3; the bottom row
## has one log more than the rows.

const D := 11   ## one log's diameter

var rows := 2
var seed_id := 0
var _tex: Texture2D
var _w := 0


func _init(r := 2, s := 0) -> void:
	rows = clampi(r, 1, 3)
	seed_id = s
	collision_layer = 1
	collision_mask = 0
	z_index = 1


func _ready() -> void:
	_w = (rows + 1) * D
	for r in rows:
		var count := rows + 1 - r
		var shape := RectangleShape2D.new()
		shape.size = Vector2(count * D, D)
		var col := CollisionShape2D.new()
		col.shape = shape
		col.position = Vector2(r * D / 2.0 + count * D / 2.0, -D * (r + 0.5))
		add_child(col)
	_tex = LogPile.bake(rows, seed_id)


func is_solid() -> bool:
	return true


func surface() -> Rect2:
	var count := 1
	return Rect2(global_position + Vector2((rows - 1) * D / 2.0, -D * rows), Vector2(count * D, 6))


func _draw() -> void:
	draw_texture(_tex, Vector2(-1, -D * rows - 3))


static func bake(rows: int, s: int) -> ImageTexture:
	var rng := RandomNumberGenerator.new()
	rng.seed = s * 577 + rows
	var w := (rows + 1) * D + 2
	var h := rows * D + 4
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	var bark := Color("4e3830")
	var bark_lit := Color("6e5244")
	var ink := Color("2a1e1e")
	var face := Color("c9a27a")
	var face_lit := Color("e2c08e")
	var ring := Color("9a7650")
	var pith := Color("6b4a35")
	for r in rows:
		var count := rows + 1 - r
		for i in count:
			var cx := 1 + r * D / 2.0 + i * D + D / 2.0
			var cy := h - 1 - r * D - D / 2.0
			var tint := rng.randf_range(-0.06, 0.06)
			for y in range(-6, 7):
				for x in range(-6, 7):
					var d := Vector2(x + 0.5, y + 0.5).length()
					if d > 5.6:
						continue
					var c := face
					if d > 4.6:
						c = ink
					elif d > 3.6:
						c = bark_lit if (x + y) < 0 else bark
					elif absf(d - 2.2) < 0.5:
						c = ring
					elif d < 1.0:
						c = pith
					elif x + y < -2:
						c = face_lit
					Branch.put(img, int(cx + x), int(cy + y), c.lightened(tint) if tint > 0.0 else c.darkened(-tint))
			# Now and then a radial crack in the cut face (old, dry: safe).
			if rng.randf() < 0.4:
				for k in 3:
					Branch.put(img, int(cx + 1 + k), int(cy - k), ring)
	# Moss and a few torn leaves caught on the top logs.
	var left := 1 + (rows - 1) * D / 2
	for i in 5:
		var mx := rng.randi_range(left + 2, left + 2 * D - 3)
		Branch.put(img, mx, 3 if absi(mx - left - D) > 3 else 4, Color("4a5a34") if i % 3 else Color("a0522d"))
	return ImageTexture.create_from_image(img)
