class_name LevelDream
extends LevelDef
## Level 5: Mushroom Trip. The starving crew ate the wrong mushrooms, and
## now they cross an endless purple night of floating islands where the
## platforms come and go in strict patterns locked to the beat. It looks
## like chaos and plays by firm rules: every platform is a pure function of
## the shared level clock, its outline shimmers half a beat before it turns
## solid, and it flickers for the half beat before it goes. The music is
## nudged onto the same clock, so the beat you hear is the beat you stand on.
##
## Each pattern is met first over safe ground and only then over the drop:
##   toggling pairs (A and B swap every beat), snakes (a lit stretch that
##   travels one link per beat: ride it), runs of three and four steps.
## Bounce mushrooms launch higher here, and falling shooting stars are
## there to be chopped for a boost. Moss floats overhead the whole way,
## enormous and asleep. At the end, everything fades to white.
##
## Controls are never touched: the trip is in the pictures and the sound
## (every sound echoes back on the beat while the dream lasts).

const BPM := 90.0
const BEAT := 60.0 / BPM
## Where the music's first beat sits on the level clock, and how far the
## music may wander from it before it is nudged back (playback position only
## updates once per audio mix, so it jitters by a few hundredths).
const MUSIC_OFFSET := 0.0
const MUSIC_SLACK := 0.08
## The last stretch, where everything fades to white (by the lumberjack's x).
const WHITE_FROM := 3570.0
const WHITE_TO := 3850.0

## Everything said in this level (Story specs). The crew lines pick a
## speaker who is actually here (see _moss_lines).
const LINES := {
	"moss_solo": [
		{"who": "barnaby", "text": "MOSS? SINCE WHEN ARE YOU THE SIZE OF THE MOON?"},
	],
	"moss_crew_ask": "IS THE CAT SUPPOSED TO BE THAT BIG?",
	"moss_crew_answer": {"who": "barnaby", "text": "THAT'S MOSS. AND NO. NO, HE IS NOT."},
	"white": [
		{"only": "solo", "who": "barnaby", "text": "EVERYTHING'S GOING ALL WHITE... AND SOFT..."},
		{"only": "crew", "who": "barnaby", "text": "STAY CLOSE, EVERYONE. IT'S ALL GOING WHITE..."},
	],
}

var _trails := {}
var _beat := -1
## Until the dream track exists the canopy theme stands in, at the wrong
## tempo; a soft woodblock then keeps the beat instead.
var _metronome := not ResourceLoader.exists(Audio.TRACKS["dream"]["path"])
var _moss_said := false
var _white_said := false
var _whiteout: DreamWhiteout


func _init() -> void:
	number = 5
	title = "MUSHROOM TRIP"
	subtitle = "ENDLESS PURPLE NIGHT"
	width = 3920
	top = -110.0
	bottom = 200.0
	death_y = 250.0
	start = Vector2(36, 120)
	music = "dream"
	grade = ["dream"]
	opening = "mushrooms"
	backdrop = preload("res://shaders/backdrops/dream.gdshader")
	rays = false
	forest = false
	foreground = "none"
	ambient = "none"
	layout = LAYOUT


const LAYOUT := [
	# 0. Waking up somewhere else. The first toggling pair, over safe ground:
	#    A and B swap every beat; hop from one to the other on the beat.
	["island", 0, 120, 300, 40],
	["lantern", 18, 120, true],
	["prop", 66, 120, "shroom", 1.3],
	["prop", 110, 120, "bulbs", 1.0],
	["sign", 152, 120, "{JUMP} ON THE BEAT"],
	["prop", 276, 120, "crystal", 0.7],
	["beat", 192, 96, 28, "#.", 0, 0],
	["beat", 236, 72, 28, "#.", 1, 2],

	# 1. The same pair, over and over, across the drop. One more, high above
	#    the last, keeps time with the first: a carving for the bold.
	["island", 282, 52, 170],
	["prop", 322, 52, "crystal", 1.0],
	["prop", 392, 52, "bulbs", 0.8],
	["lantern", 432, 52, false],
	["beat", 476, 60, 28, "#.", 0, 0],
	["beat", 524, 48, 28, "#.", 1, 2],
	["beat", 572, 60, 28, "#.", 0, 4],
	["beat", 620, 48, 28, "#.", 1, 5],
	["beat", 644, 8, 24, "#.", 0, 7],
	["carving", 656, -4, 0],
	["mango", 548, 24],
	["island", 668, 56, 200],
	["prop", 702, 56, "shroom", 1.0],
	["prop", 760, 56, "bulbs", 0.9],

	# 2. A snake: a lit stretch that travels one link per beat. Ride it.
	#    Safe ground below; a mushroom bounces you back up to try again.
	["sign", 806, 56, "RIDE THE WAVE"],
	["lantern", 852, 56, false],
	["beat", 874, 56, 40, "###......", 0, 0],
	["beat", 918, 56, 40, "###......", 1, 1],
	["beat", 962, 56, 40, "###......", 2, 2],
	["beat", 1006, 56, 40, "###......", 3, 3],
	["beat", 1050, 56, 40, "###......", 4, 4],
	["beat", 1094, 56, 40, "###......", 5, 5],
	["mango", 1010, 34],
	["shroom", 866, 114, 26, 18],
	["island", 850, 128, 330, 46],
	["prop", 962, 128, "crystal", 1.0],
	["prop", 1084, 128, "shroom", 1.4],
	["island", 1140, 56, 200],
	["prop", 1186, 56, "bulbs", 1.0],
	["prop", 1258, 56, "shroom", 0.8],

	# 3. A longer snake, stepping down over the drop.
	["lantern", 1300, 56, false],
	["beat", 1346, 56, 36, "###.......", 0, 0],
	["beat", 1386, 62, 36, "###.......", 1, 1],
	["beat", 1426, 68, 36, "###.......", 2, 2],
	["beat", 1466, 74, 36, "###.......", 3, 3],
	["beat", 1506, 80, 36, "###.......", 4, 4],
	["beat", 1546, 86, 36, "###.......", 5, 5],
	["beat", 1586, 92, 36, "###.......", 6, 6],
	["mango", 1430, 44],
	["mango", 1552, 64],

	# 4. Shooting stars: chop one in the air to fly the gap. A soft island
	#    below catches a miss (with a carving for the curious) and a
	#    mushroom bounces you back up into the stars.
	["island", 1630, 98, 180],
	["lantern", 1652, 98, false],
	["prop", 1716, 98, "crystal", 0.9],
	["sign", 1768, 98, "CHOP A FALLING STAR"],
	["stars", 1822, 20, 70, {"every": 0.5, "per_player": 2}],
	["mango", 1862, 50],
	["shroom", 1832, 146, 26, 18],
	["island", 1776, 160, 160, 30],
	["carving", 1920, 150, 1],
	["island", 1900, 96, 200],
	["lantern", 1922, 96, false],
	["prop", 1976, 96, "shroom", 1.1],

	# 5. A mushroom up to the heights, then stars over the drop.
	["shroom", 2056, 84, 26, 16],
	["island", 2114, 0, 170],
	["prop", 2160, 0, "bulbs", 1.0],
	["prop", 2242, 0, "crystal", 1.1],
	["mango", 2190, -24],
	["stars", 2296, -66, 70, {"every": 0.5, "per_player": 2}],
	["island", 2376, 12, 150],
	["lantern", 2396, 12, false],
	["prop", 2448, 12, "shroom", 0.9],

	# 6. Four steps, one per beat, climbing over safe ground. (Bounce high
	#    off the mushroom here, jumping as you land, for the last carving.)
	["shroom", 2600, 120, 26, 16],
	["carving", 2613, -62, 2],
	["island", 2500, 132, 360, 40],
	["prop", 2668, 132, "bulbs", 1.0],
	["sign", 2650, 132, "ONE STEP PER BEAT"],
	["beat", 2690, 110, 26, "#...", 0, 0],
	["beat", 2730, 88, 26, "#...", 1, 2],
	["beat", 2690, 66, 26, "#...", 2, 4],
	["beat", 2730, 44, 26, "#...", 3, 5],
	["prop", 2810, 132, "crystal", 1.2],
	["island", 2774, 28, 180],
	["lantern", 2794, 28, false],
	["prop", 2862, 28, "shroom", 1.0],
	["mango", 2752, 20],

	# 7. Three steps across the drop.
	["beat", 2980, 40, 26, "#..", 0, 0],
	["beat", 3028, 30, 26, "#..", 1, 2],
	["beat", 3076, 40, 26, "#..", 2, 4],
	["mango", 3028, 8],
	["island", 3124, 34, 130],
	["lantern", 3144, 34, false],
	["prop", 3190, 34, "bulbs", 0.9],

	# 8. All of it at once: ride a snake down, hop a pair, and walk on into
	#    the light.
	["beat", 3262, 40, 34, "###.....", 0, 0],
	["beat", 3300, 48, 34, "###.....", 1, 1],
	["beat", 3338, 56, 34, "###.....", 2, 2],
	["beat", 3376, 64, 34, "###.....", 3, 3],
	["beat", 3414, 72, 34, "###.....", 4, 4],
	["mango", 3340, 34],
	["beat", 3470, 70, 28, "#.", 0, 5],
	["beat", 3514, 60, 28, "#.", 1, 7],
	["island", 3558, 72, 362, 50],
	["lantern", 3580, 72, false],
	["prop", 3640, 72, "shroom", 1.5],
	["prop", 3700, 72, "crystal", 1.0],
	["prop", 3762, 72, "bulbs", 1.1],
	["prop", 3830, 72, "shroom", 1.0],
	["exit", 3880, 72],
]


func spawn(level: Level, kind: String, e: Array, at: Vector2) -> Node:
	match kind:
		"island":
			var island := DreamIsland.new(e[3], int(at.x) * 7 + int(at.y), e[4] if e.size() > 4 else -1)
			level.add_platform(island)
			return island
		"beat":
			var p := RhythmPlatform.new(e[3], e[4], e[5], BEAT, "dream", {"note": e[6] if e.size() > 6 else -1})
			level.add_platform(p)
			return p
		"stars":
			var d := StarDropper.new(e[3], e[4] if e.size() > 4 else {})
			d.level = level
			return d
		"shroom":
			var pad := DreamPad.new(e[3], e[4] if e.size() > 4 else 40)
			level.add_platform(pad)
			return pad
		"prop":
			return DreamProp.new(e[3], e[4] if e.size() > 4 else 1.0, int(at.x))
	return null


func build(level: Level) -> void:
	RhythmPlatform.ensure_sounds()
	if not Audio.has_sfx("beat_tick"):
		Audio.register("beat_tick", Audio._join([Audio._sweep("triangle", 0.06, 1180.0, 880.0, 0.3), Audio._noise(0.02, 0.08, 1, false)]))
	_whiteout = DreamWhiteout.new(WHITE_FROM, WHITE_TO)
	level.add_child(_whiteout)
	# Every falling star gets its twinkle and its tail.
	level.child_entered_tree.connect(func(node: Node) -> void:
		var f := node as Faller
		if f and f.kind == "star":
			f.ready.connect(func() -> void: f.add_child(ShootingStar.new()), CONNECT_ONE_SHOT))


## On every machine as the dream begins: the music starts on beat one of the
## shared clock and everyone arrives in a puff of glitter.
func begin(level: Level) -> float:
	Audio.play_music(music, 0.8, MUSIC_OFFSET)
	for j: Lumberjack in level.lumberjacks():
		Fx.sparkle(level, j.global_position + Vector2(0, -8))
		Fx.spores(level, j.global_position + Vector2(0, -2), ["e0c2ff", "c58cf0", "fff1cf", "9fe8ff"], 10)
	_ensure_trails(level)
	_dream_echo(level)
	return 0.4


func tick(level: Level, _delta: float) -> void:
	# The beat comes from the clock; the music is nudged onto it.
	Audio.keep_music_at(level.clock + MUSIC_OFFSET, MUSIC_SLACK)
	var b := floori(level.clock / BEAT)
	if b != _beat:
		_beat = b
		if _metronome:
			Audio.play("beat_tick", -9.0 if b % 4 == 0 else -15.0, 0.0)
	_ensure_trails(level)
	if Net.is_host() and DialogueBox.instance:
		if not _moss_said and level.clock > 2.0:
			_moss_said = true
			DialogueBox.instance.start("dream_moss", _moss_lines())
		if not _white_said:
			for j: Lumberjack in level.lumberjacks():
				if j.global_position.x > WHITE_FROM + 40.0:
					_white_said = true
					Audio.play("yawn", -6.0)
					DialogueBox.instance.start("dream_white", LINES["white"])
					break


## While the dream lasts, every sound echoes back on the beat (an eighth and
## a quarter later). The echo belongs to the level and goes with it.
func _dream_echo(level: Level) -> void:
	var bus := AudioServer.get_bus_index("SFX")
	if bus < 0:
		return
	var echo := AudioEffectDelay.new()
	echo.dry = 1.0
	echo.tap1_active = true
	echo.tap1_delay_ms = BEAT * 500.0
	echo.tap1_level_db = -11.0
	echo.tap1_pan = -0.35
	echo.tap2_active = true
	echo.tap2_delay_ms = BEAT * 1000.0
	echo.tap2_level_db = -17.0
	echo.tap2_pan = 0.35
	echo.feedback_active = false
	AudioServer.add_bus_effect(bus, echo)
	level.tree_exiting.connect(func() -> void:
		for i in AudioServer.get_bus_effect_count(bus):
			if AudioServer.get_bus_effect(bus, i) == echo:
				AudioServer.remove_bus_effect(bus, i)
				break)


## A sparkle trail for every lumberjack here, in their flannel colour.
func _ensure_trails(level: Level) -> void:
	for j: Lumberjack in level.lumberjacks():
		var id := j.get_instance_id()
		if not _trails.has(id) or not is_instance_valid(_trails[id]):
			var trail := DreamTrail.new(j)
			level.add_child(trail)
			trail.global_position = j.global_position
			_trails[id] = trail


## Solo, Barnaby asks; in a crew someone else asks (Pip if he's here) and
## Barnaby answers.
func _moss_lines() -> Array:
	var crew := Story.crew()
	if crew.size() <= 1:
		return LINES["moss_solo"]
	var asker: int = Crew.PIP if Crew.PIP in crew else crew.filter(func(j: int) -> bool: return j != Crew.BARNABY)[0]
	return [{"who": Crew.KEYS[asker], "text": LINES["moss_crew_ask"]}, LINES["moss_crew_answer"]]


func sky(backdrop_mat: ShaderMaterial, _rays_mat: ShaderMaterial, _p: float, view: Vector2) -> Color:
	var t := Level.current.clock if Level.current else 0.0
	backdrop_mat.set_shader_parameter("beat", t / BEAT)
	backdrop_mat.set_shader_parameter("moss_tex", DreamMoss.atlas())
	backdrop_mat.set_shader_parameter("moss_size", Vector2(DreamMoss.W, DreamMoss.H))
	backdrop_mat.set_shader_parameter("moss_frame", float(DreamMoss.frame_at(t)))
	backdrop_mat.set_shader_parameter("moss_pos", moss_at(view, t))
	backdrop_mat.set_shader_parameter("zz", t)
	var white := _whiteout.amount if _whiteout and is_instance_valid(_whiteout) else 0.0
	return Color(0.94, 0.9, 1.0).lerp(Color.WHITE, white)


## Where giant Moss floats on screen: drifting slowly across the sky as the
## crew travels, rising and settling with each slow breath.
static func moss_at(view: Vector2, t: float) -> Vector2:
	return Vector2(214.0 - view.x * 0.07 + sin(t * 0.045) * 20.0, 12.0 + sin(t * 0.37) * 3.0 - view.y * 0.02).round()


func make_ambient() -> Node2D:
	return DreamMotes.new()
