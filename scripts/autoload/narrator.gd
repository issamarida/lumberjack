extends Node
## The voices of the story, recorded offline by tools/narrate.py (one clip
## per line in assets/voice).
##
## The storyteller, an old man reading the book aloud to a room full of
## children, reads the narration: the cutscenes, the memories of the
## carvings, anything nobody in the story says. Everyone in the story speaks
## in their own voice: Barnaby, Hilde, Pip and Otto, the villagers, the
## giants, the Old Squall (the cats keep their mews). A clip is found by the
## speaker's name and the line's text, so a line Hilde has, said by Barnaby
## in a solo run, is Barnaby's own recording.
##
## Two volumes: NARRATOR for the storyteller, VOICES for the cast. At 0 they
## fall silent and the chiptune voices come back in their place (ChipVoice).
## A line read aloud has no chiptune babble, its text types out ahead of the
## voice, and the music steps back a little while it is spoken. Moving on to
## the next line stops it cleanly; so does skipping. Everyone holds their
## breath while the game is paused.
##
##   if Narrator.reads(text, who): Narrator.read(text, who)
##   Narrator.speaking(text)    # still saying this line?
##   Narrator.stop()            # a short fade, then silence

const DIR := "res://assets/voice/"
## Seconds of fade when a line is cut short.
const FADE := 0.08
## Speakers who have no recorded voice (they mew).
const UNVOICED := ["MOSS", "SMUDGE", "CAT"]

var _player: AudioStreamPlayer
var _story_bus := 0
var _cast_bus := 0
## key -> AudioStream, or null if there is no clip for it.
var _clips := {}
var _text := ""
var _fade: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_story_bus = _bus("Narrator")
	_cast_bus = _bus("Cast")
	_player = AudioStreamPlayer.new()
	_player.bus = "Narrator"
	add_child(_player)
	_player.finished.connect(_ended)
	Settings.changed.connect(_apply_volume)
	_apply_volume()


func _bus(bus_name: String) -> int:
	var i := AudioServer.get_bus_index(bus_name)
	if i == -1:
		AudioServer.add_bus()
		i = AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, bus_name)
		AudioServer.set_bus_send(i, "Master")
	return i


## The clip's file name for a line said by `speaker` ("" for the
## storyteller): the first 12 hex digits of the MD5 of the text exactly as
## shown, after "SPEAKER|" for anyone but him (tools/narrate.py names them
## the same way).
static func key_of(text: String, speaker := "") -> String:
	return (text if speaker == "" else speaker + "|" + text).md5_text().substr(0, 12)


## True if this speaker has a recorded voice at all.
static func voiced(speaker: String) -> bool:
	return not UNVOICED.has(speaker)


## The recorded clip for this line in this voice, or null.
func clip(text: String, speaker := "") -> AudioStream:
	var key := key_of(text, speaker)
	if not _clips.has(key):
		var path := DIR + key + ".ogg"
		_clips[key] = load(path) if ResourceLoader.exists(path) else null
	return _clips[key]


## The volume setting for this speaker's voice (NARRATOR or VOICES).
static func level_for(speaker: String) -> int:
	return Settings.narrator if speaker == "" else Settings.voices


## True if this line will be heard in its recorded voice (that voice is
## turned up, and the line has a clip).
func reads(text: String, speaker := "") -> bool:
	return level_for(speaker) > 0 and text != "" and voiced(speaker) and clip(text, speaker) != null


## Seconds the recording of this line lasts (0 without a clip).
func length_of(text: String, speaker := "") -> float:
	var c := clip(text, speaker)
	return c.get_length() if c else 0.0


## Says a line aloud, stopping whatever was being said.
func read(text: String, speaker := "") -> void:
	var c := clip(text, speaker)
	if c == null or level_for(speaker) <= 0:
		return
	if _fade:
		_fade.kill()
	_text = text
	_player.stop()
	_player.bus = "Narrator" if speaker == "" else "Cast"
	_player.volume_db = 0.0
	_player.stream = c
	_player.play()
	Audio.under_voice(true)


## Still saying something (this line, if given)?
func speaking(text := "") -> bool:
	return _player.playing and (text == "" or text == _text)


## Seconds left of the line being said.
func remaining() -> float:
	if not _player.playing or _player.stream == null:
		return 0.0
	return maxf(_player.stream.get_length() - _player.get_playback_position(), 0.0)


## Stops with a short fade (only if it is this line, if given).
func stop(text := "") -> void:
	if not _player.playing or (text != "" and text != _text):
		return
	_text = ""
	if _fade:
		_fade.kill()
	_fade = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_fade.tween_property(_player, "volume_db", -40.0, FADE)
	_fade.tween_callback(_player.stop)
	Audio.under_voice(false)


## Everyone waits, mid-word, while the game is paused, and goes on after.
func _process(_delta: float) -> void:
	var o := Overlay.instance
	var hold := o != null and o.is_open() and o.screen == Overlay.Screen.PAUSE
	if _player.stream_paused != hold:
		_player.stream_paused = hold


## A line to hear the NARRATOR level by.
func preview() -> void:
	read("HOME AT LAST.")


## A line to hear the VOICES level by.
func preview_cast() -> void:
	read("HOME AT LAST.", "BARNABY")


func _ended() -> void:
	_text = ""
	Audio.under_voice(false)


func _apply_volume() -> void:
	for pair: Array in [[_story_bus, Settings.narrator], [_cast_bus, Settings.voices]]:
		AudioServer.set_bus_mute(pair[0], int(pair[1]) <= 0)
		AudioServer.set_bus_volume_db(pair[0], linear_to_db(pow(int(pair[1]) / 10.0, 1.6)))
	if _player.playing and AudioServer.is_bus_mute(AudioServer.get_bus_index(_player.bus)):
		stop()
