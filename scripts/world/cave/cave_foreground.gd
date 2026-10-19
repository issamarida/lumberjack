class_name CaveForeground
extends Node2D
## Right up against the "lens", scrolling faster than the world: black
## mounds of rock along the bottom edge and hanging rock along the top, with
## big blue crystals growing out of them that glow with every flash. In the
## bell hall they are amethyst and ring along with the bells; down in the
## deep they are dead grey; by the cave mouth they give way to roots and
## ferns. Pure depth candy, kept to the edges of the screen.
##
## It follows the camera itself (it belongs to the level, not to Main), and
## judders a pixel while the rock shivers with thunder (if shake is on).

const PARALLAX := 0.35
const ROCK := Color("06070c")
const LEAFY := Color("0d120b")

var lights: CaveLights
var thunder: CaveThunder
var width := 4000
## [x from, x to] of the dead-crystal stretch and of the amethyst geode, and
## where the cave mouth starts.
var deep := Vector2(-1, -1)
var geode := Vector2(-1, -1)
var mouth_from := INF
var _items: Array = []   # [fg x, y (screen), silhouette, crystal or null, amethyst?]
var _shadow: Node2D
var _glass: Node2D
var _left := 0.0
var _bell := 0.0


func _ready() -> void:
	z_index = 20
	_shadow = Node2D.new()
	_shadow.material = CaveLight.unshaded()
	_shadow.draw.connect(_draw_items.bind(false))
	add_child(_shadow)
	_glass = Node2D.new()
	_glass.material = CaveLight.unshaded()
	_glass.draw.connect(_draw_items.bind(true))
	add_child(_glass)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7707
	var x := 420.0
	while x < width - 120.0:
		_add(rng, x, false)
		x += rng.randf_range(230.0, 360.0)
	x = 560.0
	while x < width - 200.0:
		_add(rng, x, true)
		x += rng.randf_range(320.0, 520.0)


func _process(_delta: float) -> void:
	var cam := get_viewport().get_camera_2d()
	if cam == null:
		return
	var top_left := (cam.get_screen_center_position() - Vector2(160, 90)).round()
	var jolt := Vector2.ZERO
	if thunder and thunder.shiver > 0.0 and Settings.shake:
		jolt = Vector2(1 if int(Time.get_ticks_msec() / 45) % 2 == 0 else -1, 0) * ceilf(thunder.shiver)
	position = top_left + jolt
	_left = top_left.x
	var f := lights.flash if lights else 0.0
	var c := lights.charge if lights else 0.0
	var bolt := thunder.flash if thunder else 0.0
	var b := maxf(maxf(f, bolt), 0.3 + c * 0.2)
	_glass.modulate = Color(b, b, b)
	_bell = lights.bell if lights else 0.0
	_shadow.queue_redraw()
	_glass.queue_redraw()


## Where a foreground item sits so that it passes the middle of the screen
## when the camera is centred on world x.
func _fg_x(world_x: float) -> float:
	return (world_x - 160.0) * (1.0 + PARALLAX) + 160.0


func _add(rng: RandomNumberGenerator, world_x: float, top: bool) -> void:
	var leafy := world_x > mouth_from + 120.0 and not top
	var dead := world_x > deep.x and world_x < deep.y
	var amethyst := world_x > geode.x and world_x < geode.y
	var w := rng.randi_range(70, 130)
	var h := rng.randi_range(28, 52) if not top else rng.randi_range(30, 60)
	var shape := Image.create_empty(w, h + 40, false, Image.FORMAT_RGBA8)
	var glass := Image.create_empty(w, h + 40, false, Image.FORMAT_RGBA8)
	var base := h + 40
	var ink := LEAFY if leafy else ROCK
	# A lumpy mound (or a hanging mass, painted upside down below).
	for px in w:
		var edge := minf(px, w - 1 - px) / (w * 0.5)
		var hh := int(h * (0.35 + 0.65 * sqrt(edge)) + 4.0 * sin(px * 0.21 + world_x))
		for k in hh:
			shape.set_pixel(px, base - 1 - k, ink)
	if leafy:
		# Fern fronds and grass blades poking up out of it.
		for f in rng.randi_range(4, 7):
			var fx := rng.randi_range(8, w - 8)
			var ang := rng.randf_range(-PI * 0.8, -PI * 0.2)
			var length := rng.randf_range(20.0, 36.0)
			for s in int(length):
				var t := s / length
				var p := Vector2(fx, base - h * 0.5) + Vector2(cos(ang), sin(ang)) * s + Vector2(0, t * t * 12.0)
				for k in range(-int(lerpf(3.0, 0.0, t)), int(lerpf(3.0, 0.0, t)) + 1):
					Branch.put(shape, int(p.x + k), int(p.y), ink)
	else:
		var shades: Array = CaveArt.HUSK if dead else (CaveArt.AMETHYST if amethyst else CaveArt.CRYSTAL)
		for k in rng.randi_range(1, 2):
			var foot := Vector2(rng.randi_range(w / 4, w * 3 / 4), base - h * 0.55)
			CaveArt.cluster(glass, foot, rng.randf_range(0.9, 1.5), rng, shades, dead)
	var img := shape
	var crystal := glass
	if top:
		img.flip_y()
		crystal.flip_y()
	var y := -6.0 if top else 186.0 - base
	_items.append([_fg_x(world_x) - w / 2.0, y, ImageTexture.create_from_image(img), null if leafy else ImageTexture.create_from_image(crystal), amethyst])


func _draw_items(glass: bool) -> void:
	var node := _glass if glass else _shadow
	var shift := roundf(_left * (1.0 + PARALLAX)) - _left
	for item: Array in _items:
		var sx: float = item[0] - _left - shift
		if sx < -160.0 or sx > 340.0:
			continue
		var tex: Texture2D = item[3] if glass else item[2]
		if tex:
			# Amethyst rings along with the bells.
			var lift := maxf(_bell / maxf(_glass.modulate.r, 0.3), 1.0) if glass and item[4] else 1.0
			node.draw_texture(tex, Vector2(sx, item[1]), Color(lift, lift, lift))
