class_name Foreground
extends Node2D
## Dark silhouettes right up against the "lens", scrolling faster than the
## world: ferns along the bottom edge, leafy curtains hanging from the top
## (only under a canopy: out on open plains they would hang from nothing).
## Pure depth candy; they stay at the edges, clear of the path.

const PARALLAX := 0.3

var _items: Array = []   # [Texture2D, Vector2]


func _init(w := 3440, with_curtains := true) -> void:
	z_index = 20
	width = w
	curtains = with_curtains


var width := 3440
var curtains := true


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var x := 60.0
	while x < width * (1.0 + PARALLAX) + 200.0:
		_items.append([_bake_fern(rng), Vector2(x, rng.randi_range(166, 178))])
		x += rng.randf_range(170.0, 300.0)
	x = 140.0
	while curtains and x < width * (1.0 + PARALLAX) + 200.0:
		_items.append([_bake_curtain(rng), Vector2(x, -128 + rng.randi_range(0, 10))])
		x += rng.randf_range(240.0, 420.0)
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


func _bake_curtain(rng: RandomNumberGenerator) -> ImageTexture:
	var img := Image.create_empty(56, 150, false, Image.FORMAT_RGBA8)
	var body := Color("1f2a14")
	var rim := Color("4f5a22")
	# A heavy leaf mass along the top...
	for i in 70:
		var p := Vector2i(rng.randi_range(2, 53), rng.randi_range(0, 34 - absi(rng.randi_range(-12, 12))))
		img.fill_rect(Rect2i(p.x - 2, p.y - 1, 5, 3), body)
	# ...and vines trailing down out of it, leafy all the way.
	for v in rng.randi_range(3, 5):
		var vx := rng.randi_range(6, 50)
		var length := rng.randi_range(60, 146)
		for y in range(20, length):
			var x := vx + int(roundf(sin(y * 0.07 + v) * 2.0))
			Branch.put(img, x, y, body)
			if y % 5 == 0:
				var side := 1 if (y / 5) % 2 == 0 else -2
				img.fill_rect(Rect2i(x + side, y, 2, 2), body)
				Branch.put(img, x + side, y + 2, rim)
	return ImageTexture.create_from_image(img)
