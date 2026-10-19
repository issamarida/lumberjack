class_name FrostSnow
extends Node2D
## The first snow of winter, falling around the camera: fat flakes close to
## the lens and fine ones further off, thickening as the crew climbs (the
## level sets `heavy`, 0..1), and swept sideways when a gust blows
## (FrostWind). Chunky pixels, like everything: squares, never blurs.

var heavy := 0.3
var _near: CPUParticles2D
var _far: CPUParticles2D
## Joins in as the snow gets heavy.
var _thick: CPUParticles2D
var _drift := 0.0


func _ready() -> void:
	z_index = 9
	_far = _flakes(30, Sprites.tex("dot"), 9.0, Vector2(10, 18), ["c3d0ee", "dfe8f8", "9eadda"])
	_near = _flakes(14, _square(), 5.5, Vector2(18, 30), ["f4f8ff", "ffffff", "dfe8f8"])
	_near.z_index = 1
	_thick = _flakes(26, _square(), 4.5, Vector2(22, 36), ["f4f8ff", "dfe8f8"])
	_thick.z_index = 1
	_thick.emitting = false


func _flakes(n: int, tex: Texture2D, life: float, fall: Vector2, colors: Array) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.texture = tex
	p.amount = n
	p.lifetime = life
	p.preprocess = life
	p.local_coords = false
	p.position = Vector2(0, -120)
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(260, 6)
	p.direction = Vector2.DOWN
	p.spread = 12.0
	p.initial_velocity_min = fall.x
	p.initial_velocity_max = fall.y
	p.gravity = Vector2.ZERO
	p.tangential_accel_min = -6.0
	p.tangential_accel_max = 6.0
	p.color_initial_ramp = Fx.palette_ramp(colors)
	add_child(p)
	return p


## A fat flake: 2x2, one pixel brighter.
static func _square() -> Texture2D:
	var img := Image.create_empty(2, 2, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.88, 0.92, 1.0))
	img.set_pixel(0, 0, Color.WHITE)
	return ImageTexture.create_from_image(img)


func _process(delta: float) -> void:
	var wind := FrostWind.instance
	var push := 0.0
	if wind:
		push = wind.dir * maxf(wind.blow, wind.warn * 0.35) * 160.0
	_drift = move_toward(_drift, push, delta * 300.0)
	for p: CPUParticles2D in [_far, _near, _thick]:
		var k := 0.6 if p == _far else 1.0
		p.gravity = Vector2(_drift * 2.2 * k, 0)
		# Flakes come from the side the wind blows from.
		p.position.x = -signf(_drift) * clampf(absf(_drift) * 1.2, 0.0, 140.0)
	var thick := heavy > 0.55 and visible
	if _thick.emitting != thick:
		_thick.emitting = thick
