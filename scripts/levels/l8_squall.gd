class_name LevelSquall
extends LevelDef
## Level 8: The Old Squall. The avalanche off the high pass drops the crew
## at the foot of Stormcrag, the last high ridge above their lake, on a
## storm-dark morning. Far below are their own woods, the lake, and the
## cabin with its window lit. Hunkered over all of it is the Old Squall, the
## autumn storm that wrecked their raft: a mountain of cloud with a knot of
## lightning at its heart.
##
## A short walk up the ridge first (rain, wind, a lantern, a mango, the
## storm growing over the path, ice falling from an overhang to practise
## on), then the arena: a stretch of crag the camera holds in one frame, with
## the Squall above it and a wall of its storm across the way down. The fight
## itself is OldSquall's (three rounds; see there). After it: the sigh, the
## warm rain thinning away, the sunbreak and a rainbow over the lake, a gift
## from the last of the cloud, and the path down off the crag to the exit.
##
## Spacing follows Level.gd: a full jump rises ~44 px and carries ~68 px; a
## chop-boost rises ~29 px. The arena crag is at y 120; the eye stoops to 96
## px over it in round 1 (a jump and one boost), 121 in round 2 (two) and
## 104 in round 3.
##
## Its own LAYOUT kinds (on top of LevelDef's):
##   ["crag", x, y, w]          a granite pillar (solid)
##   ["crumble", x, y, w]       a piece of crag edge the storm can tear away
##   ["shelf", x, y, w]         a one-way slab hung with icicles
##   ["bolt", x, y]             a scorch mark the lightning comes down on
##   ["drip", x, y, [lanes]]    icicles letting go of an overhang
##   ["gift", x, y, index]      the carving the Squall drops at the end
##   ["slide"|"pine"|"cairn"|"overhang", x, y]   scenery (SquallScenery)
##   ["squall", x0, floor]      the Old Squall over the arena at x0..x0+320

## The arena: where it starts, the crag top, and the fight's frame.
const ARENA_X := 680.0
const ARENA_W := 320.0
const FLOOR := 120.0
## Crossing this wakes it.
const GATE_X := 700.0
const LANTERN := Vector2(704, 120)
## Where the wall of storm stands across the path down.
const WALL_X := 996.0

## The world tint: bruise-violet storm light, its flashes, the tempest's
## dark, and the golden sunbreak.
const STORM := Color(0.64, 0.58, 0.84)
const FLASH := Color(0.96, 0.93, 1.0)
const TEMPEST := Color(0.15, 0.13, 0.25)
const SUNBREAK := Color(1.0, 0.9, 0.76)

const LAYOUT := [
	# 0. Dug out of the avalanche's snow at the foot of the crag, under a
	#    black sky.
	["slide", 0, 120],
	["crag", 0, 120, 236],
	["lantern", 100, 120, true],
	["pine", 186, 120],
	["crag", 266, 108, 98],
	["mango", 314, 86],

	# 1. Under the overhang: ice letting go like ripe fruit. Strike one in the
	#    air and ride the boost up to the carving on the shelf.
	["crag", 396, 100, 150],
	["sign", 412, 100, "{CHOP} FALLING ICE"],
	["overhang", 474, 8],
	["drip", 452, 14, [0.0, 10.0]],
	["shelf", 472, 53, 40],
	["carving", 494, 45, 0],
	["crag", 572, 112, 86],
	["cairn", 612, 112],

	# 2. The arena. A gate rock, the lantern, and the crag under its face; two
	#    pieces of its edge are loose. Scorch marks where the bolts come down.
	#    High over the right side, for the bold, the second carving.
	["crag", 668, 104, 20],
	["crag", 688, 120, 52],
	["lantern", 704, 120, false],
	["crumble", 740, 120, 40],
	["crag", 780, 120, 120],
	["crumble", 900, 120, 40],
	["crag", 940, 120, 124],
	["bolt", 722, 120],
	["bolt", 806, 120],
	["bolt", 874, 120],
	["bolt", 962, 120],
	["carving", 956, 20, 1],
	["squall", 680, 120],

	# 3. The gift from the last of the cloud, where the wall of storm stood;
	#    then the way down, the crag stepping down toward the woods, a last
	#    mango, the exit.
	["gift", 974, 112, 2],
	["crag", 1086, 134, 80],
	["crag", 1190, 148, 84],
	["pine", 1246, 148],
	["crag", 1298, 160, 88],
	["mango", 1340, 138],
	["cairn", 1372, 160],
	["crag", 1410, 166, 150],
	["sign", 1440, 166, "HOME, DOWNHILL"],
	["exit", 1540, 166],
]

## What the crew says on the way up, once, as the first of them gets there.
const CUES := [
	[250.0, "cabin", SquallText.CABIN],
	[380.0, "ice", SquallText.ICE],
	[560.0, "plan", SquallText.PLAN],
	[1076.0, "down", SquallText.DOWN],
]

var squall: OldSquall
var _cabin_tex: Texture2D
var _drips: Array[SquallDrip] = []
var _spots: Array[SquallStrike] = []
var _crumbles: Array[CragRock] = []
var _gift: Carving
var _said := {}
var _bolt := 0.0
var _bolt_x := 120.0


func _init() -> void:
	number = 8
	title = "THE OLD SQUALL"
	subtitle = "STORMCRAG"
	width = 1580
	top = -110.0
	bottom = 200.0
	start = Vector2(24, 120)
	music = "storm"
	backdrop = preload("res://shaders/backdrops/squall.gdshader")
	# Storm light, then the warm clean light of the sunbreak (grade_mix = sun).
	grade = ["squall", "rainbow"]
	forest = false
	foreground = "none"
	ambient = "none"
	layout = LAYOUT


## The crew come to rest in the snow at the foot of the slide, a step apart.
func start_offset(i: int) -> Vector2:
	return Vector2(i * 11, 0)


func spawn(level: Level, kind: String, e: Array, at: Vector2) -> Node:
	var s := int(at.x) * 7 + int(at.y)
	match kind:
		"crag":
			var rock := CragRock.new(e[3], s)
			level.add_platform(rock)
			return rock
		"crumble":
			var loose := CragRock.new(e[3], s, true)
			level.add_platform(loose)
			_crumbles.append(loose)
			return loose
		"shelf":
			var shelf := CragShelf.new(e[3], s)
			level.add_platform(shelf)
			return shelf
		"bolt":
			var spot := SquallStrike.new(_spots.size())
			_spots.append(spot)
			return spot
		"drip":
			var drip := SquallDrip.new(e[3] if e.size() > 3 else [0.0])
			drip.level = level
			_drips.append(drip)
			return drip
		"gift":
			# Hidden in the cloud until it rains out (OldSquall drops it).
			level.carving_total += 1
			_gift = Carving.new(number, e[3])
			_gift.found.connect(func(jack: int, index: int) -> void: level.carving_found.emit(jack, index))
			_gift.visible = false
			_gift.monitoring = false
			return _gift
		"slide", "pine", "cairn", "overhang":
			return SquallScenery.new(kind, s)
		"squall":
			squall = OldSquall.new({
				"x0": float(e[1]), "x1": float(e[1]) + ARENA_W, "floor": float(e[2]), "gate": GATE_X,
				"lantern": LANTERN, "stoop": Vector2(ARENA_X + 50.0, ARENA_X + ARENA_W - 50.0), "wall": WALL_X,
			})
			squall.level = level
			squall.position = Vector2.ZERO
			level.add_child(squall)
			return squall
	return null


func build(level: Level) -> void:
	SquallSounds.register_all()
	_cabin_tex = LevelSquall.bake_far_cabin()
	if squall:
		for spot in _spots:
			squall.add_spot(spot)
		for rock in _crumbles:
			squall.add_crumble(rock)
		for drip in _drips:
			drip.squall = squall
		squall.gift = _gift
	CragRock.wet = 1.0


## The crew dig themselves out of the snow one after another and shake it
## off, under the storm.
func begin(level: Level) -> float:
	_said.clear()
	var me := Lumberjack.local_player
	var crew := Net.crew()
	var up := 0.7 + crew.size() * 0.5 + 1.1
	if Net.is_host():
		level.get_tree().create_timer(up + 0.2, false).timeout.connect(func() -> void:
			if is_instance_valid(level) and level.is_inside_tree() and Level.current == level:
				_say("enter", SquallText.ENTER))
	if me == null:
		return 0.0
	var order := maxi(crew.find(me.jack), 0)
	me.pose = "lie"
	var tw := me.create_tween()
	tw.tween_interval(0.5 + order * 0.5)
	tw.tween_callback(func() -> void:
		me.pose = "sit"
		Fx.burst(level, me.global_position + Vector2(0, -6), "puff", 8, 0.8, ["f4f8ff", "dfe8f8"], {
			"spread": 120.0, "speed": Vector2(15, 35), "gravity": Vector2(0, 120)}))
	tw.tween_interval(0.5)
	tw.tween_callback(func() -> void:
		me.pose = "shake"
		Fx.burst(level, me.global_position + Vector2(0, -10), "dot", 10, 0.6, ["f4f8ff", "dfe8f8"], {
			"spread": 180.0, "speed": Vector2(15, 40), "gravity": Vector2(0, 240)}))
	tw.tween_interval(0.5)
	tw.tween_callback(func() -> void:
		me.pose = "")
	return up


## Host: the crew's lines on the way up and the way down, each said once
## when the first of them gets there (one conversation at a time).
func tick(level: Level, _delta: float) -> void:
	if not Net.is_host() or DialogueBox.instance == null:
		return
	for cue: Array in CUES:
		if _said.has(cue[1]):
			continue
		if cue[1] == "down" and (squall == null or squall.stage != OldSquall.Stage.DONE):
			continue
		# Once it is awake, the lines for the way up are past.
		if cue[1] != "down" and squall and squall.stage != OldSquall.Stage.ASLEEP:
			_said[cue[1]] = true
			continue
		for node in level.lumberjacks():
			var j := node as Lumberjack
			if j and not j.bubbled and j.global_position.x > float(cue[0]):
				_say(cue[1], cue[2])
				break


func _say(key: String, specs: Array) -> void:
	if _said.has(key) or DialogueBox.instance == null or DialogueBox.instance.is_open():
		return
	_said[key] = true
	DialogueBox.instance.start("squall_" + key, specs, {"pause": false})


## The arena is held in one frame while the storm is on (lifting a little as
## a lumberjack climbs toward the eye); otherwise the usual follow. While it
## wakes and speaks, the frame sits on it: its face clear of the letterbox
## and the crew on the crag clear of the dialogue bar, whatever the window's
## shape (the space between them is centred 6 px above the screen's middle).
func camera_focus(_level: Level) -> Variant:
	var me := Lumberjack.local_player
	if squall and squall.stage == OldSquall.Stage.WAKING:
		var face_top := FLOOR - OldSquall.WAKE_H - float(SquallFace.ORIGIN.y)
		return Vector2(ARENA_X + ARENA_W / 2.0, roundf((face_top + FLOOR + 4.0) / 2.0) + 6.0)
	if squall == null or not squall.holds_camera(me):
		return null
	var lift := clampf((FLOOR - me.global_position.y) - 40.0, 0.0, 60.0) * 0.4
	return Vector2(ARENA_X + ARENA_W / 2.0, FLOOR - 78.0 - lift)


func sky(backdrop_mat: ShaderMaterial, rays_mat: ShaderMaterial, _p: float, view: Vector2) -> Color:
	var clock := Level.current.clock if Level.current else 0.0
	var flash := 0.0
	var dark := 0.0
	var sun := 0.0
	var rainbow := 0.0
	var rain := 1.0
	var wind := 0.0
	var flash_x := 160.0
	if squall:
		flash = squall.light()
		dark = squall.darkness()
		sun = squall.sun_amount()
		rainbow = squall.rainbow_amount()
		rain = squall.rain_amount()
		wind = squall.wind_at(clock) / OldSquall.GUST_PUSH
		flash_x = squall.flash_x - view.x
	# A far bolt now and then, down onto the hills (cosmetic, every screen alike).
	var beat := floori(clock / 5.3)
	var roll := fposmod(sin(beat * 91.7) * 4375.85, 1.0)
	_bolt = 1.0 if fmod(clock, 5.3) < 0.12 and roll > 0.45 and sun < 0.3 else 0.0
	if _bolt > 0.0:
		_bolt_x = 30.0 + roll * 260.0
		flash = maxf(flash, 0.35)
	var sun_pos := Vector2(252.0, 30.0)
	grade_mix = sun
	backdrop_mat.set_shader_parameter("clock", clock)
	backdrop_mat.set_shader_parameter("flash", roundf(flash * 4.0) / 4.0)
	backdrop_mat.set_shader_parameter("flash_x", flash_x)
	backdrop_mat.set_shader_parameter("bolt", _bolt)
	backdrop_mat.set_shader_parameter("bolt_x", _bolt_x)
	backdrop_mat.set_shader_parameter("dark", dark)
	backdrop_mat.set_shader_parameter("sun", sun)
	backdrop_mat.set_shader_parameter("rainbow", rainbow)
	backdrop_mat.set_shader_parameter("rain", rain)
	backdrop_mat.set_shader_parameter("wind", wind)
	backdrop_mat.set_shader_parameter("sun_pos", sun_pos)
	backdrop_mat.set_shader_parameter("cabin_tex", _cabin_tex)
	backdrop_mat.set_shader_parameter("lamp", 0.85 + 0.15 * sin(clock * 7.0) * sin(clock * 3.1))
	# Shafts of sun pour down through the last of the cloud at the end.
	rays_mat.set_shader_parameter("sun", sun_pos)
	rays_mat.set_shader_parameter("ray_color", Vector3(1.0, 0.82, 0.52))
	rays_mat.set_shader_parameter("strength", 0.24 * smoothstep(0.15, 0.8, sun))
	var tint := STORM.lerp(TEMPEST, dark)
	tint = tint.lerp(FLASH, flash * (0.55 + 0.4 * dark))
	return tint.lerp(SUNBREAK, sun)


func make_ambient() -> Node2D:
	return SquallWeather.new(self)


## Home, far below: the lodge seen from the ridge, a lit window, a chimney.
static func bake_far_cabin() -> ImageTexture:
	var rows := [
		"...........cc..",
		"......RR...cc..",
		".....RRRR..cc..",
		"....RRRRRRRcc..",
		"...RRRRRRRRRRR.",
		"..RRRRRRRRRRRRR",
		"...WWWWWWWWWWW.",
		"...WWLLWWdWWWW.",
		"...WWLLWWdWWLW.",
		"..wwwwwwwwwwwww",
	]
	var pal := {
		"R": Color("8a5a40"), "c": Color("6b6460"), "W": Color("7a5034"),
		"w": Color("4a3020"), "L": Color("ffd76a"), "d": Color("3a2216"),
	}
	return Sprites.make(rows, pal)
