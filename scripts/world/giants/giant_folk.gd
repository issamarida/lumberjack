class_name GiantFolk
extends Node2D
## One of the village giants, standing in the misty hollow behind the path,
## seen from the waist up because that is all of them that fits. They go
## about their morning (a mug of something hot, an axe on the shoulder, a
## wave), breathe, blink, and turn red in the face when someone calls their
## cuts ragged.
##
## Origin: the bottom middle of the figure, where the mist swallows it.
##
## A giant can also throw for a GiantThrower in view (Level 8's friendly
## giant ferrying the crew over a chasm): see throw_with().

var style := "gunnar"
var pose := "idle"
var angry := false
var _calm := {}
var _cross := {}
var _t := 0.0
var _blink := 3.0
var _steam := 0.0
## Throwing for a GiantThrower: the axe it is winding up, and its art.
var _throw: ThrownAxe
var _windup := {}
var _release := {}


func _init(folk_style := "gunnar", folk_pose := "idle") -> void:
	style = folk_style
	pose = folk_pose
	z_index = -4


func _ready() -> void:
	# Painted in the background (see GiantArt.prefetch); drawn once ready.
	GiantArt.prefetch.call_deferred(["folk/%s/%s" % [style, pose], "folk/%s/angry" % style])
	_t = randf() * 4.0
	_blink = randf_range(1.0, 4.0)


## Wind up and throw whenever `thrower` does: the axe drawn back over the
## head for the throw's lead-in, then the arm flung out as it flies. Pair it
## with a thrower made with "shadow": false.
func throw_with(thrower: GiantThrower) -> void:
	GiantArt.prefetch.call_deferred(["folk/%s/windup" % style, "folk/%s/wave" % style])
	thrower.winding.connect(func(axe: ThrownAxe) -> void: _throw = axe)


## The insult lands: brows down, fists up, steam.
func provoke() -> void:
	angry = true
	_steam = 2.4


func _process(delta: float) -> void:
	if _calm.is_empty():
		_calm = GiantArt.peek("folk/%s/%s" % [style, pose])
	if _cross.is_empty() and angry:
		_cross = GiantArt.peek("folk/%s/angry" % style)
	if _throw and _windup.is_empty():
		_windup = GiantArt.peek("folk/%s/windup" % style)
		_release = GiantArt.peek("folk/%s/wave" % style)
	_t += delta
	_blink -= delta
	if _blink < -0.13:
		_blink = randf_range(2.5, 5.0)
	if _steam > 0.0:
		_steam -= delta
		if fmod(_steam, 0.3) < delta and not _current().is_empty():
			var d := _current()
			var head: Vector2 = d["head"]
			for side: int in [-1, 1]:
				var at := position + Vector2(-d["w"] / 2.0, -d["h"]) + head + Vector2(side * 30, -4)
				Fx.burst(get_parent(), at, "puff", 2, 0.9, ["ffffff", "f0ece4"], {"dir": Vector2(side, -1.5), "spread": 20.0, "speed": Vector2(14, 26), "gravity": Vector2(0, -10), "damping": Vector2(10, 20)})
	queue_redraw()


func _current() -> Dictionary:
	if _throw and is_instance_valid(_throw) and not _windup.is_empty() and _throw.level:
		var now := _throw.level.clock
		if now >= _throw.t0 - _throw.lead and now < _throw.t0:
			return _windup
		if now >= _throw.t0 and now < _throw.t0 + 0.45:
			return _release
	return _cross if angry and not _cross.is_empty() else _calm


func _draw() -> void:
	var d := _current()
	if d.is_empty():
		return
	var tex: Texture2D = d["tex"]
	var w: int = d["w"]
	var h: int = d["h"]
	# Slow breathing: the whole figure rises a pixel now and then.
	var breathe := -1.0 if fmod(_t, 3.2) < 1.4 else 0.0
	var at := Vector2(-w / 2, -h + breathe)
	draw_texture(tex, at)
	if _blink < 0.0 and not angry:
		for e: Vector2 in d["eyes"]:
			draw_rect(Rect2(at + e + Vector2(-2, -3), Vector2(5, 5)), GiantArt.SKIN.lerp(GiantArt.HAZE, 0.12))
			draw_rect(Rect2(at + e + Vector2(-2, 0), Vector2(5, 1)), GiantArt.INK.lerp(GiantArt.HAZE, 0.12))
