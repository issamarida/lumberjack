class_name StormGround
extends Ledge
## The old path through the smashed forest: the same earth-and-stone pillars
## as everywhere else, but storm-soaked. The grass is beaten flat and dark,
## the flowers are gone, and the top is churned to mud with puddles, torn
## leaves, splinters and snapped twigs strewn over it. Rain rings bloom in
## the puddles. Past the treeline the meadow is only wet, and
## catches the dawn.
##
## `meadow_from` (local x) is where the treeline is, if it falls on this
## pillar: from there on the ground is meadow.

const MOSS := [Color("67733f"), Color("55623a"), Color("435030"), Color("343f27")]
const MUD := Color("3f2f2a")
const MUD_DK := Color("2b2021")
const PUDDLE := Color("5c6688")
const PUDDLE_HI := Color("a9b4d6")
const LEAVES := [Color("a0522d"), Color("c8702f"), Color("7a4a2a"), Color("8f6a2a")]
const SPLINTER := [Color("e8c99a"), Color("c9a27a")]

var meadow_from := INF
var _puddles: Array[Vector2] = []


func _init(w := 100, s := 0, meadow_x := INF) -> void:
	super(w, s)
	meadow_from = meadow_x


func _ready() -> void:
	super()
	_tex = StormGround.weather(_tex, seed_id, width, meadow_from, _puddles)


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	super()
	# Rain-dark stone: the rock below the soil sinks into the night.
	draw_rect(Rect2(-LIP + 1, 14, width + LIP * 2 - 2, _h - 14), Color(0.06, 0.05, 0.1, 0.38 if meadow_from > 0.0 else 0.1))
	# Rain rings in the puddles: a pixel splash, then a ring spreading out.
	for i in _puddles.size():
		var phase := fmod(_t * 1.3 + i * 0.61, 1.0)
		var p := _puddles[i] + Vector2(-LIP, -TUFT)
		if phase < 0.12:
			draw_rect(Rect2(p + Vector2(0, -1), Vector2.ONE), PUDDLE_HI)
		elif phase < 0.3:
			draw_rect(Rect2(p + Vector2(-1, 0), Vector2.ONE), PUDDLE_HI)
			draw_rect(Rect2(p + Vector2(1, 0), Vector2.ONE), PUDDLE_HI)
		elif phase < 0.45:
			draw_rect(Rect2(p + Vector2(-2, 0), Vector2.ONE), Color(PUDDLE_HI, 0.6))
			draw_rect(Rect2(p + Vector2(2, 0), Vector2.ONE), Color(PUDDLE_HI, 0.6))


## Soaks a freshly baked pillar: only the top rows change (cheap), the stone
## below takes the night from the world tint.
static func weather(tex: Texture2D, s: int, w: int, meadow_from: float, puddles: Array[Vector2]) -> ImageTexture:
	var img := tex.get_image()
	var rng := RandomNumberGenerator.new()
	rng.seed = s * 4409 + w
	var iw := img.get_width()
	var top := TUFT
	# Image column where the meadow begins.
	var mx := int(clampf(meadow_from + LIP, 0.0, iw))
	# Beat the grass flat and dark; the flowers and toadstools are gone.
	for y in mini(top + 16, img.get_height()):
		for x in iw:
			var c := img.get_pixel(x, y)
			if c.a == 0.0:
				continue
			var meadow := x >= mx
			var green := c.g > c.r and c.g > c.b
			var bright := c.s > 0.45 and not green
			if green:
				var l := c.get_luminance()
				var k := 0 if l > 0.62 else (1 if l > 0.5 else (2 if l > 0.4 else 3))
				img.set_pixel(x, y, MOSS[k] if not meadow else (MOSS[k] as Color).lightened(0.12))
			elif bright and y < top + 3:
				if y < top:
					img.set_pixel(x, y, Color.TRANSPARENT)
				else:
					img.set_pixel(x, y, MOSS[2])
			elif y < top:
				# Anything else poking up (a toadstool's stalk): gone.
				img.set_pixel(x, y, Color.TRANSPARENT)
	if mx < iw:
		# Dew on the grass tips, and a few small flowers waking up.
		var mw := iw - mx
		for i in mw / 6:
			Branch.put(img, rng.randi_range(mx, iw - LIP - 1), top - 1, Color("cfe0a0"))
		for i in mw / 24:
			var fx := rng.randi_range(mx + 2, maxi(mx + 2, iw - LIP - 3))
			Branch.put(img, fx, top - 1, MOSS[1])
			Branch.put(img, fx, top - 2, Color("fff1cf") if i % 2 else Color("f6c13d"))
	if mx <= LIP:
		return ImageTexture.create_from_image(img)
	iw = mx + LIP
	# Churned mud along the path, darker in the ruts.
	var x := rng.randi_range(LIP, LIP + 10)
	while x < iw - LIP - 4:
		var span := rng.randi_range(5, 16)
		for k in span:
			if x + k >= iw - LIP:
				break
			img.set_pixel(x + k, top, MUD if (x + k) % 5 else MUD_DK)
			if rng.randf() < 0.5:
				img.set_pixel(x + k, top + 1, MUD_DK)
		x += span + rng.randi_range(8, 26)
	# Puddles catching the stormy sky.
	for i in maxi(1, w / 70):
		var px := rng.randi_range(LIP + 4, maxi(LIP + 5, iw - LIP - 16))
		var pw := rng.randi_range(6, 12)
		for k in pw:
			img.set_pixel(px + k, top, PUDDLE if k % 4 != 1 else PUDDLE_HI)
			img.set_pixel(px + k, top + 1, MUD_DK)
		puddles.append(Vector2(px + pw / 2, top))
	# Torn leaves, splinters and snapped twigs strewn over everything.
	for i in w / 5:
		var lx := rng.randi_range(LIP, iw - LIP - 1)
		Branch.put(img, lx, top - (1 if rng.randf() < 0.3 else 0), LEAVES[rng.randi() % LEAVES.size()])
	for i in w / 14:
		var sx := rng.randi_range(LIP + 1, iw - LIP - 3)
		var c: Color = SPLINTER[rng.randi() % 2]
		Branch.put(img, sx, top - 1, c)
		Branch.put(img, sx + 1, top - 1, c.darkened(0.25))
	for i in w / 30:
		var tx := rng.randi_range(LIP + 2, iw - LIP - 6)
		var dir := 1 if rng.randf() < 0.5 else -1
		for k in rng.randi_range(3, 5):
			Branch.put(img, tx + k * dir, top - 1 - k / 2, Color("5a3d2c"))
	return ImageTexture.create_from_image(img)
