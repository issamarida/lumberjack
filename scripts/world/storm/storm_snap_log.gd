class_name StormSnapLog
extends BrittleBranch
## A snapping log as the storm leaves it: the same timing and rules as any
## snapping log (holds 0.42 s, shakes and creaks, snaps at 0.84 s, back 3 s
## later, the first landing starts it for the whole crew), but cracked so
## plainly you can read it in the dark. A split gapes open from the top,
## pale heartwood on its walls and splinters bristling out of it, and the far
## half already sags. Safe logs are whole.


func _init(w := 48, s := 0) -> void:
	super(w, s, "log")


func _ready() -> void:
	super()
	_tex = StormSnapLog.bake(width, seed_id)


static func bake(w: int, s: int) -> ImageTexture:
	var rng := RandomNumberGenerator.new()
	rng.seed = s * 3313 + w
	var m := Branch.MARGIN
	var img := Image.create_empty(w + m * 2, 10 + m * 2, false, Image.FORMAT_RGBA8)
	var bark := Color("62443a")
	var bark_hi := Color("8a6650")
	var bark_dk := Color("3a2722")
	var ink := Color("231818")
	var inner := Color("f2dcae")
	var inner_dk := Color("c49a64")
	var cx := w / 2 + rng.randi_range(-w / 8, w / 8)
	for x in w:
		# The far half has dropped a pixel: it is already giving way.
		var sag := 1 if x > cx + 1 else 0
		var y0 := m + sag
		img.fill_rect(Rect2i(m + x, y0, 1, 8), bark)
		img.set_pixel(m + x, y0, bark_hi)
		img.set_pixel(m + x, y0 + 7, bark_dk)
		if rng.randf() < 0.3:
			img.set_pixel(m + x, y0 + rng.randi_range(2, 5), bark_dk)
	# Cut ends with growth rings.
	for end: int in [0, w - 2]:
		var sag := 1 if end > cx else 0
		img.fill_rect(Rect2i(m + end, m + 1 + sag, 2, 6), Color("c9a27a"))
		img.set_pixel(m + end, m + 3 + sag, Color("8a6240"))
		img.set_pixel(m + end + 1, m + 4 + sag, Color("8a6240"))
	# The split: a wedge open at the top, pale wood on both walls, dark at
	# its heart, narrowing to a hairline at the bottom.
	for y in 8:
		var half := 2 - y / 3
		for x in range(-half - 1, half + 2):
			var c := ink
			if x == -half - 1:
				c = inner if y < 5 else inner_dk
			elif x == half + 1:
				c = inner_dk if y < 4 else inner
			Branch.put(img, m + cx + x, m + y + (1 if x > 0 else 0), c)
	# Splinters bristling out of the break, and hairline cracks running off.
	for k in 3:
		var sx := cx - 2 + k * 2
		var tall := rng.randi_range(2, 4)
		for t in tall:
			Branch.put(img, m + sx, m - 1 - t + (1 if sx > cx else 0), inner if t < tall - 1 else inner_dk)
	for side: int in [-1, 1]:
		var x := cx + side * 4
		var y := m + 2
		for k in rng.randi_range(3, 6):
			Branch.put(img, m + x, y + (1 if side > 0 else 0), ink)
			x += side
			y += 1 if k % 2 == 0 else 0
	# A little moss on the near half.
	for i in w / 14:
		Branch.put(img, m + rng.randi_range(2, maxi(3, cx - 4)), m - 1, Color("5d7f2a"))
	return ImageTexture.create_from_image(img)
