class_name SquallSounds
## The Old Squall's voice and weather, made with the game's little chiptune
## synth: thunder rolling round the crag, gusts, ice forming and shattering,
## the eye being struck, the sky cracking open, and the long tired sigh at
## the end. Plus one seamless loop, the wind howling over the ridge (the rain
## loop is Level 2's, StormSounds.rain).

## The wind over Stormcrag, played on the level's own player during gusts.
static var howl: AudioStreamWAV


## Registers the level's sounds with Audio (once per session).
static func register_all() -> void:
	StormSounds.register_all()
	if howl:
		return
	# Thunder that rolls all the way round the mountain.
	Audio.register("sq_thunder", Audio._join([Audio._noise(2.6, 0.6, 22, false), Audio._thump(0.7, 0.6), Audio._delay(Audio._noise(1.4, 0.3, 30, false), 0.5)]))
	# The sky splitting: a snap, a long tearing sweep, a boom that hangs.
	Audio.register("sq_crack", Audio._join([Audio._noise(0.1, 0.95, 1, false), Audio._sweep("square", 0.7, 2400.0, 90.0, 0.32), Audio._noise(2.4, 0.55, 14, false), Audio._thump(0.9, 0.85), Audio._delay(Audio._thump(0.8, 0.5), 0.35)]))
	# A gust off the cloud's lips: a swelling rush with a low moan under it.
	Audio.register("sq_gust", Audio._join([Audio._noise(1.3, 0.42, 1, true), Audio._sweep("triangle", 1.3, 110.0, 70.0, 0.16, 3.0)]))
	# It draws a great breath in.
	Audio.register("sq_inhale", Audio._join([Audio._noise(1.0, 0.3, 2, true), Audio._sweep("triangle", 1.0, 120.0, 320.0, 0.12)]))
	# Ice forming in its belly: a crackle of glassy little notes.
	Audio.register("sq_ice", Audio._join([Audio._arp("square", [2637.0, 3136.0, 3951.0, 3136.0], 0.03, 0.08), Audio._noise(0.18, 0.18, 1, false)]))
	# An icicle bursting on the rock.
	Audio.register("sq_shatter", Audio._join([Audio._noise(0.22, 0.4, 1, false), Audio._sweep("triangle", 0.18, 3200.0, 1500.0, 0.18), Audio._delay(Audio._arp("triangle", [2093.0, 2637.0, 3136.0], 0.035, 0.1), 0.04)]))
	# A snowflake drifting free of the eye: one soft bell.
	Audio.register("sq_flake", Audio._join([Audio._sweep("triangle", 0.35, 1568.0, 1560.0, 0.12, 5.0), Audio._delay(Audio._sweep("triangle", 0.25, 2349.0, 2340.0, 0.05), 0.03)]))
	# The eye opening as it stoops: a rising shimmer with a hum in it.
	Audio.register("sq_open", Audio._join([Audio._arp("triangle", [392.0, 523.0, 659.0, 784.0, 1046.0], 0.07, 0.22), Audio._sweep("square", 0.6, 98.0, 110.0, 0.1, 18.0)]))
	# A hit on the eye: a zap, a boom, and a bright chime that says "again!".
	Audio.register("sq_eye", Audio._join([Audio._sweep("square", 0.25, 1800.0, 260.0, 0.32), Audio._noise(0.45, 0.5, 2, false), Audio._thump(0.55, 0.75), Audio._delay(Audio._arp("triangle", [1046.0, 1318.0, 1568.0, 2093.0], 0.05, 0.3), 0.08)]))
	# Stooping low: a deep, slow groan.
	Audio.register("sq_stoop", Audio._join([Audio._sweep("square", 1.0, 92.0, 62.0, 0.16, 5.0), Audio._sweep("triangle", 1.0, 184.0, 124.0, 0.14, 5.0), Audio._noise(1.0, 0.12, 12, true)]))
	# It speaks: wind grumbling in a chimney.
	Audio.register("sq_grumble", Audio._join([Audio._sweep("square", 0.9, 78.0, 66.0, 0.15, 9.0), Audio._sweep("triangle", 0.9, 156.0, 132.0, 0.12, 6.0), Audio._noise(0.9, 0.14, 8, true)]))
	# A roar between phases: wind and thunder in its throat.
	Audio.register("sq_roar", Audio._join([Audio._noise(1.4, 0.45, 6, true), Audio._sweep("square", 1.4, 62.0, 112.0, 0.2, 7.0), Audio._thump(0.6, 0.5)]))
	# Hoo hoo! The Squall finds something funny.
	var hoo: Array = []
	for i in 2:
		hoo.append(Audio._delay(Audio._join([Audio._sweep("square", 0.3, 120.0 - i * 10.0, 96.0 - i * 8.0, 0.18, 5.0), Audio._noise(0.3, 0.1, 6, true)]), i * 0.36))
	Audio.register("sq_hoo", Audio._join(hoo))
	# The long, tired sigh of a storm that has finally run out.
	Audio.register("sq_sigh", Audio._join([Audio._noise(2.8, 0.34, 2, true), Audio._sweep("triangle", 2.8, 240.0, 96.0, 0.2, 2.5), Audio._sweep("square", 2.8, 120.0, 52.0, 0.06, 2.0)]))
	# Rock giving way at the edge of the crag.
	Audio.register("sq_crumble", Audio._join([Audio._noise(0.8, 0.5, 5, false), Audio._thump(0.45, 0.7), Audio._delay(Audio._noise(0.5, 0.3, 9, false), 0.25)]))
	# The rock grumbling before it goes.
	Audio.register("sq_rattle", Audio._join([Audio._noise(0.7, 0.22, 3, true), Audio._sweep("square", 0.7, 70.0, 64.0, 0.08, 22.0)]))
	howl = StormSounds._loop(_howl_pcm())


## Wind howling over the ridge: a rushing hiss with a whistle that rises and
## falls inside it. Two seconds, seamless.
static func _howl_pcm() -> PackedFloat32Array:
	var n := Audio.SR * 2
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	var lp2 := 0.0
	var phase := 0.0
	for i in n:
		var t := float(i) / Audio.SR
		lp += (randf_range(-1.0, 1.0) - lp) * 0.12
		lp2 += (lp - lp2) * 0.3
		# One whole swell per loop, so the seam lines up.
		var swell := 0.6 + 0.4 * sin(TAU * 0.5 * t)
		phase += (420.0 + 140.0 * sin(TAU * 1.0 * t)) / Audio.SR
		out[i] = lp2 * 0.55 * swell + sin(TAU * phase) * 0.035 * swell
	StormSounds._seam(out)
	return out
