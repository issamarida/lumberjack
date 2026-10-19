class_name Mango
extends Area2D
## A ripe mango hanging in the sunlight. Purely for joy (and the end screen).
## It counts for the whole crew; whoever grabbed it gets the credit.

signal collected(jack: int)

var _taken := false

var _t := 0.0
var _sprite: Sprite2D


func _init() -> void:
	collision_layer = 0
	collision_mask = 2
	monitorable = false
	z_index = 1


func _ready() -> void:
	var shape := CircleShape2D.new()
	shape.radius = 6.0
	var col := CollisionShape2D.new()
	col.shape = shape
	add_child(col)
	_sprite = Sprite2D.new()
	_sprite.texture = Sprites.tex(Level.current.def.mango_look if Level.current else "mango")
	add_child(_sprite)
	body_entered.connect(_on_body_entered)
	_t = position.x * 0.1


func _process(delta: float) -> void:
	_t += delta
	_sprite.position.y = roundf(sin(_t * 2.4) * 1.5)
	_sprite.rotation = roundf(sin(_t * 1.2) * 2.0) * 0.12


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
	collected.emit(Net.jack_of(peer))


func _take() -> void:
	if _taken:
		return
	_taken = true
	Fx.sparkle(get_parent(), global_position)
	Audio.play("mango")
	visible = false
	set_deferred("monitoring", false)
