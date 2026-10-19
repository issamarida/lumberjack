class_name LevelPlains
extends LevelDef
## Level 1: Grassy Plains. A gentle tutorial over the original ridge path,
## re-themed as open plains on a golden afternoon. It opens on the riverbank
## where the crew washed up, teaches the chop-boost over one shallow gap at
## the end, and closes as a black wall of storm cloud rolls in: the Old
## Squall, not done with them yet.
##
## The original route's lake-and-homestead stretch now ends Level 8.

## The last two screens grey over; the final one shows the storm front.
const STORM_FROM := 3080.0
const FRONT_FROM := 3380.0
## The crew notices the sky once the first of them is past here.
const FRONT_SAY := 3200.0

## Everything said in this level (Story specs, see story.gd), on the move.
const LINES := {
	# On their feet on the riverbank.
	"up": [
		{"who": "barnaby", "solo": "STILL IN ONE PIECE. NORTH, THEN. MOSS WILL BE WANTING HIS SUPPER.",
			"crew": "EVERYONE IN ONE PIECE? GOOD. NORTH, THEN. MOSS WILL BE WONDERING."},
		{"who": "pip", "text": "SO AM I. MOSTLY ABOUT BREAKFAST!", "else": "drop"},
	],
	# The sky blackens behind the last hills: the Squall is not done with them.
	"front": [
		{"who": "hilde", "solo": "SKY'S GONE BLACK OVER THE HILLS. THE SQUALL'S NOT DONE WITH ME YET.",
			"crew": "SKY'S GONE BLACK OVER THE HILLS. THE SQUALL'S NOT DONE WITH US YET.", "else": "barnaby"},
		{"who": "otto", "text": "EVEN THE GRASS IS LYING DOWN.", "else": "drop"},
		{"who": "pip", "text": "CAN WE OUTRUN A STORM? LET'S FIND OUT!", "else": "drop"},
	],
}

var _flash := 0.0
var _flashed := false
var _said := {}


func _init() -> void:
	number = 1
	title = "GRASSY PLAINS"
	subtitle = "GOLDEN AFTERNOON"
	width = 3760
	start = Vector2(36, 132)
	music = "canopy"
	grade = ["golden", "stormfront"]
	forest = false
	foreground = "ferns"
	ledge_style = "plains"
	layout = LAYOUT


const LAYOUT := [
	# 0. The riverbank: the wrecked raft, a carving half-buried in the mud.
	["ledge", 0, 132, 210],
	["wreck", 50, 132],
	["carving", 150, 127, 0],
	["lantern", 18, 132, true],
	["sign", 196, 132, "{JUMP} JUMP"],
	["tree", 120, 132, 1.0],
	["mango", 176, 108],
	["ledge", 238, 116, 92],
	["mango", 284, 96],
	["ledge", 358, 128, 84],
	["butterfly", 160, 100],

	# 1. First palm. Watch the shadow.
	["ledge", 466, 108, 130],
	["sign", 488, 108, "{CHOP} CHOP"],
	["palm", 548, 10],
	["mango", 590, 72],

	# 2. The big mushroom. Up top, a carving for a stack of lumberjacks (or a
	#    well-timed bounce).
	["mushroom", 622, 152, 30],
	["ledge", 676, 66, 110],
	["tree", 760, 66, 1.2],
	["branch", 642, 14, 30],
	["carving", 657, 4, 1],
	["mango", 730, 30],
	["butterfly", 720, 44],
	["ledge", 816, 92, 72],

	# 3. Lantern, palm, and a swinging log.
	["ledge", 918, 102, 140],
	["lantern", 936, 102, false],
	["palm", 1010, 4],
	["mover", 1090, 100, 44, 120, 0, 4.0],
	["mango", 1170, 76],
	["ledge", 1290, 108, 100],
	["tree", 1350, 108, 0.9],
	["butterfly", 1320, 80],

	# 4. Loose rubble: keep moving.
	["brittle", 1418, 96, 36],
	["brittle", 1484, 84, 36],
	["mango", 1470, 52],
	["ledge", 1550, 80, 110],
	["lantern", 1566, 80, false],

	# 5. Coconut grove.
	["ledge", 1690, 118, 270],
	["palm", 1740, 18],
	["palm", 1830, 20],
	["palm", 1920, 16],
	["mango", 1790, 98],
	["mango", 1880, 98],

	# 6. Up the stone steps; a carving at the top for the brave.
	["ledge", 1990, 98, 44],
	["ledge", 2056, 74, 44],
	["ledge", 2122, 50, 44],
	["ledge", 2188, 30, 130],
	["lantern", 2206, 30, false],
	["tree", 2290, 30, 1.1],
	["mango", 2290, 6],
	["carving", 2308, 22, 2],
	["butterfly", 2250, 10],

	# 7. Down the lift, past the last palm.
	["mover", 2350, 30, 44, 0, 100, 5.0],
	["ledge", 2430, 136, 90],
	["palm", 2480, 34],
	["brittle", 2552, 124, 36],
	["brittle", 2618, 112, 36],
	["ledge", 2684, 100, 90],
	["mango", 2730, 80],
	["mover", 2808, 100, 44, 110, 0, 4.0],
	["butterfly", 2720, 70],

	# 8. Chop in the air. A palm leans over a gap too wide to jump: chop a
	#    coconut mid-jump and the axe launches you across. Miss, and you drop
	#    into a shallow dip and climb back to try again.
	["ledge", 2990, 100, 112],
	["lantern", 3006, 100, false],
	["sign", 3060, 100, "CHOP IN THE AIR"],
	["ledge", 3102, 140, 86],
	["palm", 3138, 26, {"spread": 7.0, "hang": 1.3, "every": [1.0, 1.6], "lean": -1}],
	["ledge", 3188, 88, 150],
	["mango", 3260, 66],

	# 9. The sky greys; the wind gets up; there it is.
	["ledge", 3368, 96, 96],
	["ledge", 3492, 104, 268],
	["tree", 3560, 104, 1.0],
	["exit", 3700, 104],
]


func spawn(level: Level, kind: String, e: Array, at: Vector2) -> Node:
	match kind:
		"wreck":
			return Wreck.new()
		"tree":
			level.decor().add_lone_tree(at.x, at.y, int(at.x), e[3])
			return null
	return null


## The crew wakes on the bank one by one: lying in the mud, sitting up,
## shaking off the river, standing. Control begins when the last is up.
func begin(level: Level) -> float:
	var me := Lumberjack.local_player
	var crew := Net.crew()
	if me == null:
		return 0.0
	var order := maxi(crew.find(me.jack), 0)
	var t := 0.7 + order * 0.9
	me.pose = "lie"
	var tw := me.create_tween()
	tw.tween_interval(t)
	tw.tween_callback(func() -> void:
		me.pose = "sit"
		Audio.play("yawn", -6.0))
	tw.tween_interval(0.55)
	tw.tween_callback(func() -> void:
		me.pose = "shake"
		Fx.burst(level, me.global_position + Vector2(0, -10), "dot", 10, 0.6, Fx.WATER, {"spread": 180.0, "speed": Vector2(20, 50), "gravity": Vector2(0, 260)}))
	tw.tween_interval(0.6)
	tw.tween_callback(func() -> void:
		me.pose = ""
		Fx.leaf_burst(level, me.global_position, 3))
	var up := 0.7 + crew.size() * 0.9 + 1.2
	if Net.is_host():
		level.get_tree().create_timer(up + 0.3, false).timeout.connect(func() -> void:
			if is_instance_valid(level) and Level.current == level:
				_say("up"))
	return up


func sky(backdrop_mat: ShaderMaterial, rays_mat: ShaderMaterial, p: float, view: Vector2) -> Color:
	var x := view.x + 160.0
	var grey := smoothstep(STORM_FROM, width - 160.0, x)
	var tod := lerpf(0.02, 0.3, p)
	Daylight.apply(backdrop_mat, rays_mat, tod, 0.0, 1.0 - smoothstep(0.0, 0.09, p))
	backdrop_mat.set_shader_parameter("hills", 1.0)
	grade_mix = grey
	backdrop_mat.set_shader_parameter("storm", grey * 0.75)
	backdrop_mat.set_shader_parameter("front", smoothstep(FRONT_FROM, width - 140.0, x))
	backdrop_mat.set_shader_parameter("flash", roundf(_flash * 3.0) / 3.0)
	rays_mat.set_shader_parameter("strength", lerpf(0.15, 0.03, grey))
	return Daylight.tint_at(tod).lerp(Color(0.7, 0.72, 0.82), grey * 0.85).lerp(Color.WHITE, _flash * 0.6)


func tick(level: Level, delta: float) -> void:
	_flash = maxf(_flash - delta * 3.0, 0.0)
	var me := Lumberjack.local_player
	if me and not _flashed and me.global_position.x > width - 300.0:
		_flashed = true
		_flash = 1.0
		Audio.play("thunder", -2.0)
	if Net.is_host() and not _said.has("front"):
		for node in level.lumberjacks():
			var j := node as Lumberjack
			if j and not j.bubbled and j.global_position.x > FRONT_SAY:
				_say("front")
				break


## Host: says a conversation once (a line waits while another is showing).
func _say(key: String) -> void:
	if DialogueBox.instance == null or DialogueBox.instance.is_open():
		return
	_said[key] = true
	DialogueBox.instance.start("plains_" + key, LINES[key], {"pause": false})


func make_ambient() -> Node2D:
	return PlainsWeather.new(STORM_FROM, width)
