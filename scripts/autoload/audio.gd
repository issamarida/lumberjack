extends Node
## Music + sound effects.
##
## The soundtrack is a set of pre-rendered loops, one per stretch of the
## journey (see tools/compose_music.py). Sound effects are tiny chiptune
## blips synthesised once at boot, so there are no sample files to ship and
## every sound shares the music's 8-bit voice. Levels can add their own with
## register() and the little synth below (_sweep, _arp, _noise, _thump, _join).
## Characters' chiptune voices (ChipVoice) have their own few players on a
## Voices bus (the VOICES setting) that feeds the SFX bus.
##
## The boss fights' music is adaptive: a loop split into stems that play in
## lockstep (AudioStreamSynchronized), each turned up or down as the fight
## goes with set_layers(): the Old Squall gains its theme, its fury and its
## tempest, and the home theme sparkles through whenever its eye opens;
## Chief Halldor's challenge adds war drums, then horns, wave by wave.

const MUSIC := preload("res://assets/music/canopy_lofi.ogg")
const SR := 22050
const VOICES := 12
## Syllables of speech: a few, so one can ring out while the next starts.
const SPEECH := 3
## name -> file and tempo. Missing files fall back to the canopy theme.
const TRACKS := {
	"canopy": {"path": "res://assets/music/canopy_lofi.ogg", "bpm": 76.0},
	"storm": {"path": "res://assets/music/storm.ogg", "bpm": 112.0},
	"village": {"path": "res://assets/music/village.ogg", "bpm": 84.0},
	"falls": {"path": "res://assets/music/falls.ogg", "bpm": 96.0},
	"dream": {"path": "res://assets/music/dream.ogg", "bpm": 90.0},
	"giants": {"path": "res://assets/music/giants.ogg", "bpm": 100.0},
	"frost": {"path": "res://assets/music/frost.ogg", "bpm": 80.0},
	"avalanche": {"path": "res://assets/music/avalanche.ogg", "bpm": 160.0},
	"finale": {"path": "res://assets/music/finale.ogg", "bpm": 76.0},
	# Adaptive: one file per stem, <path><stem>.ogg; the first stem is the base.
	"squall": {"path": "res://assets/music/squall_", "bpm": 138.0, "layers": ["core", "theme", "fury", "tempest", "eye"]},
	"moot": {"path": "res://assets/music/moot_", "bpm": 100.0, "layers": ["core", "war", "horn"]},
}
## dB a stem sits at when it is out of the mix.
const LAYER_OFF := -60.0

var track := ""
## The adaptive track's stems: name -> [index, dB now, dB wanted, dB per second].
var _layers := {}
var _music: AudioStreamPlayer
var _fading: AudioStreamPlayer
var _pool: Array[AudioStreamPlayer] = []
var _next := 0
var _sfx := {}
var _loop: AudioStreamPlayer
var _music_bus := 0
var _sfx_bus := 0
var _voice_bus := 0
var _speech: Array[AudioStreamPlayer] = []
var _next_speech := 0
var _duck: AudioEffectAmplify
var _duck_tween: Tween
## A second, smaller step back while the narrator reads (under_voice()).
var _voice_duck: AudioEffectAmplify
var _voice_tween: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_music_bus = _make_bus("Music")
	_sfx_bus = _make_bus("SFX")
	_voice_bus = _make_bus("Voices", "SFX")
	var muffle := AudioEffectLowPassFilter.new()
	muffle.cutoff_hz = 700.0
	AudioServer.add_bus_effect(_music_bus, muffle)
	AudioServer.set_bus_effect_enabled(_music_bus, 0, false)
	# Steps the music back while someone talks or a card is up (duck()).
	_duck = AudioEffectAmplify.new()
	AudioServer.add_bus_effect(_music_bus, _duck)
	_voice_duck = AudioEffectAmplify.new()
	AudioServer.add_bus_effect(_music_bus, _voice_duck)

	var song: AudioStreamOggVorbis = MUSIC
	song.loop = true
	_music = AudioStreamPlayer.new()
	_music.stream = song
	_music.bus = "Music"
	add_child(_music)
	_fading = AudioStreamPlayer.new()
	_fading.bus = "Music"
	add_child(_fading)
	track = "canopy"
	for i in VOICES:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		_pool.append(p)

	_loop = AudioStreamPlayer.new()
	_loop.bus = "SFX"
	add_child(_loop)
	for i in SPEECH:
		var s := AudioStreamPlayer.new()
		s.bus = "Voices"
		add_child(s)
		_speech.append(s)

	_build_sfx()
	Settings.changed.connect(_apply_volume)
	_apply_volume()
	_music.play()


## Plays a named effect. A pinch of random pitch keeps repeats from feeling robotic.
func play(sfx_name: String, volume_db := 0.0, pitch_jitter := 0.04) -> void:
	var stream: AudioStream = _sfx.get(sfx_name)
	if stream == null or Settings.sounds == 0:
		return
	var p := _pool[_next]
	_next = (_next + 1) % VOICES
	p.stream = stream
	p.volume_db = volume_db
	p.pitch_scale = 1.0 + randf_range(-pitch_jitter, pitch_jitter)
	p.play()


## The same effect, tuned up by `semitones` (chop-chain notes climb a scale).
func play_note(sfx_name: String, semitones: float, volume_db := 0.0) -> void:
	var stream: AudioStream = _sfx.get(sfx_name)
	if stream == null or Settings.sounds == 0:
		return
	var p := _pool[_next]
	_next = (_next + 1) % VOICES
	p.stream = stream
	p.volume_db = volume_db
	p.pitch_scale = pow(2.0, semitones / 12.0)
	p.play()


## One syllable of someone talking (see ChipVoice).
func play_voice(stream: AudioStream, volume_db := 0.0) -> void:
	if stream == null or Settings.sounds == 0 or Settings.voices == 0:
		return
	var p := _speech[_next_speech]
	_next_speech = (_next_speech + 1) % SPEECH
	p.stream = stream
	p.volume_db = volume_db
	p.play()


## Adds (or replaces) a named effect, e.g. one a level synthesises for itself.
func register(sfx_name: String, stream: AudioStream) -> void:
	_sfx[sfx_name] = stream


func has_sfx(sfx_name: String) -> bool:
	return _sfx.has(sfx_name)


## Crossfades to another loop from TRACKS. Does nothing if it is already on.
func play_music(track_name: String, fade := 1.2, from := 0.0) -> void:
	if track_name == track and _music.playing:
		return
	var info: Dictionary = TRACKS.get(track_name, TRACKS["canopy"])
	var stream: AudioStream = MUSIC
	_layers.clear()
	if info.has("layers"):
		stream = _layered(info)
	elif ResourceLoader.exists(info["path"]):
		stream = load(info["path"])
	if stream is AudioStreamOggVorbis:
		var ogg: AudioStreamOggVorbis = stream
		ogg.loop = true
	track = track_name
	var old := _music
	_music = _fading
	_fading = old
	_music.stream = stream
	_music.volume_db = -40.0
	_music.play(from)
	var tw := create_tween()
	tw.tween_property(_music, "volume_db", 0.0, fade)
	tw.parallel().tween_property(_fading, "volume_db", -40.0, fade)
	tw.tween_callback(_fading.stop)


## The stems of an adaptive track, in lockstep: the base stem at full, the
## rest silent until set_layers() brings them in.
func _layered(info: Dictionary) -> AudioStream:
	var names: Array = info["layers"]
	var sync := AudioStreamSynchronized.new()
	sync.stream_count = names.size()
	for i in names.size():
		var path := str(info["path"]) + str(names[i]) + ".ogg"
		var ogg: AudioStreamOggVorbis = load(path) if ResourceLoader.exists(path) else null
		if ogg == null:
			return MUSIC
		ogg.loop = true
		sync.set_sync_stream(i, ogg)
		var db := 0.0 if i == 0 else LAYER_OFF
		sync.set_sync_stream_volume(i, db)
		_layers[names[i]] = [i, db, db, 0.0]
	return sync


## Turns an adaptive track's stems up or down: {stem: dB (0 full, LAYER_OFF
## out)}, each getting there over `time` seconds. Stems not named keep
## where they are going. Does nothing unless an adaptive track is on.
func set_layers(levels: Dictionary, time := 1.0) -> void:
	for stem: String in levels:
		if not _layers.has(stem):
			continue
		var l: Array = _layers[stem]
		var want := float(levels[stem])
		if absf(float(l[2]) - want) < 0.01:
			continue
		l[2] = want
		l[3] = absf(want - float(l[1])) / maxf(time, 0.01)


func _process(delta: float) -> void:
	if _layers.is_empty() or not (_music.stream is AudioStreamSynchronized):
		return
	var sync: AudioStreamSynchronized = _music.stream
	for stem: String in _layers:
		var l: Array = _layers[stem]
		if float(l[1]) == float(l[2]):
			continue
		l[1] = move_toward(float(l[1]), float(l[2]), float(l[3]) * delta)
		sync.set_sync_stream_volume(int(l[0]), float(l[1]))


## Tempo of the loop that is playing.
func bpm() -> float:
	return float(TRACKS.get(track, TRACKS["canopy"])["bpm"])


## Seconds into the playing loop (with output latency taken off).
func music_position() -> float:
	return _music.get_playback_position() + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency()


func music_length() -> float:
	return _music.stream.get_length() if _music.stream else 0.0


## Nudges the loop to `seconds` if it has drifted more than `tolerance`
## (rhythm levels keep their music on the shared level clock this way).
func keep_music_at(seconds: float, tolerance := 0.05) -> void:
	var length := music_length()
	if length <= 0.0 or not _music.playing:
		return
	var want := fposmod(seconds, length)
	var drift := absf(music_position() - want)
	if minf(drift, length - drift) > tolerance:
		_music.seek(want)


## One looping ambience at a time (the cutscene's rain).
func start_loop(sfx_name: String, volume_db := 0.0) -> void:
	_loop.stream = _sfx.get(sfx_name)
	_loop.volume_db = volume_db
	_loop.play()


func stop_loop() -> void:
	_loop.stop()


## Pausing tucks the music behind a warm low-pass, like hearing it from inside.
func muffle(on: bool) -> void:
	AudioServer.set_bus_effect_enabled(_music_bus, 0, on)


## Brings the music to `db` (0 = full) over `time` seconds: a step back
## for a conversation or a level's last moments, and up again after.
func duck(db: float, time := 0.5) -> void:
	if _duck == null:
		return
	if _duck_tween:
		_duck_tween.kill()
	_duck_tween = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_duck_tween.tween_property(_duck, "volume_db", db, time)


## The music a little quieter underneath while the narrator reads (on top
## of any duck()).
func under_voice(on: bool) -> void:
	if _voice_duck == null:
		return
	if _voice_tween:
		_voice_tween.kill()
	_voice_tween = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_voice_tween.tween_property(_voice_duck, "volume_db", -6.0 if on else 0.0, 0.25 if on else 0.7)


func _make_bus(bus_name: String, send := "Master") -> int:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx == -1:
		AudioServer.add_bus()
		idx = AudioServer.bus_count - 1
		AudioServer.set_bus_name(idx, bus_name)
		AudioServer.set_bus_send(idx, send)
	return idx


func _apply_volume() -> void:
	_set_bus_level(_music_bus, Settings.music)
	_set_bus_level(_sfx_bus, Settings.sounds)
	_set_bus_level(_voice_bus, Settings.voices)


func _set_bus_level(bus: int, level: int) -> void:
	AudioServer.set_bus_mute(bus, level <= 0)
	# Perceptual curve: each step of the 0..10 slider feels like an even step.
	AudioServer.set_bus_volume_db(bus, linear_to_db(pow(level / 10.0, 1.6)))


# --- tiny synth ---------------------------------------------------------------

func _build_sfx() -> void:
	_sfx["jump"] = _sweep("square", 0.12, 280.0, 560.0, 0.32)
	_sfx["land"] = _thump(0.09, 0.55)
	_sfx["swish"] = _noise(0.07, 0.22, 2, true)
	_sfx["tok"] = _join([_sweep("square", 0.035, 900.0, 700.0, 0.35), _noise(0.06, 0.25, 3, false)])
	_sfx["bonk"] = _sweep("triangle", 0.08, 330.0, 180.0, 0.55)
	_sfx["crack"] = _join([_noise(0.12, 0.45, 4, false), _thump(0.06, 0.4)])
	_sfx["hurt"] = _sweep("square", 0.26, 480.0, 150.0, 0.32, 18.0)
	_sfx["mango"] = _arp("triangle", [988.0, 1319.0], 0.06, 0.5)
	_sfx["lantern"] = _arp("triangle", [523.0, 659.0, 784.0, 1047.0], 0.07, 0.5)
	_sfx["boing"] = _sweep("triangle", 0.3, 170.0, 720.0, 0.55, 9.0)
	_sfx["creak"] = _sweep("square", 0.22, 140.0, 95.0, 0.18, 30.0)
	_sfx["rustle"] = _noise(0.16, 0.12, 1, true)
	_sfx["tick"] = _sweep("square", 0.025, 880.0, 880.0, 0.18)
	_sfx["ok"] = _arp("square", [660.0, 990.0], 0.045, 0.22)
	_sfx["meow"] = _join([_sweep("triangle", 0.09, 520.0, 780.0, 0.3, 7.0), _delay(_sweep("triangle", 0.28, 780.0, 430.0, 0.3, 7.0), 0.09)])
	_sfx["thunder"] = _join([_noise(1.6, 0.55, 18, false), _thump(0.5, 0.5)])
	var rain := _noise(1.0, 0.16, 1, false)
	_flatten(rain)
	_sfx["rain"] = rain
	_sfx["purr"] = _purr()
	var crackle := _noise(1.0, 0.1, 1, false)
	_crackle(crackle)
	_sfx["crackle"] = crackle
	_sfx["home"] = _arp("triangle", [698.0, 880.0, 1047.0, 1319.0, 1397.0, 1760.0], 0.11, 0.45)
	# The campaign's shared sounds.
	_sfx["boost"] = _join([_sweep("square", 0.07, 784.0, 1046.0, 0.26), _noise(0.05, 0.2, 3, false)])
	_sfx["seed"] = _sweep("triangle", 0.35, 300.0, 900.0, 0.35, 6.0)
	_sfx["pop"] = _join([_sweep("square", 0.05, 1200.0, 500.0, 0.25), _noise(0.08, 0.25, 2, false)])
	_sfx["spore"] = _noise(0.25, 0.14, 2, true)
	_sfx["snap"] = _join([_noise(0.18, 0.55, 3, false), _thump(0.12, 0.5), _sweep("square", 0.06, 220.0, 90.0, 0.25)])
	_sfx["carving"] = _arp("triangle", [587.0, 740.0, 880.0, 1175.0], 0.06, 0.5)
	_sfx["card"] = _arp("square", [523.0, 659.0, 784.0, 1047.0, 784.0, 1047.0], 0.09, 0.22)
	_sfx["talk"] = _sweep("square", 0.03, 520.0, 560.0, 0.12)
	_sfx["whoosh"] = _noise(0.3, 0.3, 1, true)
	_sfx["zap"] = _join([_noise(0.4, 0.6, 2, false), _sweep("square", 0.2, 900.0, 120.0, 0.3)])
	_sfx["buzz"] = _sweep("square", 0.25, 110.0, 130.0, 0.12, 40.0)
	_sfx["thud"] = _join([_thump(0.2, 0.7), _noise(0.1, 0.3, 4, false)])
	_sfx["chime"] = _arp("triangle", [1319.0, 1760.0, 2093.0], 0.05, 0.35)
	_sfx["rumble"] = _join([_noise(1.2, 0.4, 24, false), _thump(0.6, 0.5)])
	_sfx["yawn"] = _sweep("triangle", 0.5, 330.0, 220.0, 0.25, 5.0)


func _wave(kind: String, phase: float) -> float:
	var p := fmod(phase, 1.0)
	if kind == "square":
		return 1.0 if p < 0.5 else -1.0
	return 4.0 * absf(p - 0.5) - 1.0  # triangle


func _sweep(kind: String, dur: float, f0: float, f1: float, vol: float, vibrato := 0.0) -> AudioStreamWAV:
	var n := int(dur * SR)
	var out := PackedFloat32Array()
	out.resize(n)
	var phase := 0.0
	for i in n:
		var t := float(i) / n
		var f := f0 * pow(f1 / f0, t)
		if vibrato > 0.0:
			f *= 1.0 + 0.04 * sin(TAU * vibrato * i / SR)
		phase += f / SR
		out[i] = _wave(kind, phase) * vol * pow(1.0 - t, 1.5) * minf(1.0, i / 60.0)
	return _to_wav(out)


func _arp(kind: String, freqs: Array, step: float, vol: float) -> AudioStreamWAV:
	var notes: Array[PackedFloat32Array] = []
	for k in freqs.size():
		var tail := 3.0 if k == freqs.size() - 1 else 1.0
		notes.append(_sweep(kind, step * tail, freqs[k], freqs[k], vol).get_meta("pcm"))
	var out := PackedFloat32Array()
	for k in notes.size():
		out.append_array(notes[k])
	return _to_wav(out)


func _noise(dur: float, vol: float, hold: int, swell: bool) -> AudioStreamWAV:
	var n := int(dur * SR)
	var out := PackedFloat32Array()
	out.resize(n)
	var v := 0.0
	var lp := 0.0
	for i in n:
		if i % hold == 0:
			v = randf_range(-1.0, 1.0)
		lp += (v - lp) * 0.5
		var t := float(i) / n
		var env := sin(PI * t) if swell else pow(1.0 - t, 2.0)
		out[i] = lp * vol * env
	return _to_wav(out)


func _thump(dur: float, vol: float) -> AudioStreamWAV:
	var n := int(dur * SR)
	var out := PackedFloat32Array()
	out.resize(n)
	var phase := 0.0
	for i in n:
		var t := float(i) / n
		phase += (60.0 + 140.0 * (1.0 - t) * (1.0 - t)) / SR
		out[i] = (sin(TAU * phase) * 0.8 + randf_range(-0.2, 0.2) * (1.0 - t)) * vol * (1.0 - t)
	return _to_wav(out)


func _join(parts: Array) -> AudioStreamWAV:
	var out := PackedFloat32Array()
	for part: AudioStreamWAV in parts:
		var pcm: PackedFloat32Array = part.get_meta("pcm")
		if out.size() < pcm.size():
			out.resize(pcm.size())
		for i in pcm.size():
			out[i] += pcm[i]
	return _to_wav(out)


## A low, rolling rumble, pulsing about 25 times a second.
func _purr() -> AudioStreamWAV:
	var n := int(1.4 * SR)
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	for i in n:
		var t := float(i) / SR
		lp += (randf_range(-1.0, 1.0) - lp) * 0.04
		var pulse := 0.5 + 0.5 * sin(TAU * 24.0 * t)
		var env := sin(PI * t / 1.4)
		out[i] = lp * 2.2 * pulse * env
	return _to_wav(out)


## A fire's pops and snaps, looping seamlessly under the ending.
func _crackle(wav: AudioStreamWAV) -> void:
	var n := SR
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	for i in n:
		lp += (randf_range(-1.0, 1.0) - lp) * 0.08
		out[i] = lp * 0.05
	for k in 14:
		var at := randi_range(0, n - 200)
		var amp := randf_range(0.15, 0.5)
		for j in randi_range(20, 120):
			out[at + j] += randf_range(-amp, amp) * (1.0 - j / 120.0)
	var fresh := _to_wav(out)
	wav.data = fresh.data
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = n


func _delay(part: AudioStreamWAV, seconds: float) -> AudioStreamWAV:
	var pcm: PackedFloat32Array = part.get_meta("pcm")
	var out := PackedFloat32Array()
	out.resize(int(seconds * SR))
	out.append_array(pcm)
	return _to_wav(out)


## Re-synthesises a noise burst as a steady, seamlessly looping hiss.
func _flatten(wav: AudioStreamWAV) -> void:
	var n := SR
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	for i in n:
		lp += (randf_range(-1.0, 1.0) - lp) * 0.35
		out[i] = lp * 0.22
	var fresh := _to_wav(out)
	wav.data = fresh.data
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = n


func _to_wav(pcm: PackedFloat32Array) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(pcm.size() * 2)
	for i in pcm.size():
		bytes.encode_s16(i * 2, int(clampf(pcm[i], -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SR
	wav.stereo = false
	wav.data = bytes
	wav.set_meta("pcm", pcm)
	return wav
