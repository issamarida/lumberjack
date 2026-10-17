class_name LevelCave
extends LevelDef
## Level 7: Crystal Cave. A memory level. The giants' chief sends the crew
## through an old tunnel under the mountain that comes out by the lake.
## Inside it is dark: each lumberjack's lantern shows their own boots and
## not much more. Every 2.5 seconds the great crystals in the walls flash
## and, for a moment, the way ahead is lit. Look, remember, jump in the dark.
## Deeper down the big crystals have gone dark and the crew wakes the small
## ones with their axes; stalactites crack off the roof, to be dodged or
## chopped for a boost. It ends at the cave mouth, in warm afternoon light.
##
## Darkness is a mode of the scene's one tint: sky() returns a near-black
## world tint, and every light is a hard-banded PointLight2D (see CaveLight).
## Lanterns, crystals and the backdrop all follow the shared level clock.
##
## The route is built from SECTIONS, each laid out from its own x = 0 and
## placed end to end, so a section can be added, swapped or tuned without
## touching the others. Two placeholder slots (SLOT_A, SLOT_B) sit between
## the deep and the mouth, waiting for the cave ideas still to come.
##
## Adding a cave idea:
##   1. Write the section as an array of rows with x from 0 (only row[1] is
##      shifted). Start one jump (~40 px) past x = 0 at about y 106-120, end
##      with footing that runs to the section's right edge at about y 106-116,
##      and put a ["lantern", ...] near the start (checkpoints every ~1.5
##      screens). Keep carvings and story beats out of the slots.
##   2. Put it in SECTIONS in place of ["slot_a", ...] or ["slot_b", ...]
##      (or add a row: the mouth and the level's width move along).
##   3. New mechanics: a class in scripts/world/cave/ and a kind in spawn()
##      below; anything timed reads level.clock, anything that happens once
##      is decided by the host (see CaveShard for a claimed one-off, and
##      CaveCeiling for a host-run spawner). Lights come from CaveLight;
##      register crystals with CaveLights (it adopts CaveCrystal/CaveShard).
##   4. Keep it fair in the dark: hops of about 40 px with at most 16 px of
##      climb, rocks at least ~32 px wide (a full running jump lands 20-30 px
##      past the edge), and every rock within a flash's reach (160 px of a
##      crystal or shard). A gap of 84 px needs one chop-boost.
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
##   ["sdrop", x, y, w, {opts}]     stalactites over a gap, for chop-boosts
##                                   (Dropper opts + "hang", "max", "gravity")
##   ["drips", x, y, w, {opts}]     cracked roof: stalactites drop near the crew
##   ["csign", x, y, "TEXT"]        a slate sign with glowing letters
##   ["door", x, y] ["timber", x, y] ["ceiling", x, y, w] ["mouth", x, y]
##                                  scenery (see CaveDecor)

## Inside, the world tint: nearly black, a little blue. Darker in the deep.
const DARK := Color(0.055, 0.058, 0.095)
const DEEPER := Color(0.04, 0.042, 0.07)
## Misty morning at the giants' door; warm afternoon at the mouth.
const MORNING := Color(0.8, 0.84, 0.88)
const AFTERNOON := Color(1.0, 0.91, 0.78)
## The floor at the giants' door, where the crew comes in.
const DOOR_FLOOR := 120
## The cave mouth, in the MOUTH section: where it opens, and its floor.
const MOUTH_AT := 440
const MOUTH_FLOOR := 92
## Daylight from the door fades out between these x (camera centre)...
const DOOR_FADE := Vector2(190.0, 470.0)
## ...and from the mouth fades in over this stretch before its opening.
const MOUTH_FADE := 360.0

# --- sections ---------------------------------------------------------------------

## 1. The giants' door. Morning light at our backs; the first crystal ahead.
const DOOR := [
	["door", 0, DOOR_FLOOR],
	["timber", 140, DOOR_FLOOR],
	["rock", 0, DOOR_FLOOR, 206],
	["lantern", 56, DOOR_FLOOR, true],
	["sign", 183, 120, "WATCH THE CRYSTALS"],
	["rock", 244, 112, 60],
	["rock", 342, 120, 98],
	["lantern", 380, 120, false],
	["crystal", 298, 92, 2],
]

## 2. First flashes. Short hops over a shallow trench: miss one and you
##    climb back out by the step at its start.
const PULSES := [
	["rock", 6, 172, 300],
	["rock", 10, 148, 18],
	["rock", 48, 114, 34],
	["rock", 122, 102, 32],
	["rock", 194, 112, 34],
	["rock", 268, 104, 34],
	["rock", 342, 120, 298],
	["lantern", 362, 120, false],
	["crystal", 156, 0, 3, {"hang": true}],
	["crystal", 470, 96, 2],
]

## 3. The crystal gallery: real drops now, crumbling rubble (jump on before
##    you can see where to go next), a carving on a shelf, and the first
##    stalactites to chop over a gap too wide to jump. Fall short and a
##    low pillar catches you; climb back and try again.
const GALLERY := [
	["rock", 46, 110, 34],
	["rock", 120, 96, 32],
	["shelf", 156, 58, 40],
	["carving", 176, 50, 0],
	["rock", 194, 104, 40],
	["lantern", 206, 104, false],
	["crumble", 276, 100, 32],
	["crumble", 348, 108, 36],
	["rock", 420, 112, 62],
	["lantern", 436, 112, false],
	["ceiling", 486, 10, 78],
	["sdrop", 492, 22, 70, {"every": 1.0, "lanes": [12, 34, 56], "hang": 0.9, "max": 200.0}],
	["rock", 486, 150, 20],
	["rock", 566, 112, 194],
	["crystal", 96, 4, 2, {"hang": true}],
	["crystal", 314, 86, 3],
	["crystal", 660, 90, 2],
]

## 4. The deep. The great crystals are dead husks; chop the small ones to
##    see. The roof is cracked, and the last gap needs a stalactite boost.
const DEEP := [
	["rock", 40, 118, 90],
	["lantern", 56, 118, false],
	["csign", 88, 118, "{CHOP} CHOP THE CRYSTALS"],
	["shard", 120, 118],
	["husk", 212, 92, 2],
	["rock", 172, 104, 34],
	["rock", 248, 116, 36],
	["rock", 318, 100, 40],
	["shard", 350, 100],
	["drips", 300, 2, 200],
	["rock", 400, 92, 30],
	["shelf", 384, 52, 34],
	["carving", 401, 44, 1],
	["rock", 470, 106, 70],
	["lantern", 486, 106, false],
	["shard", 530, 106],
	["husk", 590, 2, 3, {"hang": true}],
	["ceiling", 540, 12, 84],
	["sdrop", 548, 24, 70, {"every": 1.0, "lanes": [10, 32, 54], "hang": 0.9, "max": 200.0}],
	["rock", 624, 106, 60],
	["shard", 676, 106],
	["rock", 726, 112, 74],
]

## 5. OPEN SLOT A: a placeholder for a cave mechanic still to be decided.
##    Plays as a gentle stair down through flashing crystals. Replace freely.
const SLOT_A := [
	["rock", 44, 118, 40],
	["lantern", 58, 118, false],
	["rock", 126, 126, 34],
	["rock", 200, 134, 34],
	["rock", 274, 124, 34],
	["rock", 340, 116, 60],
	["crystal", 160, 100, 2],
	["crystal", 320, 6, 2, {"hang": true}],
]

## 6. OPEN SLOT B: a second placeholder. Climbs back up, one crumbling step.
const SLOT_B := [
	["rock", 46, 110, 34],
	["lantern", 58, 110, false],
	["rock", 120, 100, 34],
	["crumble", 194, 92, 32],
	["rock", 262, 98, 40],
	["rock", 340, 106, 60],
	["crystal", 104, 0, 2, {"hang": true}],
	["crystal", 300, 84, 2, {"offset": 0.5}],
]

## 7. The mouth. Up towards warm light; a last carving for a stalactite
##    boost; out into the afternoon.
const MOUTH := [
	["rock", 44, 100, 60],
	["lantern", 60, 100, false],
	["rock", 146, 86, 30],
	["rock", 216, 74, 34],
	["ceiling", 236, -36, 52],
	["sdrop", 244, -24, 36, {"every": 1.2, "lanes": [8, 28], "hang": 1.0, "max": 190.0}],
	["shelf", 258, 22, 30],
	["carving", 273, 14, 2],
	["rock", 292, 82, 50],
	["rock", 384, MOUTH_FLOOR, 176],
	["crystal", 110, 80, 2],
	["mouth", MOUTH_AT, MOUTH_FLOOR],
	["exit", 548, MOUTH_FLOOR],
]

## [name, width, rows], west to east. Add or swap sections here.
const SECTIONS := [
	["door", 440, DOOR],
	["pulses", 640, PULSES],
	["gallery", 760, GALLERY],
	["deep", 800, DEEP],
	["slot_a", 400, SLOT_A],
	["slot_b", 400, SLOT_B],
	["mouth", 560, MOUTH],
]

# --- what the crew says (Story specs) -------------------------------------------------

const LINES := {
	"enter": [
		{"who": "barnaby", "text": "THE CHIEF SAYS THIS OLD TUNNEL GOES RIGHT THROUGH THE MOUNTAIN, AND OUT BY THE LAKE."},
		{"who": "hilde", "text": "DARK AS THE INSIDE OF A BOOT. LANTERNS, EVERYONE.", "else": "drop"},
	],
	"pulse": [
		{"who": "pip", "text": "THE CRYSTALS LIGHT UP! EVERY FEW SECONDS!", "else": "barnaby"},
		{"who": "otto", "text": "LOOK WHILE THEY SHINE. JUMP WHEN THEY DON'T.", "else": "barnaby"},
	],
	"deep": [
		{"who": "otto", "text": "THE BIG CRYSTALS DOWN HERE HAVE GONE DARK.", "else": "barnaby"},
		{"who": "barnaby", "text": "A TAP OF THE AXE MIGHT WAKE THE LITTLE ONES."},
	],
	"mouth": [
		{"who": "barnaby", "text": "DAYLIGHT! SMELL THAT? PINE NEEDLES AND LAKE WATER."},
		{"only": "crew", "who": "pip", "text": "LAST ONE OUT CARRIES THE AXES!", "else": "drop"},
	],
}
## Said once, when anyone in the crew gets this far into a section.
const SAY_AT := [["pulse", "door", 250.0], ["deep", "deep", 30.0], ["mouth", "mouth", 200.0]]

## Section name -> Vector2(start x, end x), filled in when the layout is built.
var spans := {}
var lights: CaveLights
var _said := {}


func _init() -> void:
	number = 7
	title = "CRYSTAL CAVE"
	subtitle = "UNDERGROUND"
	start = Vector2(72, DOOR_FLOOR)
	top = -90.0
	bottom = 200.0
	music = "cave"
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


## Where the cave opens onto the afternoon (world x, floor y).
func mouth_opening() -> float:
	return spans["mouth"].x + MOUTH_AT


func _deep_at(x: float) -> float:
	var d: Vector2 = spans["deep"]
	return smoothstep(d.x - 120.0, d.x + 60.0, x) * (1.0 - smoothstep(d.y - 60.0, d.y + 120.0, x))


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
	var fg := CaveForeground.new()
	fg.lights = lights
	fg.width = width
	fg.deep = spans["deep"]
	fg.mouth_from = mouth_opening() - MOUTH_FADE
	level.add_child(fg)


## Control at once; the crew lights their lanterns as they step in (see
## CaveLights) and Barnaby says where the tunnel goes.
func begin(_level: Level) -> float:
	_said.clear()
	return 0.0


## Host: the crew's lines, each said once when someone gets far enough.
func tick(level: Level, _delta: float) -> void:
	if not Net.is_host() or DialogueBox.instance == null:
		return
	if not _said.has("enter") and level.clock > 1.0:
		_say("enter")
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
	var mouth_x := mouth_opening()
	var floor_y := float(MOUTH_FLOOR)
	var morning := 1.0 - smoothstep(DOOR_FADE.y, DOOR_FADE.y + 260.0, cx)
	var warm := smoothstep(mouth_x - MOUTH_FADE - 260.0, mouth_x - 40.0, cx)
	var sun := (Vector2(mouth_x + 84.0, floor_y - 88.0) - view).round()
	backdrop_mat.set_shader_parameter("tod", 0.0)
	backdrop_mat.set_shader_parameter("flash", flash)
	backdrop_mat.set_shader_parameter("charge", charge)
	backdrop_mat.set_shader_parameter("dead", deep)
	backdrop_mat.set_shader_parameter("morning", morning)
	backdrop_mat.set_shader_parameter("warm", warm)
	backdrop_mat.set_shader_parameter("door", Vector3(CaveDecor.JAMB, DOOR_FLOOR - CaveDecor.OPENING, DOOR_FLOOR))
	backdrop_mat.set_shader_parameter("mouth", Vector2(mouth_x, floor_y))
	backdrop_mat.set_shader_parameter("sun", sun)
	# Shafts of light: misty ones through the door, warm ones at the mouth.
	if warm > 0.0:
		rays_mat.set_shader_parameter("sun", sun)
		rays_mat.set_shader_parameter("ray_color", Vector3(1.0, 0.8, 0.5))
		rays_mat.set_shader_parameter("strength", 0.36 * smoothstep(0.2, 1.0, warm))
	else:
		rays_mat.set_shader_parameter("sun", (Vector2(CaveDecor.JAMB - 14.0, 66.0) - view).round())
		rays_mat.set_shader_parameter("ray_color", Vector3(0.9, 0.93, 0.95))
		rays_mat.set_shader_parameter("strength", 0.3 * morning)
	var inside := DARK.lerp(DEEPER, deep)
	var outside := MORNING if cx < width / 2.0 else AFTERNOON
	return outside.lerp(inside, dark)


func make_ambient() -> Node2D:
	var a := CaveAmbient.new()
	a.darkness = darkness_at
	return a


## The cave's own little sounds, made once with the game's synth.
func _register_sounds() -> void:
	if Audio.has_sfx("chime_soft"):
		return
	Audio.register("chime_soft", Audio._join([Audio._sweep("triangle", 0.9, 1046.0, 1040.0, 0.2, 4.0), Audio._delay(Audio._sweep("triangle", 0.6, 2093.0, 2090.0, 0.06), 0.02)]))
	Audio.register("shard", Audio._join([Audio._arp("square", [1568.0, 2093.0, 2637.0], 0.04, 0.16), Audio._sweep("triangle", 0.7, 1318.0, 1310.0, 0.3, 6.0), Audio._noise(0.12, 0.2, 1, false)]))
	Audio.register("recharge", Audio._arp("triangle", [880.0, 1175.0, 1568.0], 0.05, 0.22))
	Audio.register("drip", Audio._join([Audio._sweep("triangle", 0.07, 1900.0, 900.0, 0.3), Audio._delay(Audio._sweep("triangle", 0.06, 1900.0, 900.0, 0.08), 0.16)]))
