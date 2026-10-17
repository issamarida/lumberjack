class_name ShootingStar
extends Node2D
## How a falling star looks in the dream: a twinkling four-point star
## trailing a tail of glitter. Level 5 dresses every "star" Faller with one
## (the Faller still does the falling, the chopping and the chop-boost);
## this only hides its plain sprite and draws the star instead.

const TAIL := 14
## A star burns out after falling this far, so a fresh one is never long
## in coming. (Every machine burns its own copy at the same depth.)
const BURN := 120.0
const PAL := {
	"W": Color("ffffff"), "Y": Color("fff2b0"), "C": Color("a8f8ff"), "P": Color("ffc6ec"),
}
const BIG := [
	"...C...",
	"...Y...",
	"..PYP..",
	"CYYWYYC",
	"..PYP..",
	"...Y...",
	"...C...",
]
const SMALL := [
	".......",
	".C...C.",
	"..PYP..",
	"..YWY..",
	"..PYP..",
	".C...C.",
	".......",
]
const GLITTER := [Color("ffffff"), Color("a8f8ff"), Color("ffc6ec"), Color("dccaff"), Color("fff2b0")]

static var _big: Texture2D
static var _small: Texture2D

var _faller: Faller
var _trail: Array[Vector2] = []
var _t := 0.0
var _age := 0.0
var _from_y := 0.0


func _ready() -> void:
	_faller = get_parent() as Faller
	if _big == null:
		_big = Sprites.make(BIG, PAL)
		_small = Sprites.make(SMALL, PAL)
	for c in get_parent().get_children():
		if c is Sprite2D:
			(c as Sprite2D).visible = false
	_t = randf() * 2.0
	_from_y = _faller.position.y


func _physics_process(delta: float) -> void:
	if _faller == null:
		return
	_t += delta
	_age += delta
	if _faller.state == Faller.State.FALL and _faller.position.y > _from_y + BURN:
		_faller.remote_crack()
		return
	var at := _faller.global_position.round()
	if _trail.is_empty() or _trail[-1] != at:
		_trail.append(at)
		if _trail.size() > TAIL:
			_trail.pop_front()
	queue_redraw()


func _draw() -> void:
	if _faller == null:
		return
	var here := _faller.global_position.round()
	# The tail: newest glitter brightest, older bits sparser and dimmer.
	var n := _trail.size()
	for i in n:
		var age := n - 1 - i
		if age == 0 or (age > 6 and (age + int(_t * 20.0)) % 2 == 0):
			continue
		var c: Color = GLITTER[(age + int(_t * 12.0)) % GLITTER.size()]
		c.a = clampf(1.0 - age / float(TAIL), 0.2, 0.9)
		var p := _trail[i] - here
		draw_rect(Rect2(p, Vector2.ONE), c)
		if age < 4:
			draw_rect(Rect2(p + Vector2(1 if age % 2 == 0 else -1, 0), Vector2.ONE), Color(c, c.a * 0.5))
	# Popping into being: a bright cross folds in on itself.
	if _faller.state == Faller.State.HANG:
		var arm := int(roundf(clampf(8.0 - _age * 28.0, 0.0, 8.0))) + 3
		for k in range(4, arm):
			var c := Color(1, 1, 1, 0.8 - k * 0.06)
			for d: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
				draw_rect(Rect2(d * k, Vector2.ONE), c)
	var tex := _small if fmod(_t, 0.5) > 0.38 else _big
	draw_texture(tex, Vector2(-3, -3))
