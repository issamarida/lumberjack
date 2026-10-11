class_name Coconut
extends Node2D
## Wiggles a warning, falls, bounces once, then cracks. Its shadow on the
## branch below tells you exactly where it will land. Chop it for a treat.

enum State { HANG, FALL, DONE }

const GRAVITY := 520.0
const RADIUS := 3.5
const HANG_TIME := 0.6

var level: Level
var state := State.HANG
var vel := Vector2.ZERO
var _hang := HANG_TIME
var _bounced := false
var _sprite: Sprite2D
var _player: Lumberjack


func _ready() -> void:
	add_to_group("coconut")
	z_index = 4
	_sprite = Sprite2D.new()
	_sprite.texture = Sprites.tex("coconut")
	add_child(_sprite)
	_player = get_tree().get_first_node_in_group("player") as Lumberjack


func _physics_process(delta: float) -> void:
	match state:
		State.HANG:
			_hang -= delta
			_sprite.rotation = sin(_hang * 38.0) * 0.4
			if _hang <= 0.0:
				state = State.FALL
		State.FALL:
			var prev_bottom := position.y + RADIUS
			vel.y = minf(vel.y + GRAVITY * delta, 330.0)
			position += vel * delta
			_sprite.rotation += vel.x * delta * 0.25
			var top := level.surface_at(position.x, prev_bottom, position.y + RADIUS)
			if not is_inf(top):
				position.y = top - RADIUS
				if _bounced:
					_crack()
					return
				_bounced = true
				vel = Vector2(randf_range(28.0, 50.0) * (1.0 if randf() < 0.5 else -1.0), -vel.y * 0.38)
				Audio.play("bonk", -4.0)
			_check_player()
			if position.y > Level.DEATH_Y:
				queue_free()
	queue_redraw()


## Called by the axe. Returns true if this coconut was there to be chopped.
func chop(dir: int) -> bool:
	if state == State.DONE:
		return false
	state = State.DONE
	Fx.coconut_split(get_parent(), position, dir)
	queue_free()
	return true


func _check_player() -> void:
	if _player == null or not _player.can_be_hit():
		return
	var body := _player.global_position + Vector2(0, -8)
	if position.distance_to(body) < 9.0:
		_player.take_hit(1.0 if body.x >= position.x else -1.0)
		_crack()


func _crack() -> void:
	state = State.DONE
	Fx.coconut_crack(get_parent(), position)
	Audio.play("crack", -4.0)
	queue_free()


func _draw() -> void:
	if state == State.DONE or level == null:
		return
	var top := level.surface_below(position.x, position.y + RADIUS)
	if is_inf(top):
		return
	# A dithered shadow that sharpens as the coconut gets closer.
	var dist := top - position.y
	var near := clampf(1.0 - dist / 140.0, 0.0, 1.0)
	var half := int(lerpf(2.0, 4.0, near))
	var y := roundf(dist) - 1.0
	var col := Color(0.17, 0.09, 0.07, lerpf(0.35, 0.75, near))
	for x in range(-half, half + 1):
		if near > 0.6 or (x + int(y)) % 2 == 0:
			draw_rect(Rect2(x, y, 1, 1), col)
	draw_rect(Rect2(-half + 1, y + 1, half * 2 - 1, 1), Color(col, col.a * 0.5))
