class_name Cottage
extends Node2D
## A house on the village square, belonging to whoever asks favour `task`.
## It starts the morning storm-torn: holes in the roof with the rafters
## showing, a pane knocked out, a shutter hanging, the chimney pot gone and
## no smoke. When that favour is done the roof is patched before your eyes
## (a few hammer taps, puffs of sawdust), the windows light up and smoke
## curls out of the chimney again. Origin is on the ground at the left end.
##
##   0 Maude's thatched cottage   1 Bram's workshop
##   2 Fenn's riverside hut       3 Nell's bakery

## Per house: image size, the chimney (x, top) and the holes in its roof
## [centre x, top, w, h] (measured from the image's top-left).
const LOOKS := [
	{"size": Vector2i(124, 96), "chimney": Vector2i(92, 6), "holes": [[38, 24, 14, 9], [80, 38, 10, 7]], "windows": [[22, 62], [88, 62]]},
	{"size": Vector2i(134, 92), "chimney": Vector2i(110, 4), "holes": [[30, 22, 16, 9], [100, 36, 12, 7]], "windows": [[96, 60]]},
	{"size": Vector2i(118, 88), "chimney": Vector2i(18, 4), "holes": [[70, 24, 14, 8]], "windows": [[30, 56], [78, 56]]},
	{"size": Vector2i(124, 100), "chimney": Vector2i(96, 2), "holes": [[34, 30, 12, 8], [72, 26, 16, 9]], "windows": [[22, 64]]},
]

var task := 0
var tasks: VillageTasks
var _torn: Texture2D
var _mended: Texture2D
var _is_mended := false
var _smoke: CPUParticles2D
var _glows: Array[Sprite2D] = []
var _t := 0.0


func _init(task_index := 0, village: VillageTasks = null) -> void:
	task = task_index
	tasks = village
	z_index = -3


func _ready() -> void:
	_torn = _bake(true)
	_mended = _bake(false)
	var look: Dictionary = LOOKS[task]
	var size: Vector2i = look["size"]
	var ch: Vector2i = look["chimney"]
	_smoke = _make_smoke()
	_smoke.position = Vector2(ch.x + 4, ch.y - size.y - 3)
	add_child(_smoke)
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	for w: Array in look["windows"]:
		var g := Sprite2D.new()
		g.texture = Sprites.glow(12, Color("ffc864"))
		g.material = mat
		g.position = Vector2(int(w[0]) + 5, int(w[1]) - size.y + 5)
		g.visible = false
		add_child(g)
		_glows.append(g)
	_t = task * 1.7
	if tasks:
		tasks.changed.connect(func(t: int, s: int) -> void:
			if t == task and s == VillageTasks.DONE:
				_mend())
		_set_mended(tasks.state[task] == VillageTasks.DONE)


func _set_mended(on: bool) -> void:
	_is_mended = on
	_smoke.emitting = on and Settings.leaves
	for g in _glows:
		g.visible = on
	queue_redraw()


## Hammer taps and sawdust over each hole, then the fresh roof, light in the
## windows and smoke in the chimney.
func _mend() -> void:
	var look: Dictionary = LOOKS[task]
	var size: Vector2i = look["size"]
	var tw := create_tween()
	for hole: Array in look["holes"]:
		var at := Vector2(int(hole[0]), int(hole[1]) + int(hole[3]) / 2 - size.y)
		for k in 3:
			tw.tween_callback(func() -> void:
				Audio.play("hammer", -6.0, 0.12)
				Fx.burst(self, at + Vector2(randf_range(-4, 4), 0), "dot", 5, 0.6, ["f2d39b", "d9a36a", "fff1cf"], {"spread": 60.0, "speed": Vector2(15, 40), "gravity": Vector2(0, 160)}))
			tw.tween_interval(0.16)
	tw.tween_callback(func() -> void:
		Fx.puff(self, Vector2(size.x / 2.0, -size.y * 0.6), 10)
		_set_mended(true))


func _process(delta: float) -> void:
	if not _is_mended:
		return
	_t += delta
	for i in _glows.size():
		_glows[i].modulate.a = 0.7 + roundf(sin(_t * 6.0 + i) + sin(_t * 17.0 + i * 2.0) * 0.5) * 0.1


func _draw() -> void:
	var tex := _mended if _is_mended else _torn
	draw_texture(tex, Vector2(0, -tex.get_height()))


func _make_smoke() -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.texture = Sprites.tex("puff")
	p.amount = 14
	p.lifetime = 3.6
	p.preprocess = 3.6
	p.local_coords = false
	p.direction = Vector2(0.25, -1)
	p.spread = 12.0
	p.initial_velocity_min = 7.0
	p.initial_velocity_max = 12.0
	p.gravity = Vector2(5, -2)
	p.scale_amount_min = 1.0
	p.scale_amount_max = 2.0
	p.color_initial_ramp = Fx.palette_ramp(["e8e2d6", "d4cdc0", "f4efe6"])
	var fade := Gradient.new()
	fade.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	fade.offsets = PackedFloat32Array([0.0, 0.4, 0.7, 0.88])
	fade.colors = PackedColorArray([Color(1, 1, 1, 0.85), Color(1, 1, 1, 0.6), Color(1, 1, 1, 0.35), Color(1, 1, 1, 0.15)])
	p.color_ramp = fade
	p.emitting = false
	return p


# --- baking -------------------------------------------------------------------

func _bake(torn: bool) -> ImageTexture:
	var look: Dictionary = LOOKS[task]
	var size: Vector2i = look["size"]
	var img := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4410 + task * 17
	var w := size.x
	var h := size.y
	var ch: Vector2i = look["chimney"]
	match task:
		0:
			VillagePaint.chimney(img, ch.x, ch.y, 40, 9, torn)
			VillagePaint.timbered_wall(img, rng, 8, w - 8, h - 46, h, 0.6 if torn else 0.0)
			VillagePaint.roof(img, rng, 2, w - 2, 16, h - 42, "thatch", VillagePaint.THATCH_WET if torn else VillagePaint.THATCH)
			VillagePaint.door(img, 52, h - 22, 12, 22, Color("6a8a5a"))
			# A flower box (drowned, then perked up).
			VillagePaint.rect(img, 84, h - 22, 16, 3, Color("8a5a34"))
			for k in 6:
				VillagePaint.put(img, 85 + k * 2 + (k % 2), h - 23 - (0 if torn else k % 2), Color("8fae3c") if torn else [Color("e8534a"), Color("ffe36a"), Color("c58cf0")][k % 3])
		1:
			VillagePaint.chimney(img, ch.x, ch.y, 34, 7, torn)
			VillagePaint.board_wall(img, 6, w - 6, h - 48, h, VillagePaint.BOARD)
			VillagePaint.roof(img, rng, 0, w, 14, h - 44, "shingle", VillagePaint.SHINGLE)
			# The big doors stand open on the workshop: bench, saw and tools.
			VillagePaint.rect(img, 37, h - 33, 42, 33, VillagePaint.INK)
			VillagePaint.rect(img, 38, h - 32, 40, 32, Color("2e2219"))
			VillagePaint.rect(img, 42, h - 14, 32, 3, Color("8a6240"))
			VillagePaint.rect(img, 44, h - 11, 2, 11, Color("5e3a22"))
			VillagePaint.rect(img, 70, h - 11, 2, 11, Color("5e3a22"))
			for k in 4:
				VillagePaint.rect(img, 46 + k * 7, h - 28, 1, 8, Color("8b8fa3"))
				VillagePaint.rect(img, 45 + k * 7, h - 28, 3, 2, Color("74471f"))
			VillagePaint.rect(img, 30, h - 32, 6, 32, Color("7a5c42"))
			VillagePaint.rect(img, 80, h - 32, 6, 32, Color("7a5c42"))
			# A sign: a saw.
			VillagePaint.rect(img, 44, h - 44, 28, 8, Color("d9a36a"))
			VillagePaint.rect(img, 46, h - 41, 18, 2, Color("e3e4ea"))
			VillagePaint.rect(img, 64, h - 42, 4, 4, Color("74471f"))
		2:
			VillagePaint.chimney(img, ch.x, ch.y, 34, 8, torn)
			VillagePaint.stone_wall(img, rng, 6, w - 6, h - 16, h)
			VillagePaint.board_wall(img, 6, w - 6, h - 44, h - 16, VillagePaint.BOARD_BLUE)
			VillagePaint.roof(img, rng, 0, w, 16, h - 40, "slate", VillagePaint.SLATE)
			VillagePaint.door(img, 54, h - 24, 12, 22, Color("8a6a4e"))
			# A net hung up to dry, and an oar.
			for y in range(h - 40, h - 20, 3):
				for x in range(96, 110, 3):
					VillagePaint.put(img, x + (y / 3) % 2, y, Color("c9b896"))
			for k in 30:
				VillagePaint.put(img, 14 + k / 6, h - 4 - k, Color("a8703a"))
		3:
			VillagePaint.chimney(img, ch.x, ch.y, 44, 12, torn)
			VillagePaint.stone_wall(img, rng, 6, w - 6, h - 50, h)
			VillagePaint.roof(img, rng, 0, w, 20, h - 46, "thatch", VillagePaint.THATCH_WET if torn else VillagePaint.THATCH)
			VillagePaint.door(img, 58, h - 24, 14, 24, Color("a0583e"))
			# The bread oven's mouth, cold or glowing.
			VillagePaint.rect(img, 88, h - 18, 18, 14, VillagePaint.INK)
			VillagePaint.rect(img, 89, h - 17, 16, 13, Color("2e2219") if torn else Color("e8783a"))
			if not torn:
				VillagePaint.rect(img, 92, h - 12, 10, 6, Color("ffd76a"))
			VillagePaint.rect(img, 86, h - 20, 22, 2, Color("8a8174"))
			# A sign on a bracket: a golden loaf.
			VillagePaint.rect(img, 40, h - 46, 14, 1, VillagePaint.INK)
			VillagePaint.rect(img, 42, h - 45, 10, 7, Color("d9a36a"))
			VillagePaint.rect(img, 44, h - 43, 6, 3, Color("a8703a"))
	for win: Array in look["windows"]:
		var broken: bool = torn and win == (look["windows"] as Array)[-1]
		VillagePaint.window(img, int(win[0]), int(win[1]), 10, 9, "broken" if broken else ("dark" if torn else "lit"), Color("5d7fb0") if task != 1 else Color("7a5c42"))
	var roof_kind := "thatch" if task == 0 or task == 3 else "shingle"
	for hole: Array in look["holes"]:
		if torn:
			VillagePaint.roof_hole(img, rng, int(hole[0]), int(hole[1]), int(hole[2]), int(hole[3]))
		else:
			VillagePaint.roof_patch(img, rng, int(hole[0]), int(hole[1]), int(hole[2]), int(hole[3]), roof_kind)
	if not torn:
		_delivered(img, w, h)
	return ImageTexture.create_from_image(img)


## What the crew brought, set out by the door once the favour is done.
func _delivered(img: Image, w: int, h: int) -> void:
	match task:
		1:
			# The three willow logs, stacked by the workshop.
			for l: Array in [[w - 22, h - 6], [w - 12, h - 6], [w - 17, h - 11]]:
				VillagePaint.rect(img, l[0], l[1], 9, 6, VillagePaint.INK)
				VillagePaint.rect(img, l[0] + 1, l[1] + 1, 7, 4, Color("e8c890"))
				VillagePaint.rect(img, l[0] + 3, l[1] + 2, 3, 2, Color("b07e52"))
				VillagePaint.put(img, l[0] + 4, l[1] + 2, Color("8a6240"))
		3:
			# Baskets of the saved stores: loaves and apples.
			for b: Array in [[20, h - 8, Color("d9a36a")], [32, h - 8, Color("d8463a")]]:
				var bx: int = b[0]
				VillagePaint.rect(img, bx, b[1], 10, 8, VillagePaint.INK)
				VillagePaint.rect(img, bx + 1, b[1] + 2, 8, 5, Color("a8703a"))
				for k in 3:
					VillagePaint.rect(img, bx + 1 + k * 3, b[1], 3, 3, b[2])
					VillagePaint.put(img, bx + 1 + k * 3, b[1], (b[2] as Color).lightened(0.3))
				VillagePaint.rect(img, bx + 1, b[1] + 4, 8, 1, Color("8a5a34"))
