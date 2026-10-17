class_name SpringLeaf
extends StaticBody2D
## A bounce pad on a springy stalk rising out of the chasm. Land on it: boing.
## Any number of lumberjacks can bounce on it at once.
##
## Looks (same footprint, same hitbox, same squash):
##   "leaf"    a giant rubbery jungle leaf (the original ridge path)
##   "red"     a big red-capped mushroom (Level 1, foreshadowing Level 5)
##   "purple"  the same mushroom with purple spots (the ones the crew eats)
##   "dream"   a glowing violet mushroom from the trip; launches higher

const LAUNCH := -372.0
const DREAM_LAUNCH := -430.0

var width: int
var look := "leaf"
var _tex: Texture2D
var _squish := 0.0


func _init(w := 30, style := "leaf") -> void:
	width = w
	look = style
	collision_layer = 1
	collision_mask = 0


func _ready() -> void:
	add_child(Branch.make_collider(width))
	_tex = _bake() if look == "leaf" else _bake_mushroom()


func is_solid() -> bool:
	return true


func surface() -> Rect2:
	return Rect2(global_position, Vector2(width, 6))


func on_stood(player: Node2D, _landed: bool) -> void:
	if player.has_method("bounce"):
		player.call("bounce", DREAM_LAUNCH if look == "dream" else LAUNCH)
		_squish = 0.25
		var mid := global_position + Vector2(width / 2.0, 0)
		if look == "leaf":
			Audio.play("boing", -1.0)
			Fx.leaf_burst(get_parent(), mid, 7)
		else:
			Audio.play("boing", -1.0, 0.08)
			Audio.play("spore", -6.0)
			var colors: Array = Fx.SPORES if look == "red" else ["e0c2ff", "c58cf0", "fff1cf", "9fe8ff"]
			Fx.spores(get_parent(), mid + Vector2(0, -2), colors, 12)


func _process(delta: float) -> void:
	if _squish > 0.0:
		_squish -= delta
		queue_redraw()


func _draw() -> void:
	var dy := 0
	if _squish > 0.12:
		dy = 3
	elif _squish > 0.0:
		dy = -1
	draw_texture(_tex, Vector2(-4, -3 + dy))


func _bake() -> ImageTexture:
	var w := width + 8
	var img := Image.create_empty(w, 140, false, Image.FORMAT_RGBA8)
	var light := Color("a7c04a")
	var mid := Color("7d9f35")
	var dark := Color("4f6d24")
	var vein := Color("d4dc7a")
	var cx := w / 2
	# Stalk curling up from the depths.
	for y in range(9, 140):
		var x := cx + int(roundf(sin(y * 0.06) * 2.0))
		img.fill_rect(Rect2i(x - 1, y, 3, 1), dark)
		Branch.put(img, x - 1, y, mid)
	# The leaf: a shallow bowl, lit along its rim.
	for x in w:
		var u := (x - cx) / (w / 2.0)
		var lift := int(roundf(u * u * 3.0))
		var depth := int(roundf((1.0 - u * u) * 6.0)) + 2
		for k in depth:
			var col := mid if k > 1 else light
			if k == depth - 1:
				col = dark
			Branch.put(img, x, 3 - lift + k, col)
	# Midrib and veins.
	for x in range(2, w - 2):
		Branch.put(img, x, 5, vein if x % 5 != 0 else mid)
	for x in range(4, w - 4, 5):
		Branch.put(img, x + 1, 6, vein)
		Branch.put(img, x - 1, 4, vein)
	return ImageTexture.create_from_image(img)


## A big toadstool: a domed cap lit along its top, gills underneath, white
## (or purple) spots, and a thick pale stalk running down into the dark.
func _bake_mushroom() -> ImageTexture:
	var w := width + 8
	var img := Image.create_empty(w, 140, false, Image.FORMAT_RGBA8)
	var cap := Color("d83a2c")
	var cap_hi := Color("f26a4a")
	var cap_dk := Color("8f2420")
	var spot := Color("fff1cf")
	var stalk := Color("efe2c4")
	var stalk_dk := Color("c2ad88")
	var gill := Color("d9c3a5")
	match look:
		"purple":
			spot = Color("b46ae0")
		"dream":
			cap = Color("7b4bc8")
			cap_hi = Color("b48cff")
			cap_dk = Color("43277a")
			spot = Color("9fe8ff")
			stalk = Color("e8dcff")
			stalk_dk = Color("a99ad0")
			gill = Color("c9b8f0")
	var cx := w / 2
	# Stalk: thick, a little wavy, darker on its shaded side.
	for y in range(8, 140):
		var x := cx + int(roundf(sin(y * 0.05) * 2.0))
		img.fill_rect(Rect2i(x - 3, y, 7, 1), stalk)
		Branch.put(img, x + 2, y, stalk_dk)
		Branch.put(img, x + 3, y, stalk_dk.darkened(0.2))
		Branch.put(img, x - 3, y, stalk.lightened(0.1))
		if y % 9 == 0:
			Branch.put(img, x, y, stalk_dk)
	# A little skirt (annulus) under the cap.
	img.fill_rect(Rect2i(cx - 5, 11, 11, 2), gill)
	# Cap: a dome, widest at its rim.
	for x in w:
		var u := (x - cx) / (w / 2.0)
		var top := int(roundf(3.0 - (1.0 - u * u) * 3.0))
		var rim := 8 - int(roundf(absf(u) * 1.5))
		for y in range(top, rim + 1):
			var c := cap
			if y == top:
				c = cap_hi
			elif y >= rim - 1:
				c = cap_dk
			elif u > 0.55:
				c = cap.darkened(0.12)
			Branch.put(img, x, y, c)
		Branch.put(img, x, rim + 1, gill if absf(u) < 0.9 else cap_dk)
	# Spots.
	var rng := RandomNumberGenerator.new()
	rng.seed = width * 7 + look.length()
	for i in maxi(3, width / 6):
		var sx := rng.randi_range(3, w - 4)
		var u := (sx - cx) / (w / 2.0)
		var sy := int(roundf(3.0 - (1.0 - u * u) * 3.0)) + rng.randi_range(1, 3)
		Branch.put(img, sx, sy, spot)
		if rng.randf() < 0.6:
			Branch.put(img, sx + 1, sy, spot)
	return ImageTexture.create_from_image(img)
