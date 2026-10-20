class_name ChimneySmoke
extends Node2D
## Smoke from a cabin chimney on a still night: one soft ribbon rising out
## of the pot and curling over in slow loops as it goes, thinning and
## paling as it climbs, drifting a little with the air. Pixel by pixel, in
## a few dithered steps of see-through, the way the rest of the game fades.
##
## Origin: the top of the chimney pot.

## How high it climbs before it is gone, and how wide its loops swing.
var height := 120.0
var swing := 16.0
## Pale blue-grey against the night (or a warmer grey by day).
var color := Color("a8b8d8")
var _t := 0.0


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


## Where the ribbon is at height h (0 at the pot) and time t: a drift to
## one side, a slow wave, and loops that open as it rises.
func _at(h: float, t: float) -> Vector2:
	var u := h / height
	var drift := 16.0 * u * u
	var wave := sin(h * 0.05 - t * 0.8) * swing * smoothstep(0.0, 0.3, u)
	# Loops that open as it rises and turn over slowly.
	var r := swing * 1.5 * smoothstep(0.2, 0.7, u)
	var a := h * 0.06 - t * 1.1
	return Vector2(drift + wave + cos(a) * r, -h + sin(a) * r * 0.7)


func _draw() -> void:
	var steps := int(height * 1.6)
	var prev := Vector2.ZERO
	for i in steps:
		var h := float(i) / 1.6
		var u := h / height
		var p := _at(h, _t).round()
		# Thick and dense near the pot, a thread at the top.
		var w := 3 if u < 0.55 else (2 if u < 0.85 else 1)
		var a := clampf(1.0 - u, 0.0, 1.0)
		var level := floorf(a * 4.0 + Sprites.bayer(int(p.x), int(p.y))) / 4.0
		if level <= 0.0 or (i > 0 and p == prev):
			continue
		prev = p
		var c := color.lerp(Color(1, 1, 1), 0.25 * (1.0 - u))
		draw_rect(Rect2(p - Vector2(floorf(w / 2.0), 0), Vector2(w, 2)), Color(c, 0.85 * level))
