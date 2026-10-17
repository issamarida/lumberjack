class_name DreamPad
extends SpringLeaf
## A glowing violet bounce mushroom from the trip. It is SpringLeaf's
## "dream" mushroom (same hitbox, same squash, the higher dream launch);
## only its stalk is cut to `stalk` px so it can grow out of an island
## instead of rising from the depths. A soft glow sits under its cap, and
## its spots light up on every beat, like everything else here.

var stalk := 40
var _base: Texture2D
var _lit: Texture2D
var _glow: Sprite2D
var _was_lit := false


func _init(w := 26, stalk_px := 40) -> void:
	super(w, "dream")
	stalk = stalk_px


func _ready() -> void:
	super()
	var img := _tex.get_image()
	var cut := img.get_region(Rect2i(0, 0, img.get_width(), mini(stalk, img.get_height())))
	# Let the stalk fade into the ground it grows from, in dither steps.
	for y in mini(8, cut.get_height()):
		var row := cut.get_height() - 1 - y
		for x in cut.get_width():
			if Sprites.bayer(x, row) > y / 8.0:
				cut.set_pixel(x, row, Color.TRANSPARENT)
	_base = ImageTexture.create_from_image(cut)
	var spot := Color("9fe8ff")
	var lit := cut.duplicate()
	for y in mini(12, lit.get_height()):
		for x in lit.get_width():
			if lit.get_pixel(x, y).is_equal_approx(spot):
				lit.set_pixel(x, y, Color.WHITE)
				Branch.put(lit, x, y - 1, Color("c8f8ff"))
	_lit = ImageTexture.create_from_image(lit)
	_tex = _base
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow = Sprite2D.new()
	_glow.texture = Sprites.glow(20, Color("c8a8ff"))
	_glow.material = mat
	_glow.position = Vector2(width / 2.0, 3)
	_glow.show_behind_parent = true
	add_child(_glow)


func _process(delta: float) -> void:
	super(delta)
	var level := Level.current
	if level == null:
		return
	var beats := level.clock / RhythmPlatform.beat(LevelDream.BPM)
	var lit := beats - floorf(beats) < 0.2
	if lit != _was_lit:
		_was_lit = lit
		_tex = _lit if lit else _base
		_glow.modulate.a = 1.0 if lit else 0.65
		queue_redraw()
