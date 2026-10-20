extends Node
## The storyteller: an old man reading the story aloud to a room full of
## children, every line of it, narration and dialogue alike, in one warm
## recorded voice (made offline by tools/narrate.py: one clip per line in
## assets/voice, named after the line's text). Its own volume is the
## NARRATOR setting; at 0, everyone has their chiptune voices back.
##
## A line he reads has no chiptune babble (ChipVoice.Line asks here), its
## text types out at his pace, and the music steps back a little while he
## speaks. Moving on to the next line stops him cleanly; so does skipping.
## He holds his breath while the game is paused.
##
##   if Narrator.reads(text): Narrator.read(text)
##   Narrator.speaking(text)    # still reading this line?
##   Narrator.stop()            # a short fade, then silence

const DIR := "res://assets/voice/"
## Seconds of fade when a line is cut short.
const FADE := 0.08

var _player: AudioStreamPlayer
var _bus := 0
## key -> AudioStream, or null if there is no clip for it.
var _clips := {}
var _text := ""
var _fade: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_bus = AudioServer.get_bus_index("Narrator")
	if _bus == -1:
		AudioServer.add_bus()
		_bus = AudioServer.bus_count - 1
		AudioServer.set_bus_name(_bus, "Narrator")
		AudioServer.set_bus_send(_bus, "Master")
	_player = AudioStreamPlayer.new()
	_player.bus = "Narrator"
	add_child(_player)
	_player.finished.connect(_ended)
	Settings.changed.connect(_apply_volume)
	_apply_volume()


## The clip's file name for a line: the first 12 hex digits of the MD5 of
## its text, exactly as shown (tools/narrate.py names them the same way).
static func key_of(text: String) -> String:
	return text.md5_text().substr(0, 12)


## The recorded clip for this line, or null.
func clip(text: String) -> AudioStream:
	var key := key_of(text)
	if not _clips.has(key):
		var path := DIR + key + ".ogg"
		_clips[key] = load(path) if ResourceLoader.exists(path) else null
	return _clips[key]


## True if he will read this line (the narrator is on, and it has a clip).
func reads(text: String) -> bool:
	return Settings.narrator > 0 and text != "" and clip(text) != null


## Seconds his reading of this line lasts (0 without a clip).
func length_of(text: String) -> float:
	var c := clip(text)
	return c.get_length() if c else 0.0


## Reads a line aloud, stopping whatever he was reading.
func read(text: String) -> void:
	var c := clip(text)
	if c == null or Settings.narrator <= 0:
		return
	if _fade:
		_fade.kill()
	_text = text
	_player.stop()
	_player.volume_db = 0.0
	_player.stream = c
	_player.play()
	Audio.under_voice(true)


## Still reading (this line, if given)?
func speaking(text := "") -> bool:
	return _player.playing and (text == "" or text == _text)


## Seconds left of the line he is reading.
func remaining() -> float:
	if not _player.playing or _player.stream == null:
		return 0.0
	return maxf(_player.stream.get_length() - _player.get_playback_position(), 0.0)


## Stops reading with a short fade (only if it is this line, if given).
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


## He waits, mid-word, while the game is paused, and reads on after.
func _process(_delta: float) -> void:
	var o := Overlay.instance
	var hold := o != null and o.is_open() and o.screen == Overlay.Screen.PAUSE
	if _player.stream_paused != hold:
		_player.stream_paused = hold


## A line to hear the NARRATOR level by.
func preview() -> void:
	read("HOME AT LAST.")


func _ended() -> void:
	_text = ""
	Audio.under_voice(false)


func _apply_volume() -> void:
	AudioServer.set_bus_mute(_bus, Settings.narrator <= 0)
	AudioServer.set_bus_volume_db(_bus, linear_to_db(pow(Settings.narrator / 10.0, 1.6)))
	if Settings.narrator <= 0 and _player.playing:
		stop()
