class_name VillageCover
extends Node2D
## Something in the foreground that hides a nook: a heap of hay in the loft,
## a row of barrels in the cellar, an upturned wheelbarrow in the vegetable
## patch. It thins to a ghost while your own lumberjack is behind it, so you
## can see what you have found. Origin is its top-left.

var size := Vector2(30, 20)
var look := "hay"
var _tex: Texture2D
var _alpha := 1.0


func _init(area := Vector2(30, 20), kind := "hay") -> void:
	size = area
	look = kind
	z_index = 5


func _ready() -> void:
	_tex = _bake()


func _process(delta: float) -> void:
	var me := Lumberjack.local_player
	var inside := false
	if me:
		var r := Rect2(global_position, size).grow(4)
		inside = r.has_point(me.global_position + Vector2(0, -6))
	var goal := 0.3 if inside else 1.0
	var before := _alpha
	_alpha = move_toward(_alpha, goal, delta * 4.0)
	if before != _alpha:
		# Step the fade so it stays chunky.
		modulate.a = roundf(_alpha * 4.0) / 4.0


func _draw() -> void:
	draw_texture(_tex, Vector2.ZERO)


func _bake() -> ImageTexture:
	var w := int(size.x)
	var h := int(size.y)
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = w * 7 + h
	match look:
		"hay":
			for i in w * h:
				var x := rng.randi_range(0, w - 1)
				var y := rng.randi_range(0, h - 1)
				var u := (x - w / 2.0) / (w / 2.0)
				if y < h * (0.35 * u * u) or y < 2:
					continue
				var c: Color = [Color("d8b86e"), Color("c9a35a"), Color("e6c878"), Color("a88a48")][rng.randi() % 4]
				Branch.put(img, x, y, c)
				Branch.put(img, x, y + 1, c.darkened(0.1))
		"barrels":
			var x := 0
			while x < w:
				var bw := mini(12, w - x)
				VillagePaint.rect(img, x, 4, bw - 1, h - 4, Color("2b1a17"))
				VillagePaint.rect(img, x + 1, 5, bw - 3, h - 6, Color("6b4a35"))
				VillagePaint.rect(img, x + 1, 5, 1, h - 6, Color("8a6240"))
				for y: int in [8, h - 8]:
					VillagePaint.rect(img, x + 1, y, bw - 3, 1, Color("4a4a52"))
				VillagePaint.rect(img, x + 1, 4, bw - 3, 2, Color("8a6a4e"))
				x += bw
		"barrow":
			# An upturned wheelbarrow, its wheel in the air.
			VillagePaint.rect(img, 2, 6, w - 6, h - 8, Color("2b1a17"))
			VillagePaint.rect(img, 3, 7, w - 8, h - 10, Color("7a8a96"))
			VillagePaint.rect(img, 3, 7, w - 8, 1, Color("a8b4bc"))
			for k in 4:
				VillagePaint.rect(img, 3 + k * 7, 9, 1, h - 12, Color("5e6c78"))
			VillagePaint.rect(img, w - 9, 0, 7, 7, Color("2b1a17"))
			VillagePaint.rect(img, w - 8, 1, 5, 5, Color("6b4a35"))
			VillagePaint.rect(img, w - 6, 3, 1, 1, Color("c9a27a"))
			VillagePaint.rect(img, 0, h - 3, 6, 2, Color("6b4a35"))
	return ImageTexture.create_from_image(img)
