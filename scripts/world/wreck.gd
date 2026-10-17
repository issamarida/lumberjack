class_name Wreck
extends Node2D
## What is left of the raft on the riverbank: split logs, a snapped pole with
## its rope, a stove-in crate of carvings, and mud and puddles all around.
## Origin is on the ground at the wreck's left end. Pure scenery (the
## carvings you can pick up are separate).

const W := 120
const H := 26


var _tex: Texture2D


func _ready() -> void:
	z_index = -1
	# Bake before drawing: a texture made inside _draw() renders blank.
	_tex = Wreck.bake()
	queue_redraw()


func _draw() -> void:
	draw_texture(_tex, Vector2(0, -H + 4))


static var _baked: Texture2D


static func bake() -> Texture2D:
	if _baked:
		return _baked
	var img := Image.create_empty(W, H, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1977
	var ground := H - 4
	var mud := Color("4a3a22")
	var mud_dk := Color("2e2416")
	var wet := Color("6a5a3e")
	var water := Color("8fb8c8")
	var water_hi := Color("d6f0ff")
	var log_c := Color("d9a36a")
	var log_dk := Color("8a5a34")
	var log_end := Color("b07a42")
	var ink := Color("2b1a17")
	# Mud smeared over the grass, with puddles catching the sky.
	for x in W:
		var spread := int(2 + 2 * sin(x * 0.11) + rng.randi_range(0, 1))
		for k in spread:
			Branch.put(img, x, ground - 1 + k, mud if (x + k) % 4 else mud_dk)
		if rng.randf() < 0.2:
			Branch.put(img, x, ground - 2, wet)
	for p: Array in [[14, 9], [70, 12], [101, 7]]:
		for x in range(p[0], p[0] + p[1]):
			Branch.put(img, x, ground, water)
			if x % 3 == 0:
				Branch.put(img, x, ground, water_hi)
	# Raft logs, split and tumbled: [x, y, length, tilt]
	for l: Array in [[4, ground - 4, 22, 0], [30, ground - 8, 26, -1], [58, ground - 4, 18, 0], [84, ground - 6, 24, 1]]:
		var x0: int = l[0]
		for i in l[2]:
			var y: int = l[1] + (i * int(l[3])) / 8
			img.fill_rect(Rect2i(x0 + i, y, 1, 4), log_c)
			Branch.put(img, x0 + i, y, log_end if i % 5 else log_dk)
			Branch.put(img, x0 + i, y + 3, log_dk)
		var ey: int = l[1]
		img.fill_rect(Rect2i(x0, ey, 2, 4), log_end)
		Branch.put(img, x0, ey + 1, log_dk)
		# Rope lashing still wrapped round some of them.
		Branch.put(img, x0 + 6, ey + 1, Color("c9a27a"))
		Branch.put(img, x0 + 6, ey + 2, Color("c9a27a"))
	# The snapped pole leaning on a log, its rope trailing in the mud.
	for k in 18:
		Branch.put(img, 48 + k / 2, ground - 9 - k, Color("a8703a"))
		Branch.put(img, 49 + k / 2, ground - 9 - k, Color("74471f"))
	for k in 14:
		Branch.put(img, 58 + k, ground - 2 + int(roundf(sin(k * 0.7))), Color("c9a27a"))
	# A crate stove in, carvings spilled out of it.
	img.fill_rect(Rect2i(72, ground - 11, 12, 10), ink)
	img.fill_rect(Rect2i(73, ground - 10, 10, 8), Color("b77a43"))
	img.fill_rect(Rect2i(73, ground - 6, 10, 1), Color("8a5a34"))
	for k in 6:
		Branch.put(img, 77 + k, ground - 10 + k, ink)
	img.fill_rect(Rect2i(86, ground - 4, 4, 3), Color("74471f"))  # a little wooden duck
	Branch.put(img, 89, ground - 5, Color("74471f"))
	Branch.put(img, 86, ground - 4, ink)
	# Reeds along the bank.
	for x in range(0, W, 7):
		var rh := rng.randi_range(3, 7)
		for k in rh:
			Branch.put(img, x + (k / 3), ground - 1 - k, Color("6f8f2e") if k < rh - 1 else Color("a7c04a"))
	_baked = ImageTexture.create_from_image(img)
	return _baked
