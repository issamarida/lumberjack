class_name RhythmPlatform
extends StaticBody2D
## A platform that comes and goes on the beat.
##
## Its whole life is a pure function of the shared level clock (Level.clock,
## the same on every machine in a room), so every screen sees it solid on
## exactly the same beats; the music is nudged onto that clock, never the
## other way round. It is one-way, so one appearing around you never traps
## you, and it has three honest tells:
##   half a step before it turns solid, its outline shimmers;
##   while solid it shines (palette cycling, never a smooth gradient);
##   for the last half step before it goes, it flickers ("dream": blinking
##   to its bare bracket) or dissolves ("sun": ordered-dither steps).
## When it is gone, a dotted bracket still marks where it will come back.
##
## Example (a sunlit pair for Level 8, at the finale's 76 BPM):
##   var a := RhythmPlatform.new(36, "#.", 0, RhythmPlatform.beat(76.0), "sun")
##   var b := RhythmPlatform.new(36, "#.", 1, RhythmPlatform.beat(76.0), "sun")
## Return them from LevelDef.spawn() and call level.add_platform() on them
## so falling things and their shadows know when they are there.
##
## Parameters (all passed to new()):
##   width    in pixels (the walkable top is a one-way slab this wide).
##   pattern  one character per step, looping forever: "#" solid, "." air.
##              toggling pair:  A "#." phase 0, B "#." phase 1
##              snake link i:   "###......" phase i (the lit stretch travels)
##              3-step run:     "#.." with phases 0, 1, 2
##   phase    how many steps the pattern is shifted (snake link i uses i).
##   period   seconds per step; one beat is RhythmPlatform.beat(bpm).
##   style    "dream" (Level 5: shimmering crystal cycling pastel pink,
##            lavender and cyan) or "sun" (Level 8: a sunlit leaf that fades
##            in and out with the beat).
##   opts     "note": scale degree of the chime it rings as it arrives near
##                    the local player (-1: silent);
##            "offset": seconds added to the level clock.

enum Cue { GONE, WARN, SOLID, FLICKER }

## The walkable slab, and the crystals (or leaf tips) hanging under it.
const BODY := 6
const HANG := 6
const PAD := 1
## Colours in one shimmer cycle. The palette turns twice a beat.
const FRAMES := 6
const TURNS_PER_STEP := 2
## F major pentatonic, the soundtrack's key, for the arrival chimes.
const SCALE := [0, 2, 4, 7, 9]

## Each tier of the tile cycles through six colours; the sixth is a pale
## sheen, so a glint sweeps across every platform as the palette turns.
const PALETTES := {
	"dream": {
		"hi": ["ffe0f2", "f9dcff", "e9dcff", "dce6ff", "d8f8ff", "ffffff"],
		"mid": ["ff9fd4", "eda0f2", "c8a2ff", "a6b4ff", "8ee4ff", "f4ecff"],
		"lo": ["d06aac", "b26ad4", "8d6be0", "6d84e6", "4cb0de", "c9b8ff"],
		"deep": ["8a3f86", "743f9e", "5a40a8", "4a52ad", "3a77a8", "8f7fd8"],
		"ink": "24123a", "edge": "c8f8ff", "ghost": "c2a8f4", "flash": "fff6ff",
		"sparks": ["ffffff", "ffc6ec", "b8f4ff", "dccaff"],
		"sound": "beat_bell",
	},
	"sun": {
		"hi": ["c3cf5a", "cfd866", "dde27a", "fff2b0", "dde27a", "cfd866"],
		"mid": ["8fae3c", "98b544", "a7c04a", "f6d36a", "a7c04a", "98b544"],
		"lo": ["6f8f2e", "769535", "7d9f35", "d9a640", "7d9f35", "769535"],
		"deep": ["4f6d24", "56742a", "5d7f2a", "a8792c", "5d7f2a", "56742a"],
		"ink": "2c3a14", "edge": "ffe68a", "ghost": "d9c46a", "flash": "fff6c8",
		"sparks": ["fff2b0", "ffd76a", "f6c13d", "e4f58a"],
		"sound": "beat_pluck",
	},
}

const TIERS := ["", "hi", "mid", "lo", "deep"]
const INK := 5

var width: int
var pattern: String
var phase: int
var period: float
var style := "dream"
var note := -1
var offset := 0.0

var _level: Level
var _col: CollisionShape2D
var _on := PackedByteArray()
var _was_solid := false
var _arrived_step := -100
var _frames: Array[Texture2D] = []
var _outline: Array[Texture2D] = []
var _fades: Array[Texture2D] = []
var _ghost: Texture2D
var _flash: Texture2D
var _sparks: CPUParticles2D
var _seed := 0

static var _chimed := -1


static func beat(bpm: float) -> float:
	return 60.0 / bpm


func _init(w := 32, steps := "#.", shift := 0, step_seconds := 0.6667, look := "dream", opts := {}) -> void:
	width = w
	pattern = steps if steps != "" else "#"
	phase = shift
	period = maxf(step_seconds, 0.05)
	style = look if PALETTES.has(look) else "dream"
	note = int(opts.get("note", -1))
	offset = float(opts.get("offset", 0.0))
	for ch in pattern:
		_on.append(1 if ch == "#" else 0)
	collision_layer = 1
	collision_mask = 0


func _ready() -> void:
	_level = Level.current
	_seed = int(position.x) * 31 + int(position.y) * 7 + phase
	_col = Branch.make_collider(width)
	add_child(_col)
	_was_solid = solid_at(now())
	_col.disabled = not _was_solid
	_bake()
	_sparks = _make_sparks()
	add_child(_sparks)
	RhythmPlatform.ensure_sounds()


# --- timing: a pure function of the shared clock -------------------------------

## Seconds on the shared level clock.
func now() -> float:
	return (_level.clock if _level else 0.0) + offset


## Which step of the song it is at time t (before this platform's phase).
func step_at(t: float) -> int:
	return floori(t / period)


func solid_at(t: float) -> bool:
	return _lit(step_at(t))


## What it looks like at time t: gone, shimmering in, solid, or about to go.
func cue_at(t: float) -> Cue:
	var s := step_at(t)
	var late := t / period - s >= 0.5
	if _lit(s):
		return Cue.FLICKER if late and not _lit(s + 1) else Cue.SOLID
	return Cue.WARN if late and _lit(s + 1) else Cue.GONE


func _lit(step: int) -> bool:
	return _on[posmod(step - phase, _on.size())] == 1


func is_solid() -> bool:
	return solid_at(now())


func surface() -> Rect2:
	return Rect2(global_position, Vector2(width, 6))


func on_stood(player: Node2D, landed: bool) -> void:
	if landed:
		var x := clampf(player.global_position.x, global_position.x + 2, global_position.x + width - 2)
		Fx.burst(get_parent(), Vector2(x, global_position.y), "dot", 4, 0.5, PALETTES[style]["sparks"], {
			"spread": 70.0, "speed": Vector2(10, 26), "gravity": Vector2(0, 30), "extents": Vector2(3, 0),
		})


func _physics_process(_delta: float) -> void:
	var t := now()
	var solid := solid_at(t)
	if solid != _was_solid:
		_was_solid = solid
		_col.disabled = not solid
		if solid:
			_arrive(step_at(t))
	var sparkle := solid and Settings.leaves
	if _sparks.emitting != sparkle:
		_sparks.emitting = sparkle


func _process(_delta: float) -> void:
	queue_redraw()


## Just turned solid: ring its note if it is close to this machine's player.
func _arrive(step: int) -> void:
	_arrived_step = step
	if note < 0 or _level == null or not _level.active or _chimed == step:
		return
	var me := Lumberjack.local_player
	if me == null:
		return
	var d := global_position + Vector2(width / 2.0, 0) - me.global_position
	if absf(d.x) > 180.0 or absf(d.y) > 110.0:
		return
	_chimed = step
	var semis: int = SCALE[note % SCALE.size()] + 12 * (note / SCALE.size())
	Audio.play_note(PALETTES[style]["sound"], semis, -13.0)


# --- drawing ------------------------------------------------------------------

func _draw() -> void:
	var t := now()
	var beats := t / period
	var s := floori(beats)
	var frac := beats - s
	var at := Vector2(-PAD, -PAD)
	var turn := posmod(floori(beats * TURNS_PER_STEP), FRAMES)
	match cue_at(t):
		Cue.GONE:
			draw_texture(_ghost, at)
		Cue.WARN:
			var k := (frac - 0.5) * 2.0
			if style == "sun":
				draw_texture(_fades[clampi(floori(k * 3.0), 0, 2)], at)
			draw_texture(_outline[floori(beats * 8.0) % 2], at, Color(1, 1, 1, 0.45 if k < 0.5 else 1.0))
		Cue.SOLID:
			if s == _arrived_step and frac < 0.07:
				draw_texture(_flash, at)
			else:
				draw_texture(_frames[turn], at)
			_draw_glint(s, frac)
			if s == _arrived_step and frac < 0.25:
				_draw_pop(frac / 0.25)
		Cue.FLICKER:
			if style == "sun":
				var k := (frac - 0.5) * 2.0
				draw_texture(_fades[2 - clampi(floori(k * 3.0), 0, 2)], at)
			elif floori(frac * 16.0) % 2 == 0:
				draw_texture(_frames[turn], at)
			else:
				# Blinking out: body and bare bracket by turns, never the
				# arriving shimmer, so going and coming never look alike.
				draw_texture(_ghost, at)


## Now and then a tiny four-point star winks on the tile.
func _draw_glint(s: int, frac: float) -> void:
	var half := floori(frac * 2.0)
	var h := absi((s * 2 + half) * 73856093 ^ _seed * 19349663)
	if h % 3 != 0:
		return
	var local := fmod(frac * 2.0, 1.0)
	if local > 0.3:
		return
	var p := Vector2(2 + h % maxi(width - 4, 1), 1 + (h / 7) % (BODY - 2))
	var c := Color(1, 1, 1, 1.0 - local / 0.3)
	draw_rect(Rect2(p, Vector2.ONE), c)
	if local < 0.18:
		for o: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			draw_rect(Rect2(p + o, Vector2.ONE), Color(c, c.a * 0.6))


## Arriving: sparks spring off both top corners.
func _draw_pop(k: float) -> void:
	var c := Color(PALETTES[style]["edge"])
	c.a = 1.0 - k
	var reach := roundf(2.0 + k * 7.0)
	for corner: Vector2 in [Vector2(0, 0), Vector2(width - 1, 0)]:
		var out := -1.0 if corner.x == 0 else 1.0
		for dir: Vector2 in [Vector2(out, -1), Vector2(out * 0.4, -1.3), Vector2(out, -0.2)]:
			draw_rect(Rect2(corner + (dir * reach).round(), Vector2.ONE), c)


# --- baking -------------------------------------------------------------------

## Builds the tile map once (tier and diagonal band per pixel), then paints
## every palette frame, the shimmering outline, the ghost and the flash.
func _bake() -> void:
	var w2 := width + PAD * 2
	var h2 := BODY + HANG + PAD * 2
	var tier := PackedByteArray()
	tier.resize(w2 * h2)
	var rng := RandomNumberGenerator.new()
	rng.seed = _seed
	if style == "sun":
		_shape_leaf(tier, w2, rng)
	else:
		_shape_crystal(tier, w2, rng)
	# Ink around the sides and underneath (never on the walking surface).
	var ink := tier.duplicate()
	for y in h2:
		for x in w2:
			if tier[y * w2 + x] != 0:
				continue
			for o: Vector2i in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
				var nx := x + o.x
				var ny := y + o.y
				if nx < 0 or ny < 0 or nx >= w2 or ny >= h2 or tier[ny * w2 + nx] == 0:
					continue
				if o.y == 1 and ny == PAD:
					continue
				ink[y * w2 + x] = INK
				break
	tier = ink
	var pal: Dictionary = PALETTES[style]
	var colors := {}
	for t in range(1, 5):
		var row: Array[Color] = []
		for hex: String in pal[TIERS[t]]:
			row.append(Color(hex))
		colors[t] = row
	var ink_c := Color(pal["ink"])
	_frames.clear()
	for f in FRAMES:
		var img := Image.create_empty(w2, h2, false, Image.FORMAT_RGBA8)
		for y in h2:
			for x in w2:
				var t := tier[y * w2 + x]
				if t == INK:
					img.set_pixel(x, y, ink_c)
				elif t > 0:
					var band := floori((x + y) / 3.0)
					img.set_pixel(x, y, (colors[t] as Array)[posmod(band - f, FRAMES)])
		_frames.append(ImageTexture.create_from_image(img))
	# The shimmering outline, in two marching halves.
	var edge := Color(pal["edge"])
	_outline.clear()
	for m in 2:
		var img := Image.create_empty(w2, h2, false, Image.FORMAT_RGBA8)
		for y in h2:
			for x in w2:
				var t := tier[y * w2 + x]
				if t == 0 or t == INK or (x + y) % 2 != m:
					continue
				if y == PAD or _touches(tier, w2, h2, x, y):
					img.set_pixel(x, y, edge)
		_outline.append(ImageTexture.create_from_image(img))
	# A dotted bracket where it will come back: its top edge and two corners.
	var ghost := Image.create_empty(w2, h2, false, Image.FORMAT_RGBA8)
	var gc := Color(pal["ghost"], 0.8)
	for x in range(PAD, PAD + width):
		var i := x - PAD
		if i < 2 or i > width - 3 or i % 3 == 1:
			ghost.set_pixel(x, PAD, gc)
	for k in range(1, 3):
		ghost.set_pixel(PAD, PAD + k, gc)
		ghost.set_pixel(PAD + width - 1, PAD + k, gc)
	_ghost = ImageTexture.create_from_image(ghost)
	# A bright flash for the instant it lands on the beat.
	var flash := Image.create_empty(w2, h2, false, Image.FORMAT_RGBA8)
	var fc := Color(pal["flash"])
	for y in h2:
		for x in w2:
			var t := tier[y * w2 + x]
			if t == INK:
				flash.set_pixel(x, y, ink_c)
			elif t > 0:
				flash.set_pixel(x, y, fc if t < 4 else (colors[1] as Array)[2])
	_flash = ImageTexture.create_from_image(flash)
	# Dithered fades (the sunlit leaf dissolves rather than flickers).
	_fades.clear()
	if style == "sun":
		var base := _frames[0].get_image()
		for level in [1, 2, 3]:
			var img := Image.create_empty(w2, h2, false, Image.FORMAT_RGBA8)
			for y in h2:
				for x in w2:
					if Sprites.bayer(x, y) < level / 4.0:
						img.set_pixel(x, y, base.get_pixel(x, y))
			_fades.append(ImageTexture.create_from_image(img))


func _touches(tier: PackedByteArray, w2: int, h2: int, x: int, y: int) -> bool:
	for o: Vector2i in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
		var nx := x + o.x
		var ny := y + o.y
		if nx < 0 or ny < 0 or nx >= w2 or ny >= h2:
			return true
		var t := tier[ny * w2 + nx]
		if t == 0 or t == INK:
			return true
	return false


## A slab of cut crystal: lit top, faceted face, shards hanging beneath.
func _shape_crystal(tier: PackedByteArray, w2: int, rng: RandomNumberGenerator) -> void:
	var facet := rng.randi_range(0, 8)
	for y in BODY:
		for x in width:
			if (y == 0 or y == BODY - 1) and (x == 0 or x == width - 1):
				continue
			var t := 1 if y == 0 else (2 if y < 4 else 3)
			if (x + facet) % 9 == 0 and y > 0:
				t = 3 if t == 2 else 4
			elif (x + facet) % 9 == 1 and y == 1:
				t = 1
			tier[(y + PAD) * w2 + x + PAD] = t
	var x := rng.randi_range(1, 3)
	while x < width - 3:
		var half := rng.randi_range(1, 2)
		var length := rng.randi_range(2, HANG)
		var cx := x + half
		for k in length:
			var hw := int(roundf(half * (1.0 - float(k) / length)))
			for dx in range(-hw, hw + 1):
				if cx + dx < 1 or cx + dx > width - 2:
					continue
				var t := 3 if dx <= 0 else 4
				if k == length - 1:
					t = 3
				tier[(BODY + k + PAD) * w2 + cx + dx + PAD] = t
		x += half * 2 + 1 + rng.randi_range(1, 4)


## A broad sunlit leaf lying flat: a bright midrib, veins, tips curling down.
func _shape_leaf(tier: PackedByteArray, w2: int, rng: RandomNumberGenerator) -> void:
	for x in width:
		var u := (x + 0.5) / width * 2.0 - 1.0
		var thick := clampi(int(roundf(BODY * (1.0 - pow(absf(u), 5.0)))), 2, BODY - 1)
		var curl := 1 if absf(u) > 0.92 else 0
		for y in thick:
			var t := 1 if y == 0 else (2 if y < thick - 1 else 3)
			if y == 1 and x % 2 == 0:
				t = 1
			if y > 1 and (x + y * 2) % 7 == 0:
				t = 3
			tier[(y + curl + PAD) * w2 + x + PAD] = t
	# A stem and a few drooping leaflets underneath.
	var stem := width / 2 + rng.randi_range(-3, 3)
	for k in HANG:
		tier[(BODY - 1 + k + PAD) * w2 + stem + PAD + (k / 3)] = 4
	for i in maxi(1, width / 16):
		var lx := rng.randi_range(3, width - 4)
		for k in rng.randi_range(1, 3):
			tier[(BODY - 1 + k + PAD) * w2 + lx + PAD] = 3


## Sparkles drifting off the underside while it is solid.
func _make_sparks() -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.texture = Sprites.tex("dot")
	p.amount = maxi(2, width / 12)
	p.lifetime = 1.2
	p.local_coords = false
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(width / 2.0, 1)
	p.position = Vector2(width / 2.0, BODY + 2)
	p.direction = Vector2.DOWN
	p.spread = 30.0
	p.initial_velocity_min = 3.0
	p.initial_velocity_max = 10.0
	p.gravity = Vector2(0, 10)
	p.color_initial_ramp = Fx.palette_ramp(PALETTES[style]["sparks"])
	var blink := Gradient.new()
	blink.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	blink.offsets = PackedFloat32Array([0.0, 0.3, 0.45, 0.7, 0.85])
	blink.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.5), Color.WHITE, Color(1, 1, 1, 0.45), Color(1, 1, 1, 0.2)])
	p.color_ramp = blink
	p.emitting = false
	p.z_index = -1
	return p


## The chimes, synthesised once: a soft bell (dream) and a wooden pluck (sun).
static func ensure_sounds() -> void:
	if Audio.has_sfx("beat_bell"):
		return
	Audio.register("beat_bell", Audio._join([
		Audio._sweep("triangle", 0.6, 698.46, 698.46, 0.2),
		Audio._sweep("triangle", 0.32, 1396.9, 1396.9, 0.07),
		Audio._sweep("square", 0.05, 2793.8, 2793.8, 0.025),
	]))
	Audio.register("beat_pluck", Audio._join([
		Audio._sweep("triangle", 0.22, 698.46, 698.46, 0.24),
		Audio._noise(0.03, 0.08, 2, false),
	]))
