class_name LevelFalls
extends LevelDef
## Level 4: Waterfall Cliffside. North of the village the old path ends at a
## cliff, and the only way on is up beside the falls. The first real climb of
## the campaign: rocks jutting from a huge waterfall, spouts that gush on a
## steady beat, snapping logs wedged in the face and twigs washed over the
## edge for a chop-boost or two. At the top, the crew sees home for the first
## time: far across the valley, a tiny cabin by the lake with its lamp lit,
## and a dark cloud sitting squat over the water where no cloud should be.
##
## The camera climbs with the crew (camera = "vertical"): the level is one
## screen wide and eight tall. Progress is height, so the gorge drops away,
## the sky opens up and the swifts are left wheeling far below.

## The sun hangs high at midday, a little west of the falls (screen pixels).
const SUN := Vector2(64, 14)
const RAY := Color(1.0, 0.93, 0.74)
## The opening: hold on the summit, then sweep down the falls to the crew.
const OPEN_HOLD := 0.8
const OPEN_SWEEP := 3.4

## Everything said in this level (Story specs, see story.gd).
const LINES := {
	"arrive": [
		{"who": "barnaby", "text": "THE OLD PATH ENDS AT THE FALLS. ONLY WAY ON IS UP."},
		{"who": "pip", "text": "A PROPER CLIMB! LAST ONE UP'S A WET SOCK!", "else": "drop", "only": "crew"},
		{"who": "hilde", "text": "MIND THE SPOUTS. THEY DRIP BEFORE THEY GUSH.", "else": "barnaby"},
	],
	"summit": [
		{"who": "barnaby", "text": "THERE IT IS. HOME. MOSS WILL HAVE THE KETTLE ON."},
		# The first sight of the Old Squall, settled over the lake (the giants'
		# chief says so in Level 6).
		{"who": "hilde", "text": "THAT BLACK CLOUD, SQUATTING OVER THE LAKE. NO CLOUD SITS THAT STILL.", "else": "barnaby"},
		# The first hint of the hunger that drives Level 5. Pip's line; if Pip
		# isn't in the run, whichever crewmate is here says it (see _hungry()).
		{"who": "pip", "text": "CLOUD OR NO CLOUD, I'M STARVING. WHEN'S SUPPER?", "only": "crew"},
	],
}

var summit: FallsSummit
var _cabin_tex: Texture2D
var _lamp_t := 0.0
var _roar: AudioStreamPlayer
var _splashed := false


func _init() -> void:
	number = 4
	title = "WATERFALL CLIFFSIDE"
	subtitle = "BRIGHT MIDDAY"
	width = 320
	top = -1420.0
	bottom = 200.0
	death_y = 250.0
	start = Vector2(40, 150)
	camera = "vertical"
	camera_x = 160.0
	leash = 180.0
	music = "falls"
	grade = ["midday"]
	backdrop = preload("res://shaders/backdrops/falls.gdshader")
	forest = false
	foreground = "none"
	ambient = "none"
	layout = LAYOUT


## The climb, bottom to top. Rocks: ["rock", x, y, w] (y is the walkable top).
## Pours: ["pour", x, y, w, period, offset] (x, y: the spout's mouth; the
## water falls to the first rock below). Jump numbers: a full jump rises
## ~44px and carries ~48px sideways at 36px of rise; a chop-boost adds ~29px.
const LAYOUT := [
	# 0. The foot of the falls: the path ends at the plunge pool.
	["ledge", 0, 150, 112],
	["ledge", 238, 146, 82],
	["lantern", 16, 150, true],
	["birds", 170, 40, 4, 70, 12],
	["mango", 286, 128],
	["butterfly", 60, 126],
	["butterfly", 280, 118],
	# A way back up for anyone who tumbles down onto the far bank.
	["rock", 276, 116, 34],
	["rock", 238, 86, 26],
	["rock", 276, 56, 30],
	["rock", 240, 26, 24],

	# 1. Up the first rocks, then the first spout: it splashes down on a rock
	#    below the gap. Wait for it to pass, then jump.
	["rock", 66, 118, 50],
	["rock", 18, 88, 42],
	["mango", 36, 66],
	["rock", 64, 58, 60],
	["sign", 90, 58, "DRIP, THEN GUSH"],
	["rock", 122, 92, 30],
	["pour", 130, 4, 12, 3.6, 0.0],
	["rock", 150, 26, 38],
	["rock", 204, -6, 36],
	["rock", 252, -38, 50],
	["mango", 288, -58],
	["rock", 204, -72, 30],
	["rock", 150, -104, 36],
	["rock", 84, -134, 54],
	["lantern", 98, -134, false],

	# 2. Spouts pouring onto the very rock you jump from, a snapping log, and
	#    a carving tucked up on the right.
	["rock", 30, -164, 40],
	["pour", 62, -254, 12, 3.2, 0.7],
	["rock", 96, -196, 40],
	["birds", 110, -280, 3, 60, 10],
	["rock", 150, -228, 30],
	["snaplog", 196, -258, 36],
	["rock", 248, -290, 46],
	["pour", 244, -378, 12, 3.0, 1.9],
	["rock", 292, -330, 24],
	["carving", 304, -342, 0],
	["rock", 206, -322, 28],
	["rock", 144, -356, 40],
	["rock", 86, -388, 44],
	["lantern", 98, -388, false],

	# 3. Two spouts side by side, out of step: wait for them to line up.
	#    Then twigs come over the edge: chop one mid-jump to reach the ledge.
	["rock", 40, -420, 30],
	["rock", 122, -420, 32],
	["rock", 80, -452, 40],
	["pour", 124, -536, 9, 2.8, 0.0],
	["pour", 136, -536, 9, 3.4, 1.1],
	["rock", 150, -484, 24],
	["mango", 162, -506],
	["rock", 202, -516, 30],
	["sign", 218, -516, "CHOP IN THE AIR"],
	["birds", 200, -560, 4, 80, 12],
	["snaplog", 246, -548, 30],
	["rock", 226, -584, 22],
	["dropper", 192, -700, 16, "twig", {"lanes": [6, 12], "every": 0.8}],
	["rock", 160, -638, 40],
	["lantern", 186, -638, false],

	# 4. Smaller rocks, longer gaps. Twigs again, out right, for the brave.
	["pour", 156, -694, 10, 3.0, 0.4],
	["rock", 100, -674, 28],
	["rock", 150, -712, 20],
	["rock", 196, -748, 22],
	["snaplog", 236, -782, 28],
	["rock", 178, -816, 24],
	["pour", 174, -900, 10, 3.2, 2.2],
	["dropper", 222, -930, 18, "twig", {"lanes": [12, 16], "every": 0.8}],
	["rock", 244, -876, 20],
	["carving", 254, -888, 1],
	["birds", 120, -830, 3, 60, 10],
	["rock", 120, -846, 30],
	["rock", 86, -880, 24],
	["mango", 98, -896],
	["rock", 132, -912, 64],
	["lantern", 146, -912, false],

	# 5. The hard part: tiny rocks, a spout on every one, and at the last a
	#    pair of them, out of step, across one rock.
	["rock", 96, -944, 22],
	["pour", 114, -1030, 10, 2.8, 0.0],
	["rock", 148, -978, 22],
	["pour", 166, -1062, 10, 3.0, 1.0],
	["rock", 184, -1012, 40],
	["rock", 228, -976, 22],
	["pour", 204, -1060, 8, 2.6, 0.0],
	["pour", 216, -1060, 8, 3.3, 0.9],
	["rock", 246, -1046, 18],
	["rock", 200, -1080, 20],
	["birds", 210, -1100, 4, 70, 12],
	["rock", 150, -1112, 22],
	["mango", 160, -1128],
	["rock", 100, -1144, 26],
	["rock", 62, -1218, 16],
	["carving", 70, -1230, 2],
	["rock", 96, -1180, 40],
	["lantern", 108, -1180, false],

	# 6. Over the lip on a cracked log, and up to the cairn.
	["rock", 146, -1212, 24],
	["rock", 100, -1246, 28],
	["rock", 76, -1278, 74],
	["snaplog", 148, -1278, 58],
	["rock", 204, -1278, 58],
	["rock", 214, -1304, 46],
	["summit", 220, -1304],
	["butterfly", 110, -1296],
	["birds", 420, -1290, 5, 80, 8],
]


func spawn(level: Level, kind: String, e: Array, _at: Vector2) -> Node:
	match kind:
		"rock":
			var rock := FallsRock.new(e[3], level.entities.size() + 400)
			level.add_platform(rock)
			return rock
		"pour":
			var pour := FallsPour.new(e[3], e[4], e[5])
			pour.level = level
			return pour
		"birds":
			return FallsBirds.new(e[3], int(e[1]), Vector2(e[4], e[5]))
		"summit":
			summit = FallsSummit.new()
			summit.level = level
			summit.lines = _summit_lines()
			return summit
	return null


func build(level: Level) -> void:
	var holds: Array = []
	for e: Array in layout:
		if e[0] in ["rock", "snaplog"]:
			holds.append(Rect2(e[1], e[2], e[3], 8))
	FallsCliff.build_outline(holds)
	var cliff := FallsCliff.new()
	level.add_child(cliff)
	level.move_child(cliff, 0)
	for e: Array in layout:
		# Snapping logs are jammed into cracks in the rock at both ends...
		if e[0] == "snaplog" and e[2] > FallsCliff.PLATEAU_Y:
			_prop(level, FallsRock.bake_wedge(false), Vector2(e[1] - 4, e[2] - 5), 1)
			_prop(level, FallsRock.bake_wedge(true), Vector2(e[1] + e[3] - 3, e[2] - 5), 1)
		# ...and twigs wash over a lip of driftwood above each dropper.
		elif e[0] == "dropper":
			_prop(level, FallsRock.bake_drift(e[3], int(e[1] * 7 + e[2])), Vector2(e[1] - 5, e[2] - 8), 0)
	_cabin_tex = LevelFalls.bake_far_cabin()
	_register_sounds()
	_roar = AudioStreamPlayer.new()
	_roar.stream = LevelFalls.roar()
	_roar.bus = "SFX"
	_roar.volume_db = -14.0
	level.add_child(_roar)
	_roar.play()


func _prop(level: Level, tex: Texture2D, at: Vector2, z: int) -> void:
	var s := Sprite2D.new()
	s.texture = tex
	s.centered = false
	s.position = at
	s.z_index = z
	level.add_child(s)


## The crew arrives at the foot of the falls. The camera starts up at the
## summit and sweeps down the whole climb to them.
func begin(level: Level) -> float:
	if Net.is_host():
		level.get_tree().create_timer(OPEN_HOLD + OPEN_SWEEP - 0.6, false).timeout.connect(func() -> void:
			# The crew may have left the level before the sweep ended.
			if DialogueBox.instance and is_instance_valid(level) and level.active and level.clock < OPEN_HOLD + OPEN_SWEEP + 1.0:
				DialogueBox.instance.start("arrive", LINES["arrive"], {"pause": false}))
	return OPEN_HOLD + OPEN_SWEEP


func camera_focus(level: Level) -> Variant:
	var top_view := Vector2(camera_x, top + 90.0)
	if summit and summit.active:
		return summit.focus(top + 90.0)
	if not level.active:
		return top_view
	var t := level.clock - OPEN_HOLD
	if t > OPEN_SWEEP:
		return null
	var me := Lumberjack.local_player
	var to := Vector2(camera_x, clampf((me.global_position.y if me else start.y) - 30.0, top + 90.0, bottom - 90.0))
	return top_view.lerp(to, smoothstep(0.0, 1.0, t / OPEN_SWEEP)) if t > 0.0 else top_view


## Solo: tumble a screen below the last lantern (or into the pool) and you
## wake up at the lantern.
func is_out(pos: Vector2, checkpoint: Vector2) -> bool:
	return pos.y > death_y or pos.y > checkpoint.y + 190.0 or (pos.y > FallsCliff.POOL_Y + 10 and _over_pool(pos.x))


## Bright midday all the way up. The shafts of light are strongest down in
## the spray and soften as the sky opens out around the summit.
func sky(backdrop_mat: ShaderMaterial, rays_mat: ShaderMaterial, p: float, _view: Vector2) -> Color:
	backdrop_mat.set_shader_parameter("sun", SUN)
	backdrop_mat.set_shader_parameter("tilt", summit.opened() if summit else 0.0)
	backdrop_mat.set_shader_parameter("cabin_tex", _cabin_tex)
	backdrop_mat.set_shader_parameter("lamp", 0.8 + roundf(sin(_lamp_t * 7.0) + sin(_lamp_t * 17.0) * 0.5) * 0.1)
	rays_mat.set_shader_parameter("sun", SUN)
	rays_mat.set_shader_parameter("ray_color", Vector3(RAY.r, RAY.g, RAY.b))
	rays_mat.set_shader_parameter("strength", lerpf(0.34, 0.22, p))
	return Color(1.0, 0.99, 0.97)


func tick(level: Level, delta: float) -> void:
	_lamp_t += delta
	# The falls roar loudest at the foot and soften as the crew climbs.
	var me := Lumberjack.local_player
	if me and _roar:
		_roar.volume_db = lerpf(-9.0, -20.0, clampf((FallsCliff.POOL_Y - me.global_position.y) / 900.0, 0.0, 1.0))
		# A splash for anyone who falls into the plunge pool.
		var in_pool := me.global_position.y > FallsCliff.POOL_Y and _over_pool(me.global_position.x)
		if in_pool and not _splashed:
			Audio.play("splash", -2.0)
			Fx.burst(level, Vector2(me.global_position.x, FallsCliff.POOL_Y), "dot", 16, 0.7, Fx.WATER,
				{"spread": 50.0, "speed": Vector2(40, 110), "gravity": Vector2(0, 320)})
		_splashed = in_pool


func _over_pool(x: float) -> bool:
	return x > FallsCliff.POOL_X.x and x < FallsCliff.POOL_X.y


## Fine spray drifting up through the light.
func make_ambient() -> Node2D:
	var p := CPUParticles2D.new()
	p.texture = Sprites.tex("dot")
	p.amount = 24
	p.lifetime = 8.0
	p.preprocess = 8.0
	p.local_coords = false
	p.position = Vector2(0, 100)
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(170, 10)
	p.direction = Vector2(0.2, -1)
	p.spread = 30.0
	p.initial_velocity_min = 6.0
	p.initial_velocity_max = 16.0
	p.gravity = Vector2(1, -2)
	p.tangential_accel_min = -3.0
	p.tangential_accel_max = 3.0
	p.color_initial_ramp = Fx.palette_ramp(["ffffff", "e8f6ff", "fff2b0"])
	var fade := Gradient.new()
	fade.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	fade.offsets = PackedFloat32Array([0.0, 0.2, 0.6, 0.85])
	fade.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0.7), Color(1, 1, 1, 0.45), Color(1, 1, 1, 0)])
	p.color_ramp = fade
	p.z_index = 9
	return p


## The summit lines for this crew: the hungry line goes to Pip if he's here,
## else to Hilde or Otto, and is dropped in a solo run.
static func _summit_lines() -> Array:
	var out: Array = []
	for spec: Dictionary in LINES["summit"]:
		var line := spec.duplicate()
		if line.get("who") == "pip":
			line["who"] = LevelFalls._hungry()
		out.append(line)
	return out


static func _hungry() -> String:
	var crew := Net.crew()
	for jack: int in [Crew.PIP, Crew.HILDE, Crew.OTTO]:
		if jack in crew:
			return Crew.KEYS[jack]
	return "pip"


func _register_sounds() -> void:
	if not Audio.has_sfx("gush"):
		Audio.register("gurgle", Audio._join([Audio._sweep("triangle", 0.18, 160.0, 240.0, 0.3, 14.0), Audio._noise(0.3, 0.12, 3, true)]))
		Audio.register("gush", Audio._join([Audio._noise(0.7, 0.32, 1, true), Audio._thump(0.2, 0.3)]))
		Audio.register("splash", Audio._join([Audio._noise(0.22, 0.4, 2, false), Audio._sweep("triangle", 0.1, 600.0, 220.0, 0.25)]))


## The waterfall's roar: deep, soft noise that loops seamlessly.
static func roar() -> AudioStreamWAV:
	var sr := 22050
	var n := sr * 2
	var pcm := PackedFloat32Array()
	pcm.resize(n)
	var lp := 0.0
	var lp2 := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for i in n:
		lp += (rng.randf_range(-1.0, 1.0) - lp) * 0.08
		lp2 += (lp - lp2) * 0.2
		pcm[i] = lp2 * 1.6
	# Crossfade the ends so the loop has no seam.
	var fade := 2000
	for i in fade:
		var k := float(i) / fade
		pcm[i] = pcm[i] * k + pcm[n - fade + i] * (1.0 - k)
	var bytes := PackedByteArray()
	bytes.resize((n - fade) * 2)
	for i in n - fade:
		bytes.encode_s16(i * 2, int(clampf(pcm[i], -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sr
	wav.data = bytes
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = n - fade
	return wav


## Home, seen from a mountaintop: a log cabin no bigger than a thumbnail,
## shingled roof, stone chimney, two warm windows.
static func bake_far_cabin() -> ImageTexture:
	var rows := [
		"..........cc.",
		"......R...cc.",
		".....RRR..cc.",
		"....RRRRR.cc.",
		"...RRRRRRRRR.",
		"..RRRRRRRRRRR",
		"...WWWWWWWWW.",
		"...WLWWdWWLW.",
		"...WWWWdWWWW.",
		"..wwwwwwwwwww",
	]
	var pal := {
		"R": Color("c0703a"), "c": Color("8b8378"), "W": Color("9a6234"),
		"w": Color("5e3a22"), "L": Color("ffd76a"), "d": Color("4a2a16"),
	}
	return Sprites.make(rows, pal)
