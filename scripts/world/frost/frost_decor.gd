class_name FrostDecor
extends Node2D
## Scenery on the First Frost Pass (nothing here is solid):
##   "pine"      a pine bowed under snow (size: height in px), its foot at
##               the origin. Big ones stand in front of the path, darker.
##   "overhang"  a lip of rock jutting over the path, snow on its back and
##               icicles under it (where falling icicles come loose; see
##               the level's icicle droppers). Origin: the underside, left.
##   "cairn"     a little stack of stones the giants left to mark the way.
##   "post"      an old giant's spear planted as a trail marker, a rag tied
##               to it that streams the way the wind blows (and snaps out
##               straight in a gust).
##   "sign"      a slab of slate with letters scratched in, frost in them.

var kind := "pine"
var size := 40.0
var text := ""
var _tex: Texture2D
var _t := 0.0


func _init(what := "pine", s := 0, amount := 40.0, words := "") -> void:
	kind = what
	size = amount
	text = words
	z_index = -2
	match kind:
		"pine":
			_tex = FrostArt.bake_pine(int(size), s, false)
			if size > 70.0:
				z_index = 3
		"overhang":
			_tex = FrostArt.bake_overhang(int(size), s)
			z_index = 1
		"post":
			z_index = -1
		"sign":
			z_index = -1


func _ready() -> void:
	if kind == "sign":
		Settings.device_changed.connect(queue_redraw)
	set_process(kind == "post")


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	match kind:
		"pine":
			draw_texture(_tex, Vector2(-floorf(_tex.get_width() / 2.0), -_tex.get_height()))
		"overhang":
			draw_texture(_tex, Vector2(0, -20))
		"cairn":
			_draw_cairn()
		"post":
			_draw_post()
		"sign":
			_draw_sign()


func _draw_cairn() -> void:
	var stones := [[-6, -3, 12, 3], [-5, -6, 9, 3], [-3, -9, 7, 3], [-2, -12, 4, 3]]
	for st: Array in stones:
		draw_rect(Rect2(st[0], st[1], st[2], st[3]), FrostArt.ROCK[3])
		draw_rect(Rect2(st[0], st[1] + st[3] - 1, st[2], 1), FrostArt.ROCK[1])
		draw_rect(Rect2(st[0], st[1], st[2] - 1, 1), FrostArt.SNOW[1])
	draw_rect(Rect2(-2, -13, 3, 1), FrostArt.SNOW[0])


## A giant's spear as a trail post, and a rag that shows the wind.
func _draw_post() -> void:
	draw_rect(Rect2(0, -34, 2, 34), Color("3a3550"))
	draw_rect(Rect2(0, -34, 1, 34), Color("5a5878"))
	# The spearhead, rimed over.
	draw_rect(Rect2(-1, -40, 4, 6), Color("8b8fa3"))
	draw_rect(Rect2(0, -43, 2, 3), Color("c8ecff"))
	draw_rect(Rect2(-1, -36, 4, 1), FrostArt.SNOW[0])
	# The rag: which way, and how hard.
	var wind := FrostWind.instance
	var d := 1.0
	var k := 0.2
	if wind and wind.dir != 0:
		d = float(wind.dir)
		k = maxf(wind.blow, wind.warn * 0.4)
	var length := roundf(lerpf(4.0, 13.0, k))
	for i in int(length):
		var droop := roundf((1.0 - k) * i * 0.6)
		var flap := roundf(sin(_t * lerpf(4.0, 16.0, k) + i * 0.8) * (0.6 + k))
		var x := 1.0 + (i + 1) * d
		var col := Color("4a6a94") if (i / 2) % 2 == 0 else Color("33486a")
		draw_rect(Rect2(x, -31 + droop + flap, 1, 3), col)


func _draw_sign() -> void:
	var shown := Settings.fill(text)
	var w := PixelFont.width(shown) + 8
	var x0 := -floori(w / 2.0)
	# A leaning slab of slate on two stones, snow on its top edge.
	draw_rect(Rect2(x0 + 2, -4, 3, 4), FrostArt.ROCK[2])
	draw_rect(Rect2(x0 + w - 5, -4, 3, 4), FrostArt.ROCK[2])
	draw_rect(Rect2(x0, -16, w, 12), FrostArt.ROCK[1])
	draw_rect(Rect2(x0, -16, w, 1), FrostArt.ROCK[3])
	draw_rect(Rect2(x0, -5, w, 1), FrostArt.JOINT)
	draw_rect(Rect2(x0 - 1, -17, w + 2, 1), FrostArt.SNOW[1])
	draw_rect(Rect2(x0 + 1, -18, w - 3, 1), FrostArt.SNOW[0])
	PixelFont.draw(self, shown, Vector2(x0 + 4, -13), FrostArt.ICE[2], 1, FrostArt.JOINT)
