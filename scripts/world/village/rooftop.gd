class_name Rooftop
extends StaticBody2D
## A house in the old town, seen from the street: its roof ridge is the
## footing (one-way, so you can bounce up through it from below), and under
## it the storm-torn roof and the house front run down out of sight behind
## the houses lower down the hill. Origin is the left end of the ridge.
##
## Look 0 is the old bell tower at the very top, where the cat is.

const ROOF_H := 16
## The alley at the foot of the old town: every house's crag reaches it.
const GROUND := 150.0

var width := 80
var look := 1
var _tex: Texture2D


func _init(w := 80, look_index := 1) -> void:
	width = w
	look = look_index
	collision_layer = 1
	collision_mask = 0
	z_index = -3


func _ready() -> void:
	add_child(Branch.make_collider(width))
	_tex = _bake()


func is_solid() -> bool:
	return true


func surface() -> Rect2:
	return Rect2(global_position, Vector2(width, 6))


func _draw() -> void:
	draw_texture(_tex, Vector2(-8, -6))
	if look == 0:
		# A weathervane: a little iron rooster on a rod at the ridge's end.
		var ink := Color("2b1a17")
		var iron := Color("4a4a52")
		draw_rect(Rect2(4, -14, 1, 14), iron)
		draw_rect(Rect2(1, -10, 7, 1), iron)
		draw_rect(Rect2(3, -17, 4, 3), ink)
		draw_rect(Rect2(6, -18, 1, 2), Color("c0392b"))
		draw_rect(Rect2(2, -16, 1, 2), ink)


func _bake() -> ImageTexture:
	var rng := RandomNumberGenerator.new()
	rng.seed = look * 131 + width
	var w := width + 16
	var h := int(GROUND - position.y) + 6
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	var roof_top := 6
	var roof_bot := roof_top + ROOF_H
	if look == 0:
		# The bell tower: stone, a louvred belfry, the clock, then the crag.
		VillagePaint.stone_wall(img, rng, 10, w - 10, roof_bot, roof_bot + 70)
		_hillside(img, rng, w, roof_bot + 70, h)
		VillagePaint.rect(img, 9, roof_bot, 1, 70, VillagePaint.INK)
		VillagePaint.rect(img, w - 10, roof_bot, 1, 70, VillagePaint.INK)
		VillagePaint.roof(img, rng, 4, w - 4, roof_top, roof_bot, "slate", VillagePaint.SLATE)
		VillagePaint.rect(img, w / 2 - 7, roof_bot + 8, 14, 18, VillagePaint.INK)
		for k in range(roof_bot + 10, roof_bot + 25, 3):
			VillagePaint.rect(img, w / 2 - 6, k, 12, 1, Color("6b4a35"))
		VillagePaint.rect(img, w / 2 - 3, roof_bot + 30, 6, 6, Color("d9a36a"))
		VillagePaint.put(img, w / 2, roof_bot + 32, VillagePaint.INK)
		VillagePaint.put(img, w / 2, roof_bot + 33, VillagePaint.INK)
		VillagePaint.put(img, w / 2 + 1, roof_bot + 33, VillagePaint.INK)
		return ImageTexture.create_from_image(img)
	# A town house perched on the hillside: one storey of plaster or boards,
	# then the stone it stands on, running down into the hill.
	var wall_h := 30 + (look * 7) % 12
	var wall_bot := roof_bot + wall_h
	if look % 3 == 1:
		VillagePaint.board_wall(img, 6, w - 6, roof_bot, wall_bot, VillagePaint.BOARD if look % 2 == 0 else VillagePaint.BOARD_BLUE)
	else:
		VillagePaint.timbered_wall(img, rng, 6, w - 6, roof_bot, wall_bot, 0.5)
	_hillside(img, rng, w, wall_bot, h)
	var kind := "thatch" if look % 2 == 0 else "shingle"
	VillagePaint.roof(img, rng, 0, w, roof_top, roof_bot, kind, VillagePaint.THATCH_WET if kind == "thatch" else VillagePaint.SHINGLE)
	# A row of windows (some dark, one with a candle, a shutter hanging
	# off) and, now and then, a little door onto the hill path.
	var wx := 13 + (look * 5) % 9
	var shutter := Color("5d7fb0") if look % 2 == 0 else Color("6a8a5a")
	while wx < w - 20:
		var roll := rng.randf()
		if roll < 0.18 and wall_h > 34:
			VillagePaint.door(img, wx, wall_bot - 16, 9, 16, Color("8a6a4e"))
		else:
			VillagePaint.window(img, wx, roof_bot + 8, 8, 8, "broken" if roll < 0.32 else ("lit" if roll < 0.45 else "dark"), shutter)
		wx += 22 + (look % 3) * 3
	# Storm damage: a ragged hole or two with the rafters showing.
	for i in maxi(1, width / 50):
		var cx := rng.randi_range(14, w - 14)
		VillagePaint.roof_hole(img, rng, cx, roof_top + 4, rng.randi_range(8, 12), 7)
	# Moss and a little mushroom or two along the ridge.
	for i in width / 14:
		var x := rng.randi_range(8, w - 8)
		VillagePaint.put(img, x, roof_top - 1, Color("6a8040"))
		VillagePaint.put(img, x + 1, roof_top - 1, Color("85a046"))
	return ImageTexture.create_from_image(img)


## The hill under a house: a stone footing, then the old town's crag (the
## same boulders as every pillar on the road), ivy hanging down, darkening
## as it goes deeper behind the houses lower down.
func _hillside(img: Image, rng: RandomNumberGenerator, w: int, from: int, to: int) -> void:
	var rock := Ledge.rock_tile()
	var half := Ledge.ROCK_TILE / 2
	for by in range(from + 3, to, half):
		for bx in range(6, w - 6, half):
			var src := Vector2i(rng.randi_range(0, half), rng.randi_range(0, half))
			var size := Vector2i(mini(half, w - 6 - bx), mini(half, to - by))
			img.blit_rect(rock, Rect2i(src, size), Vector2i(bx, by))
	VillagePaint.rect(img, 4, from, w - 8, 3, Color("8a8174"))
	VillagePaint.rect(img, 4, from, w - 8, 1, Color("b1a898"))
	VillagePaint.rect(img, 4, from + 3, w - 8, 1, Color("3e3830"))
	# Two soft steps of shade, dithered, so it sinks back behind the houses
	# below without turning to a screen of dots.
	for y in range(from + 4, to):
		var k := clampf((y - from - 6) / 70.0, 0.0, 1.0)
		for x in range(6, w - 6):
			var c := img.get_pixel(x, y)
			if c.a == 0.0:
				continue
			var steps := floorf(k * 2.0 + Sprites.bayer(x, y))
			if steps > 0.0:
				img.set_pixel(x, y, c.darkened(0.22 * steps))
	for i in w / 10:
		var x := rng.randi_range(8, w - 9)
		var length := rng.randi_range(4, 18)
		for k in length:
			VillagePaint.put(img, x + (k / 4) % 2, from + 3 + k, Color("4f7a34") if k % 3 else Color("7da040"))
	VillagePaint.rect(img, 5, from, 1, to - from, VillagePaint.INK)
	VillagePaint.rect(img, w - 6, from, 1, to - from, VillagePaint.INK)
