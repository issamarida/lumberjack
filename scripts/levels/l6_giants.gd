class_name LevelGiants
extends LevelDef
## Level 6: Giants' Village. The crew comes round from the mushrooms in a
## misty morning wood where the stumps are the size of houses, to the far-off
## thump of something driving posts into the ground. It is Moot Day: every
## autumn the giants see the Old Squall off their mountain with spears, and
## this year it slipped past them, so the whole village is out on the
## throwing range practising for its return. Gunnar meets the crew at the
## chopping stump, the moot horn blows, and the only road north runs
## straight down the range (see GiantsLines).
##
## A strike-and-ride level (see ThrownSpear), and every spear on it leaves
## the fist of a giant you can see (RANGE, GiantFolk.from_hand), aimed at a
## straw Squall (SquallDummy) or the wood across a gap. Red-banded war spears
## hurt, but an airborne chop that meets one in the decisive frames of the
## swing sends it glancing away and launches you, like any chop-boost (a
## PERFECT launches a little higher). Golden rope-spears are thrown from
## the far side of a gap into the wood at the crew's feet: step on, and the
## giant hauls you over on the rope and reels it back in. It ramps up gently:
## a long safe floor to learn the strike on (the high spears lift you to a
## mango), a chasm only a strike carries you over, two ropes over the gaps,
## war spears from both ends of the long range, then a rope ride with war
## spears coming at the riders. It ends in the chief's clearing (see
## GiantChief): his custom is that nobody sits at his fire till they have
## crossed his throws; it pays off the carvings (one is traded), and his
## whetstone sharpens every axe in the crew for the rest of the journey.

## Each rope crossing is held in one frame while you are at it, so the giant
## at the other end of the rope is always in view: [from x, to x, centre].
const CROSSINGS := [
	[2330.0, 2522.0, Vector2(2482, 86)],
	[2522.0, 2760.0, Vector2(2688, 74)],
	[3236.0, 3452.0, Vector2(3424, 72)],
	[3530.0, 3792.0, Vector2(3728, 80)],
]
## The fight starts past here; the camera holds the clearing in one frame.
const ARENA_X := 4180.0
const ARENA_VIEW := Vector2(4360, 60)
const SCENE_VIEW := Vector2(4470, 72)

var stage: GiantsStage
var chief: GiantChief
var _folk: Array[GiantFolk] = []
var _throwers: Array[GiantThrower] = []
## The giants on the range (RANGE), placed the first time a zone needs one.
var _range := {}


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

	# 3. The moot range opens. Tomas throws from the far end of a long safe
	#    floor at the straw Squall by the lantern: low ones at your chest
	#    (jump them, or strike them), high ones over your hat, there to be
	#    struck mid-jump (the boost reaches the mango). Then a chasm too wide
	#    to jump, his high ones flying across it: strike one to fly over.
	["bank", 1480, 120, 400],
	["lantern", 1496, 120, false],
	["dummy", 1512, 120, 1],
	["sign", 1544, 120, "{CHOP} STRIKE IN THE AIR"],
	["mango", 1660, 44],
	["lantern", 1800, 120, false],
	["sign", 1846, 120, "STRIKE TO FLY"],
	["bank", 1960, 120, 212],
	["bank", 2200, 120, 100],
	["throws", 1470, 1790, "lesson"],
	["throws", 1790, 2240, "chasm"],

	# 4. Rope-spears over the gaps. Sigrid, beyond the first gap, throws a
	#    golden spear into the bank at your feet: step onto the shaft, and
	#    she hauls you over to her stump. Bryn slings one over the second
	#    (no floor under that one, and a carving over the rope for the bold).
	["bank", 2300, 120, 84],
	["lantern", 2316, 120, false],
	["bank", 2384, 164, 110],
	["stump", 2384, 144, 20],
	["stump", 2494, 120, 82, {"hinge": 1}],
	["carving", 2648, 84, 1],
	["stump", 2734, 104, 56, {"hinge": -1}],
	["throws", 2290, 2790, "gaps"],

	# 5. The long range: war spears from both ends at once, Bryn's from the
	#    left and Ulf's from the right, each at the other's straw Squall (the
	#    high ones lift a striker to a mango). Then Astrid hauls the crew
	#    over the next gap.
	["bank", 2790, 104, 516],
	["lantern", 2806, 104, false],
	["dummy", 2826, 104, 1],
	["dummy", 3288, 104, -1],
	["mango", 3000, 30],
	["bank", 3446, 104, 150],
	["lantern", 3462, 104, false],
	["throws", 2790, 3300, "both"],
	["throws", 3200, 3600, "ferry"],

	# 6. Riding and striking at once: Ivar slings a rope-spear into the bank
	#    and hauls the crew across the last gap, while Hakon throws low over
	#    the riders' heads from the far side (hop it and land back on the
	#    shaft, or strike it and fly). A carving hangs over the rope.
	["bank", 3780, 120, 190],
	["bigtrunk", 3790, 120, 36],
	["carving", 3730, 62, 2],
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

## The giants on the moot range, each standing in the hollow behind the path
## (origin at the foot of the painting, deep in the mist): [style, x, y].
## Every spear on the range leaves one of their fists ("by": its index), so
## nothing comes out of the ground: see GiantFolk.from_hand().
const RANGE := [
	["young", 2010, 181],    # 0 Tomas: the first floor and the chasm
	["sigrid", 2638, 197],   # 1 Sigrid: the first rope
	["bryn", 2816, 165],     # 2 Bryn: the second rope, then the long range from the left
	["ulf", 3400, 165],      # 3 Ulf: the long range from the right
	["astrid", 3600, 200],   # 4 Astrid: the rope over to the last stretch
	["ivar", 3866, 182],     # 5 Ivar: the last rope, slung underarm
	["hakon", 4090, 165],    # 6 Hakon: low over the riders' heads
]

## Each zone's throws, from the giants' own hands. A spec is a ThrownSpear
## spec plus "by" (the giant), "high" (a war spear thrown overhead, over a
## lumberjack's hat; otherwise from the hip, at his chest), "sling" (a
## rope-spear slung underarm, flat; otherwise thrown overhead) and "wait".
## "to" is where it bites (a straw Squall, a stump's face, the bank at the
## crew's feet); "from" is worked out from the giant's fist. A rope-spear
## bites in level with the crew's footing, holds for `stick` seconds while
## they step on, and is hauled back to `home` (over the giant's side) at
## `back` px/s, where it lets them down, then reeled into his fist.
const THROWS := {
	# The safe floor: slow, alternating low and high, all into the straw
	# Squall by the lantern behind you.
	"lesson": {"zone": Vector2(1470, 1790), "start": 1.6, "throws": [
		{"by": 0, "kind": "war", "to": Vector2(1515, 112), "arc": 4, "stick": 1.2, "speed": 118, "wait": 3.0},
		{"by": 0, "kind": "war", "high": true, "to": Vector2(1515, 86), "arc": 6, "stick": 1.0, "speed": 122, "wait": 2.8},
		{"by": 0, "kind": "war", "to": Vector2(1515, 112), "arc": 4, "stick": 1.2, "speed": 124, "wait": 2.6},
		{"by": 0, "kind": "war", "high": true, "to": Vector2(1515, 86), "arc": 6, "stick": 1.0, "speed": 126, "wait": 2.6},
		{"by": 0, "kind": "war", "high": true, "to": Vector2(1515, 86), "arc": 6, "stick": 1.0, "speed": 130, "wait": 2.4},
		{"by": 0, "kind": "war", "to": Vector2(1515, 112), "arc": 4, "stick": 1.2, "speed": 132, "wait": 2.6},
	]},
	# Over the chasm at jumping height, harmless to anyone standing; they fly
	# on over the floor and away.
	"chasm": {"zone": Vector2(1790, 2240), "start": 1.0, "throws": [
		{"by": 0, "kind": "war", "high": true, "to": Vector2(1700, 104), "arc": 2, "stick": 0.0, "speed": 135, "wait": 2.3},
		{"by": 0, "kind": "war", "high": true, "to": Vector2(1700, 104), "arc": 2, "stick": 0.0, "speed": 140, "wait": 2.5},
	]},
	# Two ropes, one after the other.
	"gaps": {"zone": Vector2(2290, 2790), "start": 0.6, "throws": [
		{"by": 1, "kind": "ride", "to": Vector2(2389, 126), "arc": 4, "speed": 170, "stick": 2.4, "back": 80, "home": 2498, "wait": 4.0},
		{"by": 2, "kind": "ride", "sling": true, "to": Vector2(2581, 126), "arc": 4, "speed": 150, "stick": 2.4, "back": 80, "home": 2744, "wait": 4.0},
	]},
	# Low ones at your chest from either end, high ones over your hat, each
	# into the straw Squall at the other end.
	"both": {"zone": Vector2(2790, 3300), "start": 1.5, "throws": [
		{"by": 2, "kind": "war", "to": Vector2(3285, 97), "arc": 4, "stick": 1.2, "speed": 145, "wait": 2.3},
		{"by": 3, "kind": "war", "high": true, "to": Vector2(2829, 80), "arc": 6, "stick": 1.0, "speed": 145, "wait": 2.7},
		{"by": 2, "kind": "war", "to": Vector2(3285, 97), "arc": 4, "stick": 1.2, "speed": 150, "wait": 0.9},
		{"by": 3, "kind": "war", "to": Vector2(2829, 97), "arc": 4, "stick": 1.2, "speed": 150, "wait": 1.6},
		{"by": 2, "kind": "war", "high": true, "to": Vector2(3285, 80), "arc": 6, "stick": 1.0, "speed": 155, "wait": 2.0},
		{"by": 3, "kind": "war", "to": Vector2(2829, 97), "arc": 4, "stick": 1.2, "speed": 155, "wait": 1.7},
	]},
	# Astrid's rope, from beyond the gap into the end of the long range.
	"ferry": {"zone": Vector2(3200, 3600), "start": 0.4, "throws": [
		{"by": 4, "kind": "ride", "to": Vector2(3311, 108), "arc": 4, "speed": 160, "stick": 2.6, "back": 80, "home": 3458, "wait": 7.4},
	]},
	# Ivar's rope over the last gap; Hakon's spear meets the riders over the
	# middle of it (over the heads of anyone standing on Ivar's bank, and on
	# across the bank you board from).
	"final": {"zone": Vector2(3440, 4116), "start": 1.2, "throws": [
		{"by": 5, "kind": "ride", "sling": true, "to": Vector2(3601, 108), "arc": 4, "speed": 130, "stick": 2.4, "back": 92, "home": 3790, "wait": 3.9},
		{"by": 6, "kind": "war", "to": Vector2(3601, 100), "arc": 4, "stick": 0.0, "speed": 165, "wait": 3.9},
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
			# Each spear leaves the fist of a giant standing in view: lay the
			# table out from their hands, and have them throw it.
			var opts: Dictionary = (THROWS[e[3]] as Dictionary).duplicate(true)
			opts["armed"] = false
			opts["shadow"] = false
			var table: Array = opts["throws"]
			var who: Array = []
			for spec: Dictionary in table:
				if not who.has(int(spec["by"])):
					who.append(int(spec["by"]))
			for i: int in who:
				table = _thrower_giant(level, i).from_hand(table, i)
			opts["throws"] = table
			var t := GiantThrower.new(opts)
			t.level = level
			for i: int in who:
				(_range[i] as GiantFolk).throw_with(t, i)
			_throwers.append(t)
			return t
		"dummy":
			return SquallDummy.new(n, e[3])
		"chief":
			chief = GiantChief.new({"arena": ARENA_X, "ledge": 4416.0, "waves": WAVES, "wheel": Vector2(4592, 106), "trail": 4630.0})
			chief.level = level
			return chief
	return null


## Range giant `i` (RANGE), placed in the level the first time it is needed.
func _thrower_giant(level: Level, i: int) -> GiantFolk:
	if not _range.has(i):
		var r: Array = RANGE[i]
		var g := GiantFolk.new(r[0], "idle")
		g.position = Vector2(r[1], r[2])
		level.add_child(g)
		_range[i] = g
		_folk.append(g)
	return _range[i]


func build(level: Level) -> void:
	register_sounds()
	# The giants take a while to paint: queue them all for the background
	# painter, in the order the crew will meet them.
	var keys: Array = []
	for f in _folk:
		keys.append("folk/%s/%s" % [f.style, f.pose])
	for p: String in GiantChief.POSES:
		keys.append("chief/" + p)
	GiantArt.prefetch.call_deferred(keys)
	stage = GiantsStage.new()
	stage.level = level
	stage.folk = _folk
	stage.throwers = _throwers
	stage.boot_x = 1180.0
	stage.moot_x = 1384.0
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


## Each rope crossing is framed whole while you are at it; so is the
## clearing once you are in it, and during the chief's scene the camera
## settles on him and the crew.
func camera_focus(_level: Level) -> Variant:
	var me := Lumberjack.local_player
	if me and not me.bubbled and stage and stage.open:
		for c: Array in CROSSINGS:
			if me.global_position.x >= c[0] and me.global_position.x < c[1] and me.global_position.y < 150.0:
				return c[2]
	if chief == null:
		return null
	if chief.phase == GiantChief.Phase.SCENE:
		return SCENE_VIEW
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
	# The moot horn: two long blasts on a ram's horn the size of a canoe,
	# rising a little as the breath gets behind them.
	var blast := func(at: float, dur: float) -> AudioStreamWAV:
		return Audio._delay(Audio._join([
			Audio._sweep("square", dur, 92.0, 104.0, 0.2, 5.0),
			Audio._sweep("triangle", dur, 184.0, 208.0, 0.26, 5.0),
			Audio._sweep("triangle", dur, 276.0, 312.0, 0.1, 5.0),
			Audio._noise(dur * 0.4, 0.05, 6, true)]), at)
	Audio.register("moot_horn", Audio._join([blast.call(0.0, 0.7), blast.call(0.85, 1.5)]))
	# A mallet the size of a barrel driving a target post in, far off: thud,
	# and its echo off the valley side.
	Audio.register("post_knock", Audio._join([Audio._thump(0.22, 0.7), Audio._delay(Audio._thump(0.2, 0.3), 0.42), Audio._delay(Audio._thump(0.22, 0.6), 0.75)]))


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
