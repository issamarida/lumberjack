class_name CaveCeiling
extends Node2D
## A stretch of cracked ceiling. While anyone is underneath, now and then a
## stalactite works loose above one of them: grit trickles down through the
## lantern light, it cracks, and a second later it drops. Step aside, or
## chop it on the way down.
##
## The host picks when and where; every machine sees the same stalactite.
## The rate stays the same however many are in the crew.

var level: Level
var width := 200
## Seconds between drops while someone is underneath: [min, max].
var every := [2.6, 4.2]
var _rng := RandomNumberGenerator.new()
var _timer := 2.0


func _init(w := 200, s := 0, opts := {}) -> void:
	width = w
	_rng.seed = s * 271 + 3
	every = opts.get("every", every)
	_timer = float(opts.get("start", 2.0))


func _physics_process(delta: float) -> void:
	if not Net.is_host() or not level.active:
		return
	var under: Array = []
	for node in level.lumberjacks():
		var j := node as Lumberjack
		if j and not j.bubbled and not j.paused and j.global_position.x > position.x and j.global_position.x < position.x + width:
			under.append(j)
	if under.is_empty():
		return
	_timer -= delta
	if _timer > 0.0:
		return
	_timer = _rng.randf_range(every[0], every[1])
	var j: Lumberjack = under[_rng.randi() % under.size()]
	var x := clampf(roundf(j.global_position.x + _rng.randf_range(-36.0, 36.0)), position.x + 4.0, position.x + width - 4.0)
	level.spawn_faller("stalactite", Vector2(x, position.y), {"hang": 1.0, "max": 220.0})
