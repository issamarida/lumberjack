class_name LevelGiants
extends LevelDef
## Level 6: Giants' Village. The crew comes round from the mushrooms in a
## misty morning wood where the stumps are the size of houses. Further on
## there is a village of friendly giants, and Barnaby, admiring their
## stumps, says the wrong thing. Then the spears fly.
##
## A strike-and-ride level (see ThrownSpear). Red-banded war spears hurt,
## but an airborne chop that meets one in the decisive frames of the swing
## sends it glancing away and launches you, like any chop-boost (a PERFECT
## launches a little higher). Golden riding spears on a rope are moving
## platforms that bite into a trunk, hold, and are hauled back. It ramps up
## gently: a long safe floor to learn the strike on (the high spears lift
## you to a mango), a chasm only a strike carries you over, riding spears
## over the gaps, war spears from both sides, then riding and striking at
## once. It ends in the chief's clearing (see GiantChief), where a strike
## off one of his own spears is a quicker way over to him than his ropes;
## it is not a fight after all, and pays off the carvings: one is traded,
## and his whetstone sharpens every axe in the crew for the rest of the
## journey.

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
	grade = ["mist"]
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

	# 3. War spears, gently. A long safe floor to learn the strike on: the
	#    low ones come at your chest (jump them, or strike them), the high
	#    ones fly over your hat and are there to be struck mid-jump (the boost
	#    reaches the mango). Then a chasm too wide to jump, with spears flying
	#    across it at jumping height: strike one in the air to fly over.
	["bank", 1480, 120, 400],
	["lantern", 1496, 120, false],
	["sign", 1544, 120, "{CHOP} STRIKE IN THE AIR"],
	["mango", 1660, 44],
	["lantern", 1800, 120, false],
	["sign", 1846, 120, "STRIKE TO FLY"],
	["bank", 1960, 120, 212],
	["bank", 2200, 120, 100],
	["throws", 1470, 1790, "lesson"],
	["throws", 1790, 2240, "chasm"],

	# 4. Riding spears over the gaps: drop onto the shaft as it flies out
	#    from under the ledge, ride, and hop up before it is hauled back. The
	#    first gap has a floor; the second does not (and hides a carving
	#    mid-air).
	["bank", 2300, 120, 84],
	["lantern", 2316, 120, false],
	["bank", 2384, 164, 110],
	["stump", 2384, 144, 20],
	["stump", 2494, 96, 72, {"hinge": 1}],
	["carving", 2648, 70, 1],
	["stump", 2734, 76, 56, {"hinge": -1}],
	["throws", 2290, 2790, "gaps"],

	# 5. War spears from both sides at once (the high ones lift a striker to
	#    a mango), then the rope: a riding spear from the right lodges below
	#    the stump; ride it back across when it is pulled home.
	["bank", 2790, 104, 430],
	["lantern", 2806, 104, false],
	["mango", 3000, 30],
	["stump", 3250, 88, 56, {"hinge": 1}],
	["bank", 3446, 104, 150],
	["lantern", 3462, 104, false],
	["throws", 2790, 3250, "both"],
	["throws", 3200, 3600, "ferry"],

	# 6. Riding and striking at once: ride over the chasm into the old tree
	#    while war spears come the other way at rider height (hop over them
	#    and land back on the shaft, or strike them and fly). A riding spear
	#    lodged high in the tree's far side reaches a carving.
	["bank", 3780, 120, 190],
	["bigtrunk", 3790, 120, 36],
	["carving", 3872, 56, 2],
	["lantern", 3950, 120, false],
	["bank", 3996, 100, 120],
	["mango", 4050, 78],
	["throws", 3440, 4116, "final"],

	# 7. The chief's clearing. His chasm is a little too wide to jump; his
	#    ropes are the slow way over, a strike off one of his own spears the
	#    quick one.
	["bank", 4116, 128, 214],
	["lantern", 4136, 128, false],
	["bigtrunk", 4196, 128, 28],
	["bank", 4416, 128, 284],
	["chief", 4470, 128],
	["exit", 4676, 128],
]

## A war spear's "y" is its shaft line where it leaves the hand ("y_to" where
## it is going): low lanes come at a standing lumberjack's chest (feet - 8),
## high lanes fly over his hat at the height of a jumper's chest. A riding
## spear's "y" is the top of its shaft (where you stand). Arcs are gentle
## (px of bow at the middle of the flight); see ThrownSpear for the rest.
## Every spear leaves the hand out of sight of anyone in its zone: off screen
## (with a run-up, "enter", when the lane is laid out from closer in) or
## inside a stump or bank it then comes out of. A "wait" below zero lets a
## throw with a long run-up leave before the one listed ahead of it.
const THROWS := {
	# The safe floor: slow, alternating low and high; the high ones fly on
	# past, the low ones thud into the chopping stump behind you.
	"lesson": {"zone": Vector2(1470, 1790), "armed": false, "start": 1.6, "throws": [
		{"kind": "war", "y": 112, "y_to": 114, "from": 2060, "to": 1456, "arc": 4, "stick": 1.2, "speed": 118, "wait": 3.0},
		{"kind": "war", "y": 74, "y_to": 78, "from": 2060, "to": 1420, "arc": 6, "stick": 0.0, "speed": 122, "wait": 2.8},
		{"kind": "war", "y": 112, "y_to": 114, "from": 2060, "to": 1456, "arc": 4, "stick": 1.2, "speed": 124, "wait": 2.6},
		{"kind": "war", "y": 74, "y_to": 78, "from": 2060, "to": 1420, "arc": 6, "stick": 0.0, "speed": 126, "wait": 2.6},
		{"kind": "war", "y": 74, "y_to": 78, "from": 2060, "to": 1420, "arc": 6, "stick": 0.0, "speed": 130, "wait": 2.4},
		{"kind": "war", "y": 112, "y_to": 114, "from": 2060, "to": 1456, "arc": 4, "stick": 1.2, "speed": 132, "wait": 2.6},
	]},
	# Across the chasm at jumping height, harmless to anyone standing.
	"chasm": {"zone": Vector2(1790, 2240), "armed": false, "start": 1.0, "throws": [
		{"kind": "war", "y": 76, "y_to": 84, "from": 2250, "to": 1700, "arc": 6, "stick": 0.0, "speed": 135, "enter": 240, "wait": 2.3},
		{"kind": "war", "y": 76, "y_to": 84, "from": 2250, "to": 1700, "arc": 6, "stick": 0.0, "speed": 140, "enter": 240, "wait": 2.5},
	]},
	"gaps": {"zone": Vector2(2290, 2790), "armed": false, "start": 0.6, "throws": [
		{"kind": "ride", "y": 128, "y_to": 124, "from": 2340, "to": 2494, "arc": 8, "speed": 84, "back": 150, "wait": 2.6},
		{"kind": "ride", "y": 104, "y_to": 100, "from": 2562, "to": 2734, "arc": 8, "speed": 84, "back": 150, "wait": 4.0},
	]},
	# The low ones come out of the stump at one end and bite into the stump
	# at the other; the high ones fly in over them.
	"both": {"zone": Vector2(2790, 3250), "armed": false, "start": 1.52, "throws": [
		{"kind": "war", "y": 96, "y_to": 97, "from": 2786, "to": 3250, "arc": 4, "stick": 1.2, "speed": 145, "wait": 2.28},
		{"kind": "war", "y": 56, "y_to": 62, "from": 3440, "to": 2740, "arc": 8, "stick": 0.0, "speed": 145, "enter": 120, "wait": 2.71},
		{"kind": "war", "y": 96, "y_to": 97, "from": 2786, "to": 3250, "arc": 4, "stick": 1.2, "speed": 150, "wait": 0.93},
		{"kind": "war", "y": 96, "y_to": 98, "from": 3254, "to": 2790, "arc": 4, "stick": 1.2, "speed": 150, "wait": 1.56},
		{"kind": "war", "y": 56, "y_to": 62, "from": 2740, "to": 3300, "arc": 8, "stick": 0.0, "speed": 155, "enter": 180, "wait": 2.0},
		{"kind": "war", "y": 96, "y_to": 98, "from": 3254, "to": 2790, "arc": 4, "stick": 1.2, "speed": 155, "wait": 1.72},
	]},
	# Thrown from behind the old tree; it lets you down on the bank and is
	# reeled back behind the tree.
	"ferry": {"zone": Vector2(3200, 3600), "armed": false, "start": 0.4, "throws": [
		{"kind": "ride", "y": 94, "y_to": 100, "from": 3640, "to": 3306, "arc": 6, "speed": 130, "back": 120, "home": 3530, "enter": Vector2(3900, 106), "wait": 8.6},
	]},
	# The war spear at riders comes in from the clearing (its run-up leaves
	# before the ride it meets); the one that bites into the bank's end comes
	# out of the far bank.
	"final": {"zone": Vector2(3440, 4116), "armed": false, "start": 2.2, "throws": [
		{"kind": "war", "y": 97, "y_to": 100, "from": 3990, "to": 3420, "arc": 4, "stick": 0.0, "speed": 160, "enter": Vector2(4380, 93), "wait": -1.4},
		{"kind": "ride", "y": 110, "y_to": 108, "from": 3516, "to": 3790, "arc": 8, "speed": 92, "back": 170, "wait": 3.8},
		{"kind": "ride", "y": 84, "y_to": 82, "from": 4070, "to": 3826, "arc": 6, "speed": 96, "back": 150, "enter": 330, "wait": 2.0},
		{"kind": "war", "y": 110, "y_to": 113, "from": 3998, "to": 3596, "arc": 6, "stick": 1.6, "speed": 155, "wait": 3.8},
	]},
}

## The chief's three waves: single war spears (low ones from his hand at the
## edge of his chasm, at your chest; high ones from his raised hand over it,
## over your hat), then quicker pairs, then riding spears into the old tree
## with war spears at rider height. A high one struck at the top of a jump
## off the chasm's edge carries you over to him. Each one leaves his own
## hand, so he works out "from" himself (GiantChief.from_hand); a riding
## spear comes back to his hand, lets its riders down on his ledge, and is
## reeled in behind him. War spears that miss thud into the face of the
## bank below the crew.
const WAVES := [
	[
		{"kind": "war", "y": 120, "y_to": 121, "to": 4116, "arc": 4, "stick": 0.8, "speed": 135, "wait": 2.3},
		{"kind": "war", "y": 66, "y_to": 104, "to": 4116, "arc": 6, "stick": 0.8, "speed": 135, "wait": 2.3},
		{"kind": "war", "y": 120, "y_to": 121, "to": 4116, "arc": 4, "stick": 0.8, "speed": 145, "wait": 2.0},
		{"kind": "war", "y": 120, "y_to": 121, "to": 4116, "arc": 4, "stick": 0.8, "speed": 145, "wait": 1.6},
		{"kind": "war", "y": 66, "y_to": 104, "to": 4116, "arc": 6, "stick": 0.8, "speed": 150, "wait": 2.0},
		{"kind": "war", "y": 120, "y_to": 121, "to": 4116, "arc": 4, "stick": 0.8, "speed": 155, "wait": 1.6},
	],
	[
		{"kind": "war", "y": 120, "y_to": 121, "to": 4116, "arc": 4, "stick": 0.8, "speed": 165, "wait": 0.7},
		{"kind": "war", "y": 66, "y_to": 104, "to": 4116, "arc": 6, "stick": 0.8, "speed": 165, "wait": 1.7},
		{"kind": "war", "y": 66, "y_to": 104, "to": 4116, "arc": 6, "stick": 0.8, "speed": 170, "wait": 0.7},
		{"kind": "war", "y": 120, "y_to": 121, "to": 4116, "arc": 4, "stick": 0.8, "speed": 170, "wait": 1.6},
		{"kind": "war", "y": 120, "y_to": 121, "to": 4116, "arc": 4, "stick": 0.8, "speed": 175, "wait": 0.9},
		{"kind": "war", "y": 120, "y_to": 121, "to": 4116, "arc": 4, "stick": 0.8, "speed": 175, "wait": 1.5},
		{"kind": "war", "y": 66, "y_to": 104, "to": 4116, "arc": 6, "stick": 0.8, "speed": 175, "wait": 0.7},
		{"kind": "war", "y": 120, "y_to": 121, "to": 4116, "arc": 4, "stick": 0.8, "speed": 175, "wait": 1.8},
	],
	[
		{"kind": "ride", "y": 112, "y_to": 112, "to": 4224, "arc": 6, "speed": 100, "back": 105, "wait": 4.9},
		{"kind": "war", "y": 88, "y_to": 106, "to": 4116, "arc": 4, "stick": 0.8, "speed": 150, "wait": 0.8},
		{"kind": "war", "y": 120, "y_to": 121, "to": 4116, "arc": 4, "stick": 0.8, "speed": 150, "wait": 0.8},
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
			chief = GiantChief.new({"arena": ARENA_X, "ledge": 4416.0, "waves": WAVES, "wheel": Vector2(4592, 106), "trail": 4630.0})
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
	var sun := Vector2(70.0 + 26.0 * p, 30.0 - 6.0 * p).round()
	backdrop_mat.set_shader_parameter("sun", sun)
	backdrop_mat.set_shader_parameter("tod", p)
	# The chief's clearing opens the sky up (and softens the shafts with it).
	var clearing := smoothstep(3980.0, 4260.0, x)
	backdrop_mat.set_shader_parameter("village", smoothstep(760.0, 1080.0, x) * (1.0 - smoothstep(2000.0, 2500.0, x)))
	backdrop_mat.set_shader_parameter("clearing", clearing)
	# The same sun shafts as the road home (as strong), in the giants' own
	# light: a deep honey gold through the morning mist, warming as it goes.
	rays_mat.set_shader_parameter("sun", sun)
	rays_mat.set_shader_parameter("ray_color", Vector3(1.0, 0.8, 0.5).lerp(Vector3(1.0, 0.74, 0.44), p))
	rays_mat.set_shader_parameter("strength", lerpf(0.48, 0.52, p) * (1.0 - 0.35 * clearing))
	# Mist everywhere: only the sun's own haze glows, and the shafts are let
	# show against the pale air.
	rays_mat.set_shader_parameter("glow", Vector2(0.72, 0.95))
	rays_mat.set_shader_parameter("wash", 0.35)
	rays_mat.set_shader_parameter("veil", 0.5)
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


## The giants' sounds, made once with the game's little synth (their spears
## bring their own: ThrownSpear.ensure_sounds). Level 8's friendly giant
## throws with the same kit.
static func register_sounds() -> void:
	ThrownSpear.ensure_sounds()
	if Audio.has_sfx("giant_hm"):
		return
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
