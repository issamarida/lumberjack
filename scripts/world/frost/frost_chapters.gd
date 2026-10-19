class_name FrostChapters
extends Node2D
## The name of each stretch of the pass, written small at the top of the
## screen in frost-blue letters as this machine's camera first enters it
## ("THE KNIFE-EDGE"). It fades in and out in dithered steps and is never
## shown twice. It belongs to the level and follows the camera itself.

## Seconds it fades in, holds and fades out.
const FADE := 0.32
const HOLD := 2.4
const INK := Color(0.78, 0.9, 1.0)
const SHADOW := Color(0.02, 0.03, 0.08, 0.9)

## [world x where it starts, name], west to east.
var chapters: Array = []
var _shown := {}
var _text := ""
var _t := 99.0


func _ready() -> void:
	z_index = 30
	material = PixelLight.unshaded()


func _process(delta: float) -> void:
	var cam := get_viewport().get_camera_2d()
	if cam == null:
		return
	var center := cam.get_screen_center_position()
	position = (center - View.DESIGN / 2.0).round()
	for c: Array in chapters:
		var x: float = c[0]
		if center.x > x and center.x < x + 400.0 and not _shown.has(c[1]):
			_shown[c[1]] = true
			_text = c[1]
			_t = 0.0
	_t += delta
	queue_redraw()


func _draw() -> void:
	if _text == "" or _t > FADE * 2.0 + HOLD:
		return
	var a := 1.0
	if _t < FADE:
		a = _t / FADE
	elif _t > FADE + HOLD:
		a = 1.0 - (_t - FADE - HOLD) / FADE
	a = ceilf(clampf(a, 0.0, 1.0) * 3.0) / 3.0
	PixelFont.draw_centered(self, _text, 160.0, 18.0, Color(INK, a), 1, Color(SHADOW, SHADOW.a * a))
	# A thin rule under it, like a line scratched in slate.
	var w := PixelFont.width(_text) + 10
	draw_rect(Rect2(160 - w / 2, 26, w, 1), Color(INK, 0.35 * a))
