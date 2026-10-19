class_name LevelCave
extends LevelDef
## Level 7: Crystal Cave. A memory level. Chief Halldor sends the crew
## through the old tunnel under the mountain, which comes out by their lake.
## Inside it is dark: each lumberjack's lantern shows their own boots and
## not much more. On every third beat of the music the great crystals flash
## and, for a moment, the way ahead is lit. Look, remember, jump in the dark.
##
## The cave speaks one language of light (see CaveLight): blue-white is the
## beat (the crystals gather themselves over one beat, in three steps, then
## flash on the next); amber is safe footing (lanterns, glow-worms on the lip
## of every solid rock, glow-moths, mangoes along the jumps); violet and green
## are bell crystals and the glass they grow, which never lasts; pale cracks
## and no glow-worms mean loose rock. Nothing in the dark can hurt you
## without warning: stalactites trickle grit and creak before they drop,
## bridges flicker before they break, and the rock shivers before thunder.
##
## Seven chapters, each a teach, practise, twist, combine with one landmark:
##   1. THE GIANTS' DOOR    morning at our backs; the first flashes, safe.
##   2. THE CRYSTAL STEPS   the great chandelier. Hops over a trench, then
##                          over the dark. Glow-worms keep the edges marked.
##   3. THE GALLERY         the tall crystal. Loose rock, a carving up on a
##                          shelf, the first stalactites to chop for a lift.
##   4. THE BELL HALL       a vast amethyst geode. Ring a bell, a glass bridge
##                          grows (over a trench, then a pit), a glass stair up
##                          the geode's tower (a carving on a step to the
##                          side), then a bridge that ends in the dark.
##   5. THE DEEP            the dead heart crystal. The big crystals are husks:
##                          chop the shards for light; glow-moths wake in the
##                          flash and show the way; a cracked roof.
##   6. THE UNDERGROUND LAKE  black water mirrors every flash. Stepping stones,
##                          a violet bridge to an island, a green bell (and a
##                          carving up a green step), moths and a last boost
##                          over the water. The rock starts to shiver.
##   7. THE MOUTH           thunder: each strike floods the tunnel with light
##                          and shakes stalactites loose. It opens onto
##                          Stormcrag under a storm-dark sky.
##
## Darkness is a mode of the scene's one tint: sky() returns a near-black
## world tint, and every light is a hard-banded PointLight2D (see CaveLight).
## Lanterns, crystals, bells, moths, thunder and the backdrop all follow the
## shared level clock, and the music is held on it too.
##
## The route is built from SECTIONS, each laid out from its own x = 0 and
## placed end to end, so a chapter can be swapped or tuned without touching
## the others. Each starts one jump (~40 px) past x = 0 and ends with footing
## that runs to its right edge.
##
## Fair in the dark: hops of about 40 px with at most 16-18 px of climb,
## rocks at least ~32 px wide (a full running jump lands 20-30 px past the
## edge), every rock within reach of a light (a crystal's flash, a shard, a
## bell, a bridge, the moths, the lightning), one-way shelves (and the
## carvings on them) never in the arc of a main-path hop, and a gap of 84 px
## only where stalactites drop over it (one chop-boost), with a mango at the
## top of the boost to show the line. A trench or catch pillar is never more
## than 38 px below the rock on either side of it: rock columns run all the
## way down, so anything deeper is a well you cannot climb out of.
##
## Cave LAYOUT kinds (on top of LevelDef's):
##   ["rock", x, y, w]              a slate column rising out of the dark (solid)
##   ["shelf", x, y, w]             a one-way rock shelf hanging from the roof
##   ["crumble", x, y, w]           cracked slate that drops away (BrittleBranch)
##   ["crystal", x, y, size, {opts}] a great crystal on a column that flashes
##                                   (size 1..3; opts: "offset" shifts its beat
##                                   by part of a period, "hang" from the roof)
##   ["husk", x, y, size, {opts}]   a great crystal gone dark (same opts)
##   ["shard", x, y]                a small crystal to chop for a flash (on
##                                   the ground at x, y)
##   ["bell", x, y, tone, {opts}]   a bell crystal on the ground at x, y ("violet"
##                                   or "green"; opts "hang")
##   ["bridge", x, y, w, tone, {opts}]  glass its bells grow (opts "hold" s)
##   ["moths", x, y, [[dx, dy], ...]]   glow-moths dozing at x, y, and the
##                                   perches they lead on to (relative)
##   ["lake", x, y, w]              water from x to x + w, surface at y
##   ["sdrop", x, y, w, {opts}]     stalactites over a gap, for chop-boosts
##                                   (Dropper opts + "hang", "max", "gravity")
##   ["drips", x, y, w, {opts}]     cracked roof: stalactites drop near the crew
##   ["csign", x, y, "TEXT"]        a slate sign with glowing letters
##   ["door", x, y] ["timber", x, y] ["ceiling", x, y, w] ["mouth", x, y]
##                                  scenery (see CaveDecor)

## Inside, the world tint: nearly black, a little blue. Darker in the deep.
const DARK := Color(0.055, 0.058, 0.095)
const DEEPER := Color(0.04, 0.042, 0.07)
## Misty morning at the giants' door; a storm-dark late afternoon at the
## mouth, and the lightning's cold white.
const MORNING := Color(0.8, 0.84, 0.88)
const STORM := Color(0.5, 0.5, 0.62)
const LIGHTNING := Color(0.86, 0.88, 1.0)
## The floor at the giants' door, where the crew comes in.
const DOOR_FLOOR := 120
## The cave mouth, in the MOUTH section: where it opens, and its floor.
const MOUTH_AT := 470
const MOUTH_FLOOR := 88
## Daylight from the door fades out between these x (camera centre)...
const DOOR_FADE := Vector2(190.0, 470.0)
## ...and the storm light from the mouth fades in over this stretch.
const MOUTH_FADE := 300.0
## A crystal "offset" of a third of a period flashes one beat later.
const THIRD := 1.0 / 3.0
## The underground lake's surface.
const LAKE_Y := 140
## The dead heart of the mountain stands behind this x of the deep.
const HEART_AT := 590.0

# --- sections ---------------------------------------------------------------------

## 1. The giants' door. Morning light at our backs; the first crystal ahead,
##    flashing over two short hops with a trench under them.
const DOOR := [
	["door", 0, DOOR_FLOOR],
	["timber", 150, DOOR_FLOOR],
	["rock", 0, DOOR_FLOOR, 216],
	["lantern", 56, DOOR_FLOOR, true],
	["sign", 186, DOOR_FLOOR, "WATCH THE CRYSTALS"],
	["rock", 216, 150, 140],
	["rock", 256, 112, 60],
	["rock", 356, 120, 104],
	["lantern", 400, 120, false],
	["crystal", 300, 94, 2],
	["mango", 238, 82],
	["mango", 338, 74],
]

## 2. The crystal steps, under the great chandelier. Four hops over a
##    shallow trench (miss one and hop back up either side), then three
##    over the dark. The glow-worms keep the edges marked a moment after
##    each flash.
const STEPS := [
	["rock", 0, 142, 312],
	["rock", 44, 114, 36],
	["rock", 120, 104, 34],
	["rock", 194, 114, 34],
	["rock", 268, 104, 34],
	["rock", 342, 114, 34],
	["lantern", 350, 114, false],
	["rock", 416, 106, 34],
	["rock", 490, 116, 34],
	["rock", 564, 108, 136],
	["crystal", 160, 0, 3, {"hang": true}],
	["crystal", 456, 88, 2],
	["crystal", 650, 84, 1, {"offset": THIRD}],
	["mango", 102, 78],
	["mango", 250, 78],
	["mango", 398, 78],
	["mango", 546, 80],
]

## 3. The gallery and its tall crystal. Loose rock (no glow-worms: jump on
##    knowing where you jump next), a carving on a shelf over the boulder
##    at the lip of the lantern ledge (hop up from the boulder; the shelf is
##    above any hop's reach from the loose rock), and the first stalactites
##    to chop over a gap too wide to jump. Fall short and a low pillar
##    catches you.
const GALLERY := [
	["rock", 42, 110, 36],
	["lantern", 54, 110, false],
	["rock", 118, 98, 34],
	["rock", 192, 104, 40],
	["crumble", 272, 100, 32],
	["crumble", 344, 108, 36],
	["rock", 420, 112, 66],
	["rock", 418, 98, 16],
	["lantern", 456, 112, false],
	["shelf", 404, 56, 40],
	["carving", 440, 48, 0],
	["ceiling", 486, 10, 82],
	["sdrop", 492, 22, 72, {"every": 1.0, "lanes": [12, 34, 56], "hang": 0.9, "max": 200.0}],
	["rock", 490, 150, 22],
	["rock", 570, 112, 230],
	["lantern", 764, 112, false],
	["mango", 530, 58],
	["crystal", 96, 4, 2, {"hang": true}],
	["crystal", 314, 86, 3],
	["crystal", 676, 90, 2],
	["mango", 98, 70],
	["mango", 252, 70],
	["mango", 324, 72],
]

## 4. The bell hall, inside a geode the size of a church. A bell rings a
##    bridge over a trench; a bell rings a bridge over a pit; a bell rings a
##    stair up the geode's tower (a fourth step to the side holds a
##    carving); and the last bridge ends in the dark, a jump short of the
##    rock the flashes show.
const BELLS := [
	["rock", 40, 112, 84],
	["csign", 72, 112, "{CHOP} RING IT"],
	["bell", 112, 112, "violet"],
	["rock", 116, 148, 120],
	["bridge", 124, 112, 96, "violet"],
	["rock", 220, 112, 60],
	["bell", 266, 112, "violet"],
	["bridge", 280, 112, 120, "violet"],
	["rock", 400, 112, 50],
	["lantern", 410, 112, false],
	["bell", 436, 112, "violet"],
	["bridge", 468, 96, 42, "violet", {"hold": 8.0}],
	["bridge", 528, 80, 42, "violet", {"hold": 8.0}],
	["bridge", 588, 64, 42, "violet", {"hold": 8.0}],
	["bridge", 540, 32, 26, "violet", {"hold": 8.0}],
	["carving", 552, 24, 1],
	["mango", 578, 40],
	["rock", 648, 48, 74],
	["lantern", 676, 48, false],
	["rock", 762, 80, 40],
	["rock", 842, 96, 36],
	["bell", 864, 96, "violet"],
	["bridge", 878, 96, 80, "violet"],
	["rock", 998, 104, 82],
	["crystal", 170, 0, 2, {"hang": true}],
	["crystal", 790, 58, 2],
	["crystal", 1040, 82, 2, {"offset": THIRD}],
	["mango", 744, 12],
	["mango", 824, 44],
	["mango", 980, 62],
]

## 5. The deep, under the dead heart of the mountain. The great crystals
##    are husks; chop the shards for light. Their flash wakes the glow-moths
##    dozing on a husk, and the moths flutter ahead from landing to landing.
##    A cracked roof, and a gap that needs a stalactite.
const DEEP := [
	["rock", 40, 118, 92],
	["lantern", 52, 118, false],
	["csign", 90, 118, "{CHOP} WAKE THE CRYSTALS"],
	["shard", 122, 118],
	["husk", 214, 92, 2],
	["moths", 214, 72, [[-36, 32], [42, 44], [114, 28], [192, 20], [264, 34], [368, -8], [418, 34], [520, 40]]],
	["rock", 172, 104, 34],
	["rock", 248, 116, 36],
	["rock", 320, 100, 40],
	["shard", 352, 100],
	["drips", 300, 2, 200],
	["rock", 400, 92, 30],
	["rock", 470, 106, 70],
	["lantern", 486, 106, false],
	["shard", 530, 106],
	["husk", 590, 2, 3, {"hang": true}],
	["ceiling", 540, 12, 84],
	["sdrop", 548, 24, 70, {"every": 1.0, "lanes": [10, 32, 54], "hang": 0.9, "max": 200.0}],
	["rock", 546, 144, 20],
	["rock", 624, 106, 60],
	["shard", 676, 106],
	["rock", 726, 112, 154],
	["mango", 582, 52],
	["mango", 448, 58],
]

## 6. The underground lake. Black water mirrors every flash. Stepping
##    stones under a great crystal; a violet bell grows a bridge to an
##    island, where a green bell grows the way on (and a green step up to a
##    carving on a shelf); moths lead over the last stones, and stalactites
##    over the last stretch of water. The rock begins to shiver.
const LAKE := [
	["rock", 40, 112, 84],
	["lantern", 56, 112, false],
	["lake", 124, LAKE_Y, 888],
	["rock", 164, 126, 34],
	["rock", 238, 118, 34],
	["rock", 312, 126, 36],
	["crystal", 272, LAKE_Y, 3],
	["rock", 388, 120, 52],
	["lantern", 398, 120, false],
	["bell", 428, 120, "violet"],
	["bridge", 440, 120, 120, "violet"],
	["rock", 560, 120, 60],
	["bell", 574, 120, "green"],
	["bridge", 592, 94, 28, "green", {"hold": 5.0}],
	["shelf", 552, 60, 40],
	["carving", 572, 52, 2],
	["bridge", 620, 120, 120, "green"],
	["rock", 740, 120, 44],
	["lantern", 752, 120, false],
	["moths", 772, 112, [[56, 0], [130, 6], [180, -46], [250, -4]]],
	["rock", 824, 112, 34],
	["rock", 898, 118, 34],
	["ceiling", 932, 6, 80],
	["sdrop", 940, 18, 68, {"every": 1.0, "lanes": [8, 30, 52], "hang": 0.9, "max": 200.0}],
	["rock", 1012, 108, 48],
	["crystal", 860, LAKE_Y, 2],
	["crystal", 74, 0, 2, {"hang": true}],
	["crystal", 520, 0, 2, {"hang": true, "offset": THIRD}],
	["mango", 218, 92],
	["mango", 292, 84],
	["mango", 368, 92],
	["mango", 878, 78],
	["mango", 972, 62],
]

## 7. The mouth. Up towards the grey light, by lightning; a last boost on
##    the stalactites the thunder shakes loose; out onto Stormcrag.
const MOUTH := [
	["rock", 40, 100, 64],
	["lantern", 54, 100, false],
	["rock", 144, 90, 34],
	["rock", 218, 80, 36],
	["ceiling", 254, -40, 84],
	["sdrop", 262, -26, 68, {"every": 1.0, "lanes": [8, 30, 52], "hang": 0.9, "max": 200.0}],
	["rock", 338, 80, 44],
	["rock", 422, MOUTH_FLOOR, 278],
	["crystal", 120, 76, 2],
	["mouth", MOUTH_AT, MOUTH_FLOOR],
	["exit", 660, MOUTH_FLOOR],
	["mango", 124, 64],
	["mango", 296, 26],
	["mango", 402, 50],
]

## Each chapter's name, shown small at the top of the screen as you enter.
const CHAPTERS := {
	"steps": "THE CRYSTAL STEPS", "gallery": "THE GALLERY", "bells": "THE BELL HALL",
	"deep": "THE DEEP", "lake": "THE UNDERGROUND LAKE", "mouth": "THE MOUTH",
}

## [name, width, rows], west to east. Add or swap sections here.
const SECTIONS := [
	["door", 460, DOOR],
	["steps", 700, STEPS],
	["gallery", 800, GALLERY],
	["bells", 1080, BELLS],
	["deep", 880, DEEP],
	["lake", 1060, LAKE],
	["mouth", 700, MOUTH],
]

# --- what the crew says (Story specs) -------------------------------------------------

const LINES := {
	"enter": [
		{"who": "barnaby", "text": "HALLDOR'S OLD TUNNEL: UNDER THE MOUNTAIN TO THE RIDGE ABOVE OUR LAKE."},
		{"who": "hilde", "text": "DARK AS THE INSIDE OF A BOOT. LANTERNS, EVERYONE.", "else": "drop"},
	],
	"pulse": [
		{"who": "pip", "text": "THE CRYSTALS LIGHT UP! EVERY FEW SECONDS!", "else": "barnaby"},
		{"who": "otto", "text": "LOOK WHILE THEY SHINE. JUMP WHEN THEY DON'T.", "else": "barnaby"},
	],
	"worms": [
		{"who": "hilde", "text": "SEE THOSE AMBER LIGHTS? GLOW-WORMS. THEY ONLY LIVE ON GOOD ROCK.", "else": "barnaby"},
	],
	"crumble": [
		{"who": "hilde", "text": "NO WORMS ON THOSE TWO. LOOSE ROCK: DON'T STAND ABOUT.", "else": "barnaby"},
	],
	"drops": [
		{"who": "pip", "text": "ROCKS FALLING FROM THE ROOF! CHOP ONE IN THE AIR FOR A LIFT!", "else": "barnaby"},
	],
	"bell": [
		{"who": "pip", "text": "THIS ONE'S PURPLE. AND IT HUMS!", "else": "barnaby"},
		{"who": "otto", "text": "A BELL CRYSTAL. RING IT, AND ITS OWN KIND ANSWER.", "else": "barnaby"},
	],
	"bridge": [
		{"who": "barnaby", "text": "A BRIDGE OF GLASS! IT WON'T STAND FOR LONG. NO DAWDLING."},
	],
	"deep": [
		{"who": "otto", "text": "THE BIG CRYSTALS DOWN HERE HAVE GONE DARK.", "else": "barnaby"},
		{"who": "barnaby", "text": "A TAP OF THE AXE MIGHT WAKE THE LITTLE ONES."},
	],
	"moths": [
		{"who": "pip", "solo": "GLOW-MOTHS! AND THEY'RE SHOWING ME THE WAY.", "crew": "MOTHS! THEY'RE SHOWING US THE WAY!", "else": "barnaby"},
		{"who": "hilde", "text": "THEY KNOW DRY ROCK WHEN THEY SEE IT. FOLLOW THE GLOW.", "else": "drop"},
	],
	"lake": [
		{"who": "otto", "text": "A LAKE UNDER THE MOUNTAIN. STILL AS GLASS.", "else": "barnaby"},
	],
	"rumble": [
		{"who": "hilde", "solo": "THE ROCK'S SHIVERING...", "crew": "FEEL THAT? THE ROCK'S SHIVERING.", "else": "barnaby"},
		{"who": "pip", "text": "THUNDER? DOWN HERE?", "else": "drop"},
		{"who": "barnaby", "text": "HALLDOR SAID THE SQUALL HAD SETTLED OVER THE LAKE. OUR LAKE."},
	],
	"mouth": [
		{"who": "barnaby", "text": "DAYLIGHT... NO. THAT'S THUNDER."},
		{"who": "hilde", "text": "THE SQUALL. SITTING RIGHT ON TOP OF HOME.", "else": "drop"},
		{"only": "crew", "who": "pip", "text": "...SO WHO WANTS TO GO FIRST?", "else": "drop"},
		{"only": "crew", "who": "otto", "text": "ALL OF US, TOGETHER. LIKE A GOOD DOVETAIL.", "else": "drop"},
		{"only": "solo", "who": "barnaby", "text": "HOLD ON, MOSS. I'M NEARLY HOME."},
	],
}
## Said once, when anyone in the crew gets this far into a section.
const SAY_AT := [
	["pulse", "door", 250.0], ["worms", "steps", 130.0], ["crumble", "gallery", 200.0],
	["drops", "gallery", 440.0], ["bell", "bells", 30.0], ["bridge", "bells", 240.0],
	["deep", "deep", 30.0], ["lake", "lake", 60.0], ["mouth", "mouth", 400.0],
]
## The rumble line waits for the rock to shiver, from this far into the lake.
const RUMBLE_AT := 300.0

## How far the music may drift from the level clock before it is nudged.
const MUSIC_SLACK := 0.08

## Section name -> Vector2(start x, end x), filled in when the layout is built.
var spans := {}
var lights: CaveLights
var thunder: CaveThunder
var _said := {}


func _init() -> void:
	number = 7
	title = "CRYSTAL CAVE"
	subtitle = "UNDERGROUND"
	start = Vector2(72, DOOR_FLOOR)
	top = -90.0
	bottom = 200.0
	music = "cave"
	grade = ["mist", "cave", "squall"]
	backdrop = preload("res://shaders/backdrops/cave.gdshader")
	forest = false
	foreground = "none"
	ambient = "none"
	layout = []
	var x := 0
	for section: Array in SECTIONS:
		spans[section[0]] = Vector2(x, x + int(section[1]))
		for row: Array in section[2]:
			var placed := row.duplicate(true)
			placed[1] = int(row[1]) + x
			layout.append(placed)
		x += int(section[1])
	width = x


## 0 in daylight, 1 deep in the dark, at world x.
func darkness_at(x: float) -> float:
	var door := smoothstep(DOOR_FADE.x, DOOR_FADE.y, x)
	var mouth_x := mouth_opening()
	var out := 1.0 - smoothstep(mouth_x - MOUTH_FADE, mouth_x - 20.0, x)
	return minf(door, out)


## Where the cave opens onto Stormcrag (world x).
func mouth_opening() -> float:
	return spans["mouth"].x + MOUTH_AT


func _deep_at(x: float) -> float:
	var d: Vector2 = spans["deep"]
	return smoothstep(d.x - 120.0, d.x + 60.0, x) * (1.0 - smoothstep(d.y - 60.0, d.y + 120.0, x))


## Out of the level: fallen into the dark, or into the lake.
func is_out(pos: Vector2, _checkpoint: Vector2) -> bool:
	if pos.y > death_y:
		return true
	var lake := _lake()
	return lake != null and lake.covers(pos.x) and pos.y > lake.surface_y() + 10.0


func _lake() -> CaveLake:
	var level := Level.current
	if level == null or not level.is_inside_tree():
		return null
	return level.get_tree().get_first_node_in_group("cave_lake") as CaveLake


func spawn(level: Level, kind: String, e: Array, at: Vector2) -> Node:
	var s := int(at.x) * 7 + int(at.y)
	match kind:
		"rock":
			var rock := CaveRock.new(e[3], s + number * 100)
			level.add_platform(rock)
			return rock
		"crumble":
			var crumble := CaveRubble.new(e[3], s)
			level.add_platform(crumble)
			return crumble
		"shelf":
			var shelf := CaveShelf.new(e[3], s)
			level.add_platform(shelf)
			return shelf
		"crystal":
			var crystal := CaveCrystal.new(e[3], s, e[4] if e.size() > 4 else {})
			crystal.level = level
			return crystal
		"shard":
			# Its origin is at chest height, where the axe looks for it.
			var shard := CaveShard.new(s)
			shard.level = level
			shard.position = at + Vector2(0, -9)
			level.add_child(shard)
			return shard
		"bell":
			var opts: Dictionary = e[4] if e.size() > 4 else {}
			var bell := CaveBell.new(e[3], s, opts)
			bell.level = level
			bell.position = at + (Vector2.ZERO if bell.hang else Vector2(0, -12))
			level.add_child(bell)
			return bell
		"bridge":
			var bridge := CaveBridge.new(e[3], e[4], s, e[5] if e.size() > 5 else {})
			bridge.level = level
			level.add_platform(bridge)
			return bridge
		"moths":
			var moths := CaveMoths.new(e[3], s)
			moths.level = level
			return moths
		"lake":
			var lake := CaveLake.new(e[3])
			lake.level = level
			return lake
		"sdrop":
			var drop := CaveDropper.new(e[3], e[4] if e.size() > 4 else {})
			drop.level = level
			return drop
		"drips":
			var drips := CaveCeiling.new(e[3], s, e[4] if e.size() > 4 else {})
			drips.level = level
			return drips
		"csign":
			return CaveSign.new(e[3])
		"husk":
			var opts: Dictionary = (e[4] if e.size() > 4 else {}).duplicate()
			opts["dead"] = true
			return CaveCrystal.new(e[3], s, opts)
		"door", "timber", "mouth":
			return CaveDecor.new(kind, s)
		"ceiling":
			return CaveDecor.new(kind, s, float(e[3]))
	return null


func build(level: Level) -> void:
	_register_sounds()
	lights = CaveLights.new()
	lights.name = "CaveLights"
	lights.level = level
	lights.darkness = darkness_at
	level.add_child(lights)
	thunder = CaveThunder.new()
	thunder.name = "CaveThunder"
	thunder.level = level
	thunder.heard_from = spans["lake"].x + 120.0
	thunder.lit_from = spans["mouth"].x
	thunder.mouth_x = mouth_opening()
	level.add_child(thunder)
	var lake := _lake_in(level)
	if lake:
		lake.lights = lights
	var fg := CaveForeground.new()
	fg.lights = lights
	fg.thunder = thunder
	fg.width = width
	fg.deep = spans["deep"]
	fg.geode = spans["bells"]
	fg.mouth_from = mouth_opening() - MOUTH_FADE
	level.add_child(fg)
	var names := CaveChapters.new()
	for key: String in CHAPTERS:
		names.chapters.append([(spans[key] as Vector2).x + 40.0, CHAPTERS[key]])
	level.add_child(names)


func _lake_in(level: Level) -> CaveLake:
	for child in level.get_children():
		if child is CaveLake:
			return child
	return null


## Control at once; the crew lights their lanterns as they step in (see
## CaveLights) and Barnaby says where the tunnel goes.
func begin(_level: Level) -> float:
	_said.clear()
	return 0.0


func tick(level: Level, _delta: float) -> void:
	# Every machine holds its own music on the shared clock, so the beat it
	# hears is the beat the crystals flash on.
	if Audio.track == music:
		Audio.keep_music_at(level.clock, MUSIC_SLACK)
	if not Net.is_host() or DialogueBox.instance == null:
		return
	# Host: the crew's lines, each said once when someone gets far enough.
	if not _said.has("enter") and level.clock > 1.0:
		_say("enter")
	for at: Array in SAY_AT:
		if not _said.has(at[0]) and _anyone_past((spans[at[1]] as Vector2).x + float(at[2]), level):
			_say(at[0])
	if not _said.has("moths"):
		for node in level.get_tree().get_nodes_in_group("cave_waker"):
			if node is CaveMoths and (node as CaveMoths).awake:
				_say("moths")
				break
	if not _said.has("rumble") and thunder and thunder.shiver > 0.0 and _anyone_past(spans["lake"].x + RUMBLE_AT, level):
		_say("rumble")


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
	DialogueBox.instance.start("cave_" + key, LINES[key], {"pause": false})


func sky(backdrop_mat: ShaderMaterial, rays_mat: ShaderMaterial, _p: float, view: Vector2) -> Color:
	var cx := view.x + 160.0
	var dark := darkness_at(cx)
	var deep := _deep_at(cx)
	var flash := lights.flash if is_instance_valid(lights) else 0.0
	var charge := lights.charge if is_instance_valid(lights) else 0.0
	var bell := lights.bell if is_instance_valid(lights) else 0.0
	var bell_color := lights.bell_color if is_instance_valid(lights) else Color.WHITE
	var bolt := thunder.flash if is_instance_valid(thunder) else 0.0
	var shiver := thunder.shiver if is_instance_valid(thunder) else 0.0
	var mouth_x := mouth_opening()
	var floor_y := float(MOUTH_FLOOR)
	var morning := 1.0 - smoothstep(DOOR_FADE.y, DOOR_FADE.y + 260.0, cx)
	var storm := smoothstep(mouth_x - MOUTH_FADE - 260.0, mouth_x - 40.0, cx)
	# A pale break in the clouds over Stormcrag, where the rays come from.
	var sun := (Vector2(mouth_x + 120.0, floor_y - 120.0) - view).round()
	var geode: Vector2 = spans["bells"]
	var lake: Vector2 = spans["lake"]
	backdrop_mat.set_shader_parameter("tod", 0.0)
	grade_mix = 0.5 * dark if cx < width / 2.0 else 1.0 - 0.5 * dark
	backdrop_mat.set_shader_parameter("flash", flash)
	backdrop_mat.set_shader_parameter("charge", charge)
	backdrop_mat.set_shader_parameter("dead", deep)
	backdrop_mat.set_shader_parameter("morning", morning)
	backdrop_mat.set_shader_parameter("storm", storm)
	backdrop_mat.set_shader_parameter("bolt", bolt)
	backdrop_mat.set_shader_parameter("shiver", shiver if Settings.shake else 0.0)
	backdrop_mat.set_shader_parameter("strike", float(CaveThunder.strike_at(thunder.level.clock)) if is_instance_valid(thunder) else 0.0)
	backdrop_mat.set_shader_parameter("heart", spans["deep"].x + HEART_AT)
	backdrop_mat.set_shader_parameter("bell", Vector4(bell_color.r, bell_color.g, bell_color.b, bell))
	backdrop_mat.set_shader_parameter("geode", geode)
	backdrop_mat.set_shader_parameter("lake", Vector3(lake.x + 124.0, lake.x + 1012.0, float(LAKE_Y)))
	backdrop_mat.set_shader_parameter("door", Vector3(CaveDecor.JAMB, DOOR_FLOOR - CaveDecor.OPENING, DOOR_FLOOR))
	backdrop_mat.set_shader_parameter("mouth", Vector2(mouth_x, floor_y))
	backdrop_mat.set_shader_parameter("sun", sun)
	# Shafts of light: misty ones through the door, cold grey ones from the
	# storm at the mouth that flare with the lightning.
	if storm > 0.0:
		rays_mat.set_shader_parameter("sun", sun)
		rays_mat.set_shader_parameter("ray_color", Vector3(0.78, 0.8, 0.95))
		rays_mat.set_shader_parameter("strength", (0.07 + 0.35 * bolt) * smoothstep(0.2, 1.0, storm))
	else:
		rays_mat.set_shader_parameter("sun", (Vector2(CaveDecor.JAMB - 14.0, 66.0) - view).round())
		rays_mat.set_shader_parameter("ray_color", Vector3(0.9, 0.93, 0.95))
		rays_mat.set_shader_parameter("strength", 0.3 * morning)
	var inside := DARK.lerp(DEEPER, deep)
	var outside := MORNING if cx < width / 2.0 else STORM
	var tint := outside.lerp(inside, dark)
	# Lightning floods the far end of the tunnel with cold light.
	return tint.lerp(LIGHTNING, bolt * 0.8)


func make_ambient() -> Node2D:
	var a := CaveAmbient.new()
	a.darkness = darkness_at
	a.rain_from = mouth_opening() + CaveDecor.MOUTH_LIP
	return a


## The cave's own little sounds, made once with the game's synth.
func _register_sounds() -> void:
	if Audio.has_sfx("chime_soft"):
		return
	Audio.register("chime_soft", Audio._join([Audio._sweep("triangle", 0.9, 1046.0, 1040.0, 0.2, 4.0), Audio._delay(Audio._sweep("triangle", 0.6, 2093.0, 2090.0, 0.06), 0.02)]))
	Audio.register("shard", Audio._join([Audio._arp("square", [1568.0, 2093.0, 2637.0], 0.04, 0.16), Audio._sweep("triangle", 0.7, 1318.0, 1310.0, 0.3, 6.0), Audio._noise(0.12, 0.2, 1, false)]))
	Audio.register("recharge", Audio._arp("triangle", [880.0, 1175.0, 1568.0], 0.05, 0.22))
	Audio.register("drip", Audio._join([Audio._sweep("triangle", 0.07, 1900.0, 900.0, 0.3), Audio._delay(Audio._sweep("triangle", 0.06, 1900.0, 900.0, 0.08), 0.16)]))
	# A bell crystal: a long glassy D with its fifth and octave ringing on.
	Audio.register("bell_ring", Audio._join([Audio._sweep("triangle", 1.6, 587.0, 586.0, 0.3, 3.0), Audio._sweep("triangle", 1.2, 880.0, 879.0, 0.14, 4.0), Audio._delay(Audio._sweep("triangle", 1.0, 1174.0, 1173.0, 0.12, 5.0), 0.03), Audio._noise(0.06, 0.18, 1, false)]))
	# Glass growing, glass creaking, glass letting go.
	Audio.register("glass_grow", Audio._arp("triangle", [1175.0, 1397.0, 1760.0, 2349.0], 0.045, 0.2))
	Audio.register("glass_warn", Audio._join([Audio._sweep("square", 0.5, 1400.0, 1250.0, 0.05, 22.0), Audio._delay(Audio._sweep("square", 0.4, 1250.0, 1050.0, 0.05, 22.0), 0.5)]))
	Audio.register("glass_break", Audio._join([Audio._noise(0.3, 0.35, 1, false), Audio._arp("square", [2637.0, 1976.0, 1568.0, 1175.0], 0.035, 0.12)]))
	Audio.register("splash", Audio._join([Audio._noise(0.35, 0.4, 2, false), Audio._sweep("triangle", 0.18, 600.0, 180.0, 0.25)]))
