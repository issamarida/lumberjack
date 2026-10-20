class_name ClearingFront
extends Node2D
## The ground of the cabin's clearing, in front of the path: low bushes and
## ferns along its edge, mossy rocks half sunk in the grass, and the warm
## light of the windows and the door spilling across the grass toward you.
## Low enough that the crew are always seen over it.
##
## Origin: the left end of the clearing's ground; `ground` is the grass
## line in its own space (0), `width` how far it reaches, `lights` the x of
## each warm window or door above it.

const BUSH := [Color("15281f"), Color("1f3a2c"), Color("2a4a36")]
const BUSH_LIT := Color("4a6a44")
const ROCK := [Color("3e3a4c"), Color("4c4660"), Color("5e5874")]
const MOSS := Color("3c5a38")
const WARM := Color("ffb860")

var width := 440
var lights: Array = []
var _tex: Texture2D
var _glow: Texture2D
var _t := 0.0


func _ready() -> void:
	z_index = 3
	_tex = _bake()
	var img := Image.create_empty(48, 10, false, Image.FORMAT_RGBA8)
	for y in 10:
		for x in 48:
			var d := Vector2((x - 23.5) / 24.0, (y - 1.0) / 9.0).length()
			var a := clampf(1.0 - d, 0.0, 1.0)
			var q := floorf(a * 3.0 + Sprites.bayer(x, y)) / 3.0
			if q > 0.0:
				img.set_pixel(x, y, Color(WARM, q * 0.28))
	_glow = ImageTexture.create_from_image(img)


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _bake() -> ImageTexture:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5150
	var h := 14
	var img := Image.create_empty(width, h, false, Image.FORMAT_RGBA8)
	var base := h - 4
	# Bushes and ferns along the front edge, in clumps with gaps between.
	var x := rng.randi_range(0, 10)
	while x < width:
		var r := rng.randi_range(4, 8)
		for i in r * 7:
			var a := rng.randf() * PI
			var d := sqrt(rng.randf()) * r
			var px := x + int(cos(a) * d * 1.3)
			var py := base + 3 - int(sin(a) * d * 0.9)
			var c: Color = BUSH[rng.randi() % BUSH.size()]
			if py < base + 3 - r * 0.6:
				c = BUSH_LIT if rng.randf() < 0.45 else BUSH[2]
			for k in 2:
				Branch.put(img, px + k, py, c)
			Branch.put(img, px, py + 1, BUSH[0])
		x += r * 2 + rng.randi_range(8, 30)
	# Mossy rocks sunk in the grass between them.
	for i in width / 70:
		var rx := rng.randi_range(4, width - 12)
		var rw := rng.randi_range(5, 9)
		var rh := rng.randi_range(2, 4)
		for yy in rh:
			for xx in rw:
				var k := Vector2((xx - rw / 2.0) / (rw / 2.0), (yy - rh) / float(rh)).length()
				if k < 1.0:
					var c: Color = ROCK[2] if yy == 0 else (ROCK[1] if xx < rw / 2 else ROCK[0])
					if yy == 0 and xx % 3 == 1:
						c = MOSS
					Branch.put(img, rx + xx, base + 4 - rh + yy, c)
	return ImageTexture.create_from_image(img)


func _draw() -> void:
	# The windows' light on the grass, breathing with the fire inside.
	var a := 0.85 + 0.15 * sin(_t * 3.0) * sin(_t * 1.7)
	for lx: float in lights:
		draw_texture(_glow, Vector2(lx - 24.0, -2.0), Color(1, 1, 1, a))
	draw_texture(_tex, Vector2(0, -10))
