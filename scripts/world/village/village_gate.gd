class_name VillageGate
extends StaticBody2D
## The north gate: two heavy plank doors in a palisade of sharpened logs,
## barred with a beam since the water rose. It blocks the road until the
## elder lifts the bar (every machine at once, VillageTasks.gate_opened);
## then the doors swing back on the road north, and the first lumberjack
## through ends the level for the crew. A lumberjack in developer flying
## (V) can fly straight through the barred gate to skip the favours. Origin
## is on the ground at the gate's centre.

signal reached

const HALF := 14
const H := 46
const LOG := Color("7a5236")
const LOG_LIT := Color("a8784a")
const LOG_DK := Color("4a3022")
const DOOR := Color("8a6240")
const DOOR_DK := Color("5e3d24")
const IRON := Color("4a4a52")

var tasks: VillageTasks
var _col: CollisionShape2D
var _open := 0.0
var _opening := false
var _gone := false
var _tex: Texture2D


func _init(village: VillageTasks = null) -> void:
	tasks = village
	collision_layer = 1
	collision_mask = 0
	z_index = -2


func _ready() -> void:
	var shape := RectangleShape2D.new()
	shape.size = Vector2(HALF * 2, 300)
	_col = CollisionShape2D.new()
	_col.shape = shape
	_col.position = Vector2(0, -150)
	add_child(_col)
	_tex = _bake_palisade()
	if tasks:
		tasks.gate_opened.connect(_swing)
		if tasks.gate_open:
			_open = 1.0
			_col.disabled = true


func _swing() -> void:
	if _opening:
		return
	_opening = true
	Audio.play("creak", 0.0)
	var tw := create_tween()
	tw.tween_interval(0.8)
	tw.tween_callback(func() -> void:
		Audio.play("thud", -2.0)
		Fx.puff(get_parent(), global_position + Vector2(0, -30), 8))
	tw.tween_property(self, "_open", 1.0, 1.2).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func() -> void:
		_col.set_deferred("disabled", true)
		Audio.play("home", -4.0)
		Fx.sparkle(get_parent(), global_position + Vector2(0, -24)))


func _physics_process(_delta: float) -> void:
	queue_redraw()
	if _gone:
		return
	var me := Lumberjack.local_player
	if me == null or me.bubbled or me.global_position.x <= global_position.x + HALF + 8.0:
		return
	if _open >= 1.0:
		_gone = true
		reached.emit()
	elif me.fly:
		# Developer flying (V) skips the favours: fly through the barred gate
		# and the crew is on the road north.
		_gone = true
		Fx.sparkle(get_parent(), me.global_position + Vector2(0, -8))
		Audio.play("home", -6.0)
		reached.emit()


func _draw() -> void:
	draw_texture(_tex, Vector2(-_tex.get_width() / 2.0, -_tex.get_height()))
	var me := Lumberjack.local_player
	if me and me.fly and _open < 1.0 and not _gone:
		PixelFont.draw_centered(self, "FLY THROUGH TO SKIP", 0.0, -H - 30, Color("9fe8ff"), 1, Color("2b1a17"))
	# The doorway: the road north beyond it once the doors part.
	var w := HALF * 2
	draw_rect(Rect2(-HALF, -H, w, H), Color("3a2c22"))
	if _open > 0.0:
		var gap := int(roundf(_open * HALF))
		draw_rect(Rect2(-gap, -H, gap * 2, H), Color("c8d4a0"))
		draw_rect(Rect2(-gap, -H + 26, gap * 2, H - 26), Color("8aa050"))
		draw_rect(Rect2(-gap, -8, gap * 2, 8), Color("b89a6a"))
	# Two doors, folding back toward the posts as they open.
	for side: int in [-1, 1]:
		var dw := int(roundf(HALF * (1.0 - _open * 0.75)))
		var x := -HALF if side < 0 else HALF - dw
		draw_rect(Rect2(x, -H, dw, H), DOOR)
		for k in range(0, dw, 4):
			draw_rect(Rect2(x + k, -H, 1, H), DOOR_DK)
		draw_rect(Rect2(x, -H + 8, dw, 2), IRON)
		draw_rect(Rect2(x, -12, dw, 2), IRON)
	# The bar, lifting away.
	if _open < 0.5:
		var lift := int(roundf(_open * 2.0 * 30.0))
		draw_rect(Rect2(-HALF - 4, -28 - lift, w + 8, 4), LOG_DK)
		draw_rect(Rect2(-HALF - 4, -28 - lift, w + 8, 1), LOG_LIT)
		draw_rect(Rect2(-HALF - 6, -27 - lift, 2, 2), IRON)
		draw_rect(Rect2(HALF + 4, -27 - lift, 2, 2), IRON)


## The palisade either side of the gate, and the beam over it.
func _bake_palisade() -> ImageTexture:
	var w := 96
	var h := 66
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 909
	var cx := w / 2
	var x := 0
	while x < w:
		var lw := rng.randi_range(5, 7)
		if absi(x + lw / 2 - cx) > HALF + 3:
			var lh := rng.randi_range(40, 50)
			var top := h - lh
			VillagePaint.rect(img, x, top + 3, lw - 1, lh - 3, LOG)
			VillagePaint.rect(img, x, top + 3, 1, lh - 3, LOG_LIT)
			VillagePaint.rect(img, x + lw - 2, top + 3, 1, lh - 3, LOG_DK)
			# A sharpened point.
			for k in 3:
				VillagePaint.rect(img, x + k, top + 3 - k, lw - 1 - k * 2, 1, LOG_LIT if k == 2 else LOG)
			VillagePaint.rect(img, x, h - 30, lw - 1, 2, Color("5a4232"))
		x += lw
	# The gate posts and the beam across the top.
	for side: int in [-1, 1]:
		var px := cx + side * (HALF + 2) - 2
		VillagePaint.rect(img, px, 4, 5, h - 4, LOG_DK)
		VillagePaint.rect(img, px + 1, 4, 1, h - 4, LOG)
	VillagePaint.rect(img, cx - HALF - 8, 8, HALF * 2 + 16, 6, LOG)
	VillagePaint.rect(img, cx - HALF - 8, 8, HALF * 2 + 16, 1, LOG_LIT)
	VillagePaint.rect(img, cx - HALF - 8, 13, HALF * 2 + 16, 1, LOG_DK)
	return ImageTexture.create_from_image(img)
