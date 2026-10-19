class_name LevelVillage
extends LevelDef
## Level 3: Storm Village. A hub and a breather. The crew walks in through
## the south gate at dawn, out of the storm, and finds a village sitting
## glum under tarps: roofs torn open, puddles everywhere, the bridge gone and
## the north gate barred. Four villagers each ask for one thing, in any order:
##
##   0 MAUDE  her cat is up on the highest roof   (a climb on bounce mushrooms)
##   1 BRAM   three logs from across the mill pond (a safe chop-chain room)
##   2 FENN   three raft planks down the riverbank  (snapping driftwood)
##   3 NELL   ten lots of scattered food            (a hunt through the orchard)
##
## Talking to one sends the whole crew to that task's stage, which lives in
## this same level at its own spot with its own camera bounds (Level.move_crew).
## Every finished task mends a little more of the village and warms the
## grey morning towards sunshine (the sky follows the tasks done, not the
## camera). With all four done, the elder lifts the bar on the north gate.

const SQUARE := Rect2(0, -8, 1000, 180)

## Each task's stage: its camera bounds and where the crew arrives.
const STAGES := [
	{"bounds": Rect2(1200, -408, 320, 580), "arrive": Vector2(1226, 150)},
	{"bounds": Rect2(1700, 0, 1140, 180), "arrive": Vector2(1722, 124)},
	{"bounds": Rect2(3000, -40, 1000, 220), "arrive": Vector2(3022, 132)},
	{"bounds": Rect2(4200, -100, 1100, 280), "arrive": Vector2(4234, 112)},
]

## Where the crew stands when they come home to whoever asked.
const HOME_SPOTS := [Vector2(98, 148), Vector2(238, 148), Vector2(622, 148), Vector2(784, 148)]

## The mill pond: fall in over a gap and you climb out where that gap
## began. [from x, to x, back to].
const POND_GAPS := [
	[1800.0, 1996.0, Vector2(1784, 124)],
	[2066.0, 2316.0, Vector2(2050, 124)],
	[2396.0, 2700.0, Vector2(2380, 124)],
]
const RIVER := Rect2(3000, 160, 1000, 80)

## The elder walks from the south gate to the north gate after his welcome.
const ELDER_START := 128.0
const ELDER_GATE := 922.0
const ELDER_SPEED := 24.0
const NORTH_GATE := 952.0

var tasks: VillageTasks
var gate: VillageGate
## Camera bounds to switch to once this machine's lumberjack has arrived
## somewhere new (see VillageTasks._move); empty when settled.
var arriving := Rect2()
## Smoothed 0..1: how far the grey morning has warmed (tasks done / 4).
var warmth := 0.0
var _pan_until := -1.0
var _hud: VillageHud


func _init() -> void:
	number = 3
	title = "STORM VILLAGE"
	subtitle = "GREY MORNING"
	width = 5300
	top = -400.0
	bottom = 180.0
	death_y = 236.0
	start = Vector2(18, 148)
	music = "village"
	grade = ["grey", "mended"]
	leash = 0.0
	forest = false
	ledge_style = "plains"
	foreground = "none"
	ambient = "none"
	backdrop = preload("res://shaders/backdrops/village.gdshader")
	layout = LAYOUT


const LAYOUT := [
	["tasks"],

	# === The village square ===================================================
	# In through the broken south gate, past the cottages, across the brook
	# and up to the barred north gate.
	["ground", 0, 148, 704, "cobble"],
	["ground", 704, 160, 56, "bed"],
	["ground", 760, 148, 240, "cobble"],
	["brook", 704, 155, 56],
	["southgate", 34, 148],
	["cottage", 64, 148, 0],
	["cottage", 206, 148, 1],
	["cottage", 548, 148, 2],
	["cottage", 776, 148, 3],
	["puddle", 196, 148, 14],
	["puddle", 372, 148, 22],
	["puddle", 512, 148, 12],
	["puddle", 920, 148, 16],
	["well", 456, 148],
	["board", 404, 148],
	["bunting", 0, 0],
	["bridge", 700, 148, 64],
	["gate", NORTH_GATE, 148],
	["villager", 162, 148, "MAUDE", 0],
	["villager", 310, 148, "BRAM", 1],
	["villager", 688, 148, "FENN", 2],
	["villager", 848, 148, "NELL", 3],
	["villager", ELDER_START, 148, "ELDER", -1],

	# === Task 0: the old town's rooftops ======================================
	# A climb up broken roofs on mushrooms that sprang up in the rain. The cat
	# sits on the very top of the old bell tower.
	["ground", 1200, 150, 320, "alley"],
	["roof", 1290, -330, 60, 0],
	["roof", 1260, -240, 90, 1],
	["roof", 1210, -226, 46, 9],
	["roof", 1380, -200, 50, 2],
	["roof", 1450, -200, 40, 3],
	["roof", 1474, -94, 46, 4],
	["roof", 1300, -80, 100, 5],
	["roof", 1220, 14, 100, 6],
	["roof", 1360, 50, 100, 7],
	["roof", 1210, 110, 80, 8],
	["chimney", 1436, 38, 16],
	["balcony", 1430, -110, 40],
	["shroom", 1318, 138, 30, 12],
	["shroom", 1232, 2, 26, 12],
	["shroom", 1482, -104, 26, 10],
	["shroom", 1228, -236, 26, 10],
	["pickup", 1338, -330, 0, "cat"],

	# === Task 1: the mill pond ==============================================
	# Three gaps over cold water under a storm-split willow that keeps
	# dropping twigs: chains of three, four and five chops. A dunking just
	# puts you back on the near bank. A log waits after each gap.
	["ledge", 1700, 124, 100],
	["lantern", 1712, 124, true],
	["sign", 1770, 124, "3 CHOPS"],
	["willow", 1910, 150, 0],
	["twig", 1856, 92, 0.0],
	["twig", 1911, 92, 0.0],
	["twig", 1966, 92, 0.0],
	["ledge", 1996, 124, 70],
	["pickup", 2030, 124, 1, "log"],
	["sign", 2054, 124, "4 CHOPS"],
	["willow", 2200, 150, 1],
	["twig", 2122, 92, 4.0],
	["twig", 2177, 92, 4.0],
	["twig", 2232, 92, 4.0],
	["twig", 2287, 92, 4.0],
	["ledge", 2316, 124, 80],
	["pickup", 2340, 124, 1, "log"],
	["sign", 2384, 124, "5 CHOPS"],
	# Up in the split crown: a carving, two twigs straight up.
	["twig", 2334, 84, 4.0],
	["twig", 2352, 56, 4.0],
	["branch", 2342, 46, 52],
	["carving", 2382, 38, 0],
	["willow", 2562, 150, 2],
	["twig", 2452, 92, 8.0],
	["twig", 2507, 92, 8.0],
	["twig", 2562, 92, 8.0],
	["twig", 2617, 92, 8.0],
	["twig", 2672, 92, 8.0],
	["ledge", 2700, 124, 140],
	["pickup", 2738, 124, 1, "log"],
	["pond", 1800, 150, 900],
	["door", 2812, 124, 1],

	# === Task 2: down the riverbank =========================================
	# The swollen river, the bank broken into mud and rock, and the crew's
	# own raft planks fetched up along it. The driftwood bridging the gaps
	# cracks under your boots and snaps a moment later.
	["ledge", 3000, 132, 110],
	["lantern", 3014, 132, true],
	["sign", 3086, 132, "IT SNAPS!"],
	["snaplog", 3134, 128, 44],
	["ledge", 3204, 120, 74],
	["log", 3216, 92, 44],
	["pickup", 3238, 92, 2, "plank"],
	["snaplog", 3304, 116, 40],
	["snaplog", 3372, 106, 40],
	["ledge", 3440, 98, 92],
	["lantern", 3454, 98, false],
	["snaplog", 3562, 108, 40],
	["snaplog", 3630, 118, 40],
	["snaplog", 3698, 130, 40],
	["ledge", 3764, 138, 70],
	["pickup", 3812, 138, 2, "plank"],
	["snaplog", 3858, 116, 36],
	["log", 3868, 80, 40],
	["carving", 3890, 74, 1],
	["snaplog", 3914, 104, 22],
	["ledge", 3940, 94, 60],
	["lantern", 3946, 94, false],
	["pickup", 3966, 94, 2, "plank"],
	["river", 3000, 158, 1000],
	["door", 3988, 94, 2],

	# === Task 3: the flooded orchard ========================================
	# A wide, rambling place: apple trees, the burst storehouse with its loft
	# and roof, a cellar under it, the vegetable patch, the hen house and a
	# cottage window. Ten lots of food are scattered high and low, some
	# tucked out of sight.
	["ground", 4200, 112, 360, "grass"],
	["ground", 4560, 112, 160, "grass", 12],
	["ground", 4760, 112, 140, "grass", 12],
	["ground", 4960, 112, 340, "grass"],
	["ground", 4560, 168, 400, "cellar"],
	["cellar", 4560, 124, 400],
	["orchard", 4290, 112, 0],
	["orchard", 4420, 112, 1],
	["branch", 4262, 78, 54],
	["branch", 4296, 46, 46],
	["branch", 4394, 76, 54],
	["branch", 4430, 40, 54],
	["pickup", 4322, 46, 3, "apple"],
	["pickup", 4474, 40, 3, "honey"],
	["barn", 4560, 112],
	["crate", 4580, 92, 30, 20],
	["plank", 4572, 60, 140],
	["ridge", 4566, 20, 148],
	["pickup", 4688, 60, 3, "cheese"],
	["pickup", 4584, 60, 3, "loaf"],
	["cover", 4568, 32, 34, 28, "hay"],
	["crate", 4900, 150, 20, 18],
	["crate", 4920, 132, 40, 36],
	["pickup", 4650, 168, 3, "jam"],
	["carving", 4584, 162, 2],
	["cover", 4562, 132, 40, 36, "barrels"],
	["branch", 4734, -8, 50],
	["orchard", 4840, 112, 2],
	["branch", 4808, -30, 60],
	["pickup", 4852, -30, 3, "pear"],
	["garden", 4766, 112, 130],
	["pickup", 4800, 112, 3, "carrot"],
	["pickup", 4874, 112, 3, "turnip"],
	["cover", 4860, 90, 34, 22, "barrow"],
	["crate", 4982, 94, 18, 18],
	["henhouse", 5004, 112],
	["plank", 5004, 76, 56],
	["pickup", 5040, 76, 3, "eggs"],
	["house", 5112, 112],
	["crate", 5124, 94, 16, 18],
	["plank", 5150, 72, 28],
	["pickup", 5164, 72, 3, "pie"],
	["door", 4214, 112, 3],
]


# --- building -----------------------------------------------------------------

func spawn(level: Level, kind: String, e: Array, at: Vector2) -> Node:
	match kind:
		"tasks":
			tasks = VillageTasks.new()
			tasks.level = level
			return tasks
		"ground":
			var g := VillageGround.new(e[3], e[4], e[5] if e.size() > 5 else 0)
			level.add_platform(g)
			return g
		"brook":
			return VillageWater.new(e[3], 10, "brook")
		"pond":
			return VillageWater.new(e[3], 90, "pond")
		"river":
			return VillageWater.new(e[3], 90, "river")
		"cottage":
			return Cottage.new(e[3], tasks)
		"villager":
			return Villager.new(e[3], e[4], tasks)
		"board":
			return NoticeBoard.new(tasks)
		"gate":
			gate = VillageGate.new(tasks)
			gate.reached.connect(func() -> void: level.exit_reached.emit())
			return gate
		"bridge":
			return Footbridge.new(e[3], tasks)
		"roof":
			var roof := Rooftop.new(e[3], e[4])
			level.add_platform(roof)
			return roof
		"chimney":
			var c := VillageProp.solid("chimney", e[3], 12)
			level.add_platform(c)
			return c
		"balcony":
			var b := VillageProp.ledge("balcony", e[3])
			level.add_platform(b)
			return b
		"plank", "ridge":
			var p := VillageProp.ledge(kind, e[3])
			level.add_platform(p)
			return p
		"crate":
			var cr := VillageProp.solid("crate", e[3], e[4])
			level.add_platform(cr)
			return cr
		"shroom":
			var s := RoofShroom.new(e[3], e[4])
			level.add_platform(s)
			return s
		"twig":
			var t := TwigBranch.new(e[3])
			t.level = level
			return t
		"pickup":
			return TaskPickup.new(e[3], e[4], tasks)
		"door":
			return StageDoor.new(e[3], tasks)
		"willow":
			var willow := Willow.new(e[3])
			for row: Array in LAYOUT:
				if row[0] == "twig":
					willow.tips.append(Vector2(row[1], row[2]))
			return willow
		"cover":
			return VillageCover.new(Vector2(e[3], e[4]), e[5])
		"puddle":
			return Puddle.new(e[3], tasks)
		"southgate", "well", "bunting", "cellar", "orchard", "barn", "garden", "henhouse", "house":
			return VillageProp.decor(kind, e, tasks)
	return null


func build(level: Level) -> void:
	# The square and each stage are closed off from one another.
	for r: Rect2 in [SQUARE] + STAGES.map(func(s: Dictionary) -> Rect2: return s["bounds"]):
		_wall(level, r.position.x - 4.0)
		_wall(level, r.end.x + 4.0)
	level.bounds = SQUARE
	if DialogueBox.instance:
		DialogueBox.instance.add_faces(VillageArt.faces())
	_hud = VillageHud.new(self)
	level.add_child(_hud)
	tasks.changed.connect(func(_t: int, s: int) -> void:
		if s == VillageTasks.DONE:
			Audio.play("chime", -6.0))
	tasks.gate_opened.connect(func() -> void: _pan_until = level.clock + 3.2)


func _wall(level: Level, x: float) -> void:
	var body := StaticBody2D.new()
	body.collision_layer = 1
	var shape := RectangleShape2D.new()
	shape.size = Vector2(8, 1400)
	var col := CollisionShape2D.new()
	col.shape = shape
	body.add_child(col)
	body.position = Vector2(x, -300)
	level.add_child(body)


# --- the opening ----------------------------------------------------------------

## Dawn, out of the storm: the crew walks in through the broken south gate
## and the elder steps out to meet them.
func begin(level: Level) -> float:
	var me := Lumberjack.local_player
	if me == null:
		return 0.0
	var i := maxi(Net.crew().find(me.jack), 0)
	me.auto_walk_to = 70.0 + i * 14.0
	var tw := level.create_tween()
	tw.tween_interval(2.2)
	tw.tween_callback(func() -> void:
		if is_instance_valid(me):
			me.auto_walk_to = INF
			me.facing = 1)
	if Net.is_host():
		tw.tween_interval(0.2)
		tw.tween_callback(func() -> void:
			tasks._say("welcome", VillageLines.WELCOME))
	return 2.6


func tick(level: Level, delta: float) -> void:
	warmth = move_toward(warmth, tasks.warmth(), delta * 0.12)
	var me := Lumberjack.local_player
	# Arrived behind the curtain: now the camera may take the new bounds.
	if arriving.has_area() and me and arriving.grow(8.0).has_point(me.global_position):
		level.bounds = arriving
		arriving = Rect2()
		var cam := level.get_viewport().get_camera_2d()
		if cam:
			cam.limit_left = int(level.bounds.position.x)
			cam.limit_right = int(level.bounds.end.x)
			cam.limit_top = int(level.bounds.position.y)
			cam.limit_bottom = int(level.bounds.end.y)
			cam.reset_smoothing()
	# The mill pond: a dunking is no harm done, you climb out where the gap began.
	if me and not me.bubbled and me.global_position.y > 152.0:
		for gap: Array in POND_GAPS:
			if me.global_position.x > gap[0] and me.global_position.x < gap[1]:
				Fx.burst(level, Vector2(me.global_position.x, 150), "dot", 14, 0.6, Fx.WATER, {"spread": 40.0, "speed": Vector2(40, 90), "gravity": Vector2(0, 300)})
				Audio.play("splash", -2.0)
				me.respawn(gap[2], false)
				Fx.puff(level, (gap[2] as Vector2) + Vector2(0, -6), 6)
				break


func is_out(pos: Vector2, _checkpoint: Vector2) -> bool:
	return pos.y > death_y or RIVER.has_point(pos)


## The camera looks at the north gate while the elder lifts the bar.
func camera_focus(level: Level) -> Variant:
	if level.clock < _pan_until and gate:
		return Vector2(NORTH_GATE - 40.0, 100.0)
	return null


# --- light and weather ----------------------------------------------------------

## The sky follows the village, not the camera: grey drizzle at first,
## breaking cloud, then warm morning sun once all four favours are done.
func sky(backdrop_mat: ShaderMaterial, rays_mat: ShaderMaterial, _p: float, view: Vector2) -> Color:
	var w := warmth
	var sun := Vector2(244.0 - 20.0 * w, 58.0 - 22.0 * w).round()
	backdrop_mat.set_shader_parameter("sun", sun)
	backdrop_mat.set_shader_parameter("warmth", w)
	grade_mix = w
	backdrop_mat.set_shader_parameter("zone", float(zone_at(view.x + 160.0)))
	rays_mat.set_shader_parameter("sun", sun)
	var ray := Color(0.75, 0.78, 0.85).lerp(Color(1.0, 0.84, 0.52), w)
	rays_mat.set_shader_parameter("ray_color", Vector3(ray.r, ray.g, ray.b))
	rays_mat.set_shader_parameter("strength", lerpf(0.04, 0.3, smoothstep(0.15, 1.0, w)))
	return Color(0.78, 0.79, 0.86).lerp(Color(1.0, 0.98, 0.94), smoothstep(0.0, 1.0, w))


## 0 the square, 1 the rooftops, 2 the mill pond, 3 the riverbank, 4 the orchard.
static func zone_at(x: float) -> int:
	for i in STAGES.size():
		var b: Rect2 = STAGES[i]["bounds"]
		if x >= b.position.x - 100.0 and x <= b.end.x + 100.0:
			return i + 1
	return 0


func make_ambient() -> Node2D:
	return VillageWeather.new(self)
