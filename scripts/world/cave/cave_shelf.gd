class_name CaveShelf
extends StaticBody2D
## A shelf of rock hanging off a column that comes down from the ceiling.
## One-way, like a branch: hop up through it from below, drop down with
## down + jump. Little stalactites drip from its jagged underside, and
## glow-worms live along its lip, like on any solid rock (see CaveLights).

const MARGIN := 6
const THICK := 9

var width: int
var seed_id: int
var _tex: Texture2D
var _stem: Texture2D
var _stem_h := 0
var _worms := PackedVector2Array()


func _init(w := 40, s := 0) -> void:
	width = w
	seed_id = s
	collision_layer = 1
	collision_mask = 0


func _ready() -> void:
	add_child(Branch.make_collider(width))
	_tex = _bake()
	# The column it hangs from rises off-screen into the ceiling.
	var top := (Level.current.bounds.position.y if Level.current else -90.0) - 10.0
	_stem_h = maxi(int(position.y - top), 0)
	if _stem_h > 0:
		_stem = CaveArt.pillar(maxi(10, width / 3), _stem_h, seed_id + 7, 1, 0)
	add_to_group("cave_footing")
	for p in CaveArt.worm_spots(width, seed_id):
		_worms.append(global_position + p)


func _draw() -> void:
	if _stem:
		# Behind the slab, a little in from its right end.
		var sw := _stem.get_width()
		draw_texture(_stem, Vector2(width - sw - 4, -_stem_h), Color(0.75, 0.75, 0.8))
	draw_texture(_tex, Vector2(-MARGIN, -4))


func is_solid() -> bool:
	return true


func surface() -> Rect2:
	return Rect2(global_position, Vector2(width, 6))


func worm_spots() -> PackedVector2Array:
	return _worms


func worm_span() -> Rect2:
	return Rect2(global_position + Vector2(-2, 0), Vector2(width + 4, 4))


func _bake() -> ImageTexture:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_id * 4421 + width
	var iw := width + MARGIN * 2
	var img := Image.create_empty(iw, THICK + 14, false, Image.FORMAT_RGBA8)
	var tile := CaveArt.rock_tile()
	var top := 4
	for x in range(MARGIN - 2, iw - MARGIN + 2):
		# Thick in the middle, tapering to jagged ends.
		var from_end := mini(x - (MARGIN - 2), iw - MARGIN + 1 - x)
		var depth := mini(THICK, 3 + from_end / 2) + rng.randi_range(-1, 1)
		for k in depth:
			img.set_pixel(x, top + k, tile.get_pixel(posmod(x * 3 + seed_id, tile.get_width()), k + 40))
		Branch.put(img, x, top + depth, CaveArt.SLATE[0])
		if rng.randf() < 0.18 and from_end > 3:
			# A stalactite dripping from the underside.
			var sl := rng.randi_range(2, 6)
			for k in sl:
				Branch.put(img, x, top + depth + k, CaveArt.SLATE[3] if k < sl - 1 else CaveArt.RIM)
	img.fill_rect(Rect2i(MARGIN - 2, top, width + 4, 1), CaveArt.RIM)
	for x in range(MARGIN - 2, iw - MARGIN + 2):
		if rng.randf() < 0.35:
			img.set_pixel(x, top, CaveArt.RIM_HI)
		img.set_pixel(x, top + 1, CaveArt.SLATE[4])
	# A splinter of crystal at one end.
	var cx := MARGIN + rng.randi_range(2, maxi(3, width - 4))
	for k in 3:
		Branch.put(img, cx, top - 1 - k, CaveArt.CRYSTAL[3] if k == 2 else CaveArt.CRYSTAL[2])
	return ImageTexture.create_from_image(img)
