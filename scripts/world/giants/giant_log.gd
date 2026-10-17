class_name GiantLog
extends StaticBody2D
## A fallen giant, lying where it dropped: a log as thick as a cottage is
## tall, bridging a gap. Walk along the top. One end shows the clean saw-cut
## rings, the other the torn stump of its branches.

const THICK := 30

var width := 200
var seed_id := 0
var _tex: Texture2D


func _init(w := 200, s := 0) -> void:
	width = w
	seed_id = s
	collision_layer = 1
	collision_mask = 0


func _ready() -> void:
	var shape := RectangleShape2D.new()
	shape.size = Vector2(width, THICK)
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = Vector2(width / 2.0, THICK / 2.0)
	add_child(col)
	_tex = GiantLog.bake(width, seed_id)


func is_solid() -> bool:
	return true


func surface() -> Rect2:
	return Rect2(global_position, Vector2(width, 6))


func _draw() -> void:
	draw_texture(_tex, Vector2(-8, -4))


static func bake(w: int, s: int) -> ImageTexture:
	var rng := RandomNumberGenerator.new()
	rng.seed = s * 313 + w
	var img := Image.create_empty(w + 16, THICK + 8, false, Image.FORMAT_RGBA8)
	var ox := 8
	var oy := 4
	# Bark running along its length: furrows lie horizontal now.
	var rows: Array[int] = []
	var y := 0
	while y < THICK:
		rows.append(y)
		y += rng.randi_range(4, 7)
	for x in w:
		for yy in THICK:
			var v := yy / float(THICK)
			var c := GiantStump.BARK
			if v < 0.2:
				c = GiantStump.BARK_LIT
			elif v > 0.72:
				c = GiantStump.BARK_DK
			var shift := int(roundf(sin(x * 0.08 + yy) * 0.8))
			if rows.has(yy + shift):
				c = GiantStump.GROOVE if v > 0.15 else c.darkened(0.2)
			if (x * 7 + yy * 31) % 37 == 0:
				c = c.darkened(0.2)
			img.set_pixel(ox + x, oy + yy, c)
		# Moss along the top.
		img.set_pixel(ox + x, oy, GiantStump.MOSS[2] if rng.randf() < 0.5 else GiantStump.MOSS[1])
		if rng.randf() < 0.3:
			Branch.put(img, ox + x, oy - 1, GiantStump.MOSS[1])
		if rng.randf() < 0.25:
			Branch.put(img, ox + x, oy + 1, GiantStump.MOSS[0])
	img.fill_rect(Rect2i(ox, oy + THICK - 1, w, 1), GiantStump.GROOVE)
	# The saw-cut end: rings round a dark heart.
	for yy in THICK:
		for x in 7:
			var r := Vector2((x - 5) / 6.0, (yy - THICK / 2.0) / (THICK / 2.0)).length()
			if r > 1.0:
				continue
			var ring := int(r * 6.0)
			var c := GiantStump.SAP if ring % 2 == 0 else GiantStump.SAP_DK
			if r < 0.2:
				c = GiantStump.HEART
			Branch.put(img, ox - 2 + x, oy + yy, c)
	# The torn end: splinters sticking out.
	for yy in range(2, THICK - 2, 2):
		var reach := rng.randi_range(2, 7)
		for k in reach:
			Branch.put(img, ox + w + k, oy + yy, GiantStump.SAP_DK if k < reach - 1 else GiantStump.SAP)
	# A couple of toadstools in the moss.
	for i in maxi(1, w / 90):
		var mx := ox + rng.randi_range(10, w - 10)
		Branch.put(img, mx, oy - 1, Color("f6efdc"))
		for k: int in [-1, 0, 1]:
			Branch.put(img, mx + k, oy - 2, Color("d83a2c"))
		Branch.put(img, mx, oy - 3, Color("d83a2c"))
	return ImageTexture.create_from_image(img)
