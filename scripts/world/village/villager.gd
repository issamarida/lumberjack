class_name Villager
extends Node2D
## One of the storm village's people. Until their favour is done they sit
## slumped on an upturned crate under a sagging tarp, rain dripping off its
## edge; afterwards they are up on their feet, tarp folded away, beaming.
##
## Stand next to them and a speech bubble pops up: chop to talk instead of
## swinging (the "interactable" group). A little "!" floats over anyone who
## still has a favour to ask, so they can be spotted from across the square.
##
## The elder (task -1) walks the length of the village after his welcome, a
## pure function of the shared level clock, and waits at the north gate.

const TALK_REACH := Vector2(20, 26)
const TARP := Color("a89c80")
const TARP_DK := Color("6e6450")
const TARP_HI := Color("d0c6a8")
const POLE := Color("8a6240")
const CRATE := Color("8a5a34")
const CRATE_DK := Color("5e3a22")

var who := "MAUDE"
var task := -1
var tasks: VillageTasks
var facing := -1
var _frames: Dictionary
var _t := 0.0
var _near := false
var _drip := 0.0
var _was_done := false
var _cheer := 0.0


func _init(person := "MAUDE", task_index := -1, village: VillageTasks = null) -> void:
	who = person
	task = task_index
	tasks = village
	z_index = 1


func _ready() -> void:
	add_to_group("interactable")
	_frames = VillageArt.person(who)
	_t = position.x * 0.03
	_was_done = _is_up()
	if tasks:
		tasks.changed.connect(_on_changed)


func _on_changed(t: int, s: int) -> void:
	if t == task and s == VillageTasks.DONE:
		# Up on their feet: the tarp comes down in a shower of drops.
		_cheer = 1.2
		Fx.burst(get_parent(), global_position + Vector2(0, -24), "dot", 12, 0.6, Fx.WATER, {"spread": 70.0, "speed": Vector2(20, 50), "gravity": Vector2(0, 260), "extents": Vector2(12, 1)})
		Fx.sparkle(get_parent(), global_position + Vector2(0, -14))


## Sitting glum under the tarp, or up and about.
func _is_up() -> bool:
	return task < 0 or tasks == null or tasks.state[task] == VillageTasks.DONE


func can_interact(player: Node) -> bool:
	var p := player as Lumberjack
	if p == null or not p.is_local or tasks == null or not tasks.can_talk():
		return false
	var d := p.global_position - global_position
	return absf(d.x) < TALK_REACH.x and absf(d.y) < TALK_REACH.y


func interact(_player: Node) -> void:
	var faces := {"faces": VillageArt.faces()}
	if task < 0:
		var left := 4 - tasks.done_count()
		var lines: Array = VillageLines.ELDER_WAIT if left == 4 else VillageLines.fill(VillageLines.ELDER_SOME, left)
		if left == 0:
			lines = VillageLines.ELDER_DONE
		DialogueBox.instance.start("elder", lines, {"pause": false}.merged(faces))
	elif tasks.state[task] == VillageTasks.OPEN:
		DialogueBox.instance.start("ask%d" % task, VillageLines.ASK[task], {"pause": true}.merged(faces))
	else:
		DialogueBox.instance.start("after%d" % task, VillageLines.AFTER[task], {"pause": false}.merged(faces))


func _process(delta: float) -> void:
	_t += delta
	_cheer = maxf(_cheer - delta, 0.0)
	if task < 0 and tasks:
		_walk()
	var me := Lumberjack.local_player
	_near = me != null and can_interact(me)
	if me and absf(me.global_position.x - global_position.x) < 120.0:
		facing = 1 if me.global_position.x > global_position.x else -1
	if not _is_up():
		_drip -= delta
		if _drip <= 0.0:
			_drip = randf_range(0.25, 0.6)
			var edge := Vector2(-20, -21) if randf() < 0.7 else Vector2(randf_range(-14, 14), -26)
			Fx.drip(get_parent(), global_position + edge)
	queue_redraw()


## The elder's slow walk to the north gate, the same on every screen.
func _walk() -> void:
	var x := LevelVillage.ELDER_START
	var moving := false
	if tasks.elder_from >= 0.0:
		var dist := LevelVillage.ELDER_GATE - LevelVillage.ELDER_START
		var k := clampf((tasks.level.clock - tasks.elder_from) * LevelVillage.ELDER_SPEED / dist, 0.0, 1.0)
		x = lerpf(LevelVillage.ELDER_START, LevelVillage.ELDER_GATE, k)
		moving = k < 1.0
	position.x = roundf(x)
	set_meta("walking", moving)


func _draw() -> void:
	var up := _is_up()
	var frame: Texture2D
	var lift := 0
	if not up:
		_draw_shelter()
		frame = _frames["sit"]
	elif bool(get_meta("walking", false)):
		frame = _frames["step"] if int(_t * 5.0) % 2 == 0 else _frames["stand"]
		facing = 1
	else:
		frame = _frames["blink"] if fmod(_t, 3.1) > 2.95 else _frames["stand"]
		if _cheer > 0.0:
			lift = -2 if int(_cheer * 8.0) % 2 == 0 else 0
	var size := frame.get_size()
	var at := Vector2(-7, -size.y + lift - (5 if not up else 0))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(facing, 1))
	draw_texture(frame, at)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if not up:
		_draw_tarp()
	elif who == "MAUDE":
		# Smudge, home again, sitting at her feet (facing her).
		var cat := "cat_blink" if fmod(_t, 3.7) > 3.55 else ("cat_b" if fmod(_t, 1.6) > 0.8 else "cat_a")
		draw_set_transform(Vector2(22, -10), 0.0, Vector2(-1, 1))
		draw_texture(Sprites.tex(cat), Vector2.ZERO)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var head := -size.y - 8 - (5 if not up else 0)
	if _near:
		var bob := -1 if fmod(_t, 0.8) < 0.4 else 0
		draw_texture(VillageArt.tex("speech"), Vector2(-4, head - 4 + bob))
	elif task >= 0 and tasks and tasks.state[task] == VillageTasks.OPEN and tasks.can_talk():
		var bob := roundf(sin(_t * 4.0))
		draw_texture(VillageArt.tex("bang"), Vector2(-1, head - 4 + bob))


## The upturned crate they sit on.
func _draw_shelter() -> void:
	draw_rect(Rect2(-8, -6, 15, 6), CRATE)
	draw_rect(Rect2(-8, -6, 15, 1), CRATE.lightened(0.15))
	draw_rect(Rect2(-8, -3, 15, 1), CRATE_DK)
	draw_rect(Rect2(-9, -6, 1, 6), CRATE_DK)
	draw_rect(Rect2(7, -6, 1, 6), CRATE_DK)


## A sagging canvas lean-to on two poles: high at the back, low at the
## front, soaked dark along its belly, a patch sewn on, a ragged hem.
func _draw_tarp() -> void:
	draw_rect(Rect2(-20, -23, 2, 23), POLE)
	draw_rect(Rect2(17, -34, 2, 34), POLE)
	draw_rect(Rect2(-20, -23, 1, 23), POLE.lightened(0.25))
	draw_rect(Rect2(17, -34, 1, 34), POLE.lightened(0.25))
	for x in range(-21, 21):
		var u := (x + 21) / 41.0
		var sag := sin(PI * u) * 5.0
		var y := int(roundf(lerpf(-25.0, -36.0, u) + sag))
		var hem := 4 + (1 if (x * 7 + 3) % 5 < 2 else 0) + int(roundf(sag * 0.3))
		draw_rect(Rect2(x, y, 1, 1), TARP_HI)
		draw_rect(Rect2(x, y + 1, 1, hem), TARP)
		# Soaked through along its belly.
		draw_rect(Rect2(x, y + hem - 1, 1, 2), TARP_DK)
		if (x + 21) % 7 == 3:
			draw_rect(Rect2(x, y + 1, 1, hem), TARP_DK)
		# A square patch sewn on.
		if x >= 3 and x <= 8:
			draw_rect(Rect2(x, y + 1, 1, 3), Color("8a6a4e"))
			if x % 2 == 0:
				draw_rect(Rect2(x, y + 1, 1, 1), Color("c9b896"))
	# Guy ropes down to pegs.
	for k in 7:
		draw_rect(Rect2(-21 - k / 2, -23 + k * 3, 1, 1), Color("c9a27a"))
		draw_rect(Rect2(19 + k / 2, -33 + k * 4, 1, 1), Color("c9a27a"))
