class_name GiantsStage
extends Node2D
## Level 6's story beats outside the chief's clearing: the crew coming round
## in a white haze (the mushrooms wearing off) to the far-off thump of posts
## being driven into the ground, a few words on the way, and Gunnar at the
## chopping stump, where the moot range begins. He tells them what day it
## is; the moot horn blows on his word, every giant in the village throws
## its arms up, and when the conversation closes the range opens: every
## thrower in the level starts throwing.
##
## The host decides each beat once (the first lumberjack past the spot asks
## for it); lines are shown on every screen by the DialogueBox.

var level: Level
var throwers: Array[GiantThrower] = []
var folk: Array[GiantFolk] = []
var boot_x := 1240.0
var moot_x := 1440.0
## Every machine: the horn has blown and the range is open.
var open := false
var _asked_boot := false
var _asked_moot := false
var _host_done := {}
var _fade: CanvasLayer
var _fade_ui: Node2D
var _fade_t := -1.0
var _dither: Array[Texture2D] = []
var _faces := false
## Until the range opens: giants driving the target posts in, somewhere ahead.
var _knock := 2.0
var _blown := false


func _ready() -> void:
	_dither = Sprites.dither_set()
	_fade = CanvasLayer.new()
	_fade.layer = 7
	_fade_ui = Node2D.new()
	_fade_ui.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_fade_ui.draw.connect(_draw_fade)
	_fade.add_child(_fade_ui)
	add_child(_fade)
	if DialogueBox.instance:
		DialogueBox.instance.closed.connect(_on_closed)
		DialogueBox.instance.cued.connect(_on_cued)
	GiantArt.prefetch.call_deferred(["folk/gunnar/idle", "chief/idle"])
	LevelGiants.register_sounds()


func _exit_tree() -> void:
	if DialogueBox.instance and DialogueBox.instance.closed.is_connected(_on_closed):
		DialogueBox.instance.closed.disconnect(_on_closed)
		DialogueBox.instance.cued.disconnect(_on_cued)


## Every machine, as the level begins: the white of the dream thins away.
## The host says the first line once everyone is on their feet.
func wake(quip_after: float) -> void:
	_fade_t = 0.0
	if Net.is_host():
		get_tree().create_timer(quip_after, false).timeout.connect(func() -> void:
			if is_inside_tree() and DialogueBox.instance:
				DialogueBox.instance.start("giants_wake", GiantsLines.WAKE, {}))


func _process(delta: float) -> void:
	# Giant faces are needed on every screen, not just the one that opens the
	# conversation; add them once they are painted.
	if not _faces and DialogueBox.instance and not GiantArt.peek("folk/gunnar/idle").is_empty() and not GiantArt.peek("chief/idle").is_empty():
		_faces = true
		DialogueBox.instance.add_faces({
			GiantsLines.GUNNAR: GiantArt.portrait("gunnar"),
			GiantsLines.CHIEF: GiantArt.portrait("chief"),
		})
	if _fade_t >= 0.0:
		_fade_t += delta
		_fade_ui.queue_redraw()
		if _fade_t > 2.4:
			_fade_t = -1.0
			_fade_ui.queue_redraw()
	# Far off down the valley, two blows of a mallet the size of a barrel.
	if not open and level and level.active:
		_knock -= delta
		if _knock <= 0.0:
			_knock = randf_range(3.2, 4.6)
			var me := Lumberjack.local_player
			var far := clampf(1.0 - absf((me.global_position.x if me else 0.0) - moot_x) / 1400.0, 0.0, 1.0)
			Audio.play("post_knock", lerpf(-24.0, -12.0, far))


func _draw_fade() -> void:
	if _fade_t < 0.0:
		return
	var k := clampf(1.0 - (_fade_t - 0.5) / 1.7, 0.0, 1.0)
	var lv := clampi(roundi(k * 4.0), 0, 4)
	if lv > 0:
		_fade_ui.draw_texture_rect(_dither[lv], Rect2(Vector2.ZERO, View.size), true, Color(1.0, 0.98, 0.94))


func _physics_process(_delta: float) -> void:
	var me := Lumberjack.local_player
	if me == null or not level.active or me.bubbled:
		return
	var x := me.global_position.x
	if not _asked_boot and x > boot_x:
		_asked_boot = true
		level.ask_host(self, "_beat", ["boot"])
	if not _asked_moot and x > moot_x and me.is_on_floor():
		_asked_moot = true
		level.ask_host(self, "_beat", ["moot"])


## Host: each beat plays once, whoever asked first.
func _beat(which: String) -> void:
	if _host_done.has(which) or DialogueBox.instance == null:
		return
	_host_done[which] = true
	match which:
		"boot":
			if not open:
				DialogueBox.instance.start("giants_boot", GiantsLines.BOOT, {})
		"moot":
			DialogueBox.instance.start("giants_moot", GiantsLines.MOOT, {"pause": true})


func _on_cued(key: String, cue: String) -> void:
	if key == "giants_moot" and cue == "horn":
		blow_horn()


## The moot horn, down the valley: every giant in the village cheers.
func blow_horn() -> void:
	_blown = true
	Audio.play("moot_horn", -2.0)
	for f in folk:
		f.cheer()


func _on_closed(key: String) -> void:
	if key == "giants_moot" and not open:
		open_range()


## The range is open: every thrower in the level starts throwing.
func open_range() -> void:
	open = true
	# (Skipped past the line it blows on: it blows now.)
	if not _blown:
		blow_horn()
	for t in throwers:
		t.arm()
