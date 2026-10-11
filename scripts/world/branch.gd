class_name Branch
extends StaticBody2D
## A mossy, sun-warmed branch. One-way, so you can always hop up through it
## (and drop down with down + jump). Its art is baked once into a texture.

const MARGIN := 8   ## room around the bark for leaf clumps and hanging vines
const THICK := 7

const BARK := {
	"bark": Color("8a5a34"), "hi": Color("b77a43"), "grain": Color("5e3a22"), "under": Color("3e2618"),
	"moss": Color("8fae3c"), "moss_hi": Color("c3cf5a"), "moss_dk": Color("5d7f2a"),
}
const DEAD := {
	"bark": Color("9b8571"), "hi": Color("c2ab8e"), "grain": Color("6d5a49"), "under": Color("4a3b30"),
	"moss": Color("b5a088"), "moss_hi": Color("d8c4a3"), "moss_dk": Color("7d6a57"),
}
const LEAF_COLORS := ["5d7f2a", "8fae3c", "a7c04a", "c3cf5a", "6f8f2e", "d98b2b"]

var width: int
var seed_id: int
var _tex: Texture2D
var _dip := 0.0


func _init(w := 100, s := 0) -> void:
	width = w
	seed_id = s
	collision_layer = 1
	collision_mask = 0


func _ready() -> void:
	add_child(Branch.make_collider(width))
	_tex = Branch.bake(width, seed_id, false)


func _process(delta: float) -> void:
	if _dip > 0.0:
		_dip -= delta
		if _dip <= 0.0:
			queue_redraw()


func _draw() -> void:
	draw_texture(_tex, Vector2(-MARGIN, -MARGIN + (1 if _dip > 0.0 else 0)))


func is_solid() -> bool:
	return true


func surface() -> Rect2:
	return Rect2(global_position, Vector2(width, 6))


## Called by the lumberjack each frame he stands here (landed = first frame).
func on_stood(player: Node2D, landed: bool) -> void:
	if landed:
		_dip = 0.1
		queue_redraw()
		var x := clampf(player.global_position.x, global_position.x + 6, global_position.x + width - 6)
		Fx.leaf_drop(get_parent(), Vector2(x, global_position.y + THICK + 2), 2)


static func make_collider(w: int) -> CollisionShape2D:
	var shape := RectangleShape2D.new()
	shape.size = Vector2(w, 6)
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = Vector2(w / 2.0, 3)
	col.one_way_collision = true
	return col


static func bake(w: int, s: int, dead: bool) -> ImageTexture:
	var c: Dictionary = DEAD if dead else BARK
	var rng := RandomNumberGenerator.new()
	rng.seed = s * 7919 + w
	var img := Image.create_empty(w + MARGIN * 2, THICK + MARGIN * 2 + 4, false, Image.FORMAT_RGBA8)
	var top := MARGIN
	for x in w:
		var t := THICK
		if x < 2:
			t = THICK - 1
		var tip := w - x
		if tip < 14:
			t = maxi(3, THICK - (14 - tip) / 3)
		var px := x + MARGIN
		img.fill_rect(Rect2i(px, top, 1, t), c["bark"])
		img.set_pixel(px, top + t - 1, c["under"])
		if t > 4:
			img.set_pixel(px, top + t - 2, c["grain"] if rng.randf() < 0.5 else c["bark"])
		img.set_pixel(px, top, c["moss_hi"] if rng.randf() < 0.55 else c["moss"])
		img.set_pixel(px, top + 1, c["moss"] if rng.randf() < 0.65 else c["hi"])
		if rng.randf() < 0.2:
			img.set_pixel(px, top + 2, c["moss_dk"])
	# Grain streaks and knots.
	for i in w / 9:
		var gx := rng.randi_range(3, maxi(4, w - 18))
		var gy := top + rng.randi_range(3, THICK - 3)
		img.fill_rect(Rect2i(gx + MARGIN, gy, rng.randi_range(2, 6), 1), c["grain"])
	for i in w / 60:
		var kx := rng.randi_range(6, maxi(7, w - 20)) + MARGIN
		img.fill_rect(Rect2i(kx, top + 3, 2, 2), c["under"])
		put(img, kx - 1, top + 3, c["hi"])
	# Little lives on the branch: toadstools, glowing flowers, shelf fungus.
	if not dead:
		for i in w / 38:
			var mx := rng.randi_range(8, maxi(9, w - 18)) + MARGIN
			match rng.randi() % 3:
				0:
					put(img, mx, top - 1, Color("f6efdc"))
					put(img, mx - 1, top - 2, Color("d83a2c"))
					put(img, mx, top - 2, Color("fff1cf"))
					put(img, mx + 1, top - 2, Color("d83a2c"))
					put(img, mx, top - 3, Color("d83a2c"))
				1:
					put(img, mx, top - 1, c["moss_dk"])
					put(img, mx, top - 2, Color("ffe36a"))
					put(img, mx + 2, top - 1, c["moss_dk"])
					put(img, mx + 2, top - 2, Color("fff2b0"))
				2:
					img.fill_rect(Rect2i(mx, top + THICK - 1, 4, 1), Color("e9c48f"))
					img.fill_rect(Rect2i(mx + 1, top + THICK, 2, 1), Color("c98a5a"))
	# A leafy tuft at the tip, a smaller one at the base, and hanging leaves.
	if not dead:
		leaf_clump(img, rng, MARGIN + w - 1, top + 2, 6, 14)
		leaf_clump(img, rng, MARGIN + 1, top + 3, 3, 5)
		for i in w / 28:
			var vx := rng.randi_range(4, maxi(5, w - 10)) + MARGIN
			var vlen := rng.randi_range(2, 6)
			for k in vlen:
				put(img, vx, top + THICK - 1 + k, Color("5d7f2a"))
			leaf(img, vx - 1, top + THICK - 1 + vlen, Color(LEAF_COLORS[rng.randi() % LEAF_COLORS.size()]))
	else:
		# Splits in the dry wood warn you before you ever step on it.
		for i in maxi(2, w / 14):
			var cx := rng.randi_range(4, w - 6) + MARGIN
			for k in 3:
				put(img, cx + k % 2, top + 2 + k, c["under"])
	return ImageTexture.create_from_image(img)


static func leaf_clump(img: Image, rng: RandomNumberGenerator, cx: int, cy: int, radius: int, count: int) -> void:
	for i in count:
		var a := rng.randf() * TAU
		var r := rng.randf() * radius
		leaf(img, cx + int(cos(a) * r), cy + int(sin(a) * r * 0.7), Color(LEAF_COLORS[rng.randi() % LEAF_COLORS.size()]))


static func leaf(img: Image, x: int, y: int, color: Color) -> void:
	put(img, x + 1, y, color)
	put(img, x + 2, y, color)
	put(img, x, y + 1, color.darkened(0.15))
	put(img, x + 1, y + 1, color.darkened(0.15))


static func put(img: Image, x: int, y: int, color: Color) -> void:
	if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
		img.set_pixel(x, y, color)
