class_name SnowDrift
extends StaticBody2D
## A drift of new snow heaped across a gap: it holds a lumberjack for a
## moment, then slumps and pours away into the gorge. Snow sifts back into
## it a few seconds later. One-way: you can jump up through it.
##
## The first pair of boots starts it, claimed from the host, and every
## machine runs the same countdown from that moment (like BrittleBranch).
## A soft crunch and a crack across its crust say it is going.

enum State { SOLID, SAGGING, FALLING, GONE }

## How long it holds after the first boots land, and how long it is gone.
const HOLD := 0.55 * BrittleBranch.QUICK
const REGROW := 3.2

var width := 40
var seed_id := 0
var state := State.SOLID
var _tex: Texture2D
var _col: CollisionShape2D
var _t := 0.0
var _round := 0
var _fall := 0.0


func _init(w := 40, s := 0) -> void:
	width = w
	seed_id = s
	collision_layer = 1
	collision_mask = 0
	z_index = 1


func _ready() -> void:
	_col = Branch.make_collider(width)
	add_child(_col)
	_tex = FrostArt.bake_drift(width, seed_id)


func is_solid() -> bool:
	return state == State.SOLID or state == State.SAGGING


func surface() -> Rect2:
	return Rect2(global_position, Vector2(width, 6))


func on_stood(player: Node2D, _landed: bool) -> void:
	if state != State.SOLID:
		return
	_start()
	var level := Level.current
	if level and player is Lumberjack and (player as Lumberjack).is_local:
		level.claim(self, "t%d" % _round)


## The host's word that this round's first boots landed (every machine).
func on_granted(what: String, _peer: int) -> void:
	if what == "t%d" % _round and state == State.SOLID:
		_start()


func _start() -> void:
	state = State.SAGGING
	_t = HOLD
	_near_sound("drift_creak", -4.0)
	Fx.burst(get_parent(), global_position + Vector2(width / 2.0, -1), "dot", 6, 0.5, ["ffffff", "dfe8f8"], {
		"spread": 70.0, "speed": Vector2(8, 22), "gravity": Vector2(0, 160), "extents": Vector2(width / 2.0, 1)})


func _physics_process(delta: float) -> void:
	match state:
		State.SAGGING:
			_t -= delta
			if _t <= 0.0:
				state = State.FALLING
				_fall = 0.0
				_col.set_deferred("disabled", true)
				_near_sound("drift_fall", -2.0)
				Fx.burst(get_parent(), global_position + Vector2(width / 2.0, 4), "puff", 14, 1.1, ["f4f8ff", "dfe8f8", "c3d0ee"], {
					"spread": 70.0, "speed": Vector2(6, 26), "gravity": Vector2(0, 60), "damping": Vector2(10, 20), "extents": Vector2(width / 2.0, 3)})
		State.FALLING:
			_fall += delta
			if _fall > 0.9:
				state = State.GONE
				_t = REGROW
		State.GONE:
			_t -= delta
			if _t <= 0.0:
				state = State.SOLID
				_round += 1
				_col.set_deferred("disabled", false)
				_near_sound("drift_back", -10.0)
				Fx.burst(get_parent(), global_position + Vector2(width / 2.0, -4), "dot", 8, 0.6, ["ffffff", "dfe8f8"], {
					"dir": Vector2.DOWN, "spread": 30.0, "speed": Vector2(10, 25), "gravity": Vector2(0, 80), "extents": Vector2(width / 2.0, 1)})
	queue_redraw()


func _near_sound(sfx: String, db: float) -> void:
	var me := Lumberjack.local_player
	if me == null or absf(me.global_position.x - global_position.x) < 260.0:
		Audio.play(sfx, db)


func _draw() -> void:
	var at := Vector2(0, -FrostArt.DRIFT_TOP)
	match state:
		State.GONE:
			return
		State.SAGGING:
			# It settles a pixel and a crack opens across the crust.
			var k := 1.0 - _t / HOLD
			at.y += 1.0 if k > 0.35 else 0.0
			draw_texture(_tex, at)
			var cx := width / 2
			for i in 5:
				draw_rect(Rect2(cx - 2 + i, at.y + FrostArt.DRIFT_TOP - 1 + (i % 2), 1, 1), FrostArt.SNOW[3])
			if k > 0.6:
				draw_rect(Rect2(cx - 6, at.y + FrostArt.DRIFT_TOP, 1, 2), FrostArt.SNOW[4])
				draw_rect(Rect2(cx + 5, at.y + FrostArt.DRIFT_TOP, 1, 2), FrostArt.SNOW[4])
		State.FALLING:
			# Pours away downward, thinning in dithered steps.
			var a := roundf(clampf(1.0 - _fall / 0.9, 0.0, 1.0) * 4.0) / 4.0
			draw_texture(_tex, at + Vector2(0, roundf(60.0 * _fall * _fall)), Color(1, 1, 1, a))
		_:
			draw_texture(_tex, at)
