extends RefCounted
## Level 5's opening: the starving crew (they gave all their food to the
## village) find a ring of plump mushrooms in a dusky glade. Red caps,
## purple spots: just like the bounce mushrooms on the plains, only small
## enough to eat. They eat. It tastes fine. Then the picture wobbles, the
## palette slides to purple, the dream sky blooms through, and Level 5
## begins. Only the lumberjacks actually in the run are on stage.

const TRIP := preload("res://shaders/backdrops/trip.gdshader")
const DREAM_SKY := preload("res://shaders/backdrops/dream.gdshader")

## The ring of mushrooms, on the floor of the glade.
const RING := Vector2(160, 140)
const RING_R := Vector2(40, 8)
const COUNT := 10
## Where each crew member stands around it: [feet, facing].
const SPOTS := {
	Crew.BARNABY: [Vector2(104, 141), 1],
	Crew.HILDE: [Vector2(218, 142), -1],
	Crew.PIP: [Vector2(126, 153), 1],
	Crew.OTTO: [Vector2(198, 129), -1],
}
const SOLO_SPOT := [Vector2(108, 142), 1]

const PAL := {
	"K": Color("2b1a17"), "R": Color("d83a2c"), "H": Color("f26a4a"), "r": Color("8f2420"),
	"S": Color("b46ae0"), "s": Color("e0c2ff"), "G": Color("d9c3a5"), "W": Color("efe2c4"), "w": Color("c2ad88"),
}
## A plump little mushroom: red cap, purple spots, cream stalk.
const SHROOM := [
	"..KKKKK..",
	".KHHRSRK.",
	"KHRRRRSRK",
	"KRSRRRRrK",
	"KrRRsRrrK",
	".KGGGGGK.",
	"..KWWwK..",
	"..KWWwK..",
	"...KKK...",
]
const SHROOM_SMALL := [
	"..KKK..",
	".KHSRK.",
	"KRRRSrK",
	"KrSRrrK",
	".KGGGK.",
	"..KWK..",
	"...K...",
]

const HOLD_LAST := false


static func scenes() -> Array:
	return [
		{
			"name": "glade", "tod": 0.86, "canopy": 0.8, "lake": 0.0, "storm": 0.0, "pan": [0.0, 26.0], "fixed": true,
			"lines": [
				{"solo": "HE HAD GIVEN THE VILLAGE ALL HIS FOOD. BY DUSK, HIS STOMACH WAS GROWLING.",
					"crew": "THEY HAD GIVEN THE VILLAGE ALL THEIR FOOD. BY DUSK, EVERY STOMACH WAS GROWLING."},
				"THEN, IN A QUIET GLADE: A RING OF PLUMP MUSHROOMS.",
				{"solo": "BARNABY WAS TOO HUNGRY TO BE FUSSY.", "crew": "NOBODY WAS TOO FUSSY TO SHARE."},
				"TASTED FINE. FELT FINE.",
				"THEN THE STARS BEGAN TO HUM.",
			],
		},
	]


static func build(cs: Cutscene, _sc: Dictionary) -> void:
	_ensure_sounds()
	cs.sprite("glade", _bake_glade(), Vector2(0, 108))
	cs.sprite("tree_l", _bake_tree(false), Vector2(-6, 0))
	cs.sprite("tree_r", _bake_tree(true), Vector2(290, 0))
	# The ring: back half first, then the crew in depth order, then the front.
	var big := Sprites.make(SHROOM, PAL)
	var small := Sprites.make(SHROOM_SMALL, PAL)
	var spots: Array = []
	for i in COUNT:
		var a := TAU * i / COUNT + 0.3
		var at := (RING + Vector2(cos(a) * RING_R.x, sin(a) * RING_R.y)).round()
		spots.append([at, i % 3 != 1])
	spots.sort_custom(func(a: Array, b: Array) -> bool: return (a[0] as Vector2).y < (b[0] as Vector2).y)
	var glow_mat := CanvasItemMaterial.new()
	glow_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	var ring_glow := Sprite2D.new()
	ring_glow.texture = Sprites.glow(44, Color("c58cf0"))
	ring_glow.material = glow_mat
	ring_glow.position = RING + Vector2(0, -4)
	ring_glow.modulate.a = 0.0
	cs.stage.add_child(ring_glow)
	cs.actors["ring_glow"] = ring_glow
	var crew: Array = cs.cast()
	var order: Array = []
	for jack: int in crew:
		var spot: Array = SPOTS[jack] if crew.size() > 1 else SOLO_SPOT
		order.append([jack, spot[0], spot[1]])
	var mushrooms: Array = []
	var placed := 0
	var crew_by_depth := order.duplicate()
	crew_by_depth.sort_custom(func(a: Array, b: Array) -> bool: return (a[1] as Vector2).y < (b[1] as Vector2).y)
	for item: Array in crew_by_depth:
		var feet: Vector2 = item[1]
		while placed < spots.size() and (spots[placed][0] as Vector2).y <= feet.y:
			mushrooms.append(_place_shroom(cs, spots[placed], big, small, placed))
			placed += 1
		cs.lumberjack(feet, item[2], item[0], "jack%d" % item[0])
	while placed < spots.size():
		mushrooms.append(_place_shroom(cs, spots[placed], big, small, placed))
		placed += 1
	cs.actors["mushrooms"] = mushrooms
	cs.actors["order"] = order
	cs.actors["eaten"] = 0
	cs.actors["state"] = {"line": -1, "lt": 0.0, "bites": [], "growl": 1.0, "swapped": false}
	# A "!" over Barnaby's head when he spots the ring.
	var bubble := Node2D.new()
	var b_feet: Vector2 = order[0][1]
	bubble.position = b_feet + Vector2(0, -26)
	bubble.visible = false
	bubble.draw.connect(func() -> void:
		bubble.draw_rect(Rect2(-4, -9, 9, 11), Cutscene.INK)
		bubble.draw_rect(Rect2(-3, -8, 7, 9), Cutscene.TEXT)
		PixelFont.draw(bubble, "!", Vector2(-1, -6), Cutscene.INK))
	cs.stage.add_child(bubble)
	cs.actors["bubble"] = bubble
	cs.stage.add_child(_fireflies())
	var sparkles := _ring_sparkles()
	cs.stage.add_child(sparkles)
	cs.actors["sparkles"] = sparkles
	# Last on the stage: the trip itself, re-drawing everything under it.
	var trip := ColorRect.new()
	trip.size = Vector2(320, 180)
	trip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = TRIP
	trip.material = mat
	trip.visible = false
	cs.stage.add_child(trip)
	cs.actors["trip"] = trip
	Audio.start_loop("crickets", -14.0)


static func _place_shroom(cs: Cutscene, spot: Array, big: Texture2D, small: Texture2D, i: int) -> Sprite2D:
	var tex: Texture2D = big if spot[1] else small
	var s := cs.sprite("shroom%d" % i, tex, (spot[0] as Vector2) - Vector2(floorf(tex.get_width() / 2.0), tex.get_height() - 1))
	s.set_meta("home", s.position)
	return s


static func animate(cs: Cutscene, delta: float) -> void:
	var state: Dictionary = cs.actors["state"]
	if state["line"] != cs.line:
		state["line"] = cs.line
		state["lt"] = 0.0
		_on_line(cs, cs.line)
	state["lt"] = float(state["lt"]) + delta
	var lt: float = state["lt"]
	var order: Array = cs.actors["order"]
	# Everyone breathes; on the first line, stomachs growl.
	for item: Array in order:
		var jack: int = item[0]
		var body: Sprite2D = cs.actors["jack%d_body" % jack]
		body.texture = Sprites.lumberjack_frames(jack)["idle1" if fmod(cs.st + jack * 0.45, 1.4) > 0.7 else "idle0"]
	if cs.line == 0:
		state["growl"] = float(state["growl"]) - delta
		if float(state["growl"]) <= 0.0:
			state["growl"] = randf_range(1.1, 1.7)
			var who: Array = order[randi() % order.size()]
			_growl(cs, who[1])
	var glow: Sprite2D = cs.actors["ring_glow"]
	if cs.line >= 1:
		glow.modulate.a = minf(glow.modulate.a + delta * 0.8, 0.55 + roundf(sin(cs.st * 3.0)) * 0.08)
	(cs.actors["sparkles"] as CPUParticles2D).emitting = cs.line >= 1
	(cs.actors["bubble"] as Node2D).visible = cs.line == 1 and lt > 0.5 and lt < 2.6
	# Bites: each mushroom hops from the ring into a mouth.
	for bite: Dictionary in state["bites"]:
		if bite["done"]:
			continue
		var k: float = (lt - float(bite["at"])) / 0.32
		var s: Sprite2D = bite["sprite"]
		if k < 0.0:
			continue
		if k >= 1.0:
			bite["done"] = true
			s.visible = false
			var mouth: Vector2 = bite["to"]
			Fx.burst(cs.stage, mouth, "dot", 6, 0.5, ["d83a2c", "f26a4a", "efe2c4", "b46ae0"], {
				"spread": 120.0, "speed": Vector2(12, 30), "gravity": Vector2(0, 160)})
			Audio.play("munch", -4.0, 0.12)
			if randf() < 0.6:
				_heart(cs, mouth + Vector2(0, -8))
			continue
		var from: Vector2 = s.get_meta("home")
		var to: Vector2 = (bite["to"] as Vector2) - Vector2(4, 6)
		s.position = from.lerp(to, k).round() + Vector2(0, -roundf(sin(k * PI) * 14.0))
	# The trip: rows begin to sway, then the palette slides to purple and
	# the dream sky blooms through.
	var trip: ColorRect = cs.actors["trip"]
	var mat := trip.material as ShaderMaterial
	var amp := 0.0
	var slide := 0.0
	if cs.line == 3:
		amp = clampf((lt - 1.3) / 1.5, 0.0, 1.0) * 1.2
	elif cs.line >= 4:
		amp = 1.2 + clampf(lt / 1.2, 0.0, 1.0) * 1.8
		slide = clampf(lt / 1.1, 0.0, 1.0) if lt < 1.5 else clampf(1.0 - (lt - 1.5) / 1.2, 0.3, 1.0)
		if lt > 1.1 and not state["swapped"]:
			state["swapped"] = true
			_bloom(cs)
		if state["swapped"]:
			var sky := cs.get_child(0) as ColorRect
			var dm := sky.material as ShaderMaterial
			dm.set_shader_parameter("beat", cs.st * 1.5)
			dm.set_shader_parameter("zz", cs.st)
			dm.set_shader_parameter("moss_frame", float(DreamMoss.frame_at(cs.st)))
	trip.visible = amp > 0.0 or slide > 0.0
	mat.set_shader_parameter("amp", amp)
	mat.set_shader_parameter("slide", slide)
	mat.set_shader_parameter("time", cs.st)


static func _on_line(cs: Cutscene, line: int) -> void:
	var state: Dictionary = cs.actors["state"]
	var order: Array = cs.actors["order"]
	match line:
		1:
			Audio.play("chime", -8.0)
			# Everyone turns to the ring.
			for item: Array in order:
				var rig: Node2D = cs.actors["jack%d" % item[0]]
				rig.scale.x = 1 if (item[1] as Vector2).x < RING.x else -1
		2:
			# Solo, Barnaby eats three. A crew shares them round, one each,
			# and then seconds.
			var bites: Array = []
			var mushrooms: Array = cs.actors["mushrooms"]
			var eaters: Array = []
			if order.size() == 1:
				eaters = [order[0], order[0], order[0]]
			else:
				eaters = order + order.slice(0, mini(order.size(), COUNT - order.size()))
			var left := mushrooms.duplicate()
			for i in eaters.size():
				var who: Array = eaters[i]
				var feet: Vector2 = who[1]
				var mouth := feet + Vector2(float(who[2]) * 3.0, -Sprites.height(who[0]) + 9.0)
				var best: Sprite2D
				var best_d := INF
				for s: Sprite2D in left:
					var d := (s.position as Vector2).distance_to(feet)
					if d < best_d:
						best_d = d
						best = s
				if best == null:
					break
				left.erase(best)
				bites.append({"sprite": best, "to": mouth, "at": 0.35 + i * (0.5 if order.size() == 1 else 0.4), "done": false})
			state["bites"] = bites
		4:
			Audio.play("trip", -2.0)


## The dream sky blooms in behind the glade: stars, planets, and Moss.
static func _bloom(cs: Cutscene) -> void:
	var sky := cs.get_child(0) as ColorRect
	var mat := sky.material as ShaderMaterial
	mat.shader = DREAM_SKY
	mat.set_shader_parameter("moss_tex", DreamMoss.atlas())
	mat.set_shader_parameter("moss_size", Vector2(DreamMoss.W, DreamMoss.H))
	mat.set_shader_parameter("moss_pos", Vector2(176, 30))
	Audio.play("chime", -4.0)
	for item: Array in cs.actors["order"]:
		Fx.burst(cs.stage, (item[1] as Vector2) + Vector2(0, -10), "plus", 6, 0.8, ["ffffff", "c8f8ff", "ffc6ec"], {
			"spread": 180.0, "speed": Vector2(15, 35), "gravity": Vector2.ZERO, "damping": Vector2(30, 50)})


static func _growl(cs: Cutscene, feet: Vector2) -> void:
	var squiggle := Node2D.new()
	squiggle.position = feet + Vector2(-2, -9)
	squiggle.draw.connect(func() -> void:
		for x in 7:
			squiggle.draw_rect(Rect2(x - 3, roundf(sin(x * 1.6) * 1.0), 1, 1), Color("fff1cf")))
	cs.stage.add_child(squiggle)
	var tw := squiggle.create_tween()
	tw.tween_property(squiggle, "position:y", squiggle.position.y - 6.0, 0.7)
	tw.parallel().tween_property(squiggle, "modulate:a", 0.0, 0.7)
	tw.tween_callback(squiggle.queue_free)
	Audio.play("growl", -6.0, 0.1)


static func _heart(cs: Cutscene, at: Vector2) -> void:
	var heart := Sprite2D.new()
	heart.texture = Sprites.tex("heart_small")
	heart.modulate = Color("ff8a80")
	heart.position = at.round()
	cs.stage.add_child(heart)
	var tw := heart.create_tween()
	tw.tween_property(heart, "position:y", at.y - 12.0, 1.0)
	tw.parallel().tween_property(heart, "modulate:a", 0.0, 1.0).set_delay(0.4)
	tw.tween_callback(heart.queue_free)


# --- props ----------------------------------------------------------------------

## The glade floor at dusk: a hedge of ferns at the back, a soft lawn lit in
## the middle where the ring grows, fallen leaves and little flowers.
static func _bake_glade() -> ImageTexture:
	var w := 320
	var h := 72
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 505
	var hedge := Color("241f2a")
	var hedge_lit := Color("5a4a3c")
	var grass := Color("38402f")
	var grass_lit := Color("4e5638")
	var grass_dk := Color("2a2c2a")
	for x in w:
		var top := 8 + int(roundf(sin(x * 0.09) * 2.0 + sin(x * 0.31) * 1.5 + rng.randf_range(0, 2)))
		for y in range(top, 16):
			img.set_pixel(x, y, hedge if y > top else hedge_lit)
		for y in range(16, h):
			var d := Vector2((x - RING.x) / 120.0, (y + 108 - RING.y) / 26.0).length()
			var c := grass
			if Sprites.bayer(x, y) > d * 1.1:
				c = grass_lit
			elif Sprites.bayer(x, y) < (d - 0.9) * 0.8:
				c = grass_dk
			img.set_pixel(x, y, c)
		img.set_pixel(x, 16, Color("6a5a40"))
	# The fairy ring itself: a circle of lush dark grass with pale specks.
	for a in 360:
		var r := deg_to_rad(a)
		var p := Vector2(RING.x + cos(r) * (RING_R.x + 2), RING.y - 108 + sin(r) * (RING_R.y + 1)).round()
		Branch.put(img, int(p.x), int(p.y), Color("232a22"))
		Branch.put(img, int(p.x), int(p.y) + 1, Color("2e3628"))
		if a % 23 == 0:
			Branch.put(img, int(p.x), int(p.y) - 1, Color("cfc2e0"))	# Fern fronds poking out of the hedge, catching the last light.
	for i in 26:
		var fx := rng.randi_range(0, w - 1)
		var fy := rng.randi_range(6, 12)
		for k in rng.randi_range(3, 7):
			Branch.put(img, fx + k, fy - k / 2, hedge_lit if k % 2 == 0 else Color("6a7a40"))
	# Grass tufts, fallen leaves and tiny flowers on the lawn.
	for i in 160:
		var gx := rng.randi_range(0, w - 1)
		var gy := rng.randi_range(18, h - 1)
		Branch.put(img, gx, gy, grass_lit if rng.randf() < 0.6 else grass_dk)
		Branch.put(img, gx, gy - 1, grass_lit if rng.randf() < 0.7 else Color("6a6a44"))
	for i in 30:
		var lx := rng.randi_range(4, w - 5)
		var ly := rng.randi_range(20, h - 2)
		var leaf := Color(["9a5a2c", "7a4a2a", "a8803a"][rng.randi() % 3])
		Branch.put(img, lx, ly, leaf)
		Branch.put(img, lx + 1, ly, leaf.darkened(0.2))
	for i in 22:
		var fx := rng.randi_range(4, w - 5)
		var fy := rng.randi_range(19, h - 2)
		Branch.put(img, fx, fy, Color(["d8cce0", "c88ab0", "d6b860"][rng.randi() % 3]))
	return ImageTexture.create_from_image(img)


## A big dark trunk framing the glade, rim-lit by the sunset, with a crown
## of leaves hanging into the top of the picture.
static func _bake_tree(right: bool) -> ImageTexture:
	var w := 36
	var h := 140
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 77 if right else 78
	var bark := Color("3a2620")
	var bark_dk := Color("281a16")
	var rim := Color("c9805a")
	var cx := 18
	for y in range(10, h):
		var half := 6 + (4 if y > h - 12 else 0) + (h - y) / 60
		for x in range(cx - half, cx + half + 1):
			var c := bark if (x + y / 3) % 5 != 0 else bark_dk
			var lit_edge := (x == cx - half) if right else (x == cx + half)
			if lit_edge:
				c = rim
			elif (x == cx - half + 1) if right else (x == cx + half - 1):
				c = rim.darkened(0.4)
			Branch.put(img, x, y, c)
	for i in 70:
		var a := rng.randf() * TAU
		var r := rng.randf() * 16.0
		var lx := cx + int(cos(a) * r * 1.3) + (6 if right else -6)
		var ly := 14 + int(sin(a) * r * 0.6)
		Branch.leaf(img, lx, ly, Color(["2c3a26", "3c4a2e", "4f5a34", "6a6a3a"][rng.randi() % 4]))
	return ImageTexture.create_from_image(img)


static func _fireflies() -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.texture = Sprites.tex("dot")
	p.amount = 14
	p.lifetime = 5.0
	p.preprocess = 5.0
	p.position = Vector2(160, 110)
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(160, 40)
	p.direction = Vector2.UP
	p.spread = 180.0
	p.initial_velocity_min = 2.0
	p.initial_velocity_max = 6.0
	p.gravity = Vector2(0, -1)
	p.color_initial_ramp = Fx.palette_ramp(["fff2b0", "e4f58a", "ffd76a"])
	var pulse := Gradient.new()
	pulse.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	pulse.offsets = PackedFloat32Array([0.0, 0.15, 0.3, 0.55, 0.7, 0.85])
	pulse.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0.5), Color(1, 1, 1, 1), Color(1, 1, 1, 0.5), Color(1, 1, 1, 1), Color(1, 1, 1, 0.3)])
	p.color_ramp = pulse
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	p.material = mat
	return p


## Glitter rising out of the ring once it has been noticed.
static func _ring_sparkles() -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.texture = Sprites.tex("dot")
	p.amount = 12
	p.lifetime = 1.6
	p.position = RING + Vector2(0, -2)
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(RING_R.x, RING_R.y)
	p.direction = Vector2.UP
	p.spread = 15.0
	p.initial_velocity_min = 6.0
	p.initial_velocity_max = 14.0
	p.gravity = Vector2(0, -2)
	p.color_initial_ramp = Fx.palette_ramp(["e0c2ff", "c58cf0", "fff1cf", "ffc6ec"])
	p.emitting = false
	return p


# --- sounds -----------------------------------------------------------------------

static func _ensure_sounds() -> void:
	if Audio.has_sfx("munch"):
		return
	Audio.register("munch", Audio._join([Audio._noise(0.05, 0.3, 3, false), Audio._delay(Audio._noise(0.06, 0.26, 4, false), 0.09)]))
	Audio.register("growl", Audio._sweep("square", 0.55, 82.0, 64.0, 0.16, 11.0))
	Audio.register("trip", Audio._join([Audio._sweep("triangle", 1.4, 180.0, 1400.0, 0.26, 6.0), Audio._sweep("square", 1.2, 90.0, 700.0, 0.06, 9.0)]))
	Audio.register("crickets", _crickets())


## A seamless loop of crickets: little bursts of high chirps at irregular times.
static func _crickets() -> AudioStreamWAV:
	var sr := Audio.SR
	var n := sr * 3
	var pcm := PackedFloat32Array()
	pcm.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	for k in 9:
		var at := rng.randi_range(0, n - sr / 2)
		var f := rng.randf_range(4200.0, 5200.0)
		for c in rng.randi_range(2, 4):
			var start := at + c * int(sr * 0.06)
			for i in int(sr * 0.03):
				var j := start + i
				if j >= n:
					break
				var env := sin(PI * i / (sr * 0.03))
				pcm[j] += (1.0 if fmod(j * f / sr, 1.0) < 0.5 else -1.0) * 0.05 * env
	var wav := Audio._to_wav(pcm)
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = n
	return wav
