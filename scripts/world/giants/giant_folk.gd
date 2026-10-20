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
## Throwing for a GiantThrower: the spear it is winding up, and its art
## (the wind-up holds the very kind of spear about to fly).
var _throw: ThrownSpear
var _windups := {}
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


## Wind up and throw whenever `thrower` does: the spear drawn back over the
## head for the throw's lead-in, then the arm flung out as it flies. Pair it
## with a thrower made with "shadow": false.
func throw_with(thrower: GiantThrower) -> void:
	var keys := ["folk/%s/wave" % style]
	for spec: Dictionary in thrower.throws:
		var kind := str(spec.get("kind", "war"))
		var key := "folk/%s/%s" % [style, GiantArt.windup_pose(kind)]
		if not keys.has(key):
			keys.push_front(key)
		GiantArt.held_spear_art(kind, GiantArt.WINDUP_AIM, str(spec.get("style", thrower.style)))
	GiantArt.prefetch.call_deferred(keys)
	thrower.winding.connect(func(spear: ThrownSpear) -> void: _throw = spear)


## The insult lands: brows down, fists up, steam.
func provoke() -> void:
	angry = true
	_steam = 2.4


func _process(delta: float) -> void:
	if _calm.is_empty():
		_calm = GiantArt.peek("folk/%s/%s" % [style, pose])
	if _cross.is_empty() and angry:
		_cross = GiantArt.peek("folk/%s/angry" % style)
	if _throw and is_instance_valid(_throw):
		var key := GiantArt.windup_pose(_throw.kind)
		if not _windups.has(key):
			var d := GiantArt.peek("folk/%s/%s" % [style, key])
			if not d.is_empty():
				_windups[key] = d
		if _release.is_empty():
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
	if _throw and is_instance_valid(_throw) and _throw.level:
		var windup: Dictionary = _windups.get(GiantArt.windup_pose(_throw.kind), {})
		var now := _throw.level.clock
		var go := _throw.launch_time()
		if now >= go - _throw.lead and now < go and not windup.is_empty():
			return windup
		if now >= go and now < go + 0.45 and not _release.is_empty():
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
	# Winding up: the very spear about to fly, drawn back in his fist.
	if _throw and is_instance_valid(_throw) and _throw.state == ThrownSpear.State.WAITING and is_same(d, _windups.get(GiantArt.windup_pose(_throw.kind))):
		GiantArt.held_spear(self, _throw, at + (d["hands"] as Array)[0], GiantArt.WINDUP_AIM)
	if _blink < 0.0 and not angry:
		for e: Vector2 in d["eyes"]:
			draw_rect(Rect2(at + e + Vector2(-2, -3), Vector2(5, 5)), GiantArt.SKIN.lerp(GiantArt.HAZE, 0.12))
			draw_rect(Rect2(at + e + Vector2(-2, 0), Vector2(5, 1)), GiantArt.INK.lerp(GiantArt.HAZE, 0.12))
