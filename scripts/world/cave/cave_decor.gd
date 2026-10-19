class_name CaveDecor
extends Node2D
## The cave's scenery, baked once, all of it lit by the world (so in the
## dark you only glimpse it in a flash):
##
##   "door"     the giants' doorway the crew comes in by: hewn jambs, a great
##              lintel carved with the giants' axe mark and runes
##   "timber"   a giant-sized tunnel prop, posts and a cross beam
##   "ceiling"  a hanging mass of rock over a gap, where stalactites crack off
##   "mouth"    the way out: a wet overhang with roots and dripping vines,
##              rain running off its lip, ferns and grass at the floor's
##              edge flattened by the storm wind
##
## Origin: on the floor (door, timber, mouth) or at the bottom
## edge of the rock (ceiling).

## The doorway: its opening is this wide and this tall.
const JAMB := 44
const OPENING := 84
## How far past the mouth's opening its overhang reaches (the sky, and the
## rain, start there).
const MOUTH_LIP := 176

var kind := "door"
var size := 1.0
var _tex: Texture2D
var _at := Vector2.ZERO
var _seed := 0


func _init(decor_kind := "door", s := 0, decor_size := 1.0) -> void:
	kind = decor_kind
	_seed = s
	size = decor_size
	z_index = -3
	if kind == "mouth":
		z_index = 3


func _ready() -> void:
	match kind:
		"door": _bake_door()
		"timber": _bake_timber()
		"ceiling": _bake_ceiling()
		"mouth": _bake_mouth()


func _draw() -> void:
	if _tex:
		draw_texture(_tex, _at)


## The top of the level, relative to this decor's origin.
func _top() -> float:
	return (Level.current.bounds.position.y if Level.current else -90.0) - 4.0 - position.y


## The giants' doorway. The opening (daylight, painted by the backdrop) is
## the first 30 px of the level; a jamb of huge hewn blocks rises beside it
## and a colossal lintel spans the top, with plain cave rock above.
func _bake_door() -> void:
	var top := int(_top())
	var h := -top + 2
	var w := 136
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	var stone := [Color("4d4a52"), Color("5e5a63"), Color("6f6a73"), Color("888290"), Color("37343c")]
	var floor_y := h - 2
	var lintel := floor_y - OPENING
	# Rough cave rock above the lintel, all the way up.
	var tile := CaveArt.rock_tile()
	for y in lintel - 30:
		for x in w:
			if x < w - 20 + int(6.0 * sin(y * 0.2)):
				img.set_pixel(x, y, tile.get_pixel(x % tile.get_width(), y % tile.get_height()))
	# The jamb: courses of great squared blocks, each lit on its left.
	var y := floor_y
	var course := 0
	while y > lintel + 4:
		var bh := mini(22 + (course * 7) % 9, y - lintel)
		var bw := 26 + (course * 5) % 6
		var x0 := JAMB + (course % 2) * 2
		img.fill_rect(Rect2i(x0, y - bh, bw, bh - 1), stone[1])
		img.fill_rect(Rect2i(x0, y - bh, 2, bh - 1), stone[3])
		img.fill_rect(Rect2i(x0, y - bh, bw, 1), stone[2])
		img.fill_rect(Rect2i(x0 + bw - 2, y - bh, 2, bh - 1), stone[0])
		img.fill_rect(Rect2i(x0, y - 2, bw, 1), stone[4])
		# Chisel marks.
		for k in 4:
			Branch.put(img, x0 + 5 + k * 5, y - bh / 2 + (k % 2), stone[0])
		y -= bh
		course += 1
	# The lintel: one colossal beam of stone, overhanging both sides, its
	# edges bevelled, a crack or two, the giants' axe mark and a line of
	# runes carved into it.
	var ly := lintel - 34
	var lw := w - 6
	img.fill_rect(Rect2i(0, ly, lw, 36), stone[1])
	img.fill_rect(Rect2i(0, ly, lw, 2), stone[3])
	img.fill_rect(Rect2i(0, ly + 2, lw, 1), stone[2])
	img.fill_rect(Rect2i(0, ly + 33, lw, 3), stone[4])
	img.fill_rect(Rect2i(lw - 2, ly, 2, 36), stone[0])
	for k in 9:
		Branch.put(img, 30 + k + (k % 3) / 2, ly + 3 + k, stone[4])
		Branch.put(img, 31 + k + (k % 3) / 2, ly + 3 + k, stone[2])
	var ay := ly + 9
	for r in 7:
		var gx := 40 + r * 8
		img.fill_rect(Rect2i(gx, ay + 2, 1, 9), stone[4])
		match (r * 37 + 11) % 5:
			0: img.fill_rect(Rect2i(gx, ay + 2, 4, 1), stone[4])
			1: img.fill_rect(Rect2i(gx, ay + 6, 4, 1), stone[4])
			2:
				for k in 4: Branch.put(img, gx + k, ay + 2 + k, stone[4])
			3: img.fill_rect(Rect2i(gx + 3, ay + 2, 1, 9), stone[4])
			4:
				for k in 4: Branch.put(img, gx + k, ay + 10 - k, stone[4])
	var ax := 100
	for k in 18:
		Branch.put(img, ax + k, ay + 18 - k, stone[4])          # the haft
		Branch.put(img, ax + k + 1, ay + 18 - k, stone[0])
	img.fill_rect(Rect2i(ax + 12, ay - 3, 9, 9), stone[4])      # the head
	img.fill_rect(Rect2i(ax + 13, ay - 2, 7, 7), stone[0])
	img.fill_rect(Rect2i(ax + 19, ay - 1, 2, 5), stone[3])      # its edge, catching light
	# Moss where the daylight reaches the underside.
	for i in 30:
		Branch.put(img, (i * 13 + _seed) % JAMB, ly + 36 + (i % 3), Color("4f6a3a"))
	_tex = ImageTexture.create_from_image(img)
	_at = Vector2(0, top)


## A tunnel prop the giants wedged in long ago: two posts and a beam.
func _bake_timber() -> void:
	var top := int(_top())
	var h := -top + 2
	var w := 86
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	var wood := [Color("3e2618"), Color("5e3a22"), Color("74471f"), Color("8a5a34")]
	var beam_y := h - 106
	for px: int in [4, w - 16]:
		img.fill_rect(Rect2i(px, beam_y, 12, h - beam_y), wood[1])
		img.fill_rect(Rect2i(px, beam_y, 2, h - beam_y), wood[3])
		img.fill_rect(Rect2i(px + 10, beam_y, 2, h - beam_y), wood[0])
		for gy in range(beam_y + 6, h, 9):
			img.fill_rect(Rect2i(px + 4, gy, 1, 5), wood[0])     # grain
		for band: int in [beam_y + 18, h - 30]:
			img.fill_rect(Rect2i(px, band, 12, 3), Color("3a3d4f"))  # iron bands
			img.fill_rect(Rect2i(px, band, 12, 1), Color("6d7590"))
	img.fill_rect(Rect2i(0, beam_y - 12, w, 13), wood[1])
	img.fill_rect(Rect2i(0, beam_y - 12, w, 2), wood[3])
	img.fill_rect(Rect2i(0, beam_y, w, 1), wood[0])
	for gx in range(6, w - 6, 11):
		img.fill_rect(Rect2i(gx, beam_y - 7, 6, 1), wood[0])
	# A giant's lantern hook, long cold.
	img.fill_rect(Rect2i(w / 2, beam_y + 1, 1, 10), Color("3a3d4f"))
	img.fill_rect(Rect2i(w / 2 - 1, beam_y + 10, 3, 1), Color("3a3d4f"))
	_tex = ImageTexture.create_from_image(img)
	_at = Vector2(0, top)


## A mass of rock hanging from the roof, its underside dripping stalactites.
func _bake_ceiling() -> void:
	var top := int(_top())
	var w := int(size)
	var h := -top + 24
	var rng := RandomNumberGenerator.new()
	rng.seed = _seed * 59 + w
	var img := Image.create_empty(w + 16, h, false, Image.FORMAT_RGBA8)
	var tile := CaveArt.rock_tile()
	var base := -top
	for x in w + 16:
		var edge := mini(x, w + 15 - x)
		var lower := base - 10 + mini(edge, 12) + rng.randi_range(-1, 1)
		for y in lower:
			img.set_pixel(x, y, tile.get_pixel(x % tile.get_width(), y % tile.get_height()).darkened(0.25))
		Branch.put(img, x, lower, CaveArt.SLATE[5])
		if rng.randf() < 0.22 and edge > 6:
			var sl := rng.randi_range(3, 12)
			for k in sl:
				var wid := 1 if k > sl / 2 else 2
				for q in wid:
					Branch.put(img, x + q, lower + 1 + k, CaveArt.SLATE[4] if q == 0 else CaveArt.SLATE[2])
	_tex = ImageTexture.create_from_image(img)
	_at = Vector2(-8, top)


## The cave mouth: the roof ends in an overhang hung with roots and wet
## vines, its lip catching the storm's cold grey light and shedding a
## steady trickle of rain; at the floor's edge ferns and grass lie flat
## in the wind blowing into the tunnel.
func _bake_mouth() -> void:
	var top := int(_top())
	var w := 200
	var h := -top + 40
	var floor_y := -top
	var rng := RandomNumberGenerator.new()
	rng.seed = 4040
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	var tile := CaveArt.rock_tile()
	var leaf := [Color("23362a"), Color("35503a"), Color("587459"), Color("8ea08a")]
	var root := Color("4a3426")
	var lit := Color("8f8fae")
	# The overhang: thick on the left, thinning to a lip over the opening.
	for x in w:
		var thick := int(lerpf(110.0, 34.0, clampf(x / 150.0, 0.0, 1.0)) + 6.0 * sin(x * 0.11) + rng.randi_range(-1, 1))
		if x > 160:
			thick -= (x - 160) * 2
		for y in maxi(thick, 0):
			var c := tile.get_pixel(x % tile.get_width(), y % tile.get_height())
			img.set_pixel(x, y, c.darkened(0.2))
		if thick > 2:
			# Storm light on the wet lip; dark moss creeping over it.
			Branch.put(img, x, thick - 1, lit if rng.randf() < 0.5 else CaveArt.WET)
			Branch.put(img, x, thick, leaf[0] if rng.randf() < 0.5 else Color.TRANSPARENT)
			if rng.randf() < 0.16:
				# Roots and vines hanging down, dripping.
				var vine := rng.randf() < 0.55
				var length := rng.randi_range(8, 46)
				for k in length:
					var vx := x + int(roundf(sin(k * 0.25 + x) * 0.8)) - k / 12
					Branch.put(img, vx, thick + k, leaf[1] if vine else root)
					if vine and k % 4 == 2:
						Branch.put(img, vx + (1 if k % 8 == 2 else -1), thick + k, leaf[2])
				Branch.put(img, x - length / 12, thick + length, Color("b4c4e0"))
	# Ferns and tall grass at the floor's edge, flattened into the tunnel
	# by the wind.
	for i in 14:
		var fx := 30 + i * 12 + rng.randi_range(-3, 3)
		var tall := rng.randi_range(4, 11)
		for k in range(-2, 3):
			var blade := tall - absi(k) * 2
			for y in blade:
				Branch.put(img, fx + k - (y * y) / 5 - y / 3, floor_y - 1 - y, leaf[2] if y > blade - 3 else leaf[1])
		# Puddles shining at their feet.
		if i % 3 == 1:
			for k in rng.randi_range(4, 9):
				Branch.put(img, fx + 3 + k, floor_y, Color("6f7896"))
	_tex = ImageTexture.create_from_image(img)
	_at = Vector2(0, top)
	# Rain running off the lip of the overhang.
	var drips := CPUParticles2D.new()
	drips.texture = Sprites.tex("dot")
	drips.amount = 14
	drips.lifetime = 0.9
	drips.local_coords = false
	drips.position = Vector2(150, 30.0 + top)
	drips.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	drips.emission_rect_extents = Vector2(22, 1)
	drips.direction = Vector2.DOWN
	drips.spread = 3.0
	drips.initial_velocity_min = 10.0
	drips.initial_velocity_max = 30.0
	drips.gravity = Vector2(-12, 420)
	drips.color = Color(0.72, 0.78, 0.95, 0.8)
	drips.material = CaveLight.unshaded()
	add_child(drips)
