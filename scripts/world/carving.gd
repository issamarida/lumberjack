class_name Carving
extends Area2D
## One of the carvings Barnaby and Otto made for the southern market,
## scattered when the Old Squall broke up the raft: a little wooden bear,
## owl, fish or cat, three to a level. They carry over from level to level,
## one gets traded with the giants in Level 6, and the rest stand in a row
## on the mantel at the end. Found ones stay found (a replay shows a faint
## outline instead). Each has a name and a memory (CarvingLore), shown on
## every screen as it is found.

signal found(jack: int, index: int)

const LOOKS := ["carving_bear", "carving_owl", "carving_fish", "carving_cat"]

var level_no := 1
var index := 0
var _taken := false
var _t := 0.0
var _sprite: Sprite2D


func _init(lvl := 1, i := 0) -> void:
	level_no = lvl
	index = i
	collision_layer = 0
	collision_mask = 2
	monitorable = false
	z_index = 1


func _ready() -> void:
	var shape := CircleShape2D.new()
	shape.radius = 7.0
	var col := CollisionShape2D.new()
	col.shape = shape
	add_child(col)
	_sprite = Sprite2D.new()
	_sprite.texture = Sprites.tex(LOOKS[(level_no + index) % LOOKS.size()])
	add_child(_sprite)
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	var glow := Sprite2D.new()
	glow.texture = Sprites.glow(10, Color("ffd9a0"))
	glow.material = mat
	glow.show_behind_parent = true
	_sprite.add_child(glow)
	body_entered.connect(_on_body_entered)
	_t = index * 1.3
	if Run.carving_found(level_no, index):
		_taken = true
		_sprite.modulate = Color(1, 1, 1, 0.25)
		glow.visible = false


func _process(delta: float) -> void:
	_t += delta
	_sprite.position.y = roundf(sin(_t * 2.0) * 1.5) - 1.0
	queue_redraw()


func _draw() -> void:
	if _taken:
		return
	# A glint sweeps across the wood now and then.
	var phase := fmod(_t * 0.5, 1.0)
	if phase < 0.15:
		var c := Color(1, 1, 0.9, 1.0 - phase / 0.15)
		var at := Vector2(-3 + int(phase * 50.0) % 7, -4 + _sprite.position.y)
		draw_rect(Rect2(at, Vector2.ONE), c)


func _on_body_entered(body: Node2D) -> void:
	var p := body as Lumberjack
	if _taken or p == null or not p.is_local or p.bubbled:
		return
	_take()
	if Level.current:
		Level.current.claim(self, "take")


func on_granted(what: String, peer: int) -> void:
	if what != "take":
		return
	_take()
	var jack := Net.jack_of(peer)
	if not Run.carving_found(level_no, index):
		Run.carvings[Run.carving_key(level_no, index)] = jack
		Run.add(jack, "carvings")
	found.emit(jack, index)
	if Hud.instance:
		Hud.instance.toast_carving(level_no, index, jack)


func _take() -> void:
	if _taken:
		return
	_taken = true
	Fx.sparkle(get_parent(), global_position)
	Fx.chips(get_parent(), global_position, Vector2(2, 2))
	Audio.play("carving")
	visible = false
	set_deferred("monitoring", false)
