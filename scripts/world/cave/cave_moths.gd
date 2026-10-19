class_name CaveMoths
extends Node2D
## A little flock of glow-moths, warm as lantern light. They doze on a perch
## until a flash wakes them (a shard chopped nearby) or someone comes near,
## then flutter ahead and settle on the next safe
## landing, lighting it amber; each time the crew catches up they lift off
## and show the next one. Past their last perch they scatter up into the
## dark. If the crew falls back to a lantern behind them, they come back.
##
## Perches are given relative to the flock's first perch (its position).
## Where the flock should be is decided by the host (from the furthest
## lumberjack still on their feet) and stamped with the shared clock; every
## machine then flies the same arc on the same frames. They are light, not
## footing: they never touch anyone.

## The flock goes to the first perch more than this far ahead of the
## furthest lumberjack.
const LEAD := 10.0
## Someone this close wakes the dozing flock.
const WAKE := 80.0
## Seconds to fly between two perches.
const FLIGHT := 0.9
const COUNT := 4
const LIGHT_RADIUS := 24
const LIGHT_BANDS := [[0.5, 0.85], [1.0, 0.4]]

var level: Level
## Global positions, filled in from the relative ones on ready.
var perches: Array[Vector2] = []
## Index of the perch the flock is at (or flying to); perches.size() means
## gone, scattered into the dark.
var at := 0
## Level clock when they set off for `at`, and where from.
var left_at := -INF
var from := Vector2.ZERO
var awake := false
var _rel: Array = []
var _light: PointLight2D
var _halo: Sprite2D
var _art: Node2D
var _seed := 0


func _init(rel_perches: Array = [], s := 0) -> void:
	_rel = rel_perches
	_seed = s
	z_index = 5


func _ready() -> void:
	add_to_group("cave_waker")
	perches.clear()
	perches.append(global_position)
	for r: Variant in _rel:
		perches.append(global_position + Vector2(r[0], r[1]))
	from = perches[0]
	_art = Node2D.new()
	_art.material = CaveLight.unshaded()
	_art.draw.connect(_draw_moths)
	_art.top_level = true
	add_child(_art)
	_light = CaveLight.make(LIGHT_RADIUS, LIGHT_BANDS, Color(1.0, 0.74, 0.4))
	_light.top_level = true
	add_child(_light)
	_halo = Sprite2D.new()
	_halo.texture = CaveArt.halo(12, CaveLight.WORM, 0.14)
	_halo.material = CaveLight.glow()
	_halo.top_level = true
	add_child(_halo)


## Host: where should the flock be?
func _physics_process(_delta: float) -> void:
	if not Net.is_host() or level == null or not level.active:
		return
	var front := -INF
	var near := false
	for node in level.lumberjacks():
		var j := node as Lumberjack
		if j == null or j.bubbled or j.paused:
			continue
		front = maxf(front, j.global_position.x)
		near = near or j.global_position.distance_to(perches[0]) < WAKE
	if is_inf(front):
		return
	if not awake:
		# A shard flashing nearby wakes them too.
		for node in get_tree().get_nodes_in_group("cave_shard"):
			var shard := node as CaveShard
			if shard.flashed_at >= 0.0 and shard.since() < 0.6 and shard.global_position.distance_to(perches[0]) < WAKE * 2.0:
				near = true
		if near:
			level.broadcast(self, "go", [_target(front), level.clock, flock_center()])
		return
	var want := _target(front)
	if want != at and level.clock - left_at > FLIGHT * 0.6:
		level.broadcast(self, "go", [want, level.clock, flock_center()])


func _target(front: float) -> int:
	for i in range(1, perches.size()):
		if perches[i].x > front + LEAD:
			return i
	return perches.size()


## Everyone: the flock sets off from `start` for perch `to` at clock `t`
## (the host's numbers, so every machine flies the same arc).
func go(to: int, t: float, start: Vector2) -> void:
	from = start
	at = to
	left_at = t
	awake = true


## Where the flock is now (its middle).
func flock_center() -> Vector2:
	if level == null:
		return perches[0]
	var target := _target_point()
	var k := clampf((level.clock - left_at) / FLIGHT, 0.0, 1.0)
	if not awake or k >= 1.0:
		return target
	# Up in an arc, and down onto the perch.
	var e := k * k * (3.0 - 2.0 * k)
	var lift := -22.0 * sin(PI * k)
	return from.lerp(target, e) + Vector2(0, lift)


func _target_point() -> Vector2:
	if at >= perches.size():
		# Scattered: up into the dark past the last perch.
		return perches[perches.size() - 1] + Vector2(60, -150)
	return perches[at] + Vector2(0, -6)


func _process(_delta: float) -> void:
	var c := flock_center().round()
	var gone := at >= perches.size() and level and level.clock - left_at > FLIGHT * 1.6
	_light.position = c
	_halo.position = c
	_halo.visible = not gone
	_halo.modulate.a = 1.0 if awake else 0.45
	var cam := get_viewport().get_camera_2d()
	var near_cam := cam != null and absf(cam.get_screen_center_position().x - c.x) < 340.0
	_light.enabled = near_cam and not gone and awake
	_light.energy = 0.85 if awake else 0.0
	_art.visible = not gone
	_art.queue_redraw()


## Each moth: two wing pixels either side of a bright body, flapping on
## alternate frames, with a fading spark or two behind it.
func _draw_moths() -> void:
	if level == null:
		return
	var t := level.clock
	var c := flock_center()
	for i in COUNT:
		var ph := float(i) * 1.7 + _seed
		var r := 3.0 + 3.0 * float(i % 2)
		var wob := Vector2(cos(t * (2.2 + i * 0.4) + ph) * (r + 2.0), sin(t * (3.1 + i * 0.3) + ph) * r * 0.6)
		if not awake:
			# Dozing: folded up on the perch, glowing softly.
			var p := (perches[0] + Vector2(i * 3 - 4, -2 - (i % 2))).round()
			var dim := 0.5 + roundf(sin(t * 1.3 + ph)) * 0.15
			_art.draw_rect(Rect2(p, Vector2.ONE), Color(CaveLight.WORM, dim))
			continue
		var p := (c + wob).round()
		var flap := int(t * 14.0 + i * 3) % 2 == 0
		_art.draw_rect(Rect2(p, Vector2.ONE), CaveLight.WORM_HI)
		if flap:
			_art.draw_rect(Rect2(p + Vector2(-1, -1), Vector2.ONE), CaveLight.WORM)
			_art.draw_rect(Rect2(p + Vector2(1, -1), Vector2.ONE), CaveLight.WORM)
		else:
			_art.draw_rect(Rect2(p + Vector2(-1, 0), Vector2.ONE), CaveLight.WORM)
			_art.draw_rect(Rect2(p + Vector2(1, 0), Vector2.ONE), CaveLight.WORM)
		# A spark trailing behind.
		var trail := (c + Vector2(cos(t * (2.2 + i * 0.4) + ph - 0.5) * (r + 2.0), sin(t * (3.1 + i * 0.3) + ph - 0.5) * r * 0.6)).round()
		if trail != p:
			_art.draw_rect(Rect2(trail, Vector2.ONE), Color(CaveLight.WORM_DIM, 0.8))


func wake_point() -> Vector2:
	return flock_center()


func wake_reach() -> float:
	return 28.0


func wake_level() -> float:
	return 0.7 if awake and at < perches.size() else 0.0
