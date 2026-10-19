class_name CaveLight
## Light in the crystal cave, kept chunky and 8-bit, and the cave's one
## language of light:
##
##   blue-white   the great crystals' beat: a flash every third beat of the
##                music. Timing.
##   amber        safe footing: the crew's lanterns, checkpoint lanterns,
##                glow-worms on the lips of solid rock, glow-moths, mangoes.
##   violet/green bell crystals and the glass bridges they grow. Temporary.
##   pale cracks  rock that will give way (no glow-worm lives on loose rock).
##
## Every light is a PointLight2D with a hard-stepped texture: three flat
## bands (bright, half, dim) with a thin ordered-dither seam between them, no
## smooth falloff. Textures are baked at 1:1 so a light sitting on a whole
## pixel lands its bands exactly on the grid (an even-sized texture centred
## on an integer position samples each texel dead centre).
##
## The crystals' rhythm lives here too, as pure functions of the shared
## level clock, so every machine in a room flashes on the same frame. The
## cave's music is held on that same clock (see LevelCave.tick), so every
## flash lands on a beat of the loop: the crystals gather themselves over
## one beat, in three steps, and flash on the next.

## The cave loop's tempo (Audio.TRACKS["cave"]).
const BPM := 70.0
const BEAT := 60.0 / BPM
## A flash every third beat (2.57 s; 32 to a lap of the 96-beat loop). It
## holds for half a beat, then steps down through DECAY (each STEP long).
const PERIOD := BEAT * 3.0
const FLASH := BEAT * 0.5
const STEP := 0.12
const DECAY := [0.6, 0.3]
## The crystals gather themselves over the beat before each flash.
const CHARGE := BEAT
## Glow-worms the light has woken glow on after it goes, in these steps,
## each AFTER_STEP long: the edges you saw stay marked a moment longer.
const AFTER := [0.7, 0.45, 0.22]
const AFTER_STEP := 0.2

## Which notes the flash chime may pick, by bar of the cave loop (24 bars of
## Dm9 Bb F C7sus drifting, then PROG_B and PROG_A; tools/compose_music.py):
## pitch classes of the chord under it, so the chime always fits.
const BAR_CHORDS := [
	[2, 5, 9, 0, 4], [2, 5, 9, 0, 4], [10, 2, 5, 9], [10, 2, 5, 9], [5, 9, 0, 4], [5, 9, 0, 4], [0, 5, 7, 10], [0, 5, 7, 10],
	[2, 5, 9, 0], [10, 2, 5, 9], [5, 9, 0, 4], [0, 4, 7, 11], [2, 5, 9, 0], [10, 2, 5, 9], [7, 10, 2, 5], [0, 4, 7, 10],
	[5, 9, 0, 4], [4, 7, 11, 2], [2, 5, 9, 0], [0, 4, 7, 11], [10, 2, 5, 9], [9, 0, 4, 7], [7, 10, 2, 5], [0, 5, 7, 10],
]
const CHIME_TUNE := [0, 2, 1, 3, 2, 4, 1, 0]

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
## Glow-worms and moths: a warm amber.
const WORM := Color("ffc25a")
const WORM_HI := Color("fff0b8")
const WORM_DIM := Color("a8541e")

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

## Seconds into the current pulse. `offset` shifts a crystal's flash by part
## of a period; thirds keep it on the beat (1/3: one beat later).
static func pulse_phase(clock: float, offset := 0.0) -> float:
	return fposmod(clock + offset * PERIOD, PERIOD)


## Which pulse this is (for chiming a little tune).
static func pulse_index(clock: float, offset := 0.0) -> int:
	return floori((clock + offset * PERIOD) / PERIOD)


## 0..1 light of a great crystal: full, then two steps down, then dark.
static func pulse_at(clock: float, offset := 0.0) -> float:
	return envelope(pulse_phase(clock, offset), FLASH)


## 0..1 how charged a crystal looks in the beat before it flashes (three
## steps: 1/3, 2/3, 1).
static func charge_at(clock: float, offset := 0.0) -> float:
	var to_next := PERIOD - pulse_phase(clock, offset)
	if to_next > CHARGE:
		return 0.0
	return ceilf((CHARGE - to_next) / CHARGE * 3.0) / 3.0


## Semitones above the chime's C for flash `i` at `clock`: a note of the
## chord the cave loop is playing (the loop is held on the level clock).
static func chime_note(clock: float, i: int) -> float:
	var bar := posmod(floori(clock / (BEAT * 4.0)), BAR_CHORDS.size())
	var chord: Array = BAR_CHORDS[bar]
	return float(chord[CHIME_TUNE[posmod(i, CHIME_TUNE.size())] % chord.size()])


## Seconds until a crystal next flashes.
static func until_flash(clock: float, offset := 0.0) -> float:
	var p := pulse_phase(clock, offset)
	return 0.0 if p < FLASH else PERIOD - p


## A flash that started `since` seconds ago and holds for `hold`.
static func envelope(since: float, hold: float) -> float:
	if since < 0.0:
		return 0.0
	if since < hold:
		return 1.0
	var k := int((since - hold) / STEP)
	return DECAY[k] if k < DECAY.size() else 0.0


## How awake the glow-worms are `since` seconds after a light of `hold`
## seconds began: fully while it shines, then fading in AFTER steps.
static func wake(since: float, hold: float) -> float:
	if since < 0.0:
		return 0.0
	var lit := hold + DECAY.size() * STEP
	if since < lit:
		return 1.0
	var k := int((since - lit) / AFTER_STEP)
	return AFTER[k] if k < AFTER.size() else 0.0
