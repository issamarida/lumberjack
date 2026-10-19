class_name GiantsStage
extends Node2D
## Level 6's story beats outside the chief's arena: the crew coming round in
## a white haze (the mushrooms wearing off), a few words on the way, and the
## moment Barnaby admires the village's stumps out loud. When that
## conversation closes, the giants turn red in the face and every thrower in
## the level wakes up.
##
## The host decides each beat once (the first lumberjack past the spot asks
## for it); lines are shown on every screen by the DialogueBox.

var level: Level
var throwers: Array[GiantThrower] = []
var folk: Array[GiantFolk] = []
var boot_x := 1240.0
var insult_x := 1440.0
## Every machine: the insult has been said and the axes are out.
var insulted := false
var _asked_boot := false
var _asked_insult := false
var _host_done := {}
var _fade: CanvasLayer
var _fade_ui: Node2D
var _fade_t := -1.0
var _dither: Array[Texture2D] = []
var _faces := false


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
	GiantArt.prefetch.call_deferred(["folk/gunnar/idle", "chief/idle", "folk/gunnar/angry"])


func _exit_tree() -> void:
	if DialogueBox.instance and DialogueBox.instance.closed.is_connected(_on_closed):
		DialogueBox.instance.closed.disconnect(_on_closed)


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
	if not _asked_insult and x > insult_x and me.is_on_floor():
		_asked_insult = true
		level.ask_host(self, "_beat", ["insult"])


## Host: each beat plays once, whoever asked first.
func _beat(which: String) -> void:
	if _host_done.has(which) or DialogueBox.instance == null:
		return
	_host_done[which] = true
	match which:
		"boot":
			if not insulted:
				DialogueBox.instance.start("giants_boot", GiantsLines.BOOT, {})
		"insult":
			level.broadcast(self, "_turn")
			DialogueBox.instance.start("giants_insult", GiantsLines.INSULT, {"pause": true})


## Every giant in the village stops what it is doing and looks round.
func _turn() -> void:
	Audio.play("giant_hm", -2.0)


func _on_closed(key: String) -> void:
	if key == "giants_insult" and not insulted:
		_provoke()


func _provoke() -> void:
	insulted = true
	for f in folk:
		f.provoke()
	for t in throwers:
		t.arm()
	Audio.play("giant_roar", -1.0)
