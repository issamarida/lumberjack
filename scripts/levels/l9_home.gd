class_name LevelHome
extends LevelDef
## Level 9: Sunny Forest, and home. The final exam, in the same golden
## jungle the journey began in. The crew comes down the last of the path off
## Stormcrag (Level 8), the Squall rained out behind them, into a warm
## afternoon, and the day runs out as they travel: golden light, a
## blazing sunset among the coconut palms, violet dusk with fireflies by the
## lake, and the homestead at the end of the path.
##
## Every section remixes what the crew has learned on the way:
##   bounce off a mushroom (Levels 1, 5) into a chop chain off coconuts
##   hanging over the gap (Levels 2, 3, 7);
##   snapping logs (Levels 2, 4) over gaps that need a chop-boost to finish,
##   one of them reached from a swinging log (Level 1);
##   the sunset grove, coconuts raining down, rubble giving way (the original
##   ridge path);
##   sunlit leaves that come and go on the beat (Level 5's rhythm platforms):
##   a pair, a staircase that ends in a boost, a wave to ride;
##   and Gunnar, who first sent them down the moot range (Level 6), standing in
##   the trees and throwing riding spears over the widest chasm to see them
##   across.
## Lanterns come about once a screen, so the difficulty is in the doing, and
## everything a crossing needs is there for each lumberjack in the run.
## The last stretch is the original game's homestead, unchanged: the HOME
## sign, the lamp post, the mailbox, the garden and the lodge.
##
## The music builds with the day: the canopy theme from its quiet first bars,
## then (at the sunset grove) the finale's arrangement of the same tune, and
## from the giant's chasm on only its fullest half. Both loops are 76 BPM in
## F and the same length, and both are kept on the shared level clock, so the
## beat never jumps and the sunlit leaves land on the music's quarter notes.
##
## The route is built from SECTIONS, each laid out from its own x = 0 and
## placed end to end (like Level 7), so one can be tuned without the others.
##
## Level 9 LAYOUT kinds (on top of LevelDef's):
##   ["trailfoot", x, y]          the foot of the path down from Stormcrag
##   ["cocos", x, y, {opts}]       a palm leaning over a gap with coconuts for a
##                                 chop chain hanging at (x, y) (CoconutDropper
##                                 opts; "lean": -1/1)
##   ["leaf", x, y, w, pattern, phase, note]   a sunlit leaf on the beat
##                                 (RhythmPlatform, style "sun")
##   ["gunnar", x, y]              the friendly giant, origin at his feet
##   ["frontwood", x, 0, w]        a forest trunk standing in front of him
##   ["throws", x0, x1]            his riding spears over the chasm (THROWS)
##   ["bigtrunk", x, y, w]         the great tree his spears bite into

## One beat of the soundtrack (76 BPM): the leaves turn on its quarter notes.
const BPM := 76.0
const BEAT := 60.0 / BPM
const BAR := BEAT * 4.0
## Both loops are 32 bars in four 8-bar sections; their chord progressions.
const LOOP_BARS := 32
const CANOPY_FORM := ["A", "A", "B", "A"]
const FINALE_FORM := ["A", "B", "A", "B"]
## How far the music may wander from the clock before it is nudged back.
const MUSIC_SLACK := 0.06

# --- sections ---------------------------------------------------------------------

## 1. Down off the crag into the afternoon. A gentle start, and a mushroom
##    up to the ridge.
const MOUTH := [
	["trailfoot", 0, 112],
	["ledge", 0, 112, 232],
	["lantern", 100, 112, true],
	["mango", 168, 92],
	["butterfly", 150, 78],
	["ledge", 268, 100, 84],
	["mango", 310, 78],
	["ledge", 388, 88, 60],
	["mushroom", 456, 128, 32],
	["mango", 494, 52],
]

## 2. Bounce, then chop. Drop onto the mushroom, fly up, and chop the
##    coconuts hanging over the gap to carry you across. The first chain has
##    a soft landing underneath; the second, three coconuts long, does not.
##    A timed bounce on the second mushroom reaches a carving on a branch.
const CHAINS := [
	["ledge", 0, 56, 120],
	["lantern", 18, 56, false],
	["sign", 76, 56, "BOUNCE, THEN CHOP"],
	["mushroom", 126, 92, 34],
	["cocos", 200, -16, {"lean": -1}],
	["cocos", 248, -20, {"lean": 1}],
	["ledge", 166, 124, 118],
	["mango", 224, 8],
	["ledge", 290, 48, 110],
	["lantern", 306, 48, false],
	["mushroom", 406, 88, 34],
	["branch", 470, -46, 34],
	["carving", 487, -56, 0],
	["cocos", 490, -26, {"lean": -1}],
	["cocos", 540, -26, {"lean": 1}],
	["cocos", 590, -20, {"lean": -1}],
	["mango", 566, -46],
	["ledge", 630, 48, 90],
	["lantern", 650, 48, false],
	["butterfly", 670, 20],
]

## 3. Snapping logs. Each one holds for a moment, shakes, and goes: jump
##    from it, and finish the gap with a chop-boost off a coconut.
const SNAPS := [
	["snaplog", 44, 60, 36],
	["cocos", 136, 16, {"lean": 1}],
	["ledge", 166, 30, 74],
	["lantern", 182, 30, false],
	["snaplog", 280, 44, 32],
	["snaplog", 350, 56, 32],
	["cocos", 432, 20, {"lean": -1}],
	["ledge", 460, 30, 130],
	["lantern", 476, 30, false],
	["mango", 540, 8],
	["palm", 560, -60],
	["mover", 620, 34, 40, 96, 0, 4.0],
	["snaplog", 798, 52, 32],
	["cocos", 862, 8, {"lean": 1}],
	["cocos", 910, 2, {"lean": -1}],
	["ledge", 940, 30, 20],
]

## 4. The coconut grove at sunset: palms raining coconuts on a long ridge
##    (dodge them, or chop them), then loose rubble down the far side.
const GROVE := [
	["ledge", 0, 30, 90],
	["lantern", 22, 30, false],
	["ledge", 120, 70, 290],
	["palm", 180, -26],
	["palm", 268, -32],
	["palm", 356, -24],
	["mango", 224, 50],
	["mango", 312, 50],
	["brittle", 438, 80, 34],
	["brittle", 494, 90, 34],
]

## 5. Sunlit leaves on the beat. A pair over a soft landing first; then a
##    climbing staircase over the drop that ends in a coconut boost; then a
##    wave to ride down into the giant's wood. A bold leaf above the
##    staircase keeps a carving.
const LEAVES := [
	["ledge", 0, 96, 110],
	["lantern", 16, 96, false],
	["sign", 68, 96, "{JUMP} ON THE BEAT"],
	["leaf", 140, 84, 30, "#.", 0, 0],
	["leaf", 192, 72, 30, "#.", 1, 2],
	["ledge", 124, 130, 108],
	["ledge", 240, 60, 84],
	["lantern", 256, 60, false],
	["mango", 282, 40],
	["leaf", 352, 66, 28, "#.", 0, 3],
	["leaf", 396, 54, 28, "#.", 1, 4],
	["leaf", 440, 42, 28, "#.", 0, 5],
	["leaf", 478, 8, 24, "#.", 1, 7],
	["carving", 490, -4, 1],
	["cocos", 512, -4, {"lean": 1}],
	["ledge", 536, 20, 64],
	["lantern", 554, 20, false],
	["leaf", 620, 30, 34, "##....", 0, 7],
	["leaf", 658, 38, 34, "##....", 1, 6],
	["leaf", 696, 46, 34, "##....", 2, 5],
	["leaf", 734, 54, 34, "##....", 3, 4],
	["leaf", 772, 62, 34, "##....", 4, 2],
	["mango", 716, 22],
]

## 6. The widest chasm. Gunnar waits in the trees and throws riding spears
##    across to the great tree on the far side: drop onto the shaft as it
##    flies out from under the ledge, ride its gentle arc, and hop off before
##    he hauls it back. A coconut over the top of the arc lifts the bold to
##    a carving.
const GIANT := [
	["gunnar", 96, 196],
	["frontwood", 24, 0, 22],
	["ledge", 0, 92, 180],
	["lantern", 20, 92, false],
	["throws", 0, 470],
	["cocos", 298, 44, {"lean": 1}],
	["carving", 330, 22, 2],
	["ledge", 440, 104, 180],
	["bigtrunk", 470, 104, 42],
	["lantern", 540, 104, false],
	["mango", 590, 84],
]

## 7. Violet dusk by the lake: a swinging log over the shore, one last pair
##    of leaves, one last snapping log.
const DUSK := [
	["mover", 30, 100, 44, 96, 0, 4.4],
	["leaf", 206, 92, 30, "#.", 0, 4],
	["leaf", 252, 84, 30, "#.", 1, 5],
	["snaplog", 300, 92, 36],
	["mango", 270, 60],
	["butterfly", 200, 60],
]

## 8. Almost home: the original ridge path's last stretch (its bounce pad
##    is a red mushroom now, on the same footprint), then the cabin in its
##    clearing in the spruce woods as night comes on: dark spruces close
##    round it and further back in the haze, bushes and mossy rocks along
##    the grass, the windows' light spilling out toward you.
const HOME := [
	["ledge", 0, 96, 80],
	["lantern", 16, 96, false],
	["palm", 60, -2],
	["mushroom", 108, 150, 30],
	["mango", 132, 104],
	["ledge", 156, 74, 444],
	["sign", 168, 74, "HOME"],
	["homestead", 158, 74],
	["farpine", 236, 74, 120],
	["farpine", 300, 74, 136],
	["farpine", 372, 74, 128],
	["farpine", 438, 74, 140],
	["farpine", 506, 74, 118],
	["farpine", 566, 74, 132],
	["pine", 214, 74, 150],
	["pine", 256, 74, 178],
	["pine", 446, 74, 160],
	["pine", 492, 74, 196],
	["pine", 540, 74, 170],
	["pine", 584, 74, 184],
	["cabin", 330, 74],
	["clearing", 196, 74, 400],
	["butterfly", 260, 40],
]

## [name, width, rows, lift], west to east. Each section is laid out from its
## own x = 0 and moved down by `lift` px, so the path sits as low in the frame
## as the original ridge path did (the homestead keeps its original height).
const SECTIONS := [
	["mouth", 520, MOUTH, 20],
	["chains", 720, CHAINS, 30],
	["snaps", 960, SNAPS, 40],
	["grove", 520, GROVE, 20],
	["leaves", 840, LEAVES, 20],
	["giant", 620, GIANT, 10],
	["dusk", 380, DUSK, 0],
	["home", 600, HOME, 0],
]

## Gunnar's throws: riding spears from his hand, out from under the near
## ledge, over the chasm on a gentle arc and into the great tree; then hauled
## back on the rope. (Heights are the section's own, lifted with it.)
const THROWS := {"shadow": false, "start": 2.4, "lead": 1.0, "throws": [
	{"kind": "ride", "y": 96, "y_to": 96, "from": 168, "to": 470, "arc": 12, "speed": 84, "back": 140, "stick": 2.2, "wait": 4.6},
]}

# --- what is said (Story specs) ----------------------------------------------------

## The world tint deep in the woods round the cabin at nightfall.
const NIGHT_TINT := Color(0.58, 0.64, 0.95)

const GUNNAR := "GUNNAR"
const LINES := {
	# Out into their own woods, the Old Squall rained out behind them.
	"out": [
		{"only": "solo", "who": "barnaby", "text": "SUNSHINE! AND THESE ARE MY OWN WOODS. I'D KNOW THEM ANYWHERE."},
		{"only": "crew", "who": "barnaby", "text": "SUNSHINE! AND THESE ARE OUR OWN WOODS. HOME'S JUST THROUGH THEM."},
		{"who": "otto", "text": "THE WHOLE WOOD SMELLS OF RAIN AND RESIN.", "else": "drop"},
		{"who": "hilde", "text": "MIND THE COCONUTS. SOME THINGS NEVER CHANGE.", "else": "drop"},
	],
	"sunset": [
		{"who": "barnaby", "solo": "SUN'S GOING DOWN. BEST BE HOME BY DARK.", "crew": "SUN'S GOING DOWN. LET'S BE HOME BY DARK."},
		{"who": "otto", "text": "THE PALMS ARE THROWING THEIR SUPPER AT US.", "else": "drop"},
	],
	"gunnar": [
		{"npc": GUNNAR, "solo": "OI! LITTLE FELLA! UP HERE!", "crew": "OI! LITTLE FELLAS! UP HERE!"},
		{"who": "barnaby", "text": "GUNNAR? WHAT ARE YOU DOING THIS SIDE OF THE MOUNTAIN?"},
		{"npc": GUNNAR, "text": "CHIEF SENT ME ROUND THE LONG WAY. SAID THERE'S A GAP HERE NO LITTLE LEGS COULD JUMP."},
		{"npc": GUNNAR, "text": "SAW THE OLD SQUALL GO OUT LIKE A CANDLE FROM UP TOP. BETTER THAN ANY MOOT!"},
		{"npc": GUNNAR, "text": "ONE LAST ROPE, THEN. HOP ON, AND I'LL THROW YOU HOME!"},
		{"who": "pip", "text": "WE'RE RIDING A SPEAR. AGAIN!", "else": "drop"},
	],
	"across": [
		{"npc": GUNNAR, "text": "GO ON HOME, THEN! AND MIND THE RED ONES!"},
		{"who": "barnaby", "solo": "THANK YOU, GUNNAR! I'LL CARVE YOU SOMETHING!", "crew": "THANK YOU, GUNNAR! WE'LL CARVE YOU SOMETHING!"},
	],
	"lake": [
		{"who": "barnaby", "text": "THERE'S THE LAKE!"},
		{"who": "hilde", "text": "AND NOT A CLOUD OVER IT.", "else": "drop"},
		{"who": "pip", "text": "I CAN SEE THE CABIN LAMP FROM HERE!", "else": "drop"},
		{"who": "barnaby", "text": "AND THE NORTHERN LIGHTS ARE OUT OVER IT. THE SAME AS UP ON THE PASS."},
	],
	"home": [
		{"who": "barnaby", "text": "SMOKE FROM THE CHIMNEY. MOSS KEPT THE KETTLE ON."},
		{"only": "crew", "who": "hilde", "text": "LAST ONE IN DOES THE DISHES.", "else": "drop"},
	],
}
## Said once, when anyone in the crew gets this far into a section.
const SAY_AT := [["sunset", "grove", 150.0], ["gunnar", "giant", -40.0], ["across", "giant", 470.0], ["lake", "dusk", 30.0], ["home", "home", 190.0]]

## Section name -> Vector2(start x, end x), and how far it was moved down;
## filled in when the layout is built.
var spans := {}
var lifts := {}
var gunnar: GiantFolk
var _thrower: GiantThrower
var _said := {}
var _faces := false
## The music: 0 the canopy theme, 1 the finale, 2 the finale's fullest half.
var _music_stage := 0
## Seconds the music runs ahead of the clock (a whole number of bars).
var _music_shift := 0.0


func _init() -> void:
	number = 9
	title = "SUNNY FOREST"
	subtitle = "AFTERNOON TO DUSK"
	start = Vector2(12, 132)
	top = -110.0
	bottom = 200.0
	music = "canopy"
	grade = ["golden", "sunset", "dusk"]
	layout = []
	var x := 0
	for section: Array in SECTIONS:
		spans[section[0]] = Vector2(x, x + int(section[1]))
		lifts[section[0]] = int(section[3])
		for row: Array in section[2]:
			var placed := row.duplicate(true)
			placed[1] = int(row[1]) + x
			if placed[0] == "throws":
				placed[2] = int(row[2]) + x
			elif placed.size() > 2:
				placed[2] = int(row[2]) + int(section[3])
			layout.append(placed)
		x += int(section[1])
	width = x
	# The cabin's clearing: spruce and birch of its own, no jungle.
	forest_clear = [Vector2((spans["home"] as Vector2).x + 196.0, width + 60.0)]


## The crew come down off the rocks one behind another, a step apart.
func start_offset(i: int) -> Vector2:
	return Vector2(i * 11, 0)


func spawn(level: Level, kind: String, e: Array, at: Vector2) -> Node:
	var s := int(at.x) * 7 + int(at.y)
	match kind:
		"trailfoot":
			return TrailFoot.new(s)
		"cocos":
			var opts: Dictionary = e[3] if e.size() > 3 else {}
			var crown := at - Vector2(0, CoconutPalm.HANG_Y)
			var palm := CoconutPalm.new(s, {"lean": opts.get("lean", 0)})
			palm.level = level
			palm.position = crown
			level.add_child(palm)
			level.add_child(CoconutPalm.dropper_for(level, crown, opts))
			return palm
		"leaf":
			var leaf := RhythmPlatform.new(e[3], e[4], e[5], BEAT, "sun", {"note": e[6] if e.size() > 6 else -1})
			leaf.add_child(SunLeafGlow.new(leaf))
			level.add_platform(leaf)
			return leaf
		"gunnar":
			# Turned to face the chasm, so his throwing arm swings toward it.
			gunnar = GiantFolk.new("gunnar", "wave")
			gunnar.scale.x = -1
			return gunnar
		"frontwood":
			# A trunk standing between the giant and the path: he is in the trees.
			var wood := Decor.new()
			wood.z_index = -3
			level.add_child(wood)
			wood.add_trunk(at.x, e[3], s)
			return null
		"throws":
			var opts: Dictionary = THROWS.duplicate(true)
			opts["zone"] = Vector2(e[1], e[2])
			for t: Dictionary in opts["throws"]:
				for key: String in ["from", "to"]:
					t[key] = float(t[key]) + float(spans["giant"].x)
				for key: String in ["y", "y_to"]:
					if t.has(key):
						t[key] = float(t[key]) + float(lifts["giant"])
			_thrower = GiantThrower.new(opts)
			_thrower.level = level
			return _thrower
		"bigtrunk":
			return GiantTrunk.new(e[3], s)
		"pine", "farpine":
			level.decor().add_pine(at.x, at.y, s, e[3], kind == "farpine")
			return null
		"clearing":
			var front := ClearingFront.new()
			front.width = e[3]
			# The cabin's windows and door, from the clearing's left end.
			var door := float((spans["home"] as Vector2).x) + 330.0 - at.x
			front.lights = [door - 29.0, door, door + 29.0]
			return front
	return null


func build(level: Level) -> void:
	RhythmPlatform.ensure_sounds()
	# The riding spears' thuds, ropes and whooshes come from the giants' kit.
	LevelGiants.register_sounds()
	GiantArt.prefetch.call_deferred(["folk/gunnar/wave", "folk/gunnar/windupride", "folk/gunnar/idle"])
	if gunnar and _thrower:
		gunnar.throw_with(_thrower)


## The crew step down off the last rocks one after another into the sun.
## Control is theirs once the last is down; Barnaby says where they are.
func begin(level: Level) -> float:
	_said.clear()
	_music_stage = 0
	_music_shift = 0.0
	var me := Lumberjack.local_player
	var crew := Net.crew()
	var out := 0.6 + crew.size() * 0.45 + 0.9
	if Net.is_host():
		level.get_tree().create_timer(out + 0.3, false).timeout.connect(func() -> void:
			if is_instance_valid(level) and level.is_inside_tree() and Level.current == level:
				_say("out"))
	if me == null:
		return 0.0
	var order := maxi(crew.find(me.jack), 0)
	me.auto_walk_to = INF
	var tw := me.create_tween()
	tw.tween_interval(0.3 + order * 0.45)
	tw.tween_callback(func() -> void:
		if me.global_position.x < TrailFoot.FOOT:
			me.auto_walk_to = 72.0 + (crew.size() - 1 - order) * 14.0)
	tw.tween_interval(1.3)
	tw.tween_callback(func() -> void:
		if not is_inf(me.auto_walk_to):
			me.auto_walk_to = INF
			Fx.sparkle(level, me.global_position + Vector2(0, -16)))
	return out


func tick(level: Level, _delta: float) -> void:
	_keep_music(level)
	if not _faces and DialogueBox.instance and not GiantArt.peek("folk/gunnar/idle").is_empty():
		_faces = true
		DialogueBox.instance.add_faces({GUNNAR: GiantArt.portrait("gunnar")})
	if not Net.is_host() or DialogueBox.instance == null:
		return
	for at: Array in SAY_AT:
		if _said.has(at[0]):
			continue
		var x: float = (spans[at[1]] as Vector2).x + float(at[2])
		for node in level.lumberjacks():
			var j := node as Lumberjack
			if j and not j.bubbled and j.global_position.x > x:
				_say(at[0])
				break


func _say(key: String) -> void:
	# One conversation at a time: a line waits until the last one is done.
	if DialogueBox.instance == null or DialogueBox.instance.is_open():
		return
	_said[key] = true
	DialogueBox.instance.start("home_" + key, LINES[key], {"pause": false})


# --- the music builds with the day --------------------------------------------------

## Keeps the soundtrack on the shared clock and moves it along: the canopy
## theme until the sunset grove, then the finale (crossfaded at the same bar
## of the same chords), then from the giant's chasm only the finale's fullest
## half (its second 16 bars), looping on itself. Every change is a whole
## number of bars, so the beat under the leaves never moves.
func _keep_music(level: Level) -> void:
	var loop := LOOP_BARS * BAR
	var want := level.clock + _music_shift
	var me := Lumberjack.local_player
	var x := me.global_position.x if me else 0.0
	var bar := posmod(floori(want / BAR), LOOP_BARS)
	var section := bar / 8
	if _music_stage == 0 and x > (spans["grove"] as Vector2).x - 60.0:
		_music_stage = 1
		var target: int = FINALE_FORM.find(CANOPY_FORM[section])
		_music_shift += (target - section) * 8 * BAR
		Audio.play_music("finale", 2.4, fposmod(level.clock + _music_shift, loop))
		return
	if _music_stage == 1 and x > (spans["giant"] as Vector2).x - 120.0 and fposmod(want, BAR) < 0.1:
		_music_stage = 2
	if _music_stage == 2 and section < 2:
		_music_shift += 16 * BAR
	if Audio.track == "canopy" or Audio.track == "finale":
		Audio.keep_music_at(level.clock + _music_shift, MUSIC_SLACK)


# --- the day ----------------------------------------------------------------------

## The original journey's day: the hour follows the crew's progress
## (afternoon, sunset over the grove, dusk at the cabin), as in
## Daylight.journey. The jungle thins and the lake rises from just past
## Gunnar's chasm, so the whole dusk stretch is by the water. The shafts of
## light stay strong to the end.
func sky(backdrop_mat: ShaderMaterial, rays_mat: ShaderMaterial, p: float, view: Vector2) -> Color:
	var tod := Daylight.journey(p).x
	var cx := view.x + 160.0
	var shore := (spans["dusk"] as Vector2).x
	var canopy := 1.0 - 0.85 * smoothstep(shore - 200.0, shore + 220.0, cx)
	var lake := smoothstep(shore - 160.0, shore + 280.0, cx)
	Daylight.apply(backdrop_mat, rays_mat, tod, canopy, lake)
	# The same northern lights the crew saw from the pass, out over the lake
	# as night comes on.
	backdrop_mat.set_shader_parameter("aurora", 0.7 * smoothstep(0.86, 1.0, tod) * lake)
	grade_mix = tod
	rays_mat.set_shader_parameter("strength", lerpf(0.56, 0.42, smoothstep(0.55, 1.0, tod)))
	# Into the spruce woods round the cabin, night comes on: the last of the
	# dusk goes deep blue, and the windows are the warmest thing in sight.
	var cabin_x := (spans["home"] as Vector2).x + 330.0
	var night := smoothstep(cabin_x - 300.0, cabin_x - 80.0, cx)
	rays_mat.set_shader_parameter("strength", lerpf(lerpf(0.56, 0.42, smoothstep(0.55, 1.0, tod)), 0.1, night))
	backdrop_mat.set_shader_parameter("night", night)
	return Daylight.tint_at(tod).lerp(NIGHT_TINT, 0.6 * night)


func fireflies(p: float) -> float:
	return smoothstep(0.58, 0.86, p)


## The camera tilts up to the lodge over the same last stretch as the
## original path (from about 360 px before the cabin).
func camera_tilt(p: float) -> float:
	var cabin_x := (spans["home"] as Vector2).x + 330.0
	var cx := p * (width - 320.0) + 160.0
	return smoothstep(cabin_x - 362.0, cabin_x - 50.0, cx)
