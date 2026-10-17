class_name FallsSummit
extends Node2D
## The top of the falls, marked by an old cairn. The first lumberjack to stand
## up here stops the climb for everyone: the crew gathers by the cairn, the
## camera drifts slowly out across the valley to the far lake, where a tiny
## cabin sits with its lamp lit, and Barnaby has something to say about it.
## When the talking's done, the level ends.
##
## Origin: the cairn's foot, on the summit rock.

## How long the camera takes to drift out over the valley, and how far.
const PAN_TIME := 5.5
const PAN := Vector2(200, 0)
## How close to the cairn counts as the top.
const REACH := Rect2(-8, -26, 52, 30)

var level: Level
## Lines said up here (Story specs), handed in by the level.
var lines: Array = []
var active := false
var _asked := false
var _t0 := 0.0
var _talked := false
var _rang := false
var _cairn: Texture2D
var _ribbon_t := 0.0


func _ready() -> void:
	z_index = -1
	_cairn = FallsSummit.bake_cairn()


func _physics_process(delta: float) -> void:
	_ribbon_t += delta
	queue_redraw()
	if level == null:
		return
	if not active:
		var me := Lumberjack.local_player
		if not _asked and me and me.controllable and not me.bubbled and me.is_on_floor() \
				and Rect2(global_position + REACH.position, REACH.size).has_point(me.global_position):
			_asked = true
			level.claim(self, "reach")
		return
	var t := level.clock - _t0
	if not _rang and t > PAN_TIME * 0.55:
		_rang = true
		Audio.play("home", -4.0)
	if Net.is_host() and not _talked and t > PAN_TIME + 0.4:
		_talked = true
		if DialogueBox.instance:
			DialogueBox.instance.closed.connect(_on_closed)
			DialogueBox.instance.start("summit", lines, {"pause": false})
		else:
			_on_closed("summit")


## Everyone, at once: the climb is over.
func on_granted(what: String, _peer: int) -> void:
	if what != "reach" or active:
		return
	active = true
	_t0 = level.clock
	_gather()


## Everyone to the cairn, facing the view.
func _gather() -> void:
	level.bounds = Rect2(level.bounds.position, Vector2(level.width + PAN.x + 40.0, level.bounds.size.y))
	var me := Lumberjack.local_player
	if me == null:
		return
	var i := maxi(Net.crew().find(me.jack), 0)
	var spot := global_position + Vector2(12 + i * 9, 0)
	me.controllable = false
	me.velocity.x = 0.0
	if me.bubbled or me.global_position.distance_to(spot) > 70.0:
		Fx.puff(get_parent(), me.global_position + Vector2(0, -8))
		me.respawn(spot, true)
		Fx.puff(get_parent(), spot + Vector2(0, -8))
	me.auto_walk_to = spot.x
	var tw := me.create_tween()
	tw.tween_interval(1.4)
	tw.tween_callback(func() -> void:
		me.auto_walk_to = INF
		me.facing = 1)


## 0..1: how far the view has opened out over the valley.
func opened() -> float:
	return smoothstep(0.0, PAN_TIME, level.clock - _t0) if active else 0.0


## Where the camera looks while the view opens up, or null before then.
func focus(view_y: float) -> Variant:
	if not active:
		return null
	return Vector2(level.width / 2.0, view_y) + PAN * opened()


func _on_closed(key: String) -> void:
	if key != "summit":
		return
	if DialogueBox.instance and DialogueBox.instance.closed.is_connected(_on_closed):
		DialogueBox.instance.closed.disconnect(_on_closed)
	# A moment to take in the view before the level ends.
	get_tree().create_timer(2.2, false).timeout.connect(func() -> void:
		if is_instance_valid(level):
			Net.to_host("exit", [level.serial]))


func _draw() -> void:
	draw_texture(_cairn, Vector2(-6, -_cairn.get_height()))
	# A faded red ribbon tied round the top stone, lifting in the wind.
	var top := -_cairn.get_height() + 2
	for k in 4:
		var y := top + roundf(sin(_ribbon_t * 4.0 + k * 0.9) * 0.8) + (1 if k > 2 else 0)
		draw_rect(Rect2(1 + k, y, 1, 1), Color("c8432f") if k < 3 else Color("e8604f"))


## A waist-high cairn of flat, weathered stones.
static func bake_cairn() -> ImageTexture:
	var rows := [
		"....KKK.....",
		"...KAAaK....",
		"....KKK.....",
		"..KKAAAKK...",
		".KAAAaaaaK..",
		"..KKKKKKK...",
		"...KAAAaK...",
		"..KAAAaaaK..",
		"..KKKKKKKK..",
		".KAAAAaaaaK.",
		"KAAAAAaaaaaK",
		"KKKKKKKKKKKK",
	]
	var pal := {"K": Color("4a443c"), "A": Color("c2b8a8"), "a": Color("8b8378")}
	return Sprites.make(rows, pal)
