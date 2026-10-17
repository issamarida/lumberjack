class_name DreamMoss
## Moss, the size of a small moon, curled up fast asleep in the dream sky.
## Drawn here in hard pixels, in his own grey-tabby colours lit by the
## dream's lavender glow; the backdrop shows him at exactly 2x and slides
## between four frames: breathing in, breathing out, an ear twitch and a
## flick of the tail.

const W := 56
const H := 32
const FRAMES := 4

const FUR := Color("5c5b72")
const FUR_LIT := Color("7c7b96")
const FUR_DK := Color("45445a")
const STRIPE := Color("38374b")
const BELLY := Color("a19fbc")
const PINK := Color("e8919a")
const INK := Color("1e1428")
const RIM := Color("c9c2f4")
const WHISKER := Color("e6e2ff")

enum Part { NONE, BODY, HEAD, EAR, INNER, TAIL, PAW }

static var _atlas: Texture2D


## All four frames side by side (W x H each).
static func atlas() -> Texture2D:
	if _atlas == null:
		var img := Image.create_empty(W * FRAMES, H, false, Image.FORMAT_RGBA8)
		for f in FRAMES:
			img.blit_rect(_frame(f), Rect2i(0, 0, W, H), Vector2i(f * W, 0))
		_atlas = ImageTexture.create_from_image(img)
	return _atlas


## Which frame to show `t` seconds in: slow breaths, and now and then a
## twitch of the right ear or a flick of the tail.
static func frame_at(t: float) -> int:
	if fmod(t, 9.3) > 9.0:
		return 2
	if fmod(t + 4.0, 13.7) > 13.1:
		return 3
	return 0 if fmod(t, 3.2) < 1.6 else 1


static func _frame(f: int) -> Image:
	var parts := PackedByteArray()
	parts.resize(W * H)
	var breath := 0.7 if f == 1 else 0.0
	var tip := Vector2(52, 23) if f == 3 else Vector2(52.5, 26.5)
	var ear_r := Vector2(51.5, 8.5) if f == 2 else Vector2(49.5, 7)
	var tail := [Vector2(5, 24), Vector2(9, 28), Vector2(20, 29.2), Vector2(34, 29.2), Vector2(45, 28.6), Vector2(50, 27.8), tip]
	var body_c := Vector2(24.5, 21.5 + breath)
	var body_r := Vector2(21.0, 14.0 - breath)
	for y in H:
		for x in W:
			var p := Vector2(x + 0.5, y + 0.5)
			var part := Part.NONE
			if ((p - body_c) / body_r).length_squared() <= 1.0 and p.y < 28.5:
				part = Part.BODY
			if ((p - Vector2(11.5, 22.0)) / Vector2(8.5, 7.5)).length_squared() <= 1.0 and p.y < 28.5:
				part = Part.BODY
			if _near_line(p, tail, 1.8):
				part = Part.TAIL
			for paw: Vector2 in [Vector2(38.5, 27.6), Vector2(44.5, 27.8)]:
				if ((p - paw) / Vector2(3.2, 1.8)).length_squared() <= 1.0:
					part = Part.PAW
			if ((p - Vector2(43.5, 20.0)) / Vector2(8.8, 7.4)).length_squared() <= 1.0:
				part = Part.HEAD
			if _in_tri(p, Vector2(35.8, 15.6), Vector2(41.8, 13.4), Vector2(37.2, 7.0)):
				part = Part.INNER if _in_tri(p, Vector2(37.4, 14.4), Vector2(40.4, 13.4), Vector2(37.8, 9.6)) else Part.EAR
			if _in_tri(p, Vector2(45.2, 13.4), Vector2(51.2, 15.6), ear_r):
				var inner_apex := ear_r.lerp(Vector2(48.2, 14.5), 0.38)
				part = Part.INNER if _in_tri(p, Vector2(46.6, 13.7), Vector2(49.6, 14.6), inner_apex) else Part.EAR
			parts[y * W + x] = part
	var img := Image.create_empty(W, H, false, Image.FORMAT_RGBA8)
	for y in H:
		for x in W:
			var part := parts[y * W + x]
			if part == Part.NONE:
				continue
			var c := FUR
			var p := Vector2(x + 0.5, y + 0.5)
			match part:
				Part.BODY:
					var d := (p - body_c) / body_r
					var r := d.length()
					var ang := atan2(d.y, d.x)
					if y > 25:
						c = FUR_DK
					elif ang < -1.2 and ang > -2.9 and r > 0.55:
						c = FUR_LIT
					# Tabby stripes running down from the spine.
					if r > 0.6 and ang < 0.2 and ang > -3.0 and fposmod(ang * 6.5, 2.0) < 0.62:
						c = STRIPE
					# The haunch, tucked under: a darker crease in front of it.
					var hx := ((p - Vector2(11.5, 22.0)) / Vector2(8.5, 7.5)).length()
					if hx > 0.86 and hx < 1.04 and p.x > 14.0 and p.y > 17.0:
						c = FUR_DK
				Part.HEAD:
					if y >= 21 and absf(x - 44.0) < 4.5:
						c = BELLY
					elif y < 17 and y > 13 and (x == 41 or x == 43 or x == 45):
						c = STRIPE
					elif y > 24:
						c = FUR_DK
					elif x < 38:
						c = FUR_LIT
				Part.EAR:
					c = FUR_DK if x > 44 else FUR
				Part.INNER:
					c = PINK
				Part.TAIL:
					var near_tip := p.distance_to(tip) < 3.2
					c = FUR_LIT if near_tip else (STRIPE if x % 7 == 3 else FUR)
				Part.PAW:
					c = BELLY
			# Moonlight along his upper edges.
			if part != Part.INNER and part != Part.PAW and y > 0 and parts[(y - 1) * W + x] == Part.NONE:
				c = RIM if part != Part.TAIL else FUR_LIT
			img.set_pixel(x, y, c)
	# Fast asleep: closed eyes, a pink nose, a tiny mouth and whiskers.
	for e: Vector2i in [Vector2i(39, 19), Vector2i(46, 19)]:
		img.set_pixel(e.x, e.y, INK)
		img.set_pixel(e.x + 1, e.y + 1, INK)
		img.set_pixel(e.x + 2, e.y + 1, INK)
		img.set_pixel(e.x + 3, e.y, INK)
	img.set_pixel(44, 22, PINK)
	img.set_pixel(45, 22, PINK)
	img.set_pixel(44, 23, INK)
	img.set_pixel(45, 23, INK)
	img.set_pixel(43, 24, INK)
	img.set_pixel(46, 24, INK)
	for w: Array in [[Vector2i(52, 21), Vector2i(1, 0)], [Vector2i(52, 23), Vector2i(1, 1)], [Vector2i(35, 22), Vector2i(-1, 0)]]:
		var at: Vector2i = w[0]
		var dir: Vector2i = w[1]
		for k in 4:
			var q := at + Vector2i(dir.x * k, (dir.y * k) / 2)
			if q.x >= 0 and q.x < W and q.y < H and parts[q.y * W + q.x] in [Part.NONE, Part.HEAD]:
				img.set_pixel(q.x, q.y, Color(WHISKER, 0.85 if k < 2 else 0.6))
	# Ink all round, so he reads against any sky.
	var out := img.duplicate()
	for y in H:
		for x in W:
			if parts[y * W + x] != Part.NONE:
				continue
			for o: Vector2i in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
				var nx := x + o.x
				var ny := y + o.y
				if nx >= 0 and ny >= 0 and nx < W and ny < H and parts[ny * W + nx] != Part.NONE:
					out.set_pixel(x, y, INK)
					break
	return out


static func _near_line(p: Vector2, pts: Array, r: float) -> bool:
	for i in pts.size() - 1:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var ab := b - a
		var t := clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
		if p.distance_to(a + ab * t) <= r:
			return true
	return false


static func _in_tri(p: Vector2, a: Vector2, b: Vector2, c: Vector2) -> bool:
	var d1 := (p - b).cross(a - b)
	var d2 := (p - c).cross(b - c)
	var d3 := (p - a).cross(c - a)
	var neg := d1 < 0.0 or d2 < 0.0 or d3 < 0.0
	var pos := d1 > 0.0 or d2 > 0.0 or d3 > 0.0
	return not (neg and pos)
