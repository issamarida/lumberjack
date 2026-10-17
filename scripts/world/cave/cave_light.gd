class_name CaveLight
## Light in the crystal cave, kept chunky and 8-bit.
##
## Every light is a PointLight2D with a hard-stepped texture: three flat
## bands (bright, half, dim) with a thin ordered-dither seam between them, no
## smooth falloff. Textures are baked at 1:1 so a light sitting on a whole
## pixel lands its bands exactly on the grid (an even-sized texture centred
## on an integer position samples each texel dead centre).
##
## The crystals' rhythm lives here too, as pure functions of the shared
## level clock, so every machine in a room flashes on the same frame.

## Background crystals flash every PERIOD seconds and hold for FLASH, then
## step down through DECAY levels (each STEP long) into the dark.
const PERIOD := 2.5
const FLASH := 0.4
const STEP := 0.12
const DECAY := [0.6, 0.3]
## How long the crystals glow brighter, in steps, before each flash.
const CHARGE := 0.36
## A flash rolls along the cave a touch later the further east it is, so
## the light sweeps forward (seconds per pixel).
const RIPPLE := 0.0003

## Lantern on every lumberjack: about two tiles of light.
const LANTERN_RADIUS := 16
const LANTERN_BANDS := [[0.5, 1.0], [0.8, 0.62], [1.0, 0.3]]
const LANTERN_COLOR := Color(1.0, 0.8, 0.5)
## A crystal's flash: wide enough to show the next few jumps.
const FLASH_RADIUS := 160
const FLASH_BANDS := [[0.45, 1.0], [0.75, 0.72], [1.0, 0.42]]
const FLASH_COLOR := Color(0.56, 0.82, 1.0)
## A flash is a touch brighter than plain light, so lit rock pops.
const FLASH_ENERGY := 1.35

static var _tex := {}
static var _unshaded: CanvasItemMaterial
static var _glow: CanvasItemMaterial


## A banded light texture: `bands` are [outer edge (0..1 of radius), level].
static func texture(radius: int, bands: Array) -> Texture2D:
	var key := "%d:%s" % [radius, str(bands)]
	if _tex.has(key):
		return _tex[key]
	var size := radius * 2
	var img := Image.create_empty(size, size, false, Image.FORMAT_RGBA8)
	# The seam between two bands is dithered over a few pixels, so the rings
	# read as hard 8-bit steps rather than perfect circles.
	var seam := maxf(1.0, radius / 14.0)
	for y in size:
		for x in size:
			var d := Vector2(x + 0.5 - radius, y + 0.5 - radius).length()
			var v := 0.0
			for i in bands.size():
				var edge: float = bands[i][0] * radius
				if d < edge:
					v = bands[i][1]
					# Inside the seam, some pixels already take the next band.
					var into := (edge - d) / seam
					if into < 1.0 and Sprites.bayer(x, y) > into:
						v = bands[i + 1][1] if i + 1 < bands.size() else 0.0
					break
			if v > 0.0:
				img.set_pixel(x, y, Color(v, v, v, 1.0))
	var t := ImageTexture.create_from_image(img)
	_tex[key] = t
	return t


static func make(radius: int, bands: Array, color: Color) -> PointLight2D:
	var light := PointLight2D.new()
	light.texture = texture(radius, bands)
	light.color = color
	light.energy = 0.0
	light.enabled = false
	return light


static func lantern() -> PointLight2D:
	return make(LANTERN_RADIUS, LANTERN_BANDS, LANTERN_COLOR)


static func flash_light() -> PointLight2D:
	return make(FLASH_RADIUS, FLASH_BANDS, FLASH_COLOR)


## For things that shine by themselves: the darkness tint does not touch them.
static func unshaded() -> CanvasItemMaterial:
	if _unshaded == null:
		_unshaded = CanvasItemMaterial.new()
		_unshaded.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	return _unshaded


## Additive and self-lit: halos and glints.
static func glow() -> CanvasItemMaterial:
	if _glow == null:
		_glow = CanvasItemMaterial.new()
		_glow.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		_glow.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return _glow


# --- the crystals' rhythm (pure functions of the level clock) ---------------------

## Seconds into the current pulse for a crystal at world x.
static func pulse_phase(clock: float, x: float, offset := 0.0) -> float:
	return fposmod(clock - x * RIPPLE + offset * PERIOD, PERIOD)


## Which pulse this is (for chiming a little tune).
static func pulse_index(clock: float, x: float, offset := 0.0) -> int:
	return floori((clock - x * RIPPLE + offset * PERIOD) / PERIOD)


## 0..1 light of a background crystal: full, then two steps down, then dark.
static func pulse_at(clock: float, x: float, offset := 0.0) -> float:
	return envelope(pulse_phase(clock, x, offset), FLASH)


## 0..1 how charged a crystal looks in the moments before it flashes.
static func charge_at(clock: float, x: float, offset := 0.0) -> float:
	var to_next := PERIOD - pulse_phase(clock, x, offset)
	if to_next > CHARGE:
		return 0.0
	return ceilf((CHARGE - to_next) / CHARGE * 3.0) / 3.0


## A flash that started `since` seconds ago and holds for `hold`.
static func envelope(since: float, hold: float) -> float:
	if since < 0.0:
		return 0.0
	if since < hold:
		return 1.0
	var k := int((since - hold) / STEP)
	return DECAY[k] if k < DECAY.size() else 0.0
