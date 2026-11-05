class_name BubbleSpeech
extends RefCounted
## A line said in a speech bubble in the world (a boss's bark, a crewmate's
## shout, a giant's taunt), typed out letter by letter in the speaker's own
## chiptune voice, the way the dialogue bar does it (ChipVoice), so all the
## speech in the game sounds alike.
##
##   var say := BubbleSpeech.new("THEN FREEZE!", "THE OLD SQUALL")
##   # every frame:  say.step(delta)        then draw say.rows(wrapped)
##   # for how long: say.hold()             (typing, plus time to read it)
##
## Bubbles never talk over each other: only the newest line has the voice,
## and an older one still typing finishes silently. Nor do they talk over
## the dialogue bar: while it is open, bubbles type without a sound. A line
## with a recording is said aloud in the speaker's own voice (Narrator), and
## the bubble stays up until it has been said.

## The bubble that has the voice now.
static var _voiced: WeakRef

var text := ""
var speaker := ""
var line: ChipVoice.Line
var _shown := 0
var _t := 0.0
var _beat := -INF
var _read := false


func _init(line_text: String, who: String) -> void:
	text = line_text
	speaker = who
	line = ChipVoice.line(text, who)
	_voiced = weakref(self)


## Moves the line on by `delta` seconds; returns how many letters show.
func step(delta: float) -> int:
	if line.narrated and not _read and _has_voice():
		_read = true
		Narrator.read(text, speaker)
	if _shown >= text.length():
		return _shown
	_t += delta
	var newest := -1
	while _shown < text.length() and line.times[_shown] <= _t:
		if line.events.has(_shown):
			newest = _shown
		_shown += 1
	if newest >= 0 and _t - _beat >= maxf(line.beat_len() * 0.8, 0.065):
		_beat = _t
		if _has_voice() and not line.narrated:
			ChipVoice.speak(speaker, line.events[newest])
	return _shown


## Shows the whole line at once, without a sound.
func skip() -> void:
	_shown = text.length()


func done() -> bool:
	return _shown >= text.length()


## Seconds the bubble should stay up: the typing, then time to read it (or
## to hear it read).
func hold() -> float:
	var t := line.length() + 1.4 + text.length() * 0.03
	if line.narrated:
		t = maxf(t, Narrator.length_of(text, speaker) + 0.8)
	return t


## Seconds since the last syllable sounded (a mouth can move with it).
func since_beat() -> float:
	return _t - _beat


## `rows` (the wrapped text) cut down to the letters typed so far.
func rows(wrapped: PackedStringArray) -> PackedStringArray:
	var out := PackedStringArray()
	var left := _shown
	for r in wrapped:
		out.append(r.substr(0, clampi(left, 0, r.length())))
		left -= r.length() + 1
	return out


func _has_voice() -> bool:
	if _voiced == null or _voiced.get_ref() != self:
		return false
	return not (DialogueBox.instance and DialogueBox.instance.is_open())
