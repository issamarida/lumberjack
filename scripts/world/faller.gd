class_name Faller
extends Node2D
## Anything that drops out of the sky to meet the axe: coconuts, storm-torn
## debris, twigs, stalactites, shooting stars, icicles. Each wiggles a warning, falls
## (coconuts bounce once and crack), and casts a dithered shadow on the
## ground below so you can see exactly where it will land.
##
## It belongs to the "choppable_falling" group: an airborne chop that meets
## one launches the lumberjack (chop-boost).
##
## The host decides when one appears (Level.spawn_faller). Every machine
## then simulates the same fall from the same seed and checks it only
## against its own lumberjack. A chop is claimed from the host, who credits
## the first chopper (same host frame: both); a boost that landed on a
## chopper's own screen is never taken back, so a chop in time always flies.
## A live swing also wins a tie: it is not hurt by what it is about to chop.

signal gone

enum State { HANG, FALL, DONE }

## sprite, gravity, top speed, warning wiggle (s), radius, bounces once,
## hurts, sideways flutter (px/s), lifetime after landing.
const KINDS := {
	"coconut": {"sprite": "coconut", "gravity": 520.0, "max": 330.0, "hang": 0.6, "radius": 3.5, "bounce": true, "harm": true, "flutter": 0.0},
	"debris": {"sprite": "debris", "gravity": 180.0, "max": 72.0, "hang": 0.45, "radius": 4.0, "bounce": false, "harm": true, "flutter": 9.0},
	"twig": {"sprite": "twig", "gravity": 150.0, "max": 56.0, "hang": 0.35, "radius": 4.0, "bounce": false, "harm": false, "flutter": 13.0},
	"stalactite": {"sprite": "stalactite", "gravity": 430.0, "max": 250.0, "hang": 0.9, "radius": 4.0, "bounce": false, "harm": true, "flutter": 0.0},
	"star": {"sprite": "plus", "gravity": 120.0, "max": 60.0, "hang": 0.2, "radius": 4.0, "bounce": false, "harm": false, "flutter": 18.0},
	"icicle": {"sprite": "icicle", "gravity": 440.0, "max": 260.0, "hang": 0.85, "radius": 4.0, "bounce": false, "harm": true, "flutter": 0.0},
}

var level: Level
var kind := "coconut"
var state := State.HANG
var vel := Vector2.ZERO
var harmful := true
var chop_radius := 0.0
var _cfg: Dictionary
var _hang := 0.6
var _bounced := false
var _sprite: Sprite2D
var _rng := RandomNumberGenerator.new()
var _t := 0.0
var _phase := 0.0


func _init(faller_kind := "coconut", seed_value := 0, opts := {}) -> void:
	kind = faller_kind if KINDS.has(faller_kind) else "coconut"
	_cfg = (KINDS[kind] as Dictionary).duplicate()
	_cfg.merge(opts, true)
	_rng.seed = seed_value
	harmful = bool(_cfg["harm"])
	_hang = float(_cfg["hang"])
	_phase = _rng.randf() * TAU
	z_index = 4


func _ready() -> void:
	add_to_group("coconut" if kind == "coconut" else "faller")
	add_to_group("choppable")
	add_to_group("choppable_falling")
	_sprite = Sprite2D.new()
	_sprite.texture = Sprites.tex(_cfg["sprite"])
	if _cfg.has("tint"):
		_sprite.modulate = Color(_cfg["tint"])
	add_child(_sprite)
	# Only lumberjacks nearby hear it come loose.
	var me := Lumberjack.local_player
	if me == null or me.global_position.distance_to(global_position) < 260.0:
		match kind:
			"stalactite":
				Audio.play("crack", -12.0)
			"icicle":
				Audio.play("ice_creak", -8.0)
			_:
				Audio.play("rustle", -6.0)


func _physics_process(delta: float) -> void:
	_t += delta
	match state:
		State.HANG:
			_hang -= delta
			_sprite.rotation = sin(_hang * 38.0) * 0.4
			if kind == "stalactite" and fmod(_t, 0.15) < delta:
				Fx.burst(get_parent(), position + Vector2(_rng.randf_range(-3, 3), 3), "dot", 1, 0.6, ["b5a38c", "d8c4a3"], {"dir": Vector2.DOWN, "spread": 10.0, "speed": Vector2(5, 15), "gravity": Vector2(0, 200)})
			elif kind == "icicle" and fmod(_t, 0.18) < delta:
				# Frost sifting off it, and a drip off the point.
				Fx.burst(get_parent(), position + Vector2(_rng.randf_range(-2, 2), -2), "dot", 1, 0.5, ["ffffff", "c8ecff"], {"dir": Vector2.DOWN, "spread": 20.0, "speed": Vector2(4, 12), "gravity": Vector2(0, 160)})
			if _hang <= 0.0:
				state = State.FALL
		State.FALL:
			var prev_bottom := position.y + _radius()
			vel.y = minf(vel.y + float(_cfg["gravity"]) * delta, float(_cfg["max"]))
			var flutter := float(_cfg["flutter"])
			if flutter > 0.0 and not _bounced:
				vel.x = sin(_t * 2.6 + _phase) * flutter
				_sprite.rotation = sin(_t * 2.6 + _phase) * 0.5
			else:
				_sprite.rotation += vel.x * delta * 0.25
			position += vel * delta
			var top := level.surface_at(position.x, prev_bottom, position.y + _radius()) if level else INF
			if not is_inf(top):
				position.y = top - _radius()
				if not bool(_cfg["bounce"]) or _bounced:
					_crack()
					return
				_bounced = true
				vel = Vector2(_rng.randf_range(28.0, 50.0) * (1.0 if _rng.randf() < 0.5 else -1.0), -vel.y * 0.38)
				Audio.play("bonk", -4.0)
			_check_player()
			if level and position.y > level.death_y:
				_finish()
	queue_redraw()


func _radius() -> float:
	return float(_cfg["radius"])


func can_chop() -> bool:
	return state != State.DONE


## Called by the axe. Breaks it here at once and asks the host for the credit.
func chop(by: Lumberjack, dir: int) -> bool:
	if state == State.DONE:
		return false
	_split(dir)
	if level and by and by.is_local:
		level.claim(self, "chop")
	return true


func on_granted(what: String, peer: int) -> void:
	if what != "chop":
		return
	if state != State.DONE:
		_split(1)
	Run.add(Net.jack_of(peer), "chopped")


## Someone else chopped it first: they get the credit, this machine keeps
## the boost it already gave.
func on_denied(_what: String) -> void:
	pass


## Someone else's lumberjack took the hit: crack it here too.
func remote_crack() -> void:
	if state != State.DONE:
		_crack(false)


func _check_player() -> void:
	if not harmful:
		return
	var p := Lumberjack.local_player
	if p == null or not p.can_be_hit() or p.blade_covers(self):
		return
	var body := p.global_position + Vector2(0, -8)
	if position.distance_to(body) < 5.5 + _radius():
		p.take_hit(1.0 if body.x >= position.x else -1.0)
		_crack()
		if level:
			level.broadcast(self, "remote_crack")


func _split(dir: int) -> void:
	state = State.DONE
	var parent := get_parent()
	match kind:
		"coconut":
			Fx.coconut_split(parent, position, dir)
		"stalactite":
			Fx.rubble(parent, position, Vector2(3, 2))
		"icicle":
			Faller.shatter(parent, position)
		"star":
			Fx.sparkle(parent, position)
		_:
			Fx.chips(parent, position, Vector2(3, 2))
			Fx.leaf_drop(parent, position, 2)
	_finish()


func _crack(sound := true) -> void:
	state = State.DONE
	var parent := get_parent()
	match kind:
		"coconut":
			Fx.coconut_crack(parent, position)
		"stalactite":
			Fx.rubble(parent, position, Vector2(3, 1))
		"icicle":
			Faller.shatter(parent, position)
			sound = false
			Audio.play("ice_shatter", -6.0)
		"star":
			Fx.sparkle(parent, position)
		_:
			Fx.chips(parent, position, Vector2(3, 1))
	if sound:
		Audio.play("crack", -4.0)
	_finish()


## Ice bursting into glittering shards.
static func shatter(parent: Node, pos: Vector2) -> void:
	Fx.burst(parent, pos, "dot", 12, 0.6, ["ffffff", "c8ecff", "86c2ec"], {
		"spread": 160.0, "speed": Vector2(25, 70), "gravity": Vector2(0, 320)})
	Fx.burst(parent, pos, "plus", 2, 0.35, ["ffffff"], {"spread": 180.0, "speed": Vector2(5, 15), "gravity": Vector2.ZERO})


## Out of play at once, but kept (hidden) a moment longer so the host's ruling
## on a chop can still find it on every machine (credit, or a boost taken back).
func _finish() -> void:
	if state == State.DONE and not visible:
		return
	state = State.DONE
	visible = false
	remove_from_group("choppable")
	remove_from_group("choppable_falling")
	set_physics_process(false)
	gone.emit()
	get_tree().create_timer(1.5, false).timeout.connect(queue_free)


func _draw() -> void:
	if state == State.DONE or level == null:
		return
	var top := level.surface_below(position.x, position.y + _radius())
	if is_inf(top):
		return
	# A dithered shadow that sharpens as it gets closer.
	var dist := top - position.y
	var near := clampf(1.0 - dist / 140.0, 0.0, 1.0)
	var half := int(lerpf(2.0, 4.0, near))
	var y := roundf(dist) - 1.0
	var col := Color(0.17, 0.09, 0.07, lerpf(0.35, 0.75, near))
	for x in range(-half, half + 1):
		if near > 0.6 or (x + int(y)) % 2 == 0:
			draw_rect(Rect2(x, y, 1, 1), col)
	draw_rect(Rect2(-half + 1, y + 1, half * 2 - 1, 1), Color(col, col.a * 0.5))
