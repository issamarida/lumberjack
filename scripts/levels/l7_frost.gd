class_name LevelFrost
extends LevelDef
## Level 7: The First Frost Pass. Chief Halldor sends the crew north over
## the high pass behind the giants' village: the shortest way home, and shut
## from the first snow of winter until spring. They reach it at nightfall
## just as that first snow begins to fall, and climb through the night under
## the northern lights (the same lights Barnaby watches from his porch with
## Moss) and up the last mountain to the top. A few steps down the far side
## stands a lodge, and there the snow lets go: they ride the lodge's
## toboggan down the north face ahead of the avalanche and tumble out at the
## foot of Stormcrag as the first light comes.
##
## A deep blue night, chunky snow, a rippling green and violet aurora. The
## only warm colour on the mountain is fire: the campfires are the
## checkpoints (Campfire). Everything else is cold: blue-black slate under
## snow, ice, frosted bilberries for mangoes.
##
## What the pass teaches, a section at a time:
##   1. THE TREELINE    the first flakes, the last pines. A headwind on safe
##                      ground: snow streaks a second ahead of every gust,
##                      and holding chop plants the axe in the snow.
##   2. THE WIND GAP    tailwinds: gaps no jump clears without one (the first
##                      with a ledge to catch you), then winds from both
##                      sides in turn over a gap you must time.
##   3. THE KNIFE-EDGE  narrow pillars under a headwind: plant or go over.
##                      A carving on a drift only a tailwind reaches.
##   4. ICICLE GULLY    icicles to strike for chop-boosts: one for a berry on
##                      safe ground, then a gully that takes one well-timed
##                      boost (two to be comfortable).
##   5. THE DRIFTS      new snow heaped over the gorge, giving way under your
##                      boots (SnowDrift), and a headwind over them: here
##                      planting won't save you, timing will. The lights burn
##                      brightest. The last fire.
##   6. THE SUMMIT      a real mountain to walk up and over (FrostHill), a
##                      cairn on the top. Just down the far side, a lodge
##                      (MountainLodge); past its door the snowpack thumps
##                      and the great peak behind lets go. The lodge's
##                      toboggan waits at the brink: all aboard.
##   7. THE DESCENT     the toboggan runs the north face ahead of the
##                      avalanche (FrostRide): jump the boughs or chop them
##                      clear for the crew, snatch the berries hung over it.
##   8. THE FOOT        thrown into the snowbank, the powder blows over,
##                      first light, and Stormcrag ahead under its black cloud.
##
## Spacing follows Level.gd: a full jump rises ~44 px and carries ~68 px; a
## chop-boost rises ~29 px. A tailwind (FrostWind) of 80 px/s carries a jump
## ~120 px; a headwind of 70 px/s pushes a standing lumberjack 110 px or
## more in a gust. Every gust is announced by snow streaks a second ahead.
##
## Its own LAYOUT kinds (on top of LevelDef's):
##   ["rock", x, y, w]               slate under snow (solid; FrostRock)
##   ["drift", x, y, w]              new snow over a gap that gives way (SnowDrift)
##   ["campfire", x, y, lit]         the checkpoints (Campfire)
##   ["wind", x0, x1, {opts}]        a stretch the wind sweeps (FrostWind.add_zone)
##   ["pine", x, y, height]          ["overhang", x, y, w]  ["cairn", x, y]
##   ["post", x, y]                  ["slate", x, y, "TEXT"] scenery (FrostDecor)
##   ["hill", x, 0, [Vector2...]]    the mountain at the top (FrostHill; its
##                                   profile in section x, world y)
##   ["lodge", x, y]                 the lodge over the top (MountainLodge)
## The run down and the foot are built by build() from RAIL.

const TREELINE := [
	["rock", 0, 132, 232],
	["campfire", 46, 132, true],
	["pine", 14, 132, 56],
	["pine", 118, 132, 70],
	["pine", 196, 132, 44],
	["slate", 150, 132, "HIGH PASS  SHUT AT FIRST SNOW"],
	["mango", 220, 104],
	["rock", 264, 124, 64],
	["rock", 356, 116, 60],
	["mango", 344, 92],
	["rock", 446, 112, 314],
	["slate", 520, 112, "HOLD {CHOP} TO PLANT YOUR AXE"],
	["post", 610, 112],
	["wind", 470, 760, {"dirs": [-1], "push": 64, "period": 4.8, "blow": 1.7, "offset": 2.0}],
	["pine", 712, 112, 52],
]

const WIND_GAP := [
	["rock", 40, 112, 80],
	["post", 62, 112],
	["rock", 122, 146, 16],
	["rock", 142, 170, 78],
	["rock", 220, 108, 150],
	["mango", 172, 76],
	["wind", -60, 272, {"dirs": [1], "push": 80, "period": 4.2, "blow": 1.9, "offset": 0.5}],
	["campfire", 300, 108, false],
	["post", 346, 108],
	["rock", 470, 100, 210],
	["mango", 420, 68],
	["wind", 300, 560, {"dirs": [1], "push": 80, "period": 4.0, "blow": 1.9, "offset": 1.3}],
	["rock", 742, 96, 198],
	["post", 646, 100],
	["wind", 600, 900, {"dirs": [-1, 1], "push": 72, "period": 4.4, "blow": 1.8, "offset": 0.2}],
	["pine", 900, 96, 40],
]

const KNIFE_EDGE := [
	["rock", 40, 96, 30],
	["rock", 108, 90, 34],
	["rock", 180, 84, 30],
	["rock", 246, 80, 28],
	["rock", 312, 76, 34],
	["mango", 162, 60],
	["mango", 292, 52],
	["wind", 0, 362, {"dirs": [-1], "push": 70, "period": 4.0, "blow": 1.6, "offset": 0.8}],
	["rock", 380, 76, 140],
	["campfire", 420, 76, false],
	["post", 506, 76],
	["drift", 560, 34, 34],
	["carving", 577, 26, 0],
	["rock", 556, 96, 36],
	["rock", 640, 88, 260],
	["mango", 612, 68],
	["wind", 470, 700, {"dirs": [1], "push": 76, "period": 4.6, "blow": 1.9, "offset": 2.2}],
	["pine", 760, 88, 46],
	["cairn", 860, 88],
]

const ICICLES := [
	["rock", 40, 88, 220],
	["slate", 74, 88, "STRIKE THE ICE IN THE AIR"],
	["overhang", 130, 18, 92],
	["dropper", 130, 24, 92, "icicle", {"every": 1.1, "lanes": [18, 46, 74]}],
	["mango", 176, 22],
	["rock", 278, 70, 48],
	["rock", 346, 50, 44],
	["rock", 412, 30, 40],
	["rock", 472, 16, 130],
	["mango", 432, 6],
	["overhang", 612, -60, 100],
	["dropper", 612, -54, 100, "icicle", {"every": 0.7, "lanes": [14, 40, 66, 90], "per_player": 3}],
	["rock", 702, 16, 358],
	["campfire", 752, 16, false],
	["overhang", 864, -86, 80],
	["dropper", 864, -80, 80, "icicle", {"every": 0.8, "lanes": [12, 38, 64], "per_player": 2}],
	["drift", 924, -52, 40],
	["carving", 944, -60, 1],
	["cairn", 1020, 16],
]

const DRIFTS := [
	["rock", 40, 16, 60],
	["drift", 120, 14, 34],
	["drift", 176, 10, 34],
	["drift", 232, 8, 36],
	["mango", 194, -16],
	["rock", 290, 6, 40],
	["drift", 350, 4, 100],
	["drift", 380, -40, 30],
	["carving", 395, -48, 2],
	["rock", 470, 0, 60],
	["drift", 552, 0, 40],
	["drift", 612, -2, 40],
	["drift", 672, -4, 40],
	["mango", 640, -30],
	["wind", 530, 740, {"dirs": [-1], "push": 60, "period": 5.2, "blow": 1.4, "offset": 1.0}],
	["rock", 734, -4, 70],
	["campfire", 768, -4, false],
	["rock", 830, -4, 150],
]

## Up the last mountain: a long climb, a cairn on the top, a short way down
## the far side to the lodge on its shelf, the toboggan at the brink.
const SUMMIT := [
	["hill", 0, 0, [Vector2(0, -4), Vector2(30, -6), Vector2(70, -16), Vector2(110, -32),
		Vector2(150, -50), Vector2(190, -68), Vector2(222, -82), Vector2(244, -89), Vector2(268, -90),
		Vector2(286, -88), Vector2(306, -80), Vector2(326, -70), Vector2(340, -65), Vector2(470, -64)]],
	["mango", 150, -74],
	["cairn", 262, -90],
	["post", 288, -88],
	["lodge", 372, -64],
]
## The walking surface of the shelf the lodge stands on (the brink).
const SHELF_Y := -64.0
## Past this far into the summit (the lodge's door), the snow lets go.
const LODGE_DOOR := 384.0

## Each stretch's name, shown small at the top of the screen as you enter.
const CHAPTERS := {
	"gap": "THE WIND GAP", "edge": "THE KNIFE-EDGE", "icicles": "ICICLE GULLY",
	"drifts": "THE DRIFTS", "summit": "THE SUMMIT",
}

## [name, width, rows], west to east. The summit ends at the brink.
const SECTIONS := [
	["treeline", 760, TREELINE],
	["gap", 940, WIND_GAP],
	["edge", 900, KNIFE_EDGE],
	["icicles", 1060, ICICLES],
	["drifts", 980, DRIFTS],
	["summit", 470, SUMMIT],
]

## The run down the north face, from the toboggan at the brink (see
## FrostRail): one long snowfield, steep pitches and easier runs in turn,
## the snow always under the runners.
const RAIL := [
	["slope", 60, 10],
	["slope", 120, 40],
	["slope", 200, 90],
	["slope", 160, 48],
	["slope", 140, 30],
	["slope", 220, 96],
	["slope", 160, 40],
	["slope", 200, 92],
	["slope", 120, 26],
	["slope", 240, 104],
	["slope", 180, 54],
	["slope", 170, 40],
	["slope", 160, 52],
	["slope", 240, 22],
]
## Boughs across the way, at these distances along the rail: on the easier
## runs, where the snow ahead is in sight.
const BOUGHS := [640.0, 1060.0, 1400.0, 2000.0]
## Berries hung over the run (distance along the rail, height above it): a
## hop from the toboggan takes them.
const BERRIES := [[480.0, 32.0], [880.0, 36.0], [1600.0, 38.0], [1840.0, 34.0]]

## The world tint: moonlight on snow, a little brighter where the lights
## burn, and the cold pale light before dawn at the foot.
const NIGHT := Color(0.70, 0.76, 0.98)
const AURORA_TINT := Color(0.74, 0.88, 0.92)
const FIRST_LIGHT := Color(0.86, 0.9, 1.0)

# --- what the crew says (Story specs, on the move) ----------------------------------

const LINES := {
	"enter": [
		{"who": "barnaby", "solo": "THE HIGH PASS. OVER THE TOP AND DOWN THE OTHER SIDE, AND I'M HOME.",
			"crew": "THE HIGH PASS. OVER THE TOP AND DOWN THE OTHER SIDE, AND WE'RE HOME."},
		{"who": "pip", "text": "IS THAT... SNOW?", "else": "drop"},
		{"who": "hilde", "text": "FIRST OF THE WINTER. WHEN IT SETTLES, THE CHIEF SAID, THE PASS SHUTS.", "else": "barnaby"},
	],
	"gust": [
		{"who": "otto", "text": "SEE THE SNOW STREAKING? THAT'S A GUST ON ITS WAY. DIG IN.", "else": "barnaby"},
	],
	"tailwind": [
		{"who": "hilde", "solo": "WIND AT MY BACK. JUMP WITH IT, NOT AGAINST IT.", "crew": "WIND AT OUR BACKS! JUMP WITH IT!", "else": "barnaby"},
	],
	"lights": [
		{"who": "pip", "text": "LOOK UP! THE SKY'S ON FIRE! GREEN FIRE!", "else": "drop"},
		{"who": "barnaby", "text": "THE NORTHERN LIGHTS. EVERY FIRST FROST, MOSS AND I SIT ON THE PORCH AND WATCH THEM COME OUT."},
		{"only": "crew", "who": "otto", "text": "THEN HE'S WATCHING THEM NOW. WAITING ON YOU.", "else": "drop"},
		{"only": "solo", "who": "barnaby", "text": "HE'LL BE WATCHING THEM TONIGHT. FROM MY CHAIR, NO DOUBT."},
	],
	"ice": [
		{"who": "otto", "text": "ICICLES. STRIKE THEM AS THEY FALL, SAME AS THE GIANTS' SPEARS.", "else": "barnaby"},
	],
	"drifts": [
		{"who": "hilde", "text": "THAT'S NEW SNOW ON THOSE LEDGES. IT WON'T HOLD YOU FOR LONG.", "else": "barnaby"},
	],
	"fire": [
		{"who": "barnaby", "solo": "THE LAST FIRE BEFORE THE TOP. WARM HANDS, THEN ON.", "crew": "THE LAST FIRE BEFORE THE TOP. WARM HANDS, EVERYONE, THEN ON."},
	],
	"top": [
		{"who": "barnaby", "text": "THE TOP! AND A LODGE, JUST DOWN THE OTHER SIDE."},
	],
	"alarm": [
		{"who": "otto", "text": "...DID ANYONE ELSE FEEL THAT?", "else": "drop"},
		{"who": "hilde", "text": "AVALANCHE!", "else": "barnaby"},
		{"who": "barnaby", "solo": "THE TOBOGGAN BY THE DOOR! IT'S THE ONLY WAY DOWN NOW!", "crew": "THE TOBOGGAN BY THE DOOR! EVERYONE ON, QUICK!"},
	],
	"launch": [
		{"who": "pip", "text": "WHEEEEEEEE!", "else": "barnaby"},
		{"only": "solo", "who": "barnaby", "text": "HOLD ON, MOSS! I'M COMING DOWN THE QUICK WAY!"},
	],
	"safe": [
		{"who": "barnaby", "solo": "...STILL IN ONE PIECE. GOOD THING THE CHIEF SHARPENED THIS AXE.", "crew": "EVERYONE IN ONE PIECE?"},
		{"only": "crew", "who": "pip", "text": "AGAIN! AGAIN!", "else": "drop"},
		{"only": "crew", "who": "hilde", "text": "NEVER AGAIN.", "else": "drop"},
		{"who": "otto", "text": "AND THERE'S STORMCRAG. WITH THE SQUALL SAT ON TOP OF IT LIKE A HEN.", "else": "barnaby"},
	],
}
## Said once, when anyone in the crew gets this far into a section.
const SAY_AT := [
	["gust", "treeline", 440.0], ["tailwind", "gap", 40.0], ["lights", "edge", 360.0],
	["ice", "icicles", 60.0], ["drifts", "drifts", 60.0], ["fire", "drifts", 740.0],
	["top", "summit", 236.0],
]

## Section name -> Vector2(start x, end x), filled in when the layout is built.
var spans := {}
var wind: FrostWind
var ride: FrostRide
var snow: FrostSnow
var rail: FrostRail
var brink := Vector2.ZERO
## Void lines: [from x, y below which you are out], west to east.
var _voids: Array = []
var _hill: FrostHill
var _said := {}
var _flash := 0.0


func _init() -> void:
	number = 7
	title = "THE FIRST FROST PASS"
	subtitle = "FIRST SNOW"
	start = Vector2(80, 132)
	top = -200.0
	bottom = 260.0
	death_y = 800.0
	music = "frost"
	grade = ["frost", "first_light"]
	backdrop = preload("res://shaders/backdrops/frost.gdshader")
	forest = false
	foreground = "none"
	ambient = "none"
	mango_look = "frostberry"
	leash = 560.0
	layout = []
	var x := 0
	for section: Array in SECTIONS:
		spans[section[0]] = Vector2(x, x + int(section[1]))
		for row: Array in section[2]:
			var placed := row.duplicate(true)
			placed[1] = int(row[1]) + x
			if placed[0] == "wind":
				placed[2] = int(row[2]) + x
			layout.append(placed)
		x += int(section[1])
	brink = Vector2(x, SHELF_Y)
	rail = FrostRail.new(brink + Vector2(-28, 0), RAIL)
	var foot := rail.end()
	# The foot: a snowbank to tumble into, and the way on to Stormcrag.
	layout.append(["rock", int(foot.x) - 20, int(foot.y), 540])
	layout.append(["pine", int(foot.x) + 150, int(foot.y), 74])
	layout.append(["pine", int(foot.x) + 236, int(foot.y), 58])
	layout.append(["slate", int(foot.x) + 330, int(foot.y), "STORMCRAG"])
	layout.append(["exit", int(foot.x) + 440, int(foot.y)])
	width = int(foot.x) + 540
	_voids = [
		[0.0, 240.0],
		[spans["edge"].x, 210.0],
		[spans["icicles"].x, 196.0],
		[spans["drifts"].x, 120.0],
		[spans["summit"].x, 100.0],
	]


## Where crew member `i` starts: around the fire at the foot of the pass.
func start_offset(i: int) -> Vector2:
	return Vector2(i * 14 - 6, 0)


func spawn(level: Level, kind: String, e: Array, at: Vector2) -> Node:
	var s := int(at.x) * 7 + int(at.y)
	match kind:
		"rock":
			var rock := FrostRock.new(e[3], s + number * 100)
			level.add_platform(rock)
			return rock
		"drift":
			var drift := SnowDrift.new(e[3], s)
			level.add_platform(drift)
			return drift
		"campfire":
			var fire := Campfire.new(e[3])
			fire.lit.connect(func(f: Campfire) -> void: level.checkpoint_reached.emit(f.position))
			return fire
		"wind":
			_wind(level).add_zone(float(e[1]), float(e[2]), e[3] if e.size() > 3 else {})
			return null
		"pine", "overhang":
			return FrostDecor.new(kind, s, float(e[3]))
		"cairn", "post":
			return FrostDecor.new(kind, s)
		"slate":
			return FrostDecor.new("sign", s, 0.0, e[3])
		"hill":
			var hill := FrostHill.new(PackedVector2Array(e[3]), s)
			level.add_platform(hill)
			_hill = hill
			return hill
		"lodge":
			return MountainLodge.new()
	return null


func _wind(level: Level) -> FrostWind:
	if wind == null:
		wind = FrostWind.new()
		wind.name = "FrostWind"
		wind.level = level
		level.add_child(wind)
	return wind


func build(level: Level) -> void:
	FrostSounds.register_all()
	_wind(level)
	# The slope of the north face and the shoulder of the peak above the summit.
	var shoulder_from := brink + Vector2(-520, -250)
	var shoulder_to := brink + Vector2(-140, -4)
	var slope := FrostSlope.new(rail, shoulder_from, shoulder_to, brink.y + 30.0, rail.end().y + 120.0)
	level.add_child(slope)
	level.move_child(slope, 0)
	_dress_the_run(level)
	var sled := FrostSled.new()
	sled.rail = rail
	sled.level = level
	level.register(sled, "sled")
	level.add_child(sled)
	var avalanche := Avalanche.new()
	level.add_child(avalanche)
	ride = FrostRide.new()
	ride.name = "FrostRide"
	ride.level = level
	ride.rail = rail
	ride.sled = sled
	ride.avalanche = avalanche
	ride.slope = slope
	ride.brink = brink
	ride.hill = _hill
	ride.lodge_x = (spans["summit"] as Vector2).x + LODGE_DOOR
	var cx := brink.x - 330.0
	ride.cornice = Vector2(cx, slope.shoulder_top(cx))
	ride.fire_x = spans["drifts"].x + 768.0
	ride.stop_x = rail.end().x - 250.0
	ride.climb_bounds = Rect2(0, top, brink.x + 300.0, bottom - top)
	ride.ride_bounds = Rect2(0, top, width, rail.end().y + 70.0 - top)
	ride.lines = LINES
	level.register(ride, "ride")
	level.add_child(ride)
	level.bounds = ride.climb_bounds
	var names := FrostChapters.new()
	for key: String in CHAPTERS:
		names.chapters.append([(spans[key] as Vector2).x + 40.0, CHAPTERS[key]])
	level.add_child(names)


## Pines along the north face (behind the run, and a few dark ones in front),
## boughs across it, berries over the jumps.
func _dress_the_run(level: Level) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 707
	var x := rail.start().x + 120.0
	while x < rail.end().x + 200.0:
		var g := rail.ground_at(x)
		var tall := rng.randf_range(34.0, 64.0)
		var pine := FrostDecor.new("pine", int(x), tall)
		pine.position = Vector2(roundf(x), roundf(g) + 4.0)
		level.add_child(pine)
		x += rng.randf_range(36.0, 90.0)
	for i in BOUGHS.size():
		var b := Bough.new()
		b.level = level
		b.position = rail.point_at(BOUGHS[i]).round()
		level.register(b, "bough%d" % i)
		level.add_child(b)
	for berry: Array in BERRIES:
		var m := Mango.new()
		m.position = (rail.point_at(berry[0]) - Vector2(0, berry[1])).round()
		m.collected.connect(func(jack: int) -> void: level.mango_collected.emit(jack))
		level.mango_total += 1
		level.register(m, "berry%d" % int(berry[0]))
		level.add_child(m)


func begin(_level: Level) -> float:
	_said.clear()
	return 0.0


func tick(level: Level, delta: float) -> void:
	_flash = maxf(_flash - delta * 3.0, 0.0)
	# The squall's lightning, far off over Stormcrag (every screen alike).
	var beat := floori(level.clock / 4.1)
	var roll := fposmod(sin(beat * 77.3) * 4375.85, 1.0)
	if fmod(level.clock, 4.1) < delta and roll > 0.5:
		_flash = 1.0
	if snow:
		snow.heavy = clampf(0.25 + 0.75 * _climb(level), 0.0, 1.0)
	if not Net.is_host() or DialogueBox.instance == null:
		return
	if not _said.has("enter") and level.clock > 1.2:
		_say("enter")
	# Once the slope has gone, the pass's own lines are past.
	if ride and ride.stage != FrostRide.Stage.CLIMB:
		return
	for at: Array in SAY_AT:
		if not _said.has(at[0]) and _anyone_past((spans[at[1]] as Vector2).x + float(at[2]), level):
			_say(at[0])


## 0 at the foot of the pass, 1 at the summit.
func _climb(level: Level) -> float:
	var me := Lumberjack.local_player
	var x := me.global_position.x if me else 0.0
	return clampf(x / brink.x, 0.0, 1.0)


func _anyone_past(x: float, level: Level) -> bool:
	for node in level.lumberjacks():
		var j := node as Lumberjack
		if j and not j.bubbled and j.global_position.x > x:
			return true
	return false


func _say(key: String) -> void:
	# One conversation at a time: a line waits until the last one is done.
	if DialogueBox.instance.is_open():
		return
	_said[key] = true
	DialogueBox.instance.start("frost_" + key, LINES[key], {"pause": false})


## Out: into the gorge, or under the avalanche. On the run down, a tumble
## off the sled is FrostRide's to sort out (back on it, for a heart).
func is_out(pos: Vector2, _checkpoint: Vector2) -> bool:
	if ride and ride.caught(pos):
		return true
	if ride and ride.riding():
		return false
	if pos.x > brink.x:
		return pos.y > rail.ground_at(pos.x) + 60.0
	var line := 240.0
	for v: Array in _voids:
		if pos.x >= float(v[0]):
			line = v[1]
	return pos.y > line or pos.y > death_y


func camera_focus(_level: Level) -> Variant:
	return ride.camera_focus() if ride else null


func sky(backdrop_mat: ShaderMaterial, rays_mat: ShaderMaterial, p: float, view: Vector2) -> Color:
	var cx := view.x + 160.0
	var level := Level.current
	var clock := level.clock if level else 0.0
	# The lights grow as the crew climbs, burn brightest over the drifts, and
	# fade with the first light at the foot.
	var up := clampf(cx / maxf(brink.x, 1.0), 0.0, 1.0)
	var dawn := smoothstep(brink.x + 600.0, width - 200.0, cx)
	var lights := clampf(0.35 + 0.65 * smoothstep(0.25, 0.75, up), 0.0, 1.0) * (1.0 - 0.6 * dawn)
	var storm := smoothstep(brink.x - 800.0, width - 300.0, cx)
	backdrop_mat.set_shader_parameter("clock", clock)
	backdrop_mat.set_shader_parameter("dawn", dawn)
	backdrop_mat.set_shader_parameter("aurora", lights)
	backdrop_mat.set_shader_parameter("squall", storm)
	backdrop_mat.set_shader_parameter("trees", 1.0 - smoothstep(0.0, 0.45, up) * (1.0 - dawn))
	backdrop_mat.set_shader_parameter("snow", 0.3 + 0.7 * up)
	backdrop_mat.set_shader_parameter("flash", roundf(_flash * 3.0) / 3.0)
	grade_mix = dawn
	# No sun up here: only the faintest cold shafts at first light.
	rays_mat.set_shader_parameter("sun", Vector2(300, 110))
	rays_mat.set_shader_parameter("ray_color", Vector3(0.75, 0.86, 1.0))
	rays_mat.set_shader_parameter("strength", 0.12 * dawn)
	var shimmer := 0.5 + 0.5 * sin(clock * 0.7)
	var tint := NIGHT.lerp(AURORA_TINT, lights * 0.25 * shimmer)
	return tint.lerp(FIRST_LIGHT, dawn)


func make_ambient() -> Node2D:
	snow = FrostSnow.new()
	return snow
