class_name GiantHut
extends Node2D
## A giant's cottage in the hollow behind the path: log walls, a shingled
## gable roof gone green with moss, a lit window with flowers in the box, a
## door you could sail the raft through, and smoke from the chimney. Only
## its top half rises out of the mist.
##
## Origin: the bottom left corner, on the floor of the hollow.

const W := 236
const H := 300

var seed_id := 0
var _tex: Texture2D
var _smoke: CPUParticles2D


func _init(s := 0) -> void:
	seed_id = s
	z_index = -5


func _ready() -> void:
	_tex = GiantHut.bake(seed_id)
	_smoke = CPUParticles2D.new()
	_smoke.texture = Sprites.tex("puff")
	_smoke.amount = 10
	_smoke.lifetime = 4.0
	_smoke.preprocess = 4.0
	_smoke.position = Vector2(184, -H + 8)
	_smoke.direction = Vector2(0.25, -1)
	_smoke.spread = 10.0
	_smoke.initial_velocity_min = 8.0
	_smoke.initial_velocity_max = 13.0
	_smoke.gravity = Vector2(4, -2)
	_smoke.scale_amount_min = 1.0
	_smoke.scale_amount_max = 3.0
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.7, 1.0])
	fade.colors = PackedColorArray([Color(1, 1, 1, 0.8), Color(1, 1, 1, 0.5), Color(1, 1, 1, 0)])
	_smoke.color_ramp = fade
	_smoke.color = Color("ece6da")
	add_child(_smoke)


func _draw() -> void:
	draw_texture(_tex, Vector2(0, -H))


static func bake(s: int) -> ImageTexture:
	var rng := RandomNumberGenerator.new()
	rng.seed = s * 811 + 3
	var img := Image.create_empty(W, H, false, Image.FORMAT_RGBA8)
	var ink := Color("3a2620")
	var log_c: Color = [Color("8a5a34"), Color("9a6a40")][s % 2]
	var log_hi := log_c.lightened(0.22)
	var log_dk := log_c.darkened(0.3)
	var wall_top := 128
	# Log walls, each log a fat rounded beam; the ends stick out at the corners.
	var y := wall_top
	while y < H:
		for x in range(8, W - 8):
			for k in 12:
				var c := log_c
				if k == 0:
					c = log_hi
				elif k >= 10:
					c = log_dk
				elif (x + y / 12 * 17) % 23 == 0 and k > 3 and k < 9:
					c = log_dk
				if y + k < H:
					img.set_pixel(x, y + k, c)
		for end_x: int in [0, W - 14]:
			for k in 12:
				for dx in 14:
					var r := Vector2((dx - 7) / 7.0, (k - 6) / 6.0).length()
					if r < 1.0 and y + k < H:
						var c := Color("d9a36a") if int(r * 4.0) % 2 == 0 else Color("b07a42")
						if r > 0.85:
							c = ink
						img.set_pixel(end_x + dx, y + k, c)
		y += 12
	# The door: planks, iron straps, a ring you could put your arm through.
	var door := Rect2i(34, 176, 70, H - 176)
	img.fill_rect(door.grow(3), ink)
	for x in range(door.position.x, door.end.x):
		for yy in range(door.position.y, H):
			var c := Color("6b3f22") if (x - door.position.x) % 14 != 0 else Color("4a2a16")
			if (x - door.position.x) % 14 == 1:
				c = Color("8a5a34")
			img.set_pixel(x, yy, c)
	for sy: int in [196, 250]:
		img.fill_rect(Rect2i(door.position.x, sy, 50, 5), Color("4a443c"))
		img.fill_rect(Rect2i(door.position.x, sy, 50, 1), Color("8b8378"))
		for k in 3:
			img.set_pixel(door.position.x + 8 + k * 16, sy + 2, Color("b8b0a2"))
	for a in 24:
		var p := Vector2(90, 232) + Vector2(cos(a * TAU / 24.0), sin(a * TAU / 24.0)) * 7.0
		img.set_pixel(int(p.x), int(p.y), Color("8b8378"))
	# A lit window, curtains, and a box of flowers.
	var win := Rect2i(134, 160, 56, 46)
	img.fill_rect(win.grow(4), ink)
	img.fill_rect(win.grow(3), Color("5e3a22"))
	for yy in range(win.position.y, win.end.y):
		for x in range(win.position.x, win.end.x):
			var v := float(yy - win.position.y) / win.size.y
			var c := Color("fff2b0").lerp(Color("f6a83d"), v)
			if Sprites.bayer(x, yy) < v * 0.5:
				c = Color("f6c13d")
			img.set_pixel(x, yy, c)
	img.fill_rect(Rect2i(win.position.x + 26, win.position.y, 4, win.size.y), Color("5e3a22"))
	img.fill_rect(Rect2i(win.position.x, win.position.y + 21, win.size.x, 4), Color("5e3a22"))
	for side: int in [win.position.x, win.end.x - 9]:
		for yy in range(win.position.y, win.end.y - 6):
			for k in 9:
				img.set_pixel(side + k, yy, Color("c0392f") if (k + yy / 3) % 4 else Color("8a2a24"))
	img.fill_rect(Rect2i(win.position.x - 6, win.end.y + 4, win.size.x + 12, 9), Color("8a5a34"))
	img.fill_rect(Rect2i(win.position.x - 6, win.end.y + 4, win.size.x + 12, 2), Color("b77a43"))
	for i in 14:
		var fx := win.position.x - 4 + i * 4 + rng.randi_range(0, 2)
		var fy := win.end.y + 2 - rng.randi_range(0, 4)
		Branch.put(img, fx, fy + 2, Color("5d7f2a"))
		Branch.put(img, fx, fy + 1, Color("5d7f2a"))
		_petals(img, fx, fy, [Color("e8534a"), Color("ffe36a"), Color("fff1cf"), Color("c58cf0")][rng.randi() % 4])
	# The gable: planks under the eaves, a round attic window.
	for yy in range(40, wall_top):
		var half := int((yy - 40) * 1.25)
		for x in range(W / 2 - half, W / 2 + half):
			if x < 8 or x >= W - 8:
				continue
			img.set_pixel(x, yy, log_c.darkened(0.12) if (x / 8) % 2 == 0 else log_c.darkened(0.2))
	for yy in range(70, 100):
		for x in range(W / 2 - 15, W / 2 + 15):
			var r := Vector2(x - W / 2, yy - 85).length()
			if r < 15.0:
				img.set_pixel(x, yy, ink if r > 12.5 else Color("fff2b0").lerp(Color("f6c13d"), (yy - 72) / 26.0))
	# The roof: wooden shingles in staggered rows, mossy, overhanging the walls.
	for yy in range(0, wall_top + 8):
		var half := int(yy * 1.32) + 10
		var t := yy % 8
		for side: int in [-1, 1]:
			for k in 16:
				var x := W / 2 + side * (half - k)
				if x < 0 or x >= W:
					continue
				var c := Color("7a5a3a") if ((x + (yy / 8) * 5) / 9) % 2 == 0 else Color("6a4a30")
				if t == 7:
					c = Color("3e2a1e")
				elif t == 0:
					c = c.lightened(0.2)
				if rng.randf() < 0.08:
					c = GiantStump.MOSS[rng.randi() % 3]
				img.set_pixel(x, yy, c)
	# Chimney on the right slope.
	for yy in range(4, 56):
		for x in range(172, 198):
			var c := Color("8b8378") if ((x / 7) + (yy / 5)) % 2 == 0 else Color("7d766c")
			if yy % 5 == 0:
				c = Color("4a443c")
			img.set_pixel(x, yy, c)
	img.fill_rect(Rect2i(169, 2, 32, 5), Color("5c564e"))
	# Haze: it stands well back in the hollow; the mist takes its feet.
	for yy in H:
		var fade := clampf((yy - 236.0) / 60.0, 0.0, 1.0)
		for x in W:
			var c := img.get_pixel(x, yy)
			if c.a <= 0.0:
				continue
			if fade > 0.0 and Sprites.bayer(x, yy) < fade:
				img.set_pixel(x, yy, Color(0, 0, 0, 0))
				continue
			img.set_pixel(x, yy, c.lerp(GiantArt.HAZE, 0.3 + fade * 0.4))
	return ImageTexture.create_from_image(img)


static func _petals(img: Image, x: int, y: int, c: Color) -> void:
	for o: Vector2i in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
		Branch.put(img, x + o.x, y + o.y, c)
	Branch.put(img, x, y, Color("fff2b0"))
