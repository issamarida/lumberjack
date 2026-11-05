class_name GiantChief
extends Node2D
## Chief Halldor, biggest of the giants, standing behind his ledge at the far
## end of the moot range. It plays like a boss fight, and in a way it is
## one: by the old custom nobody sits at his fire till they have crossed his
## own throws. He hurls the spears himself in three waves (war spears low
## and high, then quicker pairs, then rope-spears that bite into the old
## tree behind the crew and are hauled back to his hand). His chasm is too
## wide to jump: ride his rope over, or strike one of his war spears mid-jump
## at the edge and fly. Whoever reaches his ledge ends it: he roars with
## laughter, takes a carving in trade, owns up to the ragged stumps (felled
## for rope-poles, never for looks), and sharpens the crew's axes on his
## great whetstone. Then he points them up the high pass, the shortest way
## home.
##
## The host runs the waves and the scene and tells everyone; each machine
## animates its own copy. Origin: the top of his ledge, under his middle.

enum Phase { WAITING, FIGHT, SCENE, DONE }

## How far below the ledge top the bottom of his painting sits.
const SINK := 80
## Where a blade meets the whetstone, from the wheel's centre.
const GRIND_AT := Vector2(-19, 2)
const POSES := ["idle", "windup", "winduplow", "windupride", "throw", "throwhigh", "throwride", "laugh", "hold", "grind", "point"]
## War spears thrown above this world y go "throwhigh" (over the crew's hats).
const HIGH_Y := 100.0
## Riding spears are reeled in behind him, this far along from his hand.
const REEL_BEHIND := Vector2(110, -4)
const CARVING_GIANT := [
	"..KKK...",
	".KWWWK..",
	".KWKWK..",
	".KwWwK..",
	"KWWWWWK.",
	"KwWWWwK.",
	".KWWWK..",
	".KK.KK..",
]

var level: Level
## World x: the fight starts when anyone passes it.
var arena_x := 4180.0
## World x of his ledge's left edge (reach it to win).
var ledge_x := 4416.0
## The three waves: throw tables (see GiantThrower).
var waves: Array = []
var wheel_at := Vector2(4592, 106)
var trail_x := 4630.0
var exit_node: LevelExit
var phase := Phase.WAITING
var wave := 0
var step := -1

var _thrower: GiantThrower
## The spear he is winding up (drawn in his hand until it flies).
var _held: ThrownSpear
var _pose := "idle"
var _pose_until := -1.0
var _bubble := ""
var _bubble_t := 0.0
## The taunt typing out in his voice.
var _speech: BubbleSpeech
var _t := 0.0
var _shake := 0.0
var _between := -1.0
var _asked := false
var _host_reached := false
var _carving: Sprite2D
var _carving_look := ""
var _grind := 0.0
var _wheel_frames: Array[Texture2D] = []
var _frame_tex: Texture2D
var _trail_tex: Texture2D
var _sparks_t := 0.0
## Each pose once painted (picked up in _process, never while drawing).
var _art := {}


func _init(opts := {}) -> void:
	arena_x = float(opts.get("arena", arena_x))
	ledge_x = float(opts.get("ledge", ledge_x))
	waves = opts.get("waves", [])
	wheel_at = opts.get("wheel", wheel_at)
	trail_x = float(opts.get("trail", trail_x))
	z_index = -3


func _ready() -> void:
	GiantArt.prefetch.call_deferred(POSES.map(func(p: String) -> String: return "chief/" + p))
	_thrower = GiantThrower.new({"zone": Vector2(arena_x - 120.0, trail_x + 60.0), "shadow": false, "armed": false,
		"throws": from_hand(waves[0]) if waves.size() > 0 else [], "loop": false, "start": 1.0})
	_thrower.level = level
	level.register(_thrower, "%s/throws" % str(level.id_of(self)))
	add_child(_thrower)
	for i in range(1, waves.size()):
		_thrower.prewarm(from_hand(waves[i]))
	_thrower.winding.connect(_on_winding)
	for kind: String in ["war", "ride"]:
		GiantArt.held_spear_art(kind, GiantArt.WINDUP_AIM)
	GiantArt.held_spear_art("war", GiantArt.WINDUP_LOW_AIM)
	_wheel_frames = GiantChief.bake_wheel()
	_frame_tex = GiantChief.bake_wheel_frame()
	_trail_tex = GiantChief.bake_trailhead()
	if DialogueBox.instance:
		DialogueBox.instance.closed.connect(on_closed)


func _exit_tree() -> void:
	if DialogueBox.instance and DialogueBox.instance.closed.is_connected(on_closed):
		DialogueBox.instance.closed.disconnect(on_closed)


func _process(delta: float) -> void:
	if _speech and _bubble_t > 0.0:
		_speech.step(delta)
	for p: String in POSES:
		if not _art.has(p):
			var d := GiantArt.peek("chief/" + p)
			if not d.is_empty():
				_art[p] = d


func _physics_process(delta: float) -> void:
	_t += delta
	_shake = maxf(_shake - delta, 0.0)
	_bubble_t = maxf(_bubble_t - delta, 0.0)
	if _pose_until >= 0.0 and level.clock > _pose_until:
		_pose_until = -1.0
		_pose = "idle" if phase == Phase.FIGHT else _pose
	if _grind > 0.0:
		_grind -= delta
		_sparks_t -= delta
		if _sparks_t <= 0.0:
			# A fountain of sparks off the edge of the wheel, arcing away.
			_sparks_t = 0.05
			var at := wheel_at + GRIND_AT
			Fx.burst(get_parent(), at, "dot", 13, 0.6, ["ffffff", "fff2b0", "ffd76a", "ffb050"], {"dir": Vector2(-0.6, -1.0), "spread": 35.0, "speed": Vector2(60, 140), "gravity": Vector2(0, 320)})
			if randf() < 0.3:
				Fx.burst(get_parent(), at, "plus", 1, 0.3, ["fff2b0"], {"dir": Vector2(-1, -0.5), "spread": 30.0, "speed": Vector2(30, 60), "gravity": Vector2(0, 120)})
		if _grind <= 0.0:
			Audio.stop_loop()
	_host_logic(delta)
	_watch_reach()
	queue_redraw()


func _host_logic(delta: float) -> void:
	if not Net.is_host() or not level.active:
		return
	match phase:
		Phase.WAITING:
			for node in level.lumberjacks():
				var p := node as Lumberjack
				if p and not p.bubbled and p.global_position.x >= arena_x:
					level.broadcast(self, "_start_fight")
					phase = Phase.FIGHT
					_between = 2.6
					break
		Phase.FIGHT:
			if _between > 0.0:
				_between -= delta
				if _between <= 0.0:
					level.broadcast(self, "_wave", [mini(wave + 1, 3)])
			elif wave < 3 and _thrower.finished():
				_between = 2.2


## Every machine: the local lumberjack standing on his ledge asks to end it.
func _watch_reach() -> void:
	var me := Lumberjack.local_player
	if me == null or _asked or phase != Phase.FIGHT or me.bubbled:
		return
	if me.is_on_floor() and me.global_position.x >= ledge_x + 4.0 and me.global_position.y <= global_position.y + 2.0:
		_asked = true
		level.ask_host(self, "_reached")


# --- the fight ------------------------------------------------------------------

func _start_fight() -> void:
	phase = Phase.FIGHT
	_say(GiantsLines.TAUNTS["open"])
	Audio.play("giant_hm", -1.0)
	# His challenge's music: the giants' own loop runs straight on (same
	# tune, same bar), and the war drums and horns join wave by wave.
	Audio.play_music("moot", 0.8, fposmod(Audio.music_position(), maxf(Audio.music_length(), 1.0)))
	Audio.set_layers({"war": -14.0}, 2.0)


func _wave(n: int) -> void:
	if phase != Phase.FIGHT:
		return
	wave = n
	_say(GiantsLines.TAUNTS["wave%d" % n])
	Audio.set_layers([{"war": 0.0}, {"war": 0.0, "horn": -6.0}, {"war": 0.0, "horn": 0.0}][clampi(n - 1, 0, 2)], 1.2)
	if n == 3:
		Audio.play("giant_laugh", -4.0)
	if Net.is_host() and waves.size() >= n:
		_thrower.throws = from_hand(waves[n - 1])
		_thrower.loop = n == 3
		_thrower.restart(1.6)
		_thrower.arm()


## Each throw in a wave leaves from his hand: its spear starts where he
## holds it as he lets go (low, high, or slid out underarm), and a riding
## spear comes back to that hand, lets its riders down on his ledge, and is
## reeled in behind him. No arrows: his wind-up says it all (a spear held
## down low will fly low, one drawn back over his head flies high).
func from_hand(table: Array) -> Array:
	var out: Array = []
	for spec: Dictionary in table:
		var s := spec.duplicate()
		var kind := str(s.get("kind", "war"))
		var sink := 2.0 if kind == "ride" else 0.0
		var y := float(s.get("y", 100.0))
		var hand := hand_at(throw_pose(kind, y))
		var to := Vector2(float(s["to"]), float(s.get("y_to", y)) + sink)
		var aim := ((to - hand) + Vector2(0, -4.0 * float(s.get("arc", 6.0)))).normalized()
		var length := float(ThrownSpear.KINDS["ride" if kind == "ride" else "war"]["len"])
		s["from"] = (hand + aim * length * GiantArt.GRIP).round()
		s["signs"] = false
		if kind == "ride":
			s.erase("home")
			s["reel"] = hand + REEL_BEHIND
		out.append(s)
	return out


## The pose he lets a spear of this kind fly from, thrown at world height y.
static func throw_pose(kind: String, y: float) -> String:
	if kind == "ride":
		return "throwride"
	return "throwhigh" if y < HIGH_Y else "throw"


## The pose he winds a spear up in.
func windup_pose(spear: ThrownSpear) -> String:
	if spear.kind == "war" and spear.from_pt.y >= HIGH_Y:
		return "winduplow"
	return GiantArt.windup_pose(spear.kind)


## Where his throwing hand is in a pose, in the world.
func hand_at(pose: String) -> Vector2:
	return global_position + Vector2(-160, -262 + SINK) + GiantArt.chief_hand(pose)


func _on_winding(spear: ThrownSpear) -> void:
	_held = spear
	_pose = windup_pose(spear)
	_pose_until = spear.launch_time() + 0.35
	var throw_as := throw_pose(spear.kind, spear.from_pt.y)
	var tw := create_tween()
	tw.tween_interval(maxf(spear.launch_time() - level.clock - 0.08, 0.0))
	tw.tween_callback(func() -> void:
		if phase == Phase.FIGHT:
			_pose = throw_as
			Audio.play("giant_hm", -10.0, 0.15))


func _say(spec: Variant) -> void:
	var line := Story.resolve(spec)
	_bubble = str(line.get("text", ""))
	var who := GiantsLines.CHIEF
	if typeof(spec) == TYPE_DICTIONARY and (spec as Dictionary).has("npc"):
		who = str(spec["npc"])
	_speech = BubbleSpeech.new(_bubble, who)
	_bubble_t = maxf(3.0, _speech.hold())


# --- the scene ------------------------------------------------------------------

## Host: someone made it across.
func _reached() -> void:
	if _host_reached or phase != Phase.FIGHT:
		return
	_host_reached = true
	level.broadcast(self, "_scene", [0])


func _scene(n: int) -> void:
	step = n
	match n:
		0:
			phase = Phase.SCENE
			_thrower.disarm()
			# The challenge is won: the drums and horns let the giants' tune go on alone.
			Audio.set_layers({"war": Audio.LAYER_OFF, "horn": Audio.LAYER_OFF}, 3.0)
			_between = -1.0
			_bubble_t = 0.0
			for child in level.get_children():
				if child is ThrownSpear:
					Fx.puff(level, (child as Node2D).position, 4)
					child.queue_free()
			_gather()
			_pose = "laugh"
			_pose_until = -1.0
			_shake = 1.6
			Audio.play("giant_laugh", 0.0)
			Fx.leaf_drop(level, Vector2(global_position.x - 120, global_position.y - 170), 6)
			Fx.leaf_drop(level, Vector2(global_position.x + 40, global_position.y - 175), 6)
			_after(1.9, func() -> void:
				var specs: Array = GiantsLines.LAUGH.duplicate()
				specs.append_array(GiantsLines.OFFER if Run.carvings_total() > 0 else GiantsLines.OFFER_NONE)
				DialogueBox.instance.start("chief_laugh", specs, {"pause": true}))
		1:
			_pose = "idle"
			_trade()
			_after(3.0, func() -> void:
				DialogueBox.instance.start("chief_admire", GiantsLines.with_look(GiantsLines.ADMIRE, _carving_look), {"pause": true}))
		2:
			_pose = "grind"
			if _carving:
				_carving.queue_free()
				_carving = null
			_grind = 2.6
			_sparks_t = 0.3
			Audio.start_loop("grind", -6.0)
			for j in level.lumberjacks():
				var p := j as Lumberjack
				if p:
					Fx.sparkle(level, p.global_position + Vector2(p.facing * 6, -14))
			_after(2.8, func() -> void: level.broadcast(self, "_sharpen"))
		3:
			_pose = "point"
			Audio.play("rumble", -6.0)
			if exit_node:
				exit_node.monitoring = true
			var me := Lumberjack.local_player
			if me:
				me.controllable = true
			phase = Phase.DONE


## Host only: wait, then do something (stops if the level has gone).
func _after(seconds: float, what: Callable) -> void:
	if not Net.is_host():
		return
	get_tree().create_timer(seconds, false).timeout.connect(func() -> void:
		if is_inside_tree() and DialogueBox.instance:
			what.call())


## Everyone onto the ledge, facing the chief, controls off for the scene.
func _gather() -> void:
	var me := Lumberjack.local_player
	if me == null:
		return
	var i := maxi(Net.crew().find(me.jack), 0)
	var spot := Vector2(ledge_x + 14.0 + i * 15.0, global_position.y)
	if me.bubbled or me.global_position.distance_to(spot) > 70.0 or not me.is_on_floor():
		Fx.puff(level, me.global_position + Vector2(0, -8), 6)
		me.respawn(spot, true)
		Fx.puff(level, spot + Vector2(0, -8), 6)
	me.controllable = false
	me.facing = 1
	me.velocity = Vector2.ZERO


## Barnaby holds up a carving (or whittles one on the spot), and the chief
## plucks it up between finger and thumb to have a proper look.
func _trade() -> void:
	var barnaby: Lumberjack
	for j in level.lumberjacks():
		var p := j as Lumberjack
		if p and p.jack == Crew.BARNABY:
			barnaby = p
	if barnaby == null:
		barnaby = Lumberjack.local_player
	var look := ""
	var lvl := 0
	for key: String in Run.carvings:
		var parts := key.split(":")
		if lvl == 0 or int(parts[0]) == 6:
			lvl = int(parts[0])
			look = Carving.LOOKS[(int(parts[0]) + int(parts[1])) % Carving.LOOKS.size()]
	# The carving changes hands for good (it won't be on the mantel at home).
	Run.traded = look != ""
	_carving = Sprite2D.new()
	_carving.z_index = 7
	var from := (barnaby.global_position if barnaby else global_position) + Vector2(0, -26)
	_carving.position = from
	level.add_child(_carving)
	var tw := _carving.create_tween()
	if look == "":
		# Nothing left to trade: Barnaby whittles a little giant there and then.
		_carving_look = "GIANT"
		_carving.texture = Sprites.make(CARVING_GIANT)
		_carving.visible = false
		for k in 5:
			tw.tween_callback(func() -> void:
				Fx.chips(level, from + Vector2(0, 8), Vector2(3, 2))
				Audio.play("tok", -6.0))
			tw.tween_interval(0.28)
		tw.tween_callback(func() -> void:
			_carving.visible = true
			Fx.sparkle(level, from)
			Audio.play("carving"))
	else:
		_carving_look = GiantsLines.LOOKS.get(look, "BEAR")
		_carving.texture = Sprites.tex(look)
		Fx.sparkle(level, from)
		Audio.play("carving")
		tw.tween_property(_carving, "position", from + Vector2(0, -6), 0.4)
		tw.tween_interval(0.6)
	tw.tween_callback(func() -> void: _pose = "hold")
	var hand := _hand_world("hold") + Vector2(6, -8)
	tw.tween_property(_carving, "position", hand, 0.9).set_trans(Tween.TRANS_SINE)


func _sharpen() -> void:
	Run.sharp_axe = true
	Run.changed.emit()
	Audio.play("chime", -2.0)
	for j in level.lumberjacks():
		var p := j as Lumberjack
		if p:
			Fx.sparkle(level, p.global_position + Vector2(p.facing * 8, -16))
	_after(0.8, func() -> void:
		DialogueBox.instance.start("chief_send", GiantsLines.SEND_OFF, {"pause": true}))


## A conversation closed (every machine; the host moves the scene on).
func on_closed(key: String) -> void:
	if not Net.is_host():
		return
	match key:
		"chief_laugh":
			level.broadcast(self, "_scene", [1])
		"chief_admire":
			level.broadcast(self, "_scene", [2])
		"chief_send":
			level.broadcast(self, "_scene", [3])


func _hand_world(pose: String) -> Vector2:
	var d := GiantArt.chief(pose)
	var hands: Array = d["hands"]
	return global_position + _origin(d) + (hands[0] as Vector2)


func _origin(d: Dictionary) -> Vector2:
	return Vector2(-int(d.get("w", 320)) / 2, -int(d.get("h", 262)) + SINK)


# --- drawing ----------------------------------------------------------------------

func _draw() -> void:
	# The mountain and the foot of the high pass at the end of the ledge.
	draw_texture(_trail_tex, Vector2(trail_x - global_position.x, -_trail_tex.get_height() + 2))
	# Each pose is painted in the background; until it is ready he holds
	# the last one he has.
	var d: Dictionary = _art.get(_pose, _art.get("idle", {}))
	var at := _origin(d)
	if _shake > 0.0:
		at += Vector2(0, -1 if int(_t * 16.0) % 2 == 0 else 0)
	if not d.is_empty():
		draw_texture(d["tex"], at)
		_draw_held(at)
	# The whetstone: a stone wheel on a timber frame, spinning while he grinds.
	var w := wheel_at - global_position
	draw_texture(_frame_tex, w + Vector2(-28, -24))
	var spin := int(_t * 14.0) % 4 if _grind > 0.0 else 0
	draw_texture(_wheel_frames[spin], w - Vector2(21, 21))
	# Each crewmate's axe, pinched in his fingers and held to the stone in turn.
	if _grind > 0.0:
		var crew := Net.crew()
		var turn := clampi(int((2.6 - _grind) / 2.6 * crew.size()), 0, crew.size() - 1)
		var axe := Sprites.axe(crew[turn], false)
		var held := w + GRIND_AT + Vector2(-axe.get_width() + 2, -4 + (1 if int(_t * 20.0) % 2 == 0 else 0))
		draw_set_transform(held + Vector2(axe.get_width(), 0), -PI / 2.0)
		draw_texture(axe, Vector2.ZERO)
		draw_set_transform(Vector2.ZERO)
	if _bubble_t > 0.0 and _bubble != "" and not d.is_empty():
		_draw_bubble(d)


## The spear in his hand until it flies: drawn back over his head through
## the wind-up, then just where it leaves his hand as he lets go (the very
## spot it flies from).
func _draw_held(at: Vector2) -> void:
	if _held == null or not is_instance_valid(_held) or _held.state != ThrownSpear.State.WAITING:
		return
	if _pose.begins_with("windup"):
		var aim := GiantArt.WINDUP_LOW_AIM if _pose == "winduplow" else GiantArt.WINDUP_AIM
		GiantArt.held_spear(self, _held, at + GiantArt.chief_hand(_pose), aim)
	elif _pose.begins_with("throw"):
		var p := _held.pose_at(_held.launch_time())
		var art: Array = ThrownSpear.art(_held.kind, _held.style, p["step"], false)
		draw_texture(art[0], ((p["center"] as Vector2) - global_position).round() + (art[1] as Vector2))


## A speech bubble beside his head, in the pixel font.
func _draw_bubble(d: Dictionary) -> void:
	var rows := Story.wrap(_bubble, 112)
	var wmax := 0
	for r in rows:
		wmax = maxi(wmax, PixelFont.width(r))
	var head: Vector2 = _origin(d) + (d["head"] as Vector2)
	var size := Vector2(wmax + 8, rows.size() * 7 + 5)
	# (Clear of his hand raised over his head, and the spear in it.)
	var box := Rect2((head + Vector2(-96 - size.x, -24)).round(), size)
	var ink := Color("2b1a17")
	var paper := Color("fff1cf")
	draw_rect(box.grow(1), ink)
	draw_rect(box, paper)
	for k in 4:
		draw_rect(Rect2(box.end.x + k, box.position.y + 8 + k, 1, 4 - k), paper)
	var y := box.position.y + 3
	for r in (_speech.rows(rows) if _speech else rows):
		PixelFont.draw(self, r, Vector2(box.position.x + 4, y), ink)
		y += 7


# --- baked props -----------------------------------------------------------------

## The grinding wheel in four turns (the spokes painted on it move round).
static func bake_wheel() -> Array[Texture2D]:
	var out: Array[Texture2D] = []
	for f in 4:
		var img := Image.create_empty(43, 43, false, Image.FORMAT_RGBA8)
		var c := Vector2(21, 21)
		for y in 43:
			for x in 43:
				var p := Vector2(x, y) - c
				var r := p.length()
				if r > 21.0:
					continue
				var col := Color("9a9488")
				if r > 19.0:
					col = Color("4a443c")
				elif r > 16.0:
					col = Color("b8b0a2") if p.x + p.y < 0.0 else Color("7d766c")
				else:
					var a := atan2(p.y, p.x) + f * PI / 8.0
					if fmod(absf(a) * 3.0 / PI, 1.0) < 0.12 and r > 4.0:
						col = Color("7d766c")
					if (x * 7 + y * 3) % 11 == 0:
						col = col.darkened(0.1)
				if r < 3.5:
					col = Color("5e3a22")
				img.set_pixel(x, y, col)
		out.append(ImageTexture.create_from_image(img))
	return out


## The whetstone's timber frame and a water trough beneath.
static func bake_wheel_frame() -> ImageTexture:
	var img := Image.create_empty(56, 48, false, Image.FORMAT_RGBA8)
	var wood := Color("8a5a34")
	var wood_hi := Color("b77a43")
	var ink := Color("2b1a17")
	for side: int in [8, 44]:
		for y in range(16, 48):
			img.fill_rect(Rect2i(side - 2 + (y - 16) / 10 * (1 if side > 28 else -1), y, 4, 1), wood)
			img.set_pixel(side - 2 + (y - 16) / 10 * (1 if side > 28 else -1), y, wood_hi)
	img.fill_rect(Rect2i(4, 22, 48, 3), wood)
	img.fill_rect(Rect2i(4, 22, 48, 1), wood_hi)
	# Trough of water.
	img.fill_rect(Rect2i(10, 38, 36, 9), ink)
	img.fill_rect(Rect2i(11, 39, 34, 7), wood)
	img.fill_rect(Rect2i(12, 39, 32, 2), Color("8fb8c8"))
	img.fill_rect(Rect2i(14, 39, 6, 1), Color("d6f0ff"))
	# A crank handle on the axle.
	img.fill_rect(Rect2i(51, 23, 2, 10), Color("5c564e"))
	img.fill_rect(Rect2i(50, 32, 5, 3), wood)
	return ImageTexture.create_from_image(img)


## The foot of the mountain at the end of the ledge, where the high pass
## begins (Level 7's way north): giant-sized steps cut into the rock,
## climbing out of sight toward the snow line, one of their old spears
## planted as a trail post with a rag on it, and the first flakes of the
## winter's snow already lying on the ledges up there.
static func bake_trailhead() -> ImageTexture:
	var w := 110
	var h := 230
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 707
	var rock := Ledge.rock_tile()
	for y in h:
		var edge := maxi(0, int(16.0 + 10.0 * sin(y * 0.05) + 6.0 * sin(y * 0.17)))
		for x in range(edge, w):
			var c := rock.get_pixel(x % Ledge.ROCK_TILE, (y + 40) % Ledge.ROCK_TILE)
			c = c.darkened(0.12)
			if x < edge + 2:
				c = Ledge.STONE_LIT
			img.set_pixel(x, y, c)
	# Steps cut for giants, zigzagging up the face and out of sight.
	var step_x := 34
	var step_y := h - 4
	var dir := 1
	while step_y > 20:
		var run := 22
		for k in run:
			var x := step_x + k * dir
			if x < 20 or x >= w - 4:
				break
			img.fill_rect(Rect2i(x, step_y - 9, 1, 9), Color("5c564e"))
			img.set_pixel(x, step_y - 9, Ledge.STONE_LIT)
			img.set_pixel(x, step_y - 1, Color("3e3830"))
		step_x += (run - 2) * dir
		step_y -= 10
		if step_x > w - 26 or step_x < 30:
			dir = -dir
	# The snow line: new snow lying on every ledge high up.
	for y in range(0, 90):
		for x in w:
			if img.get_pixel(x, y).a > 0.0 and img.get_pixel(x, maxi(y - 1, 0)).a > 0.0 and rng.randf() < 0.16 * (1.0 - y / 90.0) + (0.5 if y % 10 == 1 and y < 60 else 0.0):
				img.set_pixel(x, y, Color("f4f8ff") if rng.randf() < 0.7 else Color("c3d0ee"))
	# An old spear planted as a trail post, a blue rag streaming from it.
	img.fill_rect(Rect2i(14, h - 60, 3, 58), Color("6b4a35"))
	img.fill_rect(Rect2i(14, h - 60, 1, 58), Color("8f6a4c"))
	img.fill_rect(Rect2i(12, h - 70, 7, 10), Color("8b8fa3"))
	img.fill_rect(Rect2i(14, h - 76, 3, 6), Color("e3e4ea"))
	for k in 12:
		img.fill_rect(Rect2i(17 + k, h - 56 + (k % 3), 1, 4), Color("4a6a94") if (k / 2) % 2 == 0 else Color("33486a"))
	# Moss and grass along the foot.
	for x in w:
		if rng.randf() < 0.5:
			Branch.put(img, x, h - 3, GiantStump.MOSS[rng.randi() % 3])
	return ImageTexture.create_from_image(img)
