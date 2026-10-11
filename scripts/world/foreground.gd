class_name Foreground
extends Node2D
## Dark fern silhouettes right up against the "lens", scrolling faster than
## the world. Pure depth candy; they sit low enough never to hide the path.

const PARALLAX := 0.3

var _items: Array = []   # [Texture2D, Vector2]


func _init() -> void:
	z_index = 20


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var x := 60.0
	while x < Level.WIDTH * (1.0 + PARALLAX) + 200.0:
		_items.append([_bake_fern(rng), Vector2(x, rng.randi_range(166, 178))])
		x += rng.randf_range(170.0, 300.0)
	queue_redraw()


## Called with the camera's top-left each frame.
func follow(cam_left: float) -> void:
	position.x = -roundf(cam_left * PARALLAX)


func _draw() -> void:
	for item: Array in _items:
		draw_texture(item[0], item[1])


func _bake_fern(rng: RandomNumberGenerator) -> ImageTexture:
	var img := Image.create_empty(80, 50, false, Image.FORMAT_RGBA8)
	var body := Color("2e2a14")
	var rim := Color("4f4a22")
	var base := Vector2(40, 49)
	for f in rng.randi_range(4, 6):
		var ang := rng.randf_range(-PI * 0.85, -PI * 0.15)
		var dir := Vector2(cos(ang), sin(ang))
		var length := rng.randf_range(28.0, 44.0)
		for s in int(length):
			var t := s / length
			var p := (base + dir * s + Vector2(0, t * t * 18.0)).round()
			var leaflet := int(lerpf(5.0, 1.0, t))
			for k in range(-leaflet, leaflet + 1):
				var q := p + Vector2(-dir.y, dir.x) * k
				Branch.put(img, int(q.x), int(q.y), body)
			Branch.put(img, int(p.x), int(p.y) - leaflet - 1, rim)
	return ImageTexture.create_from_image(img)
