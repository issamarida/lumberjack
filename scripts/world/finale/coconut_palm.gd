class_name CoconutPalm
extends Palm
## A palm leaning out over a gap with coconuts for a chop chain hanging
## under its crown. It never drops on anyone by itself: a CoconutDropper
## (made with it, see LevelHome.spawn) keeps one coconut hanging here for
## every lumberjack in the run, each one replaced moments after it is
## chopped or falls, so the chain is always there to be made.
##
## The tell: a coconut hangs for a good long while, and just before it lets
## go the whole crown shivers, so you can see when not to jump. Every machine
## simulates the same coconuts, so every screen shivers at the same moment.
##
## Origin: the heart of the crown. The coconuts hang just below it.

## How far below the crown the coconuts hang.
const HANG_Y := 6.0
## The crown shivers for this long before a coconut drops.
const TELL := 0.6

var _shiver := 0.0


## Leaves the dropping to its CoconutDropper.
func _drop() -> void:
	pass


func _process(delta: float) -> void:
	super(delta)
	_shiver = 0.0
	var spot := global_position + Vector2(0, HANG_Y)
	for node in get_tree().get_nodes_in_group("coconut"):
		var f := node as Faller
		if f and f.state == Faller.State.HANG and f.global_position.distance_squared_to(spot) < 100.0:
			var left: float = f.get("_hang")
			if left < TELL:
				_shiver = maxf(_shiver, 1.0 - left / TELL)


func _draw() -> void:
	var sway := roundf(sin(_t * 1.1) * 1.0)
	var shake := Vector2.ZERO
	if _shiver > 0.0:
		shake = Vector2(1.0 if int(_t * 30.0) % 2 == 0 else -1.0, 1.0 if _shiver > 0.6 and int(_t * 24.0) % 2 == 0 else 0.0)
	draw_texture(_trunk, Vector2(-12, 2))
	draw_texture(_coconut, Vector2(-6, 0) + shake)
	draw_texture(_coconut, Vector2(0, 1) + shake)
	draw_texture(_crown, Vector2(-34 + sway, -16) + shake)
	draw_texture(_coconut, Vector2(-3, 3) + shake)


## The coconuts for a chain: one in the air per lumberjack, hanging still
## (wiggling) for a long beat so the swing can be lined up.
static func dropper_for(level: Level, crown: Vector2, opts: Dictionary) -> CoconutDropper:
	var d := CoconutDropper.new(opts)
	d.level = level
	d.position = crown + Vector2(0, HANG_Y)
	return d
