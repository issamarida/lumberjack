class_name Lantern
extends Area2D
## A little lantern on a stake. Brush past it to light it: if you tumble out
## of the canopy, this is where you'll wake up. Checkpoints are shared: one
## lumberjack lighting it sets it for the whole crew.

signal lit(lantern: Lantern)

var is_lit := false
var _t := 0.0
var _glow: Sprite2D


func _init(start_lit := false) -> void:
	is_lit = start_lit
	collision_layer = 0
	collision_mask = 2
	monitorable = false
	z_index = -1


func _ready() -> void:
	var shape := RectangleShape2D.new()
	shape.size = Vector2(16, 26)
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = Vector2(0, -13)
	add_child(col)
	body_entered.connect(_on_body_entered)

	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow = Sprite2D.new()
	_glow.texture = Sprites.glow(18, Color("ffcf6b"))
	_glow.material = mat
	_glow.position = Vector2(4, -12)
	_glow.visible = is_lit
	add_child(_glow)
	_t = randf() * 10.0


func _on_body_entered(body: Node2D) -> void:
	var p := body as Lumberjack
	if is_lit or p == null or not p.is_local or p.bubbled:
		return
	_light()
	if Level.current:
		Level.current.claim(self, "light")


func on_granted(what: String, _peer: int) -> void:
	if what == "light":
		_light()


func _light() -> void:
	if is_lit:
		return
	is_lit = true
	_glow.visible = true
	Audio.play("lantern")
	Fx.sparkle(get_parent(), global_position + Vector2(4, -12))
	lit.emit(self)
	queue_redraw()


func _process(delta: float) -> void:
	_t += delta
	if is_lit:
		# Candle flicker, quantised so it pops between brightness steps.
		_glow.modulate.a = 0.75 + roundf(sin(_t * 9.0) + sin(_t * 23.0) * 0.5) * 0.12


func _draw() -> void:
	var wood := Color("6b3f22")
	draw_rect(Rect2(-1, -18, 2, 18), wood)
	draw_rect(Rect2(-1, -19, 6, 2), wood)
	draw_rect(Rect2(-1, -19, 6, 1), Color("9a6234"))
	draw_texture(Sprites.tex("lantern_lit" if is_lit else "lantern_dark"), Vector2(1, -17))
