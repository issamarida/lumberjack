class_name StormSounds
## The storm's own voice, made with the game's little chiptune synth: the
## crackle before a strike, the strike itself, old trunks groaning and
## crashing down, and two seamless loops (rain on the leaves, the rumble of
## the forest coming down behind the crew).


## The two loops, played on the level's own players.
static var rain: AudioStreamWAV
static var rumble: AudioStreamWAV


## Registers the level's sounds with Audio (once per session).
static func register_all() -> void:
	if rain:
		return
	# The air fizzing over a scorch mark: a buzzing rise with sparks in it.
	Audio.register("warn", Audio._join([Audio._sweep("square", 0.5, 90.0, 260.0, 0.16, 34.0), Audio._noise(0.5, 0.12, 2, true)]))
	# The bolt: a split-second snap, then the sky tearing open.
	Audio.register("strike", Audio._join([Audio._noise(0.08, 0.9, 1, false), Audio._sweep("square", 0.12, 1400.0, 180.0, 0.35), Audio._noise(1.4, 0.5, 9, false), Audio._thump(0.45, 0.7)]))
	# A tall trunk giving way, slow and deep.
	Audio.register("groan", Audio._join([Audio._sweep("square", 0.7, 82.0, 58.0, 0.14, 7.0), Audio._sweep("triangle", 0.7, 164.0, 120.0, 0.12, 5.0)]))
	Audio.register("crash", Audio._join([Audio._thump(0.5, 0.85), Audio._noise(0.7, 0.45, 6, false), Audio._sweep("square", 0.08, 300.0, 70.0, 0.22)]))
	rain = _loop(_rain_pcm())
	rumble = _loop(_rumble_pcm())


## Steady rain: a soft hiss with fat drops pattering through it.
static func _rain_pcm() -> PackedFloat32Array:
	var n := Audio.SR * 2
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	var lp2 := 0.0
	for i in n:
		lp += (randf_range(-1.0, 1.0) - lp) * 0.3
		lp2 += (lp - lp2) * 0.5
		out[i] = lp2 * 0.2
	for k in 90:
		var at := randi_range(0, n - 400)
		var amp := randf_range(0.05, 0.18)
		var f := randf_range(900.0, 2200.0)
		for j in 260:
			out[at + j] += sin(TAU * f * j / Audio.SR) * amp * pow(1.0 - j / 260.0, 3.0)
	_seam(out)
	return out


## A low, endless rolling rumble: the forest falling in the dark.
static func _rumble_pcm() -> PackedFloat32Array:
	var n := Audio.SR * 2
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	for i in n:
		lp += (randf_range(-1.0, 1.0) - lp) * 0.025
		var t := float(i) / Audio.SR
		out[i] = lp * 3.2 * (0.75 + 0.25 * sin(TAU * 3.0 * t))
	_seam(out)
	return out


## Fades the ends into each other so the loop has no click.
static func _seam(pcm: PackedFloat32Array) -> void:
	var fade := 600
	var n := pcm.size()
	for i in fade:
		var k := float(i) / fade
		pcm[i] = pcm[i] * k + pcm[n - fade + i] * (1.0 - k)


static func _loop(pcm: PackedFloat32Array) -> AudioStreamWAV:
	var wav: AudioStreamWAV = Audio._to_wav(pcm.slice(0, pcm.size() - 600))
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = pcm.size() - 600
	return wav
