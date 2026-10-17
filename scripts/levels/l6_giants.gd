class_name LevelGiants
extends LevelDef
## Level 6: Giants' Village. The crew comes round from the mushrooms in a
## misty morning wood where the stumps are the size of houses. Further on
## there is a village of friendly giants, and Barnaby, admiring their
## stumps, says the wrong thing. Then the axes fly.
##
## A dodge-and-ride level. Spinning axes (red, tumbling) are to be dodged;
## riding axes (golden handle, rope) are moving platforms that thud into a
## trunk, hold for two seconds and are hauled back. It ramps up: single
## spinning throws from one side, riding axes over gaps, both sides at once,
## then a quick mix where you read the kind mid-jump. It ends in the chief's
## clearing (see GiantChief), which is not a fight after all, and pays off
## the carvings: one is traded, and the chief's whetstone sharpens every
## axe in the crew for the rest of the journey.

## The fight starts past here; the camera holds the clearing in one frame.
const ARENA_X := 4180.0
const ARENA_VIEW := Vector2(4360, 60)
const SCENE_VIEW := Vector2(4470, 72)

var stage: GiantsStage
var chief: GiantChief
var _folk: Array[GiantFolk] = []
var _throwers: Array[GiantThrower] = []


func _init() -> void:
	number = 6
	title = "GIANTS' VILLAGE"
	subtitle = "MISTY MORNING"
	width = 4700
	top = -110.0
	start = Vector2(40, 132)
	music = "giants"
	forest = false
	ledge_style = "jungle"
	backdrop = preload("res://shaders/backdrops/giants.gdshader")
	layout = LAYOUT


const LAYOUT := [
	# 0. Coming round in the hollow, at the foot of a stump the size of a hill.
	["bigstump", 110, 52, 172, {"axe": true, "solid": false, "hinge": 1, "haze": 0.3}],
	["bank", 0, 132, 236],
	["lantern", 18, 132, true],
	["stump", 262, 114, 62, {"hinge": 1}],
	["stump", 352, 96, 54, {"hinge": -1}],
	["mango", 379, 72],
	["bank", 434, 116, 136],
	["butterfly", 480, 92],

	# 1. The stump forest: up, along a fallen giant, and (for the bold) up a
	#    living one's branches to a carving.
	["stump", 598, 102, 72],
	["lantern", 614, 102, false],
	["giantlog", 698, 112, 210],
	["mango", 790, 90],
	["stump", 934, 94, 56],
	["bigtrunk", 1004, 300, 30],
	["branch", 990, 62, 34],
	["branch", 1028, 32, 34],
	["carving", 1050, 20, 0],
	["stump", 1016, 84, 60, {"hinge": 1}],

	# 2. The village: cottages, a boot left out to air, giants at their
	#    morning chores, and the chopping stump where Barnaby opens his mouth.
	["hut", 1040, 236, 0],
	["hut", 1500, 240, 1],
	["giant", 1150, 198, "ma", "mug"],
	["giant", 1400, 200, "gunnar", "axe"],
	["giant", 1640, 198, "old", "wave"],
	["bank", 1100, 112, 246],
	["lantern", 1116, 112, false],
	["boot", 1200, 112],
	["mango", 1271, 34],
	["stump", 1346, 92, 110, {"axe": true, "hinge": -1}],

	# 3. Spinning axes, one at a time, from the giants ahead. Jump the low
	#    ones; stay down under the high ones.
	["bank", 1480, 120, 240],
	["lantern", 1496, 120, false],
	["bank", 1752, 120, 190],
	["mango", 1846, 98],
	["bank", 1972, 120, 200],
	["bank", 2200, 120, 100],
	["throws", 1470, 2300, "first"],

	# 4. Riding axes over the gaps: drop onto the handle as it flies out from
	#    under the ledge, ride, and hop up before it is hauled back. The first
	#    gap has a floor; the second does not (and hides a carving mid-air).
	["bank", 2300, 120, 84],
	["lantern", 2316, 120, false],
	["bank", 2384, 164, 110],
	["stump", 2384, 144, 20],
	["stump", 2494, 96, 60, {"hinge": 1}],
	["carving", 2648, 70, 1],
	["stump", 2734, 76, 56, {"hinge": -1}],
	["throws", 2290, 2790, "gaps"],

	# 5. Both sides at once, then the rope: a riding axe from the right
	#    lodges below the stump; ride it back across when it is pulled home.
	["bank", 2790, 104, 430],
	["lantern", 2806, 104, false],
	["mango", 3000, 82],
	["stump", 3250, 88, 56, {"hinge": 1}],
	["bank", 3446, 104, 150],
	["lantern", 3462, 104, false],
	["throws", 2790, 3250, "both"],
	["throws", 3200, 3600, "ferry"],

	# 6. Everything at once: ride over the chasm into the old tree while
	#    spinning axes come the other way at rider height. A riding axe
	#    lodged high in the tree's far side reaches a carving.
	["bank", 3780, 120, 190],
	["bigtrunk", 3790, 120, 36],
	["carving", 3872, 56, 2],
	["lantern", 3950, 120, false],
	["bank", 3996, 100, 120],
	["mango", 4050, 78],
	["throws", 3440, 4116, "final"],

	# 7. The chief's clearing.
	["bank", 4116, 128, 214],
	["lantern", 4136, 128, false],
	["bigtrunk", 4196, 128, 28],
	["bank", 4430, 128, 270],
	["chief", 4470, 128],
	["exit", 4676, 128],
]

## Lanes: a spinning axe's "y" is its centre (low = jump it, high = stay
## down); a riding axe's "y" is the top of its handle.
const THROWS := {
	"first": {"zone": Vector2(1470, 2300), "armed": false, "start": 1.6, "throws": [
		{"kind": "spin", "y": 113, "from": 2330, "to": 1456, "stick": 0.6, "speed": 125, "wait": 3.0},
		{"kind": "spin", "y": 113, "from": 2330, "to": 1456, "stick": 0.6, "speed": 135, "wait": 2.8},
		{"kind": "spin", "y": 93, "from": 2330, "to": 1456, "stick": 0.6, "speed": 135, "wait": 2.8},
		{"kind": "spin", "y": 113, "from": 2330, "to": 1456, "stick": 0.6, "speed": 145, "wait": 2.4},
		{"kind": "spin", "y": 93, "from": 2330, "to": 1456, "stick": 0.6, "speed": 145, "wait": 2.6},
		{"kind": "spin", "y": 113, "from": 2330, "to": 1456, "stick": 0.6, "speed": 155, "wait": 2.2},
	]},
	"gaps": {"zone": Vector2(2290, 2790), "armed": false, "start": 0.6, "throws": [
		{"kind": "ride", "y": 124, "from": 2340, "to": 2494, "speed": 84, "back": 150, "wait": 2.6},
		{"kind": "ride", "y": 100, "from": 2510, "to": 2734, "speed": 84, "back": 150, "wait": 4.0},
	]},
	"both": {"zone": Vector2(2790, 3250), "armed": false, "start": 1.2, "throws": [
		{"kind": "spin", "y": 97, "from": 2800, "to": 3250, "stick": 0.6, "speed": 150, "wait": 2.6},
		{"kind": "spin", "y": 84, "from": 3440, "to": 2790, "stick": 0.6, "speed": 150, "wait": 2.4},
		{"kind": "spin", "y": 97, "from": 2800, "to": 3250, "stick": 0.6, "speed": 155, "wait": 0.0},
		{"kind": "spin", "y": 84, "from": 3440, "to": 2790, "stick": 0.6, "speed": 155, "wait": 2.8},
		{"kind": "spin", "y": 97, "from": 2800, "to": 3250, "stick": 0.6, "speed": 160, "wait": 0.7},
		{"kind": "spin", "y": 84, "from": 3440, "to": 2790, "stick": 0.6, "speed": 160, "wait": 2.6},
	]},
	"ferry": {"zone": Vector2(3200, 3600), "armed": false, "start": 0.4, "throws": [
		{"kind": "ride", "y": 102, "from": 3640, "to": 3306, "speed": 130, "back": 120, "home": 3530, "wait": 6.6},
	]},
	"final": {"zone": Vector2(3440, 4116), "armed": false, "start": 0.8, "throws": [
		{"kind": "ride", "y": 108, "from": 3500, "to": 3790, "speed": 92, "back": 170, "wait": 1.4},
		{"kind": "spin", "y": 100, "from": 3990, "to": 3420, "stick": 0.0, "speed": 170, "wait": 2.4},
		{"kind": "ride", "y": 82, "from": 4070, "to": 3826, "speed": 96, "back": 150, "wait": 2.0},
		{"kind": "spin", "y": 113, "from": 3990, "to": 3596, "stick": 0.6, "speed": 165, "wait": 2.4},
	]},
}

## The chief's three waves, all thrown from his hand over the chasm.
const WAVES := [
	[
		{"kind": "spin", "y": 121, "from": 4330, "to": 4040, "stick": 0.0, "speed": 135, "wait": 2.3},
		{"kind": "spin", "y": 101, "from": 4330, "to": 4040, "stick": 0.0, "speed": 135, "wait": 2.3},
		{"kind": "spin", "y": 121, "from": 4330, "to": 4040, "stick": 0.0, "speed": 145, "wait": 2.0},
		{"kind": "spin", "y": 121, "from": 4330, "to": 4040, "stick": 0.0, "speed": 145, "wait": 1.5},
		{"kind": "spin", "y": 101, "from": 4330, "to": 4040, "stick": 0.0, "speed": 150, "wait": 2.0},
		{"kind": "spin", "y": 121, "from": 4330, "to": 4040, "stick": 0.0, "speed": 155, "wait": 1.6},
	],
	[
		{"kind": "spin", "y": 121, "from": 4330, "to": 4040, "stick": 0.0, "speed": 170, "wait": 0.65},
		{"kind": "spin", "y": 101, "from": 4330, "to": 4040, "stick": 0.0, "speed": 170, "wait": 1.7},
		{"kind": "spin", "y": 101, "from": 4330, "to": 4040, "stick": 0.0, "speed": 175, "wait": 0.65},
		{"kind": "spin", "y": 121, "from": 4330, "to": 4040, "stick": 0.0, "speed": 175, "wait": 1.6},
		{"kind": "spin", "y": 121, "from": 4330, "to": 4040, "stick": 0.0, "speed": 180, "wait": 0.9},
		{"kind": "spin", "y": 121, "from": 4330, "to": 4040, "stick": 0.0, "speed": 180, "wait": 1.5},
		{"kind": "spin", "y": 101, "from": 4330, "to": 4040, "stick": 0.0, "speed": 180, "wait": 0.65},
		{"kind": "spin", "y": 121, "from": 4330, "to": 4040, "stick": 0.0, "speed": 180, "wait": 1.8},
	],
	[
		{"kind": "ride", "y": 112, "from": 4446, "to": 4224, "speed": 100, "back": 105, "home": 4450, "wait": 4.9},
		{"kind": "spin", "y": 104, "from": 4330, "to": 4040, "stick": 0.0, "speed": 150, "wait": 0.8},
		{"kind": "spin", "y": 121, "from": 4330, "to": 4040, "stick": 0.0, "speed": 150, "wait": 0.8},
	],
]


func spawn(level: Level, kind: String, e: Array, at: Vector2) -> Node:
	var n := level.entities.size() + number * 100
	match kind:
		"stump":
			var s := GiantStump.new(e[3], n, e[4] if e.size() > 4 else {})
			level.add_platform(s)
			return s
		"bank":
			var bank := GiantBank.new(e[3], n)
			level.add_platform(bank)
			return bank
		"bigstump":
			return GiantStump.new(e[3], n, e[4])
		"bigtrunk":
			return GiantTrunk.new(e[3], n)
		"giantlog":
			var lg := GiantLog.new(e[3], n)
			level.add_platform(lg)
			return lg
		"giant":
			var f := GiantFolk.new(e[3], e[4])
			_folk.append(f)
			return f
		"hut":
			return GiantHut.new(e[3])
		"boot":
			var b := GiantBoot.new()
			level.add_platform(b)
			return b
		"throws":
			var t := GiantThrower.new(THROWS[e[3]])
			t.level = level
			_throwers.append(t)
			return t
		"chief":
			chief = GiantChief.new({"arena": ARENA_X, "ledge": 4430.0, "waves": WAVES, "wheel": Vector2(4592, 106), "tunnel": 4630.0})
			chief.level = level
			return chief
	return null


func build(level: Level) -> void:
	register_sounds()
	# The giants take a while to paint: queue them all for the background
	# painter, in the order the crew will meet them.
	var keys: Array = []
	for f in _folk:
		keys.append("folk/%s/%s" % [f.style, f.pose])
	keys.append_array(["folk/gunnar/angry", "shadow/true", "shadow/false"])
	for f in _folk:
		keys.append("folk/%s/angry" % f.style)
	for p: String in GiantChief.POSES:
		keys.append("chief/" + p)
	GiantArt.prefetch.call_deferred(keys)
	stage = GiantsStage.new()
	stage.level = level
	stage.folk = _folk
	stage.throwers = _throwers
	stage.boot_x = 1180.0
	stage.insult_x = 1384.0
	level.register(stage, "stage")
	level.add_child(stage)
	level.add_child(GiantsMist.new(150.0))
	for child in level.get_children():
		if child is LevelExit and chief:
			chief.exit_node = child
			(child as LevelExit).monitoring = false


## The crew comes round one by one as the white of the dream thins away.
func begin(level: Level) -> float:
	var me := Lumberjack.local_player
	var crew := Net.crew()
	var all_up := 0.9 + crew.size() * 0.8 + 1.2
	if stage:
		stage.wake(all_up + 0.4)
	if me == null:
		return 0.0
	var order := maxi(crew.find(me.jack), 0)
	me.pose = "lie"
	var tw := me.create_tween()
	tw.tween_interval(0.9 + order * 0.8)
	tw.tween_callback(func() -> void:
		me.pose = "sit"
		Audio.play("yawn", -6.0))
	tw.tween_interval(0.55)
	tw.tween_callback(func() -> void:
		me.pose = "shake"
		Fx.burst(level, me.global_position + Vector2(0, -10), "dot", 8, 0.6, Fx.WATER, {"spread": 180.0, "speed": Vector2(15, 40), "gravity": Vector2(0, 240)}))
	tw.tween_interval(0.55)
	tw.tween_callback(func() -> void:
		me.pose = ""
		Fx.leaf_burst(level, me.global_position, 3))
	return all_up


func sky(backdrop_mat: ShaderMaterial, rays_mat: ShaderMaterial, p: float, view: Vector2) -> Color:
	var x := view.x + 160.0
	var sun := Vector2(64.0 + 26.0 * p, 22.0 - 6.0 * p).round()
	backdrop_mat.set_shader_parameter("sun", sun)
	backdrop_mat.set_shader_parameter("tod", p)
	# The chief's clearing opens the sky up (and softens the shafts with it).
	var clearing := smoothstep(3980.0, 4260.0, x)
	backdrop_mat.set_shader_parameter("village", smoothstep(760.0, 1080.0, x) * (1.0 - smoothstep(2000.0, 2500.0, x)))
	backdrop_mat.set_shader_parameter("clearing", clearing)
	rays_mat.set_shader_parameter("sun", sun)
	rays_mat.set_shader_parameter("ray_color", Vector3(1.0, 0.88, 0.64))
	rays_mat.set_shader_parameter("strength", lerpf(0.27, 0.33, p) * (1.0 - 0.45 * clearing))
	return Color(0.93, 0.95, 1.0).lerp(Color(1.0, 0.98, 0.94), p)


## The clearing is framed whole once you are in it; during the chief's
## scene the camera settles on him and the crew.
func camera_focus(_level: Level) -> Variant:
	if chief == null:
		return null
	if chief.phase == GiantChief.Phase.SCENE:
		return SCENE_VIEW
	var me := Lumberjack.local_player
	if chief.phase != GiantChief.Phase.DONE and me and me.global_position.x >= ARENA_X - 10.0:
		return ARENA_VIEW
	return null


func make_ambient() -> Node2D:
	return GiantsAir.new()


## The giants' sounds, made once with the game's little synth. Level 8's
## friendly giant throws with the same kit.
static func register_sounds() -> void:
	if Audio.has_sfx("axe_whirl"):
		return
	Audio.register("axe_whirl", Audio._join([Audio._sweep("triangle", 0.12, 190.0, 120.0, 0.3), Audio._noise(0.1, 0.12, 3, true)]))
	Audio.register("axe_throw", Audio._join([Audio._noise(0.35, 0.35, 2, true), Audio._sweep("triangle", 0.3, 300.0, 520.0, 0.18)]))
	Audio.register("axe_ride", Audio._join([Audio._noise(0.45, 0.28, 5, true), Audio._sweep("triangle", 0.4, 150.0, 210.0, 0.2)]))
	Audio.register("axe_thud", Audio._join([Audio._thump(0.28, 0.85), Audio._noise(0.14, 0.45, 6, false), Audio._sweep("square", 0.08, 140.0, 70.0, 0.2)]))
	Audio.register("rope", Audio._sweep("triangle", 0.25, 230.0, 160.0, 0.32, 24.0))
	Audio.register("giant_hm", Audio._join([Audio._sweep("square", 0.45, 84.0, 74.0, 0.18, 4.0), Audio._sweep("triangle", 0.45, 168.0, 148.0, 0.26, 4.0)]))
	Audio.register("giant_roar", Audio._join([Audio._sweep("square", 0.9, 70.0, 98.0, 0.22, 7.0), Audio._noise(0.9, 0.22, 10, true)]))
	var ho: Array = []
	for i in 5:
		var f := 160.0 - i * 9.0
		ho.append(Audio._delay(Audio._join([Audio._sweep("square", 0.2, f, f * 0.82, 0.24, 6.0), Audio._sweep("triangle", 0.2, f * 2.0, f * 1.64, 0.18)]), i * 0.26))
	Audio.register("giant_laugh", Audio._join(ho))
	Audio.register("grind", _grind_loop())


## A whetstone at work: a gritty hiss that swells as the wheel turns, with
## the odd metal squeal. Loops seamlessly.
static func _grind_loop() -> AudioStreamWAV:
	var sr := Audio.SR
	var n := sr
	var pcm := PackedFloat32Array()
	pcm.resize(n)
	var last := 0.0
	for i in n:
		var t := float(i) / sr
		var white := randf_range(-1.0, 1.0)
		var hiss := white - last
		last = white
		var turn := 0.55 + 0.45 * sin(TAU * 4.0 * t)
		var squeal := sin(TAU * (2100.0 + 300.0 * sin(TAU * 2.0 * t)) * t) * 0.08 * maxf(0.0, sin(TAU * 2.0 * t))
		pcm[i] = (hiss * 0.18 * turn + squeal) * 0.9
	var wav := Audio._to_wav(pcm)
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = n
	return wav
