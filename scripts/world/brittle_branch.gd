class_name BrittleBranch
extends StaticBody2D
## A teetering stack of loose rubble under a cracked slab. It grinds when you
## land, then the whole spire collapses into the chasm. A few seconds later
## the rocks have (somehow) settled back into place.

enum State { SOLID, SHAKING, FALLING, GONE }

const SHAKE_TIME := 0.5
const REGROW_TIME := 3.0

var width: int
var seed_id: int
var state := State.SOLID
var _tex: Texture2D
var _col: CollisionShape2D
var _t := 0.0
var _home := Vector2.ZERO
var _offset := Vector2.ZERO
var _vy := 0.0


func _init(w := 36, s := 0) -> void:
	width = w
	seed_id = s
	collision_layer = 1
	collision_mask = 0


func _ready() -> void:
	_home = position
	_col = Branch.make_collider(width)
	add_child(_col)
	_tex = Ledge.bake(width, int(Ledge.DEPTH - position.y), seed_id, true)
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED


func is_solid() -> bool:
	return state == State.SOLID or state == State.SHAKING


func surface() -> Rect2:
	return Rect2(global_position, Vector2(width, 6))


func on_stood(_player: Node2D, _landed: bool) -> void:
	if state == State.SOLID:
		state = State.SHAKING
		_t = SHAKE_TIME
		Audio.play("creak", -2.0)


func _physics_process(delta: float) -> void:
	match state:
		State.SHAKING:
			_t -= delta
			_offset = Vector2(randi_range(-1, 1), 0)
			if _t <= 0.0:
				state = State.FALLING
				_vy = 0.0
				_t = 1.0
				_col.set_deferred("disabled", true)
				Fx.rubble(get_parent(), global_position + Vector2(width / 2.0, 4), Vector2(width / 2.0, 2))
				Audio.play("crack", -3.0)
		State.FALLING:
			_vy += 420.0 * delta
			_offset.y += _vy * delta
			_offset.x = 0
			_t -= delta
			if _t <= 0.0:
				state = State.GONE
				_t = REGROW_TIME
		State.GONE:
			_t -= delta
			if _t <= 0.0:
				state = State.SOLID
				_offset = Vector2.ZERO
				_col.set_deferred("disabled", false)
				Fx.puff(get_parent(), _home + Vector2(width / 2.0, 0), 6)
	queue_redraw()


func _draw() -> void:
	if state == State.GONE:
		return
	var alpha := 1.0 if state != State.FALLING else clampf(_t * 1.6, 0.0, 1.0)
	var at := _offset.round()
	draw_texture(_tex, Vector2(-Ledge.LIP, -Ledge.TUFT) + at, Color(1, 1, 1, alpha))
	draw_texture_rect(Ledge.depth_fade(), Rect2(Vector2(-Ledge.LIP, 0) + at, Vector2(width + Ledge.LIP * 2, Ledge.DEPTH - _home.y)), true, Color(1, 1, 1, alpha))
