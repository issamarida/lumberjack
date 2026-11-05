class_name ChipVoice
extends RefCounted
## Chiptune voices for everyone who speaks: playful beeps and boops, low
## gurgles, tiny mews, and a soft typewriter purr for the narrator, all
## synthesised on demand (no samples) and kept in step with the text as it
## types out.
##
##   var say := ChipVoice.line("WELL NOW. SOMEBODY WALKED OUT OF THAT STORM!", "ELDER")
##   # every frame:   chars_shown = say.step(delta)
##   # on a tap:      chars_shown = say.skip()     (finishes silently)
##   # animations:    say.since_beat(), say.beat_len()
##
## A line is split into syllables (one per vowel group, so BAR-NA-BY is
## three). Each one sounds the moment its first letter appears, never on a
## space. Its pitch comes from the letters of its word, so the same word
## always sounds the same; the vowel sets the colour (A and E bright beeps,
## O and U round boops) and the first consonant the attack (P, T, K click; S,
## F, H hiss; M, N, L, R swell). A question rises at the end, an exclamation
## is punchier, and the text itself waits at commas, full stops and "...".
## Each voice has its own speaking rate. Finishing a line early is silent,
## and at most one syllable plays per frame, so nothing ever machine-guns.
##
## Voices are found by the speaker's name as shown in the dialogue bar
## ("BARNABY", "ELDER", "CHIEF HALLDOR"); "" is the narrator. Anyone else
## gets a voice of their own made up from their name. Add or replace one with
##
##   ChipVoice.register("THE OLD SQUALL", {"base": 48.0, "wave": "saw",
##       "noise": 0.45, "wobble": 1.6, "wobble_hz": 1.4, "len": 0.2, "cps": 16.0})
##
## Profile keys (anything left out comes from DEFAULT):
##   base       Hz, the middle of the voice (Pip ~400, Barnaby ~120, a giant ~80)
##   range      semitones the words spread across
##   wave       "pulse" (square-ish, with duty), "triangle", "saw", "mew", "purr"
##   duty       pulse width 0.1..0.5 (thin and nasal .. hollow)
##   len        seconds per syllable
##   cps        letters per second as the text types out
##   wobble     vibrato depth in semitones, at wobble_hz (fast = gurgle, slow = storm)
##   noise      0..1 breath, gravel or wind mixed into the tone
##   glide      semitones each syllable slides by (negative falls, like a boop)
##   boop       how much the vowels bend the pitch (O and U down, E and I up)
##   tone       0..1 brightness (a gentle low-pass keeps square waves soft)
##   volume     dB, relative to the other voices
## Voices play through Audio.play_voice on the Voices bus (VOICES setting),
## which feeds the SFX bus, so SOUNDS still turns everything down.

const SR := 22050
const NARRATOR := ""
## Five notes that always sit well together; words pick from these.
const SCALE := [0, 2, 4, 7, 9]

const DEFAULT := {
	"base": 220.0, "range": 6.0, "wave": "pulse", "duty": 0.3, "len": 0.07, "cps": 36.0,
	"wobble": 0.0, "wobble_hz": 0.0, "noise": 0.0, "glide": 0.0, "boop": 1.0, "tone": 0.6, "volume": 0.0,
}

## Everyone the story knows. LORE: Barnaby warm and gravelly, Hilde clipped
## and clear, Pip high and quick, Otto deep, slow and soft.
const VOICES := {
	# The narrator: not a voice, a soft warm typewriter purr.
	"": {"wave": "purr", "base": 170.0, "range": 4.0, "len": 0.05, "cps": 32.0, "tone": 0.3, "volume": 1.0},
	"BARNABY": {"base": 118.0, "range": 6.0, "duty": 0.36, "len": 0.08, "cps": 34.0, "wobble": 0.9,
		"wobble_hz": 23.0, "noise": 0.08, "tone": 0.42, "boop": 0.7},
	"HILDE": {"base": 232.0, "range": 5.0, "duty": 0.22, "len": 0.052, "cps": 38.0, "glide": -0.6, "tone": 0.6, "boop": 0.5},
	"PIP": {"base": 410.0, "range": 9.0, "duty": 0.5, "len": 0.05, "cps": 46.0, "tone": 0.55, "boop": 1.6, "volume": -2.5},
	"OTTO": {"base": 92.0, "range": 4.0, "duty": 0.45, "len": 0.11, "cps": 26.0, "wobble": 0.3,
		"wobble_hz": 4.0, "noise": 0.04, "tone": 0.34, "glide": -0.8, "boop": 0.6, "volume": 1.0},
	# The storm village.
	"ELDER": {"base": 176.0, "range": 5.0, "wave": "triangle", "len": 0.085, "cps": 29.0, "wobble": 0.45,
		"wobble_hz": 6.5, "tone": 0.6, "glide": -0.5, "volume": 2.0},
	"MAUDE": {"base": 252.0, "range": 6.0, "duty": 0.32, "len": 0.07, "cps": 35.0, "glide": -1.0, "tone": 0.5, "boop": 1.2},
	"BRAM": {"base": 128.0, "range": 5.0, "duty": 0.45, "len": 0.075, "cps": 32.0, "noise": 0.07, "tone": 0.45},
	"FENN": {"base": 196.0, "range": 7.0, "duty": 0.18, "len": 0.06, "cps": 37.0, "tone": 0.55, "glide": 0.4},
	"NELL": {"base": 290.0, "range": 6.0, "duty": 0.26, "len": 0.055, "cps": 40.0, "tone": 0.55, "boop": 1.1, "volume": -1.5},
	# The giants: big, low, rumbling gurgles.
	"CHIEF HALLDOR": {"base": 74.0, "range": 5.0, "wave": "saw", "len": 0.13, "cps": 25.0, "wobble": 1.1,
		"wobble_hz": 7.0, "noise": 0.14, "tone": 0.3, "glide": -1.2, "volume": 3.0},
	"GUNNAR": {"base": 96.0, "range": 6.0, "duty": 0.42, "len": 0.105, "cps": 30.0, "wobble": 0.8,
		"wobble_hz": 9.5, "noise": 0.1, "tone": 0.36, "volume": 2.0},
	"GIANT": {"base": 84.0, "range": 5.0, "duty": 0.4, "len": 0.12, "cps": 27.0, "wobble": 1.0,
		"wobble_hz": 8.0, "noise": 0.12, "tone": 0.32, "volume": 2.0},
	# Cats: tiny mews.
	"MOSS": {"wave": "mew", "base": 640.0, "range": 4.0, "len": 0.13, "cps": 20.0, "tone": 0.5, "volume": -3.0},
	"SMUDGE": {"wave": "mew", "base": 760.0, "range": 4.0, "len": 0.11, "cps": 22.0, "tone": 0.5, "volume": -3.0},
	"CAT": {"wave": "mew", "base": 700.0, "range": 4.0, "len": 0.12, "cps": 21.0, "tone": 0.5, "volume": -3.0},
	# The boss (its own level may register a bigger one): wind in a chimney.
	"THE OLD SQUALL": {"base": 50.0, "range": 3.0, "wave": "saw", "len": 0.2, "cps": 16.0, "wobble": 1.6,
		"wobble_hz": 1.4, "noise": 0.45, "tone": 0.25, "glide": -2.0, "volume": 3.0},
}

## Seconds the text waits after a mark, before the next letter.
const PAUSES := {",": 0.16, ":": 0.18, ".": 0.3, "!": 0.3, "?": 0.32, "-": 0.05}
## Text types out this much faster than each voice's own speaking rate
## (letters and pauses alike), so nobody waits on the typewriter; the
## narrator, when he reads a line, reads it at his own pace all the same.
const TYPE_SPEED := 1.8

## Most syllables a voice set keeps before starting afresh (a few MB).
const KEEP := 1500

static var _extra := {}
static var _profiles := {}
## Finished syllables by key, and the ones a worker thread is making. The
## lock guards both; `_era` moves on when a voice changes so late work from
## the old one is thrown away.
static var _cache := {}
static var _pending := {}
static var _era := 0
static var _lock := Mutex.new()


## Adds (or replaces) the voice for a speaker name.
static func register(speaker: String, profile: Dictionary) -> void:
	_extra[speaker] = profile
	_profiles.erase(speaker)
	_lock.lock()
	_cache.clear()
	_era += 1
	_lock.unlock()


static func has(speaker: String) -> bool:
	return _extra.has(speaker) or VOICES.has(speaker)


## The full profile for a speaker (registered, built in, or made up from the name).
static func profile(speaker: String) -> Dictionary:
	if _profiles.has(speaker):
		return _profiles[speaker]
	var p := DEFAULT.duplicate()
	if _extra.has(speaker):
		p.merge(_extra[speaker], true)
	elif VOICES.has(speaker):
		p.merge(VOICES[speaker], true)
	elif "GIANT" in speaker:
		p.merge(VOICES["GIANT"], true)
	else:
		# A stranger: a voice of their own, the same every time.
		var h := absi(speaker.hash())
		p["base"] = 150.0 + float(h % 160)
		p["duty"] = 0.18 + 0.08 * float((h >> 8) % 4)
		p["cps"] = 32.0 + float((h >> 12) % 8)
		p["glide"] = [-0.8, 0.0, 0.5][(h >> 16) % 3]
	_profiles[speaker] = p
	return p


## A word from Barnaby, to hear the VOICES level by.
static func preview() -> void:
	speak("BARNABY", syllables("HOME?", 6.0)[0])


## One line of text in a speaker's voice, ready to type out.
static func line(text: String, speaker: String) -> Line:
	return Line.new(text, speaker)


## Plays one syllable (see Line.events).
static func speak(speaker: String, syl: Dictionary) -> void:
	var p := profile(speaker)
	Audio.play_voice(stream(speaker, syl), float(p["volume"]) + (1.5 if int(syl["accent"]) > 0 else 0.0))


## The sound of one syllable, synthesised once and kept (usually already
## made on a worker thread by prepare()).
static func stream(speaker: String, syl: Dictionary) -> AudioStreamWAV:
	var key := key_of(speaker, syl)
	_lock.lock()
	var wav: AudioStreamWAV = _cache.get(key)
	_lock.unlock()
	if wav == null:
		wav = _wav(synth(profile(speaker), syl, key.hash()))
		_store(key, wav, _era)
	return wav


## Starts making a line's syllables on worker threads, so each is ready
## before its letter appears and typing never stalls the frame.
static func prepare(speaker: String, syls: Array) -> void:
	var p := profile(speaker)
	_lock.lock()
	for key: String in _pending.keys():
		if WorkerThreadPool.is_task_completed(_pending[key]):
			WorkerThreadPool.wait_for_task_completion(_pending[key])
			_pending.erase(key)
	for syl: Dictionary in syls:
		var key := key_of(speaker, syl)
		if not _cache.has(key) and not _pending.has(key):
			_pending[key] = WorkerThreadPool.add_task(_bake.bind(key, p, syl, _era))
	_lock.unlock()


## What tells one syllable's sound from another's.
static func key_of(speaker: String, syl: Dictionary) -> String:
	return "%s|%d|%s|%s|%d|%d|%d" % [speaker, roundi(float(syl["semis"])), syl["vowel"], syl["onset"],
		syl["accent"], syl["rise"], syl["shade"]]


static func _bake(key: String, p: Dictionary, syl: Dictionary, era: int) -> void:
	_store(key, _wav(synth(p, syl, key.hash())), era)


static func _store(key: String, wav: AudioStreamWAV, era: int) -> void:
	_lock.lock()
	if era == _era:
		if _cache.size() >= KEEP:
			_cache.clear()
		if not _cache.has(key):
			_cache[key] = wav
	_lock.unlock()


## The samples of one syllable for a profile (also used to render lines
## offline in tests).
static func synth(p: Dictionary, syl: Dictionary, seed_value := 0) -> PackedFloat32Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	match str(p["wave"]):
		"purr":
			return _purr(p, syl, rng)
		"mew":
			return _mew(p, syl, rng)
	return _tone(p, syl, rng)


# --- the synth -------------------------------------------------------------------

## Samples between pitch and envelope updates.
const BLOCK := 16
const VOWEL_SHIFT := {"A": 0.0, "E": 1.0, "I": 2.0, "Y": 1.5, "O": -1.0, "U": -2.0, "": 0.0}
## Duty nudges by vowel: E and I thinner and brighter, O and U rounder.
const VOWEL_DUTY := {"A": 0.0, "E": -0.06, "I": -0.1, "Y": -0.08, "O": 0.08, "U": 0.12, "": 0.0}


static func _tone(p: Dictionary, syl: Dictionary, rng: RandomNumberGenerator) -> PackedFloat32Array:
	var vowel := str(syl["vowel"])
	var onset := str(syl["onset"])
	var accent := int(syl["accent"])
	var rise := int(syl["rise"])
	var shade := int(syl["shade"])
	var dur := float(p["len"]) * (1.0 + 0.06 * (shade - 1.5)) * (1.3 if rise != 0 else 1.0) * (1.12 if accent > 0 else 1.0)
	var n := int(dur * SR)
	var out := PackedFloat32Array()
	out.resize(n)
	var semis := float(syl["semis"]) + float(VOWEL_SHIFT.get(vowel, 0.0)) + (1.0 if accent > 0 else 0.0)
	var f0 := float(p["base"]) * pow(2.0, semis / 12.0)
	var duty := clampf(float(p["duty"]) + float(VOWEL_DUTY.get(vowel, 0.0)) + 0.025 * (shade - 1.5), 0.08, 0.5)
	# A pulse centred and peak-matched whatever its duty.
	var norm := 2.0 * maxf(1.0 - duty, duty)
	var hi := (1.0 - (2.0 * duty - 1.0)) / norm
	var lo := (-1.0 - (2.0 * duty - 1.0)) / norm
	var boop := float(p["boop"]) * (-2.2 if vowel in ["O", "U"] else (0.9 if vowel in ["E", "I", "Y"] else 0.0))
	var glide := float(p["glide"]) + boop
	var attack := {"plosive": 0.003, "fricative": 0.012, "soft": 0.022, "vowel": 0.008}.get(onset, 0.008) as float
	if accent > 0:
		attack *= 0.6
	# A fricative's hiss comes first, then the tone; P, T, K start on a click.
	var lead := 0.02 if onset == "fricative" else 0.0
	var burst := int((lead + 0.012) * SR) if onset in ["plosive", "fricative"] else 0
	var burst_amp := 0.35 if onset == "plosive" else 0.22
	var wobble := float(p["wobble"])
	var wob_hz := float(p["wobble_hz"])
	var wob_phase := rng.randf() * TAU
	var k := clampf(0.06 + float(p["tone"]) * 0.55, 0.05, 0.9)
	var noise := float(p["noise"])
	var keep := 1.0 - noise * 0.6
	var shape := {"triangle": 1, "saw": 2}.get(str(p["wave"]), 0) as int
	var amp := 0.36 * (1.15 if accent > 0 else 1.0)
	var phase := 0.0
	var lp := 0.0
	var lp2 := 0.0
	var hiss := 0.0
	var env_a := 0.0
	var i := 0
	# Pitch and envelope move every BLOCK samples (well under a millisecond);
	# the envelope is eased across each block so nothing steps.
	while i < n:
		var m := mini(BLOCK, n - i)
		var t := float(i) / SR
		var u := float(i) / n
		var bend := glide * u
		if rise > 0:
			bend += 4.5 * u * u
		elif rise < 0:
			bend -= 2.0 * u
		if onset == "soft":
			bend -= 1.5 * (1.0 - minf(t / 0.03, 1.0))
		if wobble > 0.0:
			bend += wobble * sin(TAU * wob_hz * t + wob_phase)
		var inc := f0 * pow(2.0, bend / 12.0) / SR
		var env_b := _envelope(float(i + m) / SR, float(i + m) / n, lead, attack)
		for j in m:
			phase += inc
			if phase >= 1.0:
				phase -= 1.0
			var v := hi if phase < duty else lo
			if shape == 1:
				v = 4.0 * absf(phase - 0.5) - 1.0
			elif shape == 2:
				v = (2.0 * phase - 1.0) * 0.8 + (0.25 if phase < 0.5 else -0.25)
			if noise > 0.0:
				hiss += (rng.randf_range(-1.0, 1.0) - hiss) * 0.3
				v = v * keep + hiss * noise * 1.6
			var x := v * (env_a + (env_b - env_a) * float(j) / m)
			var at := i + j
			if at < burst:
				x += rng.randf_range(-1.0, 1.0) * burst_amp * (1.0 - float(at) / burst) * minf(float(at) / 44.0, 1.0)
			lp += (x - lp) * k
			lp2 += (lp - lp2) * k
			out[at] = lp2 * amp
		env_a = env_b
		i += m
	return out


## Swells in (after a fricative's lead), holds, then eases out to silence.
static func _envelope(t: float, u: float, lead: float, attack: float) -> float:
	var env := smoothstep(lead, lead + attack, t)
	return env if u < 0.45 else env * pow(cos(minf((u - 0.45) / 0.55, 1.0) * PI * 0.5), 2.0)


## A tiny mew: up, then down, a little vibrato.
static func _mew(p: Dictionary, syl: Dictionary, rng: RandomNumberGenerator) -> PackedFloat32Array:
	var dur := float(p["len"]) * (1.25 if int(syl["rise"]) > 0 else 1.0)
	var n := int(dur * SR)
	var out := PackedFloat32Array()
	out.resize(n)
	var f0 := float(p["base"]) * pow(2.0, (float(syl["semis"]) * 0.5) / 12.0)
	var rises := int(syl["rise"]) > 0
	var phase := rng.randf()
	var lp := 0.0
	var env_a := 0.0
	var i := 0
	while i < n:
		var m := mini(BLOCK, n - i)
		var t := float(i) / SR
		var u := float(i) / n
		var bend := 5.0 * sin(PI * minf(u / 0.35, 1.0) * 0.5) - 7.0 * maxf(u - 0.35, 0.0) / 0.65
		if rises:
			bend += 5.0 * u * u
		bend += 0.4 * sin(TAU * 11.0 * t)
		var inc := f0 * pow(2.0, bend / 12.0) / SR
		var t_b := float(i + m) / SR
		var env_b := smoothstep(0.0, 0.015, t_b) * pow(1.0 - float(i + m) / n, 1.4)
		for j in m:
			phase += inc
			if phase >= 1.0:
				phase -= 1.0
			var v := 4.0 * absf(phase - 0.5) - 1.0
			lp += (v * (env_a + (env_b - env_a) * float(j) / m) - lp) * 0.5
			out[i + j] = lp * 0.22
		env_a = env_b
		i += m
	return out


## The narrator's typewriter purr: a soft, low, rolling tick.
static func _purr(p: Dictionary, syl: Dictionary, rng: RandomNumberGenerator) -> PackedFloat32Array:
	var dur := float(p["len"]) * (1.2 if int(syl["accent"]) > 0 else 1.0)
	var n := int(dur * SR)
	var out := PackedFloat32Array()
	out.resize(n)
	var f0 := float(p["base"]) * pow(2.0, float(syl["semis"]) * 0.5 / 12.0)
	var lp := 0.0
	var lp2 := 0.0
	var phase := 0.0
	for i in n:
		var t := float(i) / SR
		var u := float(i) / n
		lp += (rng.randf_range(-1.0, 1.0) - lp) * 0.14
		lp2 += (lp - lp2) * 0.14
		var roll := 0.55 + 0.45 * sin(TAU * 42.0 * t)
		phase += f0 * (1.0 - 0.15 * u) / SR
		var body := sin(TAU * phase)
		var env := smoothstep(0.0, 0.003, t) * pow(1.0 - u, 2.2)
		out[i] = (lp2 * 2.2 * roll + body * 0.4) * env * 0.3
	return out


static func _wav(pcm: PackedFloat32Array) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(pcm.size() * 2)
	for i in pcm.size():
		bytes.encode_s16(i * 2, int(clampf(pcm[i], -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SR
	wav.stereo = false
	wav.data = bytes
	return wav


# --- reading a line ----------------------------------------------------------------

const VOWELS := "AEIOU"
const PLOSIVES := "PBTDKGCQ"
const FRICATIVES := "SZFVHXJ"


## The syllables of a text: [{"at": index of its first letter, "semis",
## "vowel", "onset", "accent" (1 in an exclamation), "rise" (+1 a question's
## last word, -1 the fall at a full stop), "shade" (0..3 timbre variant)}].
static func syllables(text: String, range_semis: float) -> Array:
	var out: Array = []
	var i := 0
	var n := text.length()
	while i < n:
		if not _is_letter(text[i]):
			i += 1
			continue
		var start := i
		while i < n and _is_letter(text[i]):
			i += 1
		var word := text.substr(start, i - start)
		# What closes this word's sentence: the next ! ? or . after it.
		var mark := ""
		var last := true
		var j := i
		while j < n:
			var ch := text[j]
			if ch in "!?.":
				mark = ch
				break
			if _is_letter(ch):
				last = false
			j += 1
		var onsets := _onsets(word)
		for s in onsets.size():
			var at: int = onsets[s]
			var to: int = onsets[s + 1] if s + 1 < onsets.size() else word.length()
			var part := word.substr(at, to - at)
			var h := absi((word + ":" + str(s)).hash())
			var step: int = SCALE[h % SCALE.size()]
			var final := last and s == onsets.size() - 1
			out.append({
				"at": start + at,
				"semis": roundf(float(step) / 9.0 * range_semis - range_semis * 0.5),
				"vowel": _first_vowel(part),
				"onset": _onset_kind(part),
				"accent": 1 if mark == "!" else 0,
				"rise": (1 if mark == "?" else (-1 if mark == "." else 0)) if final else 0,
				"shade": (h >> 3) % 4,
			})
	return out


static func _is_letter(ch: String) -> bool:
	return (ch >= "A" and ch <= "Z") or (ch >= "0" and ch <= "9") or ch == "'"


## Y is a vowel inside a word (BY, EVERY) but not before one (YEARS, BEYOND).
static func _is_vowel(word: String, k: int) -> bool:
	var ch := word[k]
	if ch in VOWELS:
		return true
	return ch == "Y" and k > 0 and (k + 1 >= word.length() or not word[k + 1] in VOWELS)


## Where each syllable of a word starts: the word's start, then one consonant
## (or a pair like CH, SH, TH) before every later vowel group: BAR-NA-BY,
## OR-CHARD. A silent ending is no syllable of its own (MADE, STONES,
## WALKED, but HIL-DE, BOL-TED); a word with no vowels (HM, 1000) is one.
static func _onsets(word: String) -> Array:
	var groups: Array = []
	var k := 0
	while k < word.length():
		if _is_vowel(word, k):
			var g := k
			while k < word.length() and _is_vowel(word, k):
				k += 1
			groups.append(Vector2i(g, k))
		else:
			k += 1
	if groups.size() > 1 and _silent_end(word, groups[-1], groups[-2]):
		groups.pop_back()
	var out: Array = [0]
	for g in range(1, groups.size()):
		var at: int = (groups[g] as Vector2i).x - 1
		if at > (groups[g - 1] as Vector2i).y and word.substr(at - 1, 2) in ["CH", "SH", "TH", "PH", "WH", "GH"]:
			at -= 1
		out.append(at)
	return out


## A last E that is only spelling: ED except after T or D (WALKED, but
## BOLTED); E after one consonant or a soft G (HOME, BRIDGE, but HIL-DE);
## ES after one consonant other than S, X, Z, C, G (STORES, but AXES).
static func _silent_end(word: String, tail: Vector2i, before: Vector2i) -> bool:
	if word[tail.x] != "E" or tail.y - tail.x != 1:
		return false
	var rest := word.substr(tail.y)
	var c := word[tail.x - 1]
	var single := tail.x - before.y == 1
	match rest:
		"D":
			return not c in "TD"
		"":
			return single or c == "G"
		"S":
			return single and not c in "SXZCGJ"
	return false


static func _first_vowel(part: String) -> String:
	for k in part.length():
		if _is_vowel(part, k):
			return part[k]
	return ""


static func _onset_kind(part: String) -> String:
	var ch := part[0]
	if ch in VOWELS:
		return "vowel"
	if part.begins_with("TH") or part.begins_with("SH") or part.begins_with("CH") or ch in FRICATIVES:
		return "fricative"
	if ch in PLOSIVES or (ch >= "0" and ch <= "9"):
		return "plosive"
	return "soft"


## One line being typed out in one voice (TYPE_SPEED times its speaking
## rate). If it has a recording in the speaker's own voice (Narrator), the
## voice starts with the first letter and goes on at its own pace however
## soon the text is all there, and the chiptune syllables stay quiet (the
## beats still tick, for mouths and carets).
class Line:
	extends RefCounted

	## A syllable just sounded (for anything that wants to move with it).
	signal spoke(syllable: Dictionary)

	var text := ""
	var speaker := ""
	## Said aloud in its recorded voice rather than babbled.
	var narrated := false
	## Sounds it may make (false: types out silently, as an older bubble does).
	var voiced := true
	var _reading := false
	## When each letter appears (seconds into the line).
	var times := PackedFloat32Array()
	## Letter index -> the syllable that starts there.
	var events := {}
	var voice := {}
	var _t := 0.0
	var _shown := 0
	var _beat := -INF
	var _beat_len := 0.07

	func _init(line_text: String, who: String) -> void:
		text = line_text
		speaker = who
		voice = ChipVoice.profile(who)
		for syl: Dictionary in ChipVoice.syllables(text, float(voice["range"])):
			events[int(syl["at"])] = syl
		ChipVoice.prepare(who, events.values())
		var per := 1.0 / maxf(float(voice["cps"]) * ChipVoice.TYPE_SPEED, 1.0)
		# Slow talkers linger a little longer on their pauses.
		var linger := sqrt(36.0 / maxf(float(voice["cps"]), 1.0))
		var at := 0.0
		times.resize(text.length())
		for i in text.length():
			at += per
			times[i] = at
			var ch := text[i]
			if ChipVoice.PAUSES.has(ch) and i + 1 < text.length():
				var nxt := text[i + 1]
				var wait: float = ChipVoice.PAUSES[ch]
				if ch == "." and nxt == ".":
					wait = 0.14  # each dot of a "..."
				elif ch in "!?" and nxt in "!?":
					wait = 0.05
				elif ch == "-" and nxt != " ":
					wait = 0.0
				at += wait * linger / ChipVoice.TYPE_SPEED
		_beat_len = float(voice["len"])
		narrated = Narrator.reads(text, speaker)

	## Moves the line on by `delta` seconds; returns how many letters show.
	## Plays the newest syllable that came into view (only ever one).
	func step(delta: float) -> int:
		if narrated and voiced and not _reading:
			_reading = true
			Narrator.read(text, speaker)
		if _shown >= text.length():
			return _shown
		_t += delta
		var newest := -1
		while _shown < text.length() and times[_shown] <= _t:
			if events.has(_shown):
				newest = _shown
			_shown += 1
		# Never stack syllables closer than most of one.
		if newest >= 0 and _t - _beat >= maxf(_beat_len * 0.8, 0.065):
			_beat = _t
			if voiced and not narrated:
				ChipVoice.speak(speaker, events[newest])
			spoke.emit(events[newest])
		return _shown

	## Still being read aloud?
	func speaking() -> bool:
		return _reading and Narrator.speaking(text)

	## Seconds of his reading left (0 if not narrated, or done).
	func remaining() -> float:
		return Narrator.remaining() if speaking() else 0.0

	## Stops the reading at once (moving on, skipping), with a short fade.
	func hush() -> void:
		if _reading:
			Narrator.stop(text)

	## Shows the whole line at once, without a sound (his reading, if he is
	## reading it, goes on).
	func skip() -> int:
		if narrated and voiced and not _reading:
			_reading = true
			Narrator.read(text, speaker)
		_shown = text.length()
		_t = length()
		return _shown

	func done() -> bool:
		return _shown >= text.length()

	func shown() -> int:
		return _shown

	## Seconds since the last syllable sounded (for little mouth movements).
	func since_beat() -> float:
		return _t - _beat

	## How long one syllable lasts in this voice.
	func beat_len() -> float:
		return _beat_len

	## Total seconds to type out the whole line.
	func length() -> float:
		return times[times.size() - 1] if times.size() > 0 else 0.0
