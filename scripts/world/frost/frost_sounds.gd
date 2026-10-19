class_name FrostSounds
## The First Frost Pass, made with the game's little chiptune synth: the
## wind over the pass and its gusts, an axe biting into the snow, icicles,
## drifts giving way, a campfire catching, the snowpack's warning thump, the
## avalanche, and a split log hissing downhill. Plus three seamless loops:
## the wind, the avalanche's roar, and the sled's runners.

## The wind over the pass (its volume follows the gusts).
static var wind: AudioStreamWAV
## The avalanche coming down the mountain behind the crew.
static var roar: AudioStreamWAV
## Snow hissing under the sled.
static var hiss: AudioStreamWAV


## Registers the level's sounds with Audio (once per session).
static func register_all() -> void:
	if wind:
		return
	# A gust arriving: a rush that swells and fades, a low moan in it.
	Audio.register("gust", Audio._join([Audio._noise(1.6, 0.4, 1, true), Audio._sweep("triangle", 1.6, 150.0, 96.0, 0.12, 3.0)]))
	# The axe driven into packed snow: a crunch and a dull thock.
	Audio.register("plant", Audio._join([Audio._noise(0.12, 0.45, 2, false), Audio._thump(0.14, 0.5), Audio._sweep("square", 0.05, 300.0, 180.0, 0.12)]))
	# An icicle letting go: a glassy tick and a creak.
	Audio.register("ice_creak", Audio._join([Audio._sweep("square", 0.18, 2600.0, 2300.0, 0.08, 30.0), Audio._delay(Audio._sweep("triangle", 0.1, 3400.0, 3000.0, 0.08), 0.12)]))
	# An icicle bursting: a shower of glass.
	Audio.register("ice_shatter", Audio._join([Audio._noise(0.2, 0.36, 1, false), Audio._sweep("triangle", 0.16, 3600.0, 1700.0, 0.16), Audio._delay(Audio._arp("triangle", [2349.0, 2794.0, 3520.0], 0.03, 0.1), 0.04)]))
	# Soft snow taking a pair of boots, and starting to slump.
	Audio.register("drift_creak", Audio._join([Audio._noise(0.35, 0.3, 4, true), Audio._sweep("square", 0.3, 120.0, 90.0, 0.06, 12.0)]))
	# The drift going: a hushed whumpf of powder.
	Audio.register("drift_fall", Audio._join([Audio._noise(0.6, 0.45, 3, false), Audio._thump(0.3, 0.45)]))
	# Snow sifting back into a drift.
	Audio.register("drift_back", Audio._noise(0.4, 0.14, 2, true))
	# A campfire catching: a soft whoomp, then crackles.
	Audio.register("fire_light", Audio._join([Audio._noise(0.5, 0.4, 3, true), Audio._thump(0.25, 0.3), Audio._delay(Audio._noise(0.05, 0.3, 1, false), 0.35), Audio._delay(Audio._noise(0.04, 0.25, 1, false), 0.5), Audio._delay(Audio._noise(0.05, 0.2, 1, false), 0.62)]))
	# A log popping in the fire.
	Audio.register("fire_pop", Audio._join([Audio._noise(0.04, 0.3, 1, false), Audio._sweep("square", 0.03, 1400.0, 900.0, 0.06)]))
	# The snowpack settling under the summit: the deep thump before it all goes.
	Audio.register("whumpf", Audio._join([Audio._thump(0.9, 0.9), Audio._noise(0.9, 0.35, 16, false), Audio._sweep("square", 0.8, 60.0, 42.0, 0.12, 6.0)]))
	# The big axe through the big log: a crack and a split.
	Audio.register("split", Audio._join([Audio._noise(0.08, 0.8, 1, false), Audio._sweep("square", 0.35, 900.0, 140.0, 0.25), Audio._thump(0.4, 0.6), Audio._delay(Audio._noise(0.3, 0.3, 4, false), 0.1)]))
	# The sled leaving the ground and landing again.
	Audio.register("sled_jump", Audio._sweep("triangle", 0.25, 220.0, 440.0, 0.16))
	Audio.register("sled_land", Audio._join([Audio._thump(0.3, 0.7), Audio._noise(0.35, 0.4, 2, false)]))
	# A snow-laden bough across the way, knocked off.
	Audio.register("bough", Audio._join([Audio._noise(0.4, 0.4, 2, false), Audio._sweep("square", 0.12, 500.0, 220.0, 0.1)]))
	# Out of the avalanche's way at the foot of the mountain.
	Audio.register("safe", Audio._arp("triangle", [523.0, 659.0, 784.0, 1046.0, 1318.0], 0.08, 0.22))
	wind = StormSounds._loop(_wind_pcm())
	roar = StormSounds._loop(_roar_pcm())
	hiss = StormSounds._loop(_hiss_pcm())


## Wind across a high pass: a cold hiss with a thin whistle drifting in it.
## Two seconds, seamless.
static func _wind_pcm() -> PackedFloat32Array:
	var n := Audio.SR * 2
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	var lp2 := 0.0
	var phase := 0.0
	for i in n:
		var t := float(i) / Audio.SR
		lp += (randf_range(-1.0, 1.0) - lp) * 0.2
		lp2 += (lp - lp2) * 0.45
		var swell := 0.65 + 0.35 * sin(TAU * 0.5 * t)
		phase += (760.0 + 220.0 * sin(TAU * 1.0 * t)) / Audio.SR
		out[i] = lp2 * 0.5 * swell + sin(TAU * phase) * 0.025 * swell
	StormSounds._seam(out)
	return out


## The avalanche: a deep, grinding roar with thumps rolling through it.
static func _roar_pcm() -> PackedFloat32Array:
	var n := Audio.SR * 2
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	var lp2 := 0.0
	var lp3 := 0.0
	for i in n:
		var t := float(i) / Audio.SR
		lp += (randf_range(-1.0, 1.0) - lp) * 0.06
		lp2 += (lp - lp2) * 0.08
		lp3 += (lp2 - lp3) * 0.2
		var rumble := 0.7 + 0.3 * sin(TAU * 2.0 * t) * sin(TAU * 1.5 * t)
		out[i] = (lp3 * 2.6 + lp * 0.2) * rumble
	StormSounds._seam(out)
	return out


## Snow under the runners: a steady bright hiss.
static func _hiss_pcm() -> PackedFloat32Array:
	var n := Audio.SR
	var out := PackedFloat32Array()
	out.resize(n)
	var last := 0.0
	for i in n:
		var white := randf_range(-1.0, 1.0)
		out[i] = (white - last) * 0.18
		last = white
	StormSounds._seam(out)
	return out
