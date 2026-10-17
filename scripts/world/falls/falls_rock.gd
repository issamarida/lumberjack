class_name FallsRock
extends StaticBody2D
## A shelf of rock jutting out of the cliff beside the falls: a mossy top you
## can stand on, a body made of the same boulders as the ridge pillars, an
## underside tapering back into the face, and a soft shadow on the cliff
## below. Rocks standing in the falls are dark and wet, with white water
## breaking over them instead of moss.
##
## One-way, like a branch: you can always hop up through one from below.
## Unlike a Ledge it has a bottom, so it suits a cliff.

const SIDE := 2      ## the body overhangs the walkable top by this much
const TOP := 5       ## room above the surface for moss, tufts and spray
const SHADOW := Vector2i(3, 6)

var width: int
var seed_id: int
## Standing in the falls: foam on top, water spilling off.
var wet := false
var _tex: Texture2D
var _depth := 10
var _t := 0.0


func _init(w := 40, s := 0) -> void:
	width = w
	seed_id = s
	collision_layer = 1
	collision_mask = 0


func _ready() -> void:
	add_child(Branch.make_collider(width))
	var f := FallsCliff.falls_at(position.y)
	wet = position.x + width * 0.3 < f.y and position.x + width * 0.7 > f.x
	_depth = clampi(6 + width / 5, 8, 15)
	_tex = FallsRock.bake(width, seed_id, wet)
	_t = seed_id * 0.37


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func is_solid() -> bool:
	return true


func surface() -> Rect2:
	return Rect2(global_position, Vector2(width, 6))


## A little grit skitters off the edge when someone lands.
func on_stood(player: Node2D, landed: bool) -> void:
	if landed:
		var x := clampf(player.global_position.x, global_position.x + 3, global_position.x + width - 3)
		Fx.burst(get_parent(), Vector2(x, global_position.y + 2), "dot", 3, 0.6, ["948c80", "c2b8a8", "6f8f2e"],
			{"dir": Vector2.DOWN, "spread": 40.0, "speed": Vector2(10, 30), "gravity": Vector2(0, 300)})


func _draw() -> void:
	draw_texture(_tex, Vector2(-SIDE, -TOP))
	# Water dripping off the underside (a lot more of it in the falls), each
	# drop from a new spot.
	var rate := 0.9 if wet else 0.45
	var h := _depth + int(_depth * 0.75)
	for i in (4 if wet else 1):
		var k := _t * rate + i * 0.618 + seed_id * 0.13
		var phase := fmod(k, 1.0)
		var lane := fposmod(sin((floorf(k) + i) * 91.7) * 4375.0, 1.0)
		var x := roundf(width * 0.2 + lane * width * 0.6)
		var y := roundf(h * 0.55 + phase * phase * 40.0)
		draw_rect(Rect2(x, y, 1, 2 if phase > 0.3 else 1), Color(0.86, 0.96, 1.0, 1.0 - phase))
	if wet:
		# White water breaking over the top.
		for i in 5:
			var x := roundf(fposmod(i * 7.3 + _t * (6.0 + i), float(width)))
			var up := roundf(absf(sin(_t * 5.0 + i * 1.7)) * 3.0)
			draw_rect(Rect2(x, -1 - up, 2, 1), Color(1, 1, 1, 0.9))


## The rock, its moss or foam, and its shadow on the cliff, baked into one
## texture. Origin of the picture is (-SIDE, -TOP) from the walkable top.
static func bake(w: int, s: int, in_falls: bool) -> ImageTexture:
	var rng := RandomNumberGenerator.new()
	rng.seed = s * 7331 + w
	var depth := clampi(6 + w / 5, 8, 15)
	var under := int(depth * 0.75)
	var iw := w + SIDE * 2
	var body_h := depth + under
	var img := Image.create_empty(iw + SHADOW.x, TOP + body_h + SHADOW.y + 1, false, Image.FORMAT_RGBA8)
	var rock := Ledge.rock_tile()
	var ox := rng.randi_range(0, 150)
	var oy := rng.randi_range(0, 150)
	# The silhouette: square shoulders, then the underside tucking back into
	# the cliff, a little lumpy.
	var spans: Array[Vector2i] = []
	var lump_l := 0
	var lump_r := 0
	for r in body_h:
		if r % 3 == 0:
			lump_l = rng.randi_range(0, 1)
			lump_r = rng.randi_range(0, 1)
		var k := 0.0 if r < depth * 0.7 else pow((r - depth * 0.7) / float(body_h - depth * 0.7), 1.5)
		var inset := int(k * iw * 0.3)
		var a := inset + (lump_l if r > 1 else (1 if r == 0 else 0))
		var b := iw - 1 - inset - (lump_r if r > 1 else (1 if r == 0 else 0))
		spans.append(Vector2i(a, b))
	# Shadow on the face behind, offset down and to the right, solid near
	# the rock and dithered away below it.
	var shade := Color(0.10, 0.08, 0.10, 0.38)
	for r in body_h:
		var sp := spans[r]
		for x in range(sp.x, sp.y + 1):
			var px := x + SHADOW.x
			var py := TOP + r + SHADOW.y
			if r < body_h - 3 or (px + py) % 2 == 0:
				img.set_pixel(px, py, shade)
	# The body: boulders, lit top-left, shaded underneath.
	for r in body_h:
		var sp := spans[r]
		for x in range(sp.x, sp.y + 1):
			var c := rock.get_pixel((x + ox) % Ledge.ROCK_TILE, (r + oy) % Ledge.ROCK_TILE)
			if r > depth * 0.6:
				c = c.darkened(0.22 + 0.25 * float(r - depth * 0.6) / body_h)
			if in_falls:
				c = c.darkened(0.15).lerp(Color("4a6b80"), 0.18)
			img.set_pixel(x, TOP + r, c)
		img.set_pixel(sp.x, TOP + r, Ledge.STONE_LIT if r < depth else Ledge.STONE_DK)
		img.set_pixel(sp.y, TOP + r, Ledge.STONE_DK)
		if r == body_h - 1 or (r < body_h - 1 and (spans[r + 1].x > sp.x or spans[r + 1].y < sp.y)):
			for x in range(sp.x, sp.y + 1):
				if r == body_h - 1 or x < spans[r + 1].x or x > spans[r + 1].y:
					img.set_pixel(x, TOP + r, Ledge.MORTAR)
	# A crack or two.
	for i in maxi(1, w / 30):
		var cx := rng.randi_range(4, iw - 5)
		var cy := rng.randi_range(3, depth)
		for k in rng.randi_range(3, depth):
			if cy + k < body_h and cx > spans[cy + k].x and cx < spans[cy + k].y:
				img.set_pixel(cx, TOP + cy + k, Ledge.STONE_DK)
			cx += rng.randi_range(-1, 1)
	if in_falls:
		_paint_wet_top(img, rng, iw)
	else:
		_paint_moss_top(img, rng, iw, depth)
	return ImageTexture.create_from_image(img)


static func _paint_moss_top(img: Image, rng: RandomNumberGenerator, iw: int, depth: int) -> void:
	var top := TOP
	for x in range(1, iw - 1):
		img.set_pixel(x, top, Ledge.GRASS[0])
		img.set_pixel(x, top + 1, Ledge.GRASS[2] if rng.randf() < 0.7 else Ledge.GRASS[1])
		var drip := rng.randi_range(0, 3) if rng.randf() < 0.45 else 0
		for k in drip:
			Branch.put(img, x, top + 2 + k, Ledge.GRASS[3])
		if rng.randf() < 0.3:
			var blade := rng.randi_range(1, 3)
			for k in blade:
				Branch.put(img, x, top - 1 - k, Ledge.GRASS[1] if k < blade - 1 else Ledge.GRASS[0])
		elif rng.randf() < 0.04:
			Branch.put(img, x, top - 1, Ledge.GRASS[3])
			Branch.put(img, x, top - 2, Ledge.FLOWERS[rng.randi() % Ledge.FLOWERS.size()])
	img.set_pixel(0, top + 1, Ledge.GRASS[2])
	img.set_pixel(iw - 1, top + 1, Ledge.GRASS[3])
	# Moss creeping over the shoulders.
	for side_x: int in [0, iw - 1]:
		for k in rng.randi_range(1, mini(depth - 2, 5)):
			Branch.put(img, side_x, top + 2 + k, Ledge.GRASS[3] if k % 2 == 0 else Ledge.GRASS[2])


static func _paint_wet_top(img: Image, rng: RandomNumberGenerator, iw: int) -> void:
	var top := TOP
	var sheen := Color("cfe9f5")
	for x in range(1, iw - 1):
		img.set_pixel(x, top, sheen if rng.randf() < 0.6 else Color.WHITE)
		img.set_pixel(x, top + 1, Color("7ea9bf") if rng.randf() < 0.5 else Color("5b7f93"))
		if rng.randf() < 0.25:
			Branch.put(img, x, top - 1, Color(1, 1, 1, 0.85))
	# Thin sheets of water spilling over the front.
	for i in maxi(1, iw / 9):
		var sx := rng.randi_range(2, iw - 3)
		for k in rng.randi_range(2, 5):
			Branch.put(img, sx, top + 2 + k, Color(0.85, 0.95, 1.0, 0.75))


## A knob of rock with a crack in it, where a snapping log is jammed into the
## cliff. Drawn in front of the log's end; `flip` for the right-hand end.
static func bake_wedge(flip: bool) -> ImageTexture:
	var rows := [
		"..KKK..",
		".KLLAK.",
		"KLAAaaK",
		"KLAaaaK",
		"KAaaaK.",
		"KAaaK..",
		"KAaK...",
		"KAaK...",
		"KAaK...",
		"KAaK...",
		"KAaK...",
		"KAaK...",
		"KAaaK..",
		"KAaaaK.",
		"KLAaaaK",
		".KAaaK.",
		"..KKK..",
	]
	if flip:
		rows = rows.map(func(r: String) -> String: return r.reverse())
	var pal := {"K": Ledge.MORTAR, "L": Ledge.STONE_LIT, "A": Color("948a7c"), "a": Color("766d62")}
	return Sprites.make(rows, pal)


## A mossy lip of rock with a tangle of driftwood caught on it: the river
## washes twigs over the edge here, one after another.
static func bake_drift(w: int, s: int) -> ImageTexture:
	var img := FallsPour.bake_lip(w, s).get_image()
	var rng := RandomNumberGenerator.new()
	rng.seed = s
	var stick := [Color("8a5a34"), Color("b77a43"), Color("5e3a22"), Color("9b8571")]
	for i in 5:
		var x := rng.randi_range(2, img.get_width() - 8)
		var y := rng.randi_range(0, 2)
		var length := rng.randi_range(4, 8)
		var c: Color = stick[rng.randi() % stick.size()]
		for k in length:
			Branch.put(img, x + k, y - (k / 3 if i % 2 == 0 else -k / 4), c)
	# Dry here: no water in the mouth, just shadow.
	img.fill_rect(Rect2i(5, 4, w, 2), Color("3a3028"))
	img.fill_rect(Rect2i(5, 6, w, 1), Color(0, 0, 0, 0))
	return ImageTexture.create_from_image(img)
