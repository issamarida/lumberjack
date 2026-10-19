class_name CaveCrystal
extends Node2D
## A great cluster of blue crystal crowning a column of rock behind the path
## (or, with "hang", hanging from one like a chandelier). It breathes a faint
## glow in the dark, gathers itself in three quick steps, then flashes: for a
## moment every rock within reach is lit, and the crew sees the way. Then the
## dark comes back and they jump from memory. A "dead" one (a husk) never
## shines; down in the deep only the crew's axes light the way.
##
## The flash is a pure function of the shared level clock (see CaveLight),
## so it lands on the same frame (and the same beat of the music) on every
## machine. Its light is switched off when the camera is far away
## (CaveLights decides). While it shines it wakes the glow-worms on the rock
## around it ("cave_waker").

## Glow in the dark between flashes (0..1 of full brightness).
const DIM := 0.26

var level: Level
var size := 2
## Shifts this crystal's flash by part of a period (0..1). Thirds keep it on
## the beat: 1/3 flashes one beat after the others.
var offset := 0.0
## Hangs from the roof instead of standing on a column.
var hang := false
## Gone dark: grey and cracked, lit only by the world, never flashing.
var dead := false
## Set by CaveLights: false when the camera is far away, and dimmer where
## daylight already reaches.
var allow_light := true
var light_scale := 1.0
## 0..1, this frame's light (read by CaveLights for the backdrop).
var light_level := 0.0
var _rock: Sprite2D
var _crystal: Sprite2D
var _halo: Sprite2D
var _glints: Node2D
var _light: PointLight2D
var _spots: Array[Vector2] = []
var _seed := 0
var _stem: Texture2D
var _stem_rect := Rect2()


func _init(cluster_size := 2, seed_value := 0, opts := {}) -> void:
	size = clampi(cluster_size, 1, 3)
	_seed = seed_value
	offset = float(opts.get("offset", 0.0))
	hang = bool(opts.get("hang", false))
	dead = bool(opts.get("dead", false))
	z_index = -4
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED


func _ready() -> void:
	var baked := _bake()
	_rock = Sprite2D.new()
	_rock.texture = baked[0]
	_rock.centered = false
	_rock.offset = baked[2]
	add_child(_rock)
	_crystal = Sprite2D.new()
	_crystal.texture = baked[1]
	_crystal.centered = false
	_crystal.offset = baked[2]
	if not dead:
		_crystal.material = CaveLight.unshaded()
	add_child(_crystal)
	if not dead:
		# Its halo, its glints and its light: only living crystals shine.
		var up := 1.0 if hang else -1.0
		_halo = Sprite2D.new()
		_halo.texture = CaveArt.halo(18 + size * 12, CaveArt.CRYSTAL[3], 0.13)
		_halo.material = CaveLight.glow()
		_halo.position = Vector2(0, up * (8 + size * 9))
		add_child(_halo)
		_glints = Node2D.new()
		_glints.material = CaveLight.unshaded()
		_glints.draw.connect(_draw_glints)
		add_child(_glints)
		_light = CaveLight.flash_light()
		_light.position = Vector2(0, up * (6 + size * 8))
		add_child(_light)
		add_to_group("cave_crystal")
		add_to_group("cave_waker")
	# The column it grows from, a shade further back than the path.
	var sw := 14 + size * 8
	if hang:
		var top := (level.bounds.position.y if level else -90.0) - 8.0
		var h := maxi(int(position.y - top), 8)
		_stem = CaveArt.pillar(sw, h, _seed + 3, 1, 0)
		_stem_rect = Rect2(-sw / 2.0, -h, sw, h)
	else:
		var h := maxi(int(Ledge.depth() - position.y), 8)
		_stem = CaveArt.pillar(sw, h, _seed + 3, 1, 0)
		_stem_rect = Rect2(-sw / 2.0, 0, sw, h)
	if dead:
		set_process(false)
	else:
		_update()


func _draw() -> void:
	if _stem:
		draw_texture(_stem, _stem_rect.position, Color(0.6, 0.6, 0.66))
		if not hang:
			draw_texture_rect(CaveArt.depth_fade(), _stem_rect, true)


func _process(_delta: float) -> void:
	_update()


func _update() -> void:
	var clock := level.clock if level else 0.0
	var b := CaveLight.pulse_at(clock, offset)
	var c := CaveLight.charge_at(clock, offset)
	light_level = b
	var glow := maxf(b, DIM + c * (0.62 - DIM))
	_crystal.modulate = Color(glow, glow, glow)
	_halo.modulate.a = maxf(b, c * 0.35)
	_light.energy = b * CaveLight.FLASH_ENERGY * light_scale
	_light.enabled = allow_light and b > 0.0
	_glints.visible = b > 0.0 or c > 0.5
	if _glints.visible:
		_glints.queue_redraw()


## Where its light comes from, how far it reaches and how awake it keeps the
## glow-worms (see CaveLights).
func wake_point() -> Vector2:
	return _light.global_position if _light else global_position


func wake_reach() -> float:
	return CaveLight.FLASH_RADIUS * 0.92 if allow_light else 0.0


func wake_level() -> float:
	if level == null or not allow_light:
		return 0.0
	return CaveLight.wake(CaveLight.pulse_phase(level.clock, offset), CaveLight.FLASH)


## A few tiny four-point stars wink on the crystal while it shines.
func _draw_glints() -> void:
	if _spots.is_empty() or level == null:
		return
	var k := CaveLight.pulse_index(level.clock, offset)
	for i in 2:
		var p: Vector2 = _spots[(k * 3 + i * 5) % _spots.size()]
		_glints.draw_rect(Rect2(p, Vector2.ONE), Color.WHITE)
		for o: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			_glints.draw_rect(Rect2(p + o, Vector2.ONE), Color(0.8, 0.95, 1.0, 0.7))


## [rock outcrop (lit by the world), crystals (self-lit), offset to the foot].
func _bake() -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = _seed * 977 + size
	var w := size * 66 + 34
	var h := size * 34 + 30
	var foot := Vector2(w / 2.0, h - 12.0)
	var rock := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	var tile := CaveArt.rock_tile()
	# A lump of the wall the crystals grow from.
	var rx := 10.0 + size * 9.0
	var ry := 6.0 + size * 2.5
	for y in range(maxi(0, int(foot.y - ry * 1.3)), mini(h, int(foot.y + ry * 1.3 + 3.0))):
		for x in range(maxi(0, int(foot.x - rx * 1.3)), mini(w, int(foot.x + rx * 1.3) + 1)):
			var d := Vector2((x - foot.x) / rx, (y - foot.y - 2.0) / ry)
			var bump := 0.12 * sin(x * 0.9 + _seed) + 0.1 * sin(x * 0.37)
			if d.length() < 1.0 + bump:
				var col := tile.get_pixel(x % tile.get_width(), (y + 60) % tile.get_height())
				if d.y < -0.6 and d.x < 0.2:
					col = CaveArt.SLATE[5]
				elif d.y > 0.5:
					col = CaveArt.SLATE[1]
				rock.set_pixel(x, y, col)
	var crystal := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	var shades: Array = CaveArt.HUSK if dead else CaveArt.CRYSTAL
	CaveArt.cluster(crystal, foot, size, rng, shades, dead)
	# A few small ones round the edge of the lump.
	for i in size + 1:
		var side := -1.0 if i % 2 == 0 else 1.0
		var at := foot + Vector2(side * rng.randf_range(rx * 0.6, rx * 0.95), rng.randf_range(0.0, 3.0))
		CaveArt.prism(crystal, at, rng.randf_range(3.0, 5.0), rng.randf_range(6.0, 11.0), side * rng.randf_range(0.4, 0.9), shades)
	# Remember some bright pixels for the glints.
	for i in 900:
		var q := Vector2i(rng.randi_range(0, w - 1), rng.randi_range(0, h - 1))
		if crystal.get_pixelv(q).is_equal_approx(CaveArt.CRYSTAL[4]):
			_spots.append(Vector2(q) - foot)
	if hang:
		rock.flip_y()
		crystal.flip_y()
		foot.y = h - foot.y
		for i in _spots.size():
			_spots[i].y = -_spots[i].y
	return [ImageTexture.create_from_image(rock), ImageTexture.create_from_image(crystal), -foot]
