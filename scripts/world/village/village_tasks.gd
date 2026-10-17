class_name VillageTasks
extends Node2D
## The four favours the storm village asks of the crew, and how far along
## each one is. The host decides every change and tells every machine at
## once, so the notice board, the counters, the mended roofs and the warming
## sky are the same on every screen.
##
## A task goes OPEN -> AWAY (the crew is off in its stage) -> FOUND (what was
## needed is in hand) -> DONE (handed over back in the square). Pickups are
## claimed from the host, first come first served, and every machine counts
## the same grants in the same order, so the counts never disagree.
##
## Conversations go through DialogueBox: whoever talks opens it for the whole
## crew, and when it closes (on every machine) the host acts on it.

signal changed(task: int, state: int)
signal counted(task: int, count: int, jack: int)
signal gate_opened

enum { OPEN, AWAY, FOUND, DONE }

const CAT := 0
const WOOD := 1
const BRIDGE := 2
const FOOD := 3
## How many of each thing a task needs.
const NEED := [1, 3, 3, 10]
## Seconds between the crew landing back in the square and the thank-you.
const THANKS_AFTER := 1.0

var level: Level
var state: Array[int] = [OPEN, OPEN, OPEN, OPEN]
var count: Array[int] = [0, 0, 0, 0]
## The task under way (AWAY or FOUND), or -1 while the crew is in the square.
var active := -1
var gate_open := false
## jack -> {"logs": n, "food": n, "cat": bool}: what each lumberjack carries.
var carried := {}
## Level clock when the elder set off for the north gate (-1: not yet).
var elder_from := -1.0
## Host: a crew move or a thank-you is under way.
var _busy := false
## The chop that closes a conversation must not open the next one.
var _quiet_until := 0


func _ready() -> void:
	if DialogueBox.instance:
		DialogueBox.instance.closed.connect(_on_closed)
	if not Audio.has_sfx("splash"):
		Audio.register("splash", Audio._join([Audio._noise(0.22, 0.4, 2, false), Audio._sweep("triangle", 0.12, 600.0, 180.0, 0.25)]))
		Audio.register("plip", Audio._sweep("triangle", 0.07, 900.0, 400.0, 0.22))
		Audio.register("hammer", Audio._join([Audio._sweep("square", 0.03, 700.0, 500.0, 0.3), Audio._thump(0.06, 0.4)]))


func _exit_tree() -> void:
	# The crew keeps its lumberjacks into the next level: take our bundles off.
	for node in get_tree().get_nodes_in_group("player"):
		var bundle := (node as Node).get_node_or_null("VillageCarry")
		if bundle:
			bundle.queue_free()


func _process(_delta: float) -> void:
	# Everyone in the run gets a bundle on their back (it shows what they carry).
	for node in get_tree().get_nodes_in_group("player"):
		var j := node as Lumberjack
		if j and j.get_node_or_null("VillageCarry") == null:
			var bundle := VillageCarry.new(self)
			bundle.name = "VillageCarry"
			j.add_child(bundle)


func done_count() -> int:
	return state.count(DONE)


## 0 grey drizzle .. 1 sunshine: how much the village has recovered.
func warmth() -> float:
	return done_count() / 4.0


func all_done() -> bool:
	return done_count() == 4


## Villagers only chat while the crew is in the square with nothing on.
func can_talk() -> bool:
	return active < 0 and elder_from >= 0.0 and Time.get_ticks_msec() > _quiet_until \
		and (DialogueBox.instance == null or not DialogueBox.instance.is_open())


func carrying(jack: int) -> Dictionary:
	if not carried.has(jack):
		carried[jack] = {"logs": 0, "food": 0, "cat": false}
	return carried[jack]


# --- every machine ----------------------------------------------------------------

func _set_state(t: int, s: int) -> void:
	state[t] = s
	if s == AWAY or s == FOUND:
		active = t
	elif s == DONE:
		active = -1
		for jack: int in carried:
			var c: Dictionary = carried[jack]
			match t:
				CAT: c["cat"] = false
				WOOD: c["logs"] = 0
				FOOD: c["food"] = 0
	changed.emit(t, s)


## A pickup for task `t` was granted to `peer` (called on every machine, in
## the order the host granted them).
func add(t: int, peer: int) -> void:
	if count[t] >= NEED[t]:
		return
	count[t] += 1
	var jack := Net.jack_of(peer)
	var c := carrying(jack)
	match t:
		CAT: c["cat"] = true
		WOOD: c["logs"] = int(c["logs"]) + 1
		FOOD: c["food"] = int(c["food"]) + 1
	counted.emit(t, count[t], jack)
	if count[t] >= NEED[t] and state[t] == AWAY:
		_set_state(t, FOUND)
		if Net.is_host() and t == CAT:
			# She's in someone's arms: a word from Barnaby, then home.
			get_tree().create_timer(0.5, false).timeout.connect(func() -> void:
				_say("found0", VillageLines.FOUND_CAT))


func _elder_go(clock_at: float) -> void:
	elder_from = clock_at


func _open_gate() -> void:
	gate_open = true
	gate_opened.emit()


# --- the host ---------------------------------------------------------------------

## Host: the crew sets off for task `t`'s stage.
func _begin(t: int) -> void:
	if not Net.is_host() or state[t] != OPEN or active >= 0:
		return
	level.broadcast(self, "_set_state", [t, AWAY])
	var stage: Dictionary = LevelVillage.STAGES[t]
	_move(stage["arrive"], stage["bounds"])


## Host: someone reached the way home from task `t`'s stage.
func request_return(t: int) -> void:
	if not Net.is_host() or state[t] != FOUND or _busy:
		return
	_busy = true
	_move(LevelVillage.HOME_SPOTS[t], LevelVillage.SQUARE)
	get_tree().create_timer(THANKS_AFTER, false).timeout.connect(func() -> void:
		_say("thanks%d" % t, VillageLines.THANKS[t]))


## Host: the whole crew goes to `to`. The camera keeps its old bounds until
## the curtain is down and each lumberjack has arrived (LevelVillage.tick
## switches them), so the new place never flashes up before the fade.
func _move(to: Vector2, bounds: Rect2) -> void:
	level.broadcast(self, "_heading", [bounds])
	level.move_crew(to, level.bounds)


func _heading(bounds: Rect2) -> void:
	(level.def as LevelVillage).arriving = bounds


## Host: opens a conversation for everyone, once the box is free.
func _say(key: String, specs: Array) -> void:
	if DialogueBox.instance == null or not is_inside_tree():
		return
	if DialogueBox.instance.is_open():
		get_tree().create_timer(0.3, false).timeout.connect(_say.bind(key, specs))
		return
	DialogueBox.instance.start(key, specs, {"pause": true, "faces": VillageArt.faces()})


func _on_closed(key: String) -> void:
	_quiet_until = Time.get_ticks_msec() + 250
	if not Net.is_host() or not is_inside_tree():
		return
	if key == "welcome":
		level.broadcast(self, "_elder_go", [level.clock])
	elif key.begins_with("ask"):
		_begin(int(key.substr(3)))
	elif key == "found0":
		request_return(CAT)
	elif key.begins_with("thanks"):
		var t := int(key.substr(6))
		level.broadcast(self, "_set_state", [t, DONE])
		_busy = false
		if all_done():
			get_tree().create_timer(1.6, false).timeout.connect(func() -> void:
				_say("finale", VillageLines.FINALE))
	elif key == "finale":
		level.broadcast(self, "_open_gate")
