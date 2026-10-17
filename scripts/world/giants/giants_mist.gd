class_name GiantsMist
extends Node2D
## The morning mist lying in the hollows between the stumps: two soft,
## ordered-dithered banks drifting at different speeds, in front of the
## pillars and stumps (so they rise out of it) and behind the crew.
## It follows the camera sideways; its surface sits at a fixed height.

var surface_y := 150.0
var _tiles: Array[Texture2D] = []
var _t := 0.0


func _init(at_y := 150.0) -> void:
	surface_y = at_y
	z_index = 1


func _ready() -> void:
	_tiles = [GiantsMist.bake(96, 0.0, 0.72), GiantsMist.bake(64, 2.0, 0.5)]


func _process(delta: float) -> void:
	_t += delta
	var cam := get_viewport().get_camera_2d()
	if cam:
		position.x = roundf(cam.get_screen_center_position().x - 192.0)
	queue_redraw()


func _draw() -> void:
	for i in _tiles.size():
		var tex := _tiles[i]
		var tw := tex.get_width()
		var drift := fposmod(-position.x * (0.15 * i) + _t * (3.0 + i * 2.0), tw)
		var y := surface_y + i * 10.0 + roundf(sin(_t * 0.4 + i) * 2.0)
		draw_texture_rect(tex, Rect2(Vector2(-tw + roundf(drift), y), Vector2(384 + tw * 2, tex.get_height())), true)


## A tile of mist with a soft, wavy top edge, thickening downward.
static func bake(w: int, phase: float, strength: float) -> ImageTexture:
	var h := 140
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	var c := Color(0.94, 0.91, 0.86)
	for x in w:
		var edge := 6.0 + 4.0 * sin(x * TAU / w + phase) + 2.0 * sin(x * TAU * 3.0 / w + phase * 2.0)
		for y in h:
			var v := clampf((y - edge) / 70.0, 0.0, 1.0) * strength
			if v <= 0.0:
				continue
			var level := floorf(v * 4.0 + Sprites.bayer(x, y))
			if level > 0.0:
				img.set_pixel(x, y, Color(c, minf(level / 4.0, 0.92)))
	return ImageTexture.create_from_image(img)
