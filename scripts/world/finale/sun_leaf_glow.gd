class_name SunLeafGlow
extends Node2D
## A pool of warm light around one of Level 8's sunlit leaves (a
## RhythmPlatform in its "sun" style), so the leaves read clearly against
## the busy forest: it brightens as the leaf shimmers in, glows while it is
## solid and dims as it dissolves, in three hard steps, on the same shared
## clock as the leaf itself.

var leaf: RhythmPlatform
var _tex: Texture2D


func _init(of: RhythmPlatform) -> void:
	leaf = of
	z_index = -1
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = add


func _ready() -> void:
	_tex = SunLeafGlow.bake(leaf.width)


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var t := leaf.now()
	var beats := t / leaf.period
	var frac := beats - floorf(beats)
	var k := 0.0
	match leaf.cue_at(t):
		RhythmPlatform.Cue.SOLID:
			k = 1.0
		RhythmPlatform.Cue.WARN:
			k = (frac - 0.5) * 2.0
		RhythmPlatform.Cue.FLICKER:
			k = 1.0 - (frac - 0.5) * 2.0
	k = floorf(k * 3.0) / 3.0
	if k <= 0.0:
		return
	draw_texture(_tex, Vector2(-10, -8), Color(1, 1, 1, k))


## A flat ellipse of light, wider than the leaf, in three dithered steps.
static func bake(w: int) -> ImageTexture:
	var iw := w + 20
	var ih := 22
	var img := Image.create_empty(iw, ih, false, Image.FORMAT_RGBA8)
	var c := Color("ffd27a")
	var cx := iw / 2.0
	var cy := 9.0
	for y in ih:
		for x in iw:
			var d := Vector2((x + 0.5 - cx) / (iw / 2.0), (y + 0.5 - cy) / 11.0).length()
			var v := clampf(1.0 - d, 0.0, 1.0)
			var level := floorf(v * 3.0 + Sprites.bayer(x, y))
			if level > 0.0:
				img.set_pixel(x, y, Color(c, minf(level, 3.0) * 0.14))
	return ImageTexture.create_from_image(img)
