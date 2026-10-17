class_name CaveRubble
extends BrittleBranch
## A cracked slab of slate on a teetering stack of loose slabs. It grinds
## when you land and drops into the dark half a second later (the crew's
## shared rules for crumbling footing, see BrittleBranch), so you have to
## know where you're jumping next before you land on it.
## Pale cracks across the top give it away whenever a crystal flashes.


func _init(w := 36, s := 0) -> void:
	super(w, s, "rubble")


func _ready() -> void:
	super()
	_tex = CaveRubble.bake(width, int(Ledge.depth() - position.y), seed_id)


## Laid out like the rubble it replaces (Ledge.LIP each side, Ledge.TUFT on top).
static func bake(w: int, h: int, s: int) -> ImageTexture:
	var rng := RandomNumberGenerator.new()
	rng.seed = s * 811 + w
	var lip := Ledge.LIP
	var top := Ledge.TUFT
	var iw := w + lip * 2
	var img := Image.create_empty(iw, h + top, false, Image.FORMAT_RGBA8)
	var tile := CaveArt.rock_tile()
	# The slab on top: lit rim, cracks running across it.
	for y in range(top, top + 6):
		for x in range(lip - 1, iw - lip + 1):
			img.set_pixel(x, y, tile.get_pixel((x + s) % tile.get_width(), y + 20))
	img.fill_rect(Rect2i(lip - 1, top, w + 2, 1), CaveArt.RIM)
	img.fill_rect(Rect2i(lip - 1, top + 5, w + 2, 1), CaveArt.SLATE[0])
	var cx := lip + rng.randi_range(2, 5)
	while cx < iw - lip - 3:
		var y := top
		var x := cx
		while y < top + 6:
			Branch.put(img, x, y, CaveArt.MORTAR)
			Branch.put(img, x + 1, y, CaveArt.RIM_HI)
			x += rng.randi_range(-1, 1)
			y += 1
		cx += rng.randi_range(6, 11)
	# Loose slabs stacked underneath, shifted this way and that, with dark
	# gaps between them.
	var y := top + 7
	while y < top + h:
		var sh := rng.randi_range(4, 8)
		var sw := rng.randi_range(int(w * 0.55), w)
		var sx := lip + (w - sw) / 2 + rng.randi_range(-w / 6, w / 6)
		for yy in range(y, mini(y + sh, top + h)):
			for xx in range(sx, sx + sw):
				Branch.put(img, xx, yy, tile.get_pixel(posmod(xx * 2 + s, tile.get_width()), yy % tile.get_height()))
		img.fill_rect(Rect2i(sx, y, sw, 1), CaveArt.SLATE[5])
		Branch.put(img, sx, y + 1, CaveArt.SLATE[4])
		img.fill_rect(Rect2i(sx + sw - 1, y, 1, sh), CaveArt.SLATE[0])
		if rng.randf() < 0.3:
			var gx := sx + rng.randi_range(1, maxi(1, sw - 3))
			Branch.put(img, gx, y - 1, CaveArt.CRYSTAL[2])
			Branch.put(img, gx, y - 2, CaveArt.CRYSTAL[3])
		y += sh + 1
	return ImageTexture.create_from_image(img)
