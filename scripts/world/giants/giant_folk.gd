class_name GiantFolk
extends Node2D
## One of the giants, standing in the misty hollow behind the path, seen
## from the waist up because that is all of them that fits. In the village
## they go about their morning (a mug of something hot, an axe on the
## shoulder, a wave), breathe and blink, and throw their arms up when the
## moot horn blows.
##
## Origin: the bottom middle of the figure, where the mist swallows it.
##
## On the throwing range a giant throws for real (see throw_with()): every
## spear starts in his own fist, drawn back over his head (a high throw or a
## rope-spear) or held down low (a low one) for the wind-up, then flung from
## the very spot it flies from. He turns to face whichever way he throws.
## A rope-spear stays on its rope in his fist the whole time it is out: it
## bites into the wood at the crew's feet, he hauls it home with whoever is
## standing on it, and reels it back into his hand.

var style := "gunnar"
var pose := "idle"
var _calm := {}
var _t := 0.0
var _blink := 3.0
## Throwing for a GiantThrower: the spear he has in hand (winding up, or a
## rope-spear still out on its rope), and each throwing pose once painted.
var _throw: ThrownSpear
var _by := -1
var _art := {}
var _cheer := 0.0

## Each pose a throw goes through: the wind-up, and the fling it leaves from.
## "high" leaves from over his head at the height of a jumper, "low" from
## his hip at a lumberjack's chest; a rope-spear goes from over his head
## ("rope"), or slung flat from underarm ("sling").
const WINDUP := {"high": "windup", "low": "winduplow", "rope": "windupride", "sling": "windupride"}
const FLING := {"high": "throwhigh", "low": "throw", "rope": "throwhigh", "sling": "throwride"}


func _init(folk_style := "gunnar", folk_pose := "idle") -> void:
	style = folk_style
	pose = folk_pose
	z_index = -4


func _ready() -> void:
	# Painted in the background (see GiantArt.prefetch); drawn once ready.
	GiantArt.prefetch.call_deferred(["folk/%s/%s" % [style, pose]])
	_t = randf() * 4.0
	_blink = randf_range(1.0, 4.0)


## Throws whenever `thrower` throws a spear marked "by": `by` (or every spear
## it throws, with -1): wound up in his fist for the throw's lead-in, then
## flung. Pair it with a thrower made with "shadow": false, and lay the
## table out with from_hand() first so each spear leaves from his hand.
func throw_with(thrower: GiantThrower, by := -1) -> void:
	_by = by
	var keys: Array = []
	for spec: Dictionary in thrower.throws:
		if by >= 0 and int(spec.get("by", -1)) != by:
			continue
		var how := how_of(spec)
		for p: String in [WINDUP[how], FLING[how]]:
			var key := "folk/%s/%s" % [style, p]
			if not keys.has(key):
				keys.append(key)
		var kind := str(spec.get("kind", "war"))
		GiantArt.held_spear_art(kind, GiantArt.WINDUP_LOW_AIM if how == "low" else GiantArt.WINDUP_AIM, str(spec.get("style", thrower.style)))
	keys.append("folk/%s/wave" % style)
	GiantArt.prefetch.call_deferred(keys)
	thrower.winding.connect(func(spear: ThrownSpear) -> void:
		if _by < 0 or spear.by == _by:
			_throw = spear
			scale.x = 1.0 if spear.dir < 0 else -1.0)


## How a throw spec is thrown: "rope" or "sling" (a riding spear), "high"
## or "low".
static func how_of(spec: Dictionary) -> String:
	if str(spec.get("kind", "war")) == "ride":
		return "sling" if bool(spec.get("sling", false)) else "rope"
	return "high" if bool(spec.get("high", false)) else "low"


## A throw table laid out from this giant's hands (he must be placed
## already): each spear marked "by": `by` leaves from his fist as he flings
## it, facing whichever way it goes, and a rope-spear keeps its rope in that
## fist and is reeled back into it. Its "from" is worked out here (any
## given is ignored); its "to" and timing are kept.
func from_hand(table: Array, by := -1) -> Array:
	var out: Array = []
	for spec: Dictionary in table:
		var s := spec.duplicate()
		if by >= 0 and int(s.get("by", -1)) != by:
			out.append(s)
			continue
		var kind := str(s.get("kind", "war"))
		var how := how_of(s)
		var to_v: Variant = s["to"]
		var to: Vector2 = to_v if to_v is Vector2 else Vector2(float(to_v), float(s.get("y_to", s.get("y", 100.0))))
		var face := 1 if to.x > position.x else -1
		var hand := hand_at(FLING[how], face)
		var aim := ((to - hand) + Vector2(0, -4.0 * float(s.get("arc", 6.0)))).normalized()
		var length := float(ThrownSpear.KINDS["ride" if kind == "ride" else "war"]["len"])
		s["from"] = (hand + aim * length * GiantArt.GRIP).round()
		s["to"] = to
		s["pose"] = FLING[how]
		s["hand"] = hand.round()
		s.erase("enter")
		if kind == "ride":
			s["reel"] = hand.round()
		out.append(s)
	return out


## Where his throwing fist is in a pose, in the world, facing `face`
## (-1: left, as painted; 1: right, mirrored).
func hand_at(p: String, face := -1) -> Vector2:
	var off := GiantArt.folk_hand(p) - Vector2(88, 200)
	return global_position + Vector2(off.x * -face, off.y)


## The moot horn: arms up for a cheer.
func cheer() -> void:
	_cheer = 2.2
	GiantArt.prefetch.call_deferred(["folk/%s/wave" % style])


func _process(delta: float) -> void:
	if _calm.is_empty():
		_calm = GiantArt.peek("folk/%s/%s" % [style, pose])
	for p: String in ["windup", "winduplow", "windupride", "throw", "throwhigh", "throwride", "wave"]:
		if not _art.has(p):
			var d := GiantArt.peek("folk/%s/%s" % [style, p])
			if not d.is_empty():
				_art[p] = d
	_t += delta
	_cheer = maxf(_cheer - delta, 0.0)
	_blink -= delta
	if _blink < -0.13:
		_blink = randf_range(2.5, 5.0)
	if _throw and not is_instance_valid(_throw):
		_throw = null
	queue_redraw()


## The pose he is in now: winding up, flinging (and, for a rope-spear,
## holding the rope until it is back in his hand), cheering, or his chores.
func _pose_now() -> String:
	if _throw and _throw.level:
		var now := _throw.level.clock
		var go := _throw.launch_time()
		var fling := _throw.throw_pose if _throw.throw_pose != "" else "throwhigh"
		if now >= go - _throw.lead and now < go:
			return "winduplow" if fling == "throw" else ("windupride" if _throw.kind == "ride" else "windup")
		if _throw.kind == "ride" and _throw.state != ThrownSpear.State.DONE and now >= go:
			return fling
		if now >= go and now < go + 0.45:
			return fling
	if _cheer > 0.0:
		return "wave"
	return ""


func _current() -> Dictionary:
	var p := _pose_now()
	if p != "" and _art.has(p):
		return _art[p]
	return _calm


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
	# Winding up: the very spear about to fly, drawn back in his fist; as he
	# lets go, just where it leaves his hand.
	if _throw and _throw.state == ThrownSpear.State.WAITING:
		var p := _pose_now()
		if p.begins_with("windup"):
			var aim := GiantArt.WINDUP_LOW_AIM if p == "winduplow" else GiantArt.WINDUP_AIM
			GiantArt.held_spear(self, _throw, at + (d["hands"] as Array)[0], aim)
	if _blink < 0.0:
		for e: Vector2 in d["eyes"]:
			draw_rect(Rect2(at + e + Vector2(-2, -3), Vector2(5, 5)), GiantArt.SKIN.lerp(GiantArt.HAZE, 0.12))
			draw_rect(Rect2(at + e + Vector2(-2, 0), Vector2(5, 1)), GiantArt.INK.lerp(GiantArt.HAZE, 0.12))
