class_name Cinema
extends Node2D
## The film around the play: letterbox bars that close in when a level opens
## (with its name set into them while the camera settles on the crew), when
## a scene stops play for a proper talk, and when a level ends; and nothing
## at all the rest of the time.
##
## The bars move a whole pixel at a time and the words come and go in the
## same four dithered steps as every other fade, so the frame never goes
## soft. Drawn on the HUD's layer, over the hearts (a title is a moment to
## look at the world) and under the menus.

const INK := Color("120c0b")
const TEXT := Color("fff1cf")
const MUTED := Color("e9c48f")
const SHADOW := Color("4a2618")
## Bar height (design pixels) and how fast they close and open (per second).
const BAR := 18
const SLIDE := 2.2
## The level's name: when each part arrives, how long it stays.
const NUMBER_AT := 0.35
const TITLE_AT := 0.75
const LETTER := 0.045
const TITLE_HOLD := 3.3
const TITLE_FADE := 0.4

static var instance: Cinema

var _bars := 0.0
var _want := 0.0
var _top_only := false
var _number := 0
var _title := ""
var _sub := ""
## Seconds into the title (negative: none showing).
var _t := -1.0
var _ticked := 0
var _closing := false
var _talking := false


func _init() -> void:
	instance = self
	process_mode = Node.PROCESS_MODE_ALWAYS


func _exit_tree() -> void:
	if instance == self:
		instance = null


## A new level is being built: no bars, no words.
func reset() -> void:
	_bars = 0.0
	_want = 0.0
	_t = -1.0
	_closing = false
	_talking = false
	_top_only = false
	queue_redraw()


## The opening of level `n`: the bars are already closed as the curtain
## lifts, its number and name arrive in them, then they open on play.
func open_level(n: int, title: String, sub: String) -> void:
	_number = n
	_title = title
	_sub = sub
	_t = 0.0
	_ticked = 0
	_bars = 1.0
	_want = 1.0
	_top_only = false
	_closing = false
	queue_redraw()


## The level is over: the frame closes in and stays closed for the card.
func close_level() -> void:
	_closing = true
	_t = -1.0
	_want = 1.0
	_top_only = false


## A conversation that stops play: the top bar closes in (the dialogue has
## the bottom of the screen).
func talk(on: bool) -> void:
	_talking = on
	if _closing or _t >= 0.0:
		return
	_top_only = true
	_want = 1.0 if on else 0.0


func is_showing() -> bool:
	return _bars > 0.0


func _process(delta: float) -> void:
	if _t >= 0.0:
		_t += delta
		var letters := clampi(int((_t - TITLE_AT) / LETTER), 0, _title.length())
		# A soft tick every other letter as the name sets.
		while _ticked < letters:
			_ticked += 1
			if _ticked % 2 == 1 and _title[_ticked - 1] != " ":
				Audio.play("tick", -16.0, 0.02)
		if _t > TITLE_HOLD + TITLE_FADE:
			_t = -1.0
			if not _closing:
				_top_only = _talking
				_want = 1.0 if _talking else 0.0
	var before := _bars
	_bars = move_toward(_bars, _want, delta * SLIDE)
	if _bars != before or _t >= 0.0:
		queue_redraw()


func _draw() -> void:
	if _bars <= 0.0:
		return
	var screen := View.rect()
	var h := roundf(BAR * smoothstep(0.0, 1.0, _bars))
	# The dialogue owns the bottom of the screen while it is open.
	var talking := DialogueBox.instance != null and DialogueBox.instance.is_open()
	draw_rect(Rect2(screen.position, Vector2(screen.size.x, h)), INK)
	if not _top_only and not talking:
		draw_rect(Rect2(screen.position.x, screen.end.y - h, screen.size.x, h), INK)
	if _t < 0.0:
		return
	# The name in the top bar; where it is on the road in the bottom one.
	var top_y := screen.position.y + h - BAR
	var shown := _title.substr(0, clampi(int((_t - TITLE_AT) / LETTER), 0, _title.length()))
	if shown != "":
		var a := _fade_at(TITLE_AT)
		var x := 160 - PixelFont.width(_title, 2) / 2
		PixelFont.draw(self, shown, Vector2(x, top_y + 4), Color(TEXT, a), 2, Color(SHADOW, a))
	if not talking:
		var head := "LEVEL %d" % _number
		if _sub != "":
			head += "   " + _sub
		_draw_words(head, screen.end.y - h + 7, 1, MUTED, _fade_at(NUMBER_AT))


## How much of something that arrived at `from` shows now, in four steps.
func _fade_at(from: float) -> float:
	var a := minf(clampf((_t - from) / 0.3, 0.0, 1.0), clampf((TITLE_HOLD + TITLE_FADE - _t) / TITLE_FADE, 0.0, 1.0))
	return roundf(a * 4.0) / 4.0


func _draw_words(text: String, y: float, size: int, color: Color, a: float) -> void:
	if a <= 0.0:
		return
	PixelFont.draw_centered(self, text, 160, int(y), Color(color, a), size, Color(SHADOW, a))
