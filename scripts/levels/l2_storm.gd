class_name LevelStorm
extends LevelDef
## Level 2: Destroyed Forest. The storm itself: a night run along the old
## path through a smashed wood, trees snapped in half and logs piled across
## the trail, rain slanting in and lightning coming down on the scorch marks.
## It brings in snapping logs, lightning and chop-boost under pressure, and
## ends in a chase: the forest collapses behind the crew, they sprint out
## through the treeline, the rain stops, and a village gate stands in the
## first light of dawn.
##
## Numbers the spacing is cut to (Level.gd): a full jump rises ~44 px and
## carries ~64 px; a chop-boost (-192) rises ~29 px. Edge to edge, a plain
## jump clears ~77 px at best (coyote time and all), one boost 100-131
## (chopped 0.3-0.6 s into the jump), two boosts 140-178. So plain gaps are
## 20-24 px, the one-chop gaps 96 px (any chop in that window carries you)
## and the two-chop gap 140 px.
##
## Its own LAYOUT kinds (see spawn()):
##   ["ground", x, y, w]       storm-soaked earth-and-stone pillar
##   ["stump", x, y, w]        a snapped trunk standing as a pillar, embers in its split
##   ["pile", x, y, rows]      logs piled across the trail (solid; hop over)
##   ["cracklog", x, y, w]     a snapping log, plainly cracked (StormSnapLog)
##   ["bolt", x, y]            a scorch mark the lightning keeps striking
##   ["debris", x, y, w, {opts}]   storm debris over a gap, in volleys (StormDropper)
##   ["snag", x, top]          a great snapped trunk behind the path
##   ["gate", x, y]            the village gate at dawn
## The storm itself (lightning, the chase, the dawn) is run by StormDirector.

## The chase: the first lumberjack past CHASE_X sets the forest falling,
## WALL_LEAD px behind, moving WALL_SPEED px a second until it comes to rest
## at the treeline. Caught solo, Barnaby goes back to CHASE_LANTERN.
const CHASE_X := 2928.0
const WALL_LEAD := 170.0
const WALL_SPEED := 72.0
const WALL_STOP := 4698.0
const TREELINE := 4716.0
const CHASE_LANTERN := Vector2(2858, 92)

## What the crew says, once, as the first of them reaches each x.
const CUES := [
	[320.0, "spots", StormText.SPOTS],
	[540.0, "snap", StormText.SNAP],
	[1650.0, "chop", StormText.CHOP],
	[2598.0, "chop_two", StormText.CHOP_TWO],
	[2834.0, "groan", StormText.GROAN],
	[4716.0, "dawn", StormText.DAWN],
]

## The world tint: storm night, and the warm first light.
const NIGHT := Color(0.6, 0.62, 0.86)
const DAWN_TINT := Color(1.0, 0.9, 0.84)
const FLASH_TINT := Color(1.0, 0.93, 0.8)

var director: StormDirector
## 0 in the storm, 1 out in the dawn (from this machine's view).
var dawn := 0.0
var _decor: StormDecor


func _init() -> void:
	number = 2
	title = "DESTROYED FOREST"
	subtitle = "NIGHT STORM"
	width = 5016
	start = Vector2(36, 120)
	music = "storm"
	grade = ["storm", "dawn"]
	backdrop = preload("res://shaders/backdrops/storm.gdshader")
	forest = false
	foreground = "none"
	ambient = "none"
	layout = LAYOUT


const LAYOUT := [
	# 0. The edge of the smashed woods. The old path runs on into the storm.
	["ground", 0, 120, 236],
	["lantern", 18, 120, true],
	["snag", 104, 18],
	["pile", 150, 120, 2],
	["mango", 167, 84],
	["log", 252, 118, 54],
	["ground", 326, 112, 226],
	["sign", 352, 112, "OLD PATH"],
	["bolt", 470, 112],

	# 1. The first cracked log: hop on, hop off.
	["cracklog", 574, 112, 50],
	["ground", 646, 108, 196],
	["lantern", 662, 108, false],
	["mango", 760, 74],

	# 2. Up the broken trunks, a scorch mark on the tallest. Above it, a
	#    cracked log leads to a carving, for the quick.
	["stump", 864, 96, 48],
	["cracklog", 932, 84, 48],
	["stump", 1000, 70, 48],
	["bolt", 1024, 70],
	["log", 1070, 78, 52],
	["cracklog", 1056, 44, 36],
	["carving", 1114, 22, 0],
	["ground", 1144, 96, 190],
	["lantern", 1160, 96, false],
	["pile", 1208, 96, 1],

	# 3. Cracked logs over the drop, with a scorch mark at the take-off.
	["bolt", 1308, 96],
	["cracklog", 1356, 100, 52],
	["cracklog", 1430, 92, 52],
	["ground", 1504, 96, 208],
	["lantern", 1520, 96, false],
	["mango", 1610, 62],

	# 4. The canopy is coming down: chop a piece in mid-air to get across.
	#    Miss, and you land in the hollow below and climb back up.
	["ground", 1712, 150, 96],
	["log", 1714, 126, 24],
	["debris", 1712, -14, 96, {"volley": [[46, 0], [72, -24]], "per_player": 2, "every": 0.8}],
	["ground", 1808, 92, 216],
	["bolt", 1872, 92],
	["lantern", 1902, 92, false],

	# 5. The thicket: cracked logs stepping down to a scorched stump.
	["cracklog", 2046, 100, 52],
	["cracklog", 2120, 108, 52],
	["stump", 2194, 100, 48],
	["bolt", 2218, 100],
	["ground", 2264, 104, 170],
	["lantern", 2278, 104, false],
	["pile", 2326, 104, 2],
	["mango", 2398, 70],
	#    A hollow under a log bridge: a carving, right on a scorch mark.
	["ground", 2434, 136, 100],
	["log", 2448, 100, 66],
	["carving", 2484, 124, 1],
	["bolt", 2484, 136],
	["ground", 2534, 96, 150],
	["lantern", 2550, 96, false],

	# 6. Too wide for one chop: two in a row.
	["bolt", 2656, 96],
	["debris", 2684, -16, 140, {"volley": [[52, 0], [96, -50]], "per_player": 2, "every": 0.8, "catch": 186}],
	["ground", 2824, 92, 342],
	["bolt", 2872, 92],

	# 7. The calm before. The old trunks groan.
	["lantern", 2858, 92, false],

	# 8. RUN. The forest comes down behind the crew.
	["mango", 2998, 60],
	["pile", 3096, 92, 1],
	["cracklog", 3188, 96, 52],
	["cracklog", 3262, 100, 52],
	["ground", 3336, 104, 120],
	["stump", 3476, 90, 48],
	["stump", 3542, 76, 48],
	["stump", 3608, 62, 48],
	["log", 3678, 70, 56],
	#    A cracked log up to the last carving: worth a second, no more.
	["cracklog", 3664, 36, 36],
	["carving", 3722, 18, 2],
	["log", 3756, 78, 52],
	["ground", 3830, 86, 112],
	["bolt", 3878, 86],
	#    The last gap: chop across, or be caught.
	["debris", 3942, -26, 96, {"volley": [[46, 0], [72, -24]], "per_player": 2, "every": 0.6, "catch": 140}],
	["ground", 4038, 86, 150],
	["cracklog", 4210, 94, 52],
	["cracklog", 4284, 102, 52],
	#    A bridge of cracked logs, giving way one after another.
	["cracklog", 4358, 102, 52],
	["cracklog", 4430, 102, 52],
	["cracklog", 4502, 102, 52],
	["ground", 4576, 108, 440],
	["pile", 4656, 108, 2],

	# 9. Out through the treeline into the dawn. A village gate.
	["lantern", 4776, 108, false],
	["gate", 4916, 108],
	["exit", 4920, 108],
]


func spawn(level: Level, kind: String, e: Array, at: Vector2) -> Node:
	match kind:
		"ground":
			var ground := StormGround.new(e[3], e[1] / 7 + 200, TREELINE - at.x)
			level.add_platform(ground)
			return ground
		"cracklog":
			var crack := StormSnapLog.new(e[3], int(at.x))
			level.add_platform(crack)
			return crack
		"stump":
			var stump := SnappedTrunk.new(e[3], int(at.x))
			level.add_platform(stump)
			return stump
		"pile":
			var pile := LogPile.new(e[3], int(at.x))
			level.add_platform(pile)
			return pile
		"bolt":
			var spot := StrikeSpot.new()
			_storm(level).add_spot(spot)
			return spot
		"debris":
			var dropper := StormDropper.new(e[3], "debris", e[4] if e.size() > 4 else {})
			dropper.level = level
			return dropper
		"snag":
			_scenery(level).add_snag(at.x, int(at.y), int(at.x) * 31)
			return null
		"gate":
			return StormGate.new()
	return null


## The storm's director, made on first use (every machine has one).
func _storm(level: Level) -> StormDirector:
	if director == null or not is_instance_valid(director):
		StormSounds.register_all()
		director = StormDirector.new(level, self)
		level.add_child(director)
	return director


func _scenery(level: Level) -> StormDecor:
	if _decor == null or not is_instance_valid(_decor):
		_decor = StormDecor.new()
		level.add_child(_decor)
		level.move_child(_decor, 0)
	return _decor


func build(level: Level) -> void:
	_storm(level)
	_scenery(level).populate(0.0, CHASE_X - 380.0, 2202)
	level.add_child(StormForeground.new(width, TREELINE))


## The crew stands at the edge of the woods; lightning shows them the way.
func begin(level: Level) -> float:
	var storm := _storm(level)
	level.get_tree().create_timer(0.35, false).timeout.connect(func() -> void:
		if not is_instance_valid(storm):
			return
		storm.lightning(160.0, 0.0)
		storm.flash_x = 220.0
		Audio.play("thunder", -3.0))
	if Net.is_host():
		level.get_tree().create_timer(1.1, false).timeout.connect(func() -> void:
			if is_instance_valid(storm) and not storm._said.has("start"):
				storm._said["start"] = true
				storm._say("start", StormText.START))
	return 0.8


func tick(_level: Level, _delta: float) -> void:
	pass


func sky(backdrop_mat: ShaderMaterial, rays_mat: ShaderMaterial, _p: float, view: Vector2) -> Color:
	var x := view.x + 160.0
	dawn = smoothstep(TREELINE - 260.0, TREELINE + 140.0, x)
	var flash := director.flash if director else 0.0
	var warn := Vector2(160.0, 0.0)
	if director:
		for s in director.spots:
			var k := s.warning()
			if k > warn.y:
				warn = Vector2(s.global_position.x - view.x, k)
		backdrop_mat.set_shader_parameter("flash_x", director.flash_x)
		backdrop_mat.set_shader_parameter("far_flash", roundf(director.far_flash * 4.0) / 4.0)
		backdrop_mat.set_shader_parameter("far_x", director.far_x)
	var sun := Vector2(236.0, roundf(128.0 - 18.0 * dawn))
	backdrop_mat.set_shader_parameter("flash", roundf(flash * 4.0) / 4.0)
	backdrop_mat.set_shader_parameter("warn", warn)
	backdrop_mat.set_shader_parameter("dawn", dawn)
	grade_mix = dawn
	backdrop_mat.set_shader_parameter("forest", 1.0 - smoothstep(TREELINE - 60.0, TREELINE + 130.0, x))
	backdrop_mat.set_shader_parameter("sun", sun)
	backdrop_mat.set_shader_parameter("village_x", roundf(36.0 - (view.x - (width - 320.0)) * 0.1))
	rays_mat.set_shader_parameter("sun", sun)
	rays_mat.set_shader_parameter("ray_color", Vector3(1.0, 0.76, 0.5))
	rays_mat.set_shader_parameter("strength", 0.42 * smoothstep(0.3, 1.0, dawn))
	return NIGHT.lerp(DAWN_TINT, dawn).lerp(FLASH_TINT, flash * 0.65)


## Out of the level: a fall, or (in the chase) the forest coming down on you.
func is_out(pos: Vector2, _checkpoint: Vector2) -> bool:
	if pos.y > death_y:
		if director:
			director.lost_in_chase()
		return true
	return director != null and director.caught(pos)


func make_ambient() -> Node2D:
	return StormWeather.new(self)
