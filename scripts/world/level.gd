class_name Level
extends Node2D
## One stretch of the journey, built from a LevelDef's LAYOUT table so the
## whole route can be read (and tuned) at a glance.
##
## Jump physics for reference: a full jump rises ~44px and carries ~68px on
## flat ground; a chop-boost rises ~29px. A spring leaf or bounce mushroom
## launches ~108px.
##
## In a room every machine builds the same level from the same table, so
## each object is known by its row in the table (its net id). Objects talk
## across the network through broadcast()/ask_host()/claim() below; the host
## decides anything that must only happen once (who took the mango, which
## log snapped first).

signal checkpoint_reached(pos: Vector2)
signal mango_collected(jack: int)
signal carving_found(jack: int, index: int)
signal exit_reached
signal home_reached(door_x: float)
signal faller_gone(id: String)
## The whole crew is being moved somewhere else in the level. Main fades out,
## takes the new camera bounds and moves its lumberjack behind the curtain.
signal crew_moved(to: Vector2, new_bounds: Rect2)

static var current: Level

var def: LevelDef
var serial := 0
var width := 3440
var death_y := 250.0
var start := Vector2.ZERO
## The camera's world bounds (levels with zones move these).
var bounds := Rect2()
var mango_total := 0
var carving_total := 0
var cabin: Cabin
## Seconds since the level began, the same on every machine.
var clock := 0.0
## Set once the level has begun (hazards wait for it).
var active := false
var entities := {}
var _platforms: Array[Node2D] = []
var _claims := {}
var _next_id := 0
var _lt_t := 0.0
var _decor: Decor
var _spawning_id: Variant = null


func _init(level_def: LevelDef, level_serial := 0) -> void:
	def = level_def
	serial = level_serial
	width = def.width
	death_y = def.death_y
	start = def.start
	bounds = Rect2(0, def.top, def.width, def.bottom - def.top)
	name = "Level"
	current = self


func _ready() -> void:
	register(self, 0)
	Net.message.connect(_on_message)
	_decor = Decor.new()
	add_child(_decor)
	var n := 0
	for e: Array in def.layout:
		n += 1
		var at := Vector2(e[1], e[2]) if e.size() > 2 else Vector2.ZERO
		_spawning_id = n
		var node := _spawn(e, at, n)
		if node and not node.has_meta("net_id"):
			register(node, n)
	_spawning_id = null
	if def.forest:
		_decor.add_forest(width, 11 + def.number, def.forest_clear)
		_decor.add_vines(width, 7 + def.number, def.forest_clear)
	_wall(-4.0)
	_wall(width + 4.0)
	def.build(self)


func _exit_tree() -> void:
	if current == self:
		current = null


func _physics_process(delta: float) -> void:
	clock += delta
	if active:
		def.tick(self, delta)
	if Net.online and Net.is_host():
		_lt_t -= delta
		if _lt_t <= 0.0:
			_lt_t = 0.25
			Net.broadcast_fast("lt", [serial, clock, Net.clock()])


## Where crew member `i` (0..3, in crew order) starts.
func start_for(i: int) -> Vector2:
	return start + def.start_offset(i)


func decor() -> Decor:
	return _decor


# --- network plumbing for level objects ----------------------------------------

func register(node: Node, id: Variant) -> void:
	node.set_meta("net_id", id)
	entities[id] = node


func id_of(node: Node) -> Variant:
	return node.get_meta("net_id", -1)


## Calls `method(args...)` on this object on every machine, this one included.
func broadcast(node: Node, method: StringName, args: Array = []) -> void:
	Net.broadcast("e", [serial, id_of(node), method, args])


## Calls `method(args...)` on this object on the host only. Net.sender says
## who asked.
func ask_host(node: Node, method: StringName, args: Array = []) -> void:
	Net.to_host("e", [serial, id_of(node), method, args])


func tell(peer: int, node: Node, method: StringName, args: Array = []) -> void:
	Net.to_peer(peer, "e", [serial, id_of(node), method, args])


## Asks the host for a one-time right on `node` ("take", "light", "chop").
## The first asker wins; asks arriving in the same host physics frame all
## win. Winners: everyone gets node.on_granted(what, peer). Losers get
## node.on_denied(what) on their own machine.
func claim(node: Node, what: String) -> void:
	Net.to_host("claim", [serial, id_of(node), what])


## Host: lets `what` on `node` be claimed again.
func release(node: Node, what: String) -> void:
	_claims.erase("%s/%s" % [id_of(node), what])


func _on_message(kind: String, args: Array) -> void:
	if args.is_empty() or int(args[0]) != serial:
		return
	match kind:
		"e":
			var node: Node = entities.get(args[1])
			if node and is_instance_valid(node) and node.has_method(args[2]):
				node.callv(args[2], args[3])
		"claim":
			if Net.is_host():
				_arbitrate(args[1], args[2])
		"lt":
			# Clients: drift gently onto the host's level clock.
			var target: float = float(args[1]) + (Net.clock() - float(args[2]))
			var err := target - clock
			clock = target if absf(err) > 0.3 else clock + err * 0.25


func _arbitrate(id: Variant, what: String) -> void:
	var key := "%s/%s" % [id, what]
	var tick := Engine.get_physics_frames()
	var ok := not _claims.has(key) or int(_claims[key]) == tick
	if not _claims.has(key):
		_claims[key] = tick
	if ok:
		Net.broadcast("e", [serial, id, "on_granted", [what, Net.sender]])
	else:
		Net.to_peer(Net.sender, "e", [serial, id, "on_denied", [what]])


## Host: moves the whole crew to another part of the level (a hub's task
## stage, back to the square), with new camera bounds and a new checkpoint.
## Every machine moves its own lumberjack there behind a quick curtain.
func move_crew(to: Vector2, new_bounds: Rect2) -> void:
	if Net.is_host():
		broadcast(self, "_move_crew", [to, new_bounds])


func _move_crew(to: Vector2, new_bounds: Rect2) -> void:
	checkpoint_reached.emit(to)
	crew_moved.emit(to, new_bounds)


# --- falling things -----------------------------------------------------------

## Host: drops a Faller of `kind` at `pos` on every machine. Returns its id.
func spawn_faller(kind: String, pos: Vector2, opts := {}) -> String:
	_next_id += 1
	var id := "f%d" % _next_id
	broadcast(self, "_spawn_faller", [id, kind, pos, randi(), opts])
	return id


func _spawn_faller(id: String, kind: String, pos: Vector2, seed_value: int, opts: Dictionary) -> void:
	if entities.has(id):
		return
	var f := Faller.new(kind, seed_value, opts)
	f.level = self
	f.position = pos
	register(f, id)
	# Gone from play: its own ending, or anything else freeing it (a pond it
	# plops into). Droppers hear about it exactly once either way.
	var told := [false]
	var tell_gone := func() -> void:
		if not told[0]:
			told[0] = true
			faller_gone.emit(id)
	f.gone.connect(tell_gone)
	f.tree_exiting.connect(func() -> void:
		entities.erase(id)
		tell_gone.call())
	add_child(f)


## Rooms: true if any lumberjack in the run is within `reach` px (x) of `x`.
func anyone_near(x: float, reach: float) -> bool:
	for node in get_tree().get_nodes_in_group("player"):
		var p := node as Lumberjack
		if p and not p.bubbled and not p.paused and absf(p.global_position.x - x) < reach:
			return true
	return false


## The lumberjacks currently in play (on this machine: one local, the rest puppets).
func lumberjacks() -> Array:
	return get_tree().get_nodes_in_group("player")


# --- surfaces -----------------------------------------------------------------

## Highest walkable surface crossed while moving from y_from down to y_to at x.
func surface_at(x: float, y_from: float, y_to: float) -> float:
	var best := INF
	for p in _platforms:
		if not is_instance_valid(p) or not p.call("is_solid"):
			continue
		var r: Rect2 = p.call("surface")
		if x >= r.position.x and x <= r.end.x and y_from <= r.position.y + 1.0 and y_to >= r.position.y:
			best = minf(best, r.position.y)
	return best


## First walkable surface at or below y at x (for falling shadows).
func surface_below(x: float, y: float) -> float:
	var best := INF
	for p in _platforms:
		if not is_instance_valid(p) or not p.call("is_solid"):
			continue
		var r: Rect2 = p.call("surface")
		if x >= r.position.x and x <= r.end.x and r.position.y >= y:
			best = minf(best, r.position.y)
	return best


## Adds something walkable that falling things and shadows should know about.
## It needs is_solid() and surface() -> Rect2.
func add_platform(node: Node2D) -> void:
	_platforms.append(node)


# --- building -----------------------------------------------------------------

func _spawn(e: Array, at: Vector2, n: int) -> Node:
	var kind: String = e[0]
	match kind:
		"trunk":
			_decor.add_trunk(e[1], e[2], n)
			return null
		"ledge":
			return _platform(Ledge.new(e[3], n + def.number * 100), at)
		"brittle":
			return _platform(BrittleBranch.new(e[3], n, "rubble"), at)
		"snaplog":
			return _platform(BrittleBranch.new(e[3], n, "log"), at)
		"log":
			return _platform(LogPlatform.new(e[3], n), at)
		"branch":
			return _platform(Branch.new(e[3], n), at)
		"spring":
			return _platform(SpringLeaf.new(e[3], "leaf"), at)
		"mushroom":
			return _platform(SpringLeaf.new(e[3], e[4] if e.size() > 4 else "red"), at)
		"mover":
			return _platform(MovingBranch.new(e[3], Vector2(e[4], e[5]), e[6], n), at)
		"palm":
			var palm := Palm.new(n, e[3] if e.size() > 3 else {})
			palm.level = self
			return _place(palm, at)
		"dropper":
			var d := Dropper.new(e[3], e[4], e[5] if e.size() > 5 else {})
			d.level = self
			return _place(d, at)
		"lantern":
			var lantern := Lantern.new(e[3])
			lantern.lit.connect(func(l: Lantern) -> void: checkpoint_reached.emit(l.position))
			return _place(lantern, at)
		"mango":
			var mango := Mango.new()
			mango.collected.connect(func(jack: int) -> void: mango_collected.emit(jack))
			mango_total += 1
			return _place(mango, at)
		"carving":
			carving_total += 1
			var carving := Carving.new(def.number, e[3])
			carving.found.connect(func(jack: int, index: int) -> void: carving_found.emit(jack, index))
			return _place(carving, at)
		"sign":
			return _place(Signpost.new(e[3]), at)
		"butterfly":
			return _place(Butterfly.new(n), at)
		"homestead":
			return _place(Homestead.new(), at)
		"cabin":
			cabin = Cabin.new()
			cabin.entered.connect(func(x: float) -> void: home_reached.emit(x))
			return _place(cabin, at)
		"exit":
			var exit := LevelExit.new(e[3] if e.size() > 3 else Vector2(16, 120))
			exit.reached.connect(func() -> void: exit_reached.emit())
			return _place(exit, at)
	var custom := def.spawn(self, kind, e, at)
	if custom and custom.get_parent() == null:
		_place(custom, at)
	return custom


func _platform(node: Node2D, at: Vector2) -> Node2D:
	_platforms.append(node)
	return _place(node, at)


func _place(node: Node, at: Vector2) -> Node:
	if node is Node2D:
		(node as Node2D).position = at
	if _spawning_id != null and not node.has_meta("net_id"):
		register(node, _spawning_id)
	add_child(node)
	return node


func _wall(x: float) -> void:
	var body := StaticBody2D.new()
	body.collision_layer = 1
	var shape := RectangleShape2D.new()
	shape.size = Vector2(8, 4000)
	var col := CollisionShape2D.new()
	col.shape = shape
	body.add_child(col)
	body.position = Vector2(x, 0)
	add_child(body)
