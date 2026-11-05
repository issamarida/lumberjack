class_name CragRock
extends Ledge
## Stormcrag: the last high ridge above the lake. Bare granite instead of
## earth, the same boulder tile as every pillar but cold and slate-dark,
## with wind-flattened heather on top, rime in the cracks, and rain pooling
## in the hollows (rings bloom in the puddles while it rains).
##
## A "crumbly" one is a piece of the crag's edge that the storm can tear
## away (Phase 3 of the fight): the host says when, every machine shakes it
## for WARN seconds on the shared clock, then it drops into the void. It can
## be put back (a restarted phase) and is never part of the aftermath.

const WARN := 1.6 * BrittleBranch.QUICK
const ROCK_RAMP := [Color("26243a"), Color("343149"), Color("433f58"), Color("555069"), Color("6b6580")]
const MORTAR_C := Color("1a1828")
const LIT := Color("9c96b6")
const DARK_EDGE := Color("1f1d2e")
const HEATHER := [Color("8a4f78"), Color("6b3d60"), Color("4f3048"), Color("a7678e")]
const BENT := [Color("6e7448"), Color("565c3a"), Color("80885a")]
const RIME := Color("dfe8f4")
const PUDDLE := Color("4a5478")
const PUDDLE_HI := Color("a9b4d6")

var crumbly := false
## Level clock the crumbly piece goes at (INF: holding).
var collapse_at := INF
## How wet the top looks (rain rings) 0..1, set by the level each frame.
static var wet := 1.0

var _puddles: Array[Vector2] = []
var _col: CollisionShape2D
var _gone := false
var _fall := 0.0


func _init(w := 100, s := 0, can_crumble := false) -> void:
	super(w, s)
	crumbly = can_crumble


func _ready() -> void:
	_h = Ledge.depth() - position.y
	var shape := RectangleShape2D.new()
	shape.size = Vector2(width, _h)
	_col = CollisionShape2D.new()
	_col.shape = shape
	_col.position = Vector2(width / 2.0, _h / 2.0)
	add_child(_col)
	_tex = CragRock.bake_crag(width, int(_h), seed_id, _puddles, crumbly)
	_t = seed_id * 0.7


func _physics_process(delta: float) -> void:
	_t += delta
	if not crumbly:
		return
	var level := Level.current
	var now := level.clock if level else 0.0
	if not _gone and now >= collapse_at:
		_drop()
	if _gone and _fall < 3.0:
		_fall += delta
	# Pale grit trickling out of the seams while it shakes.
	if warning() > 0.0 and randf() < 0.25:
		Fx.burst(get_parent(), global_position + Vector2(randf_range(0, width), 6), "dot", 2, 0.5, ["b5a38c", "d8c4a3"], {
			"dir": Vector2.DOWN, "spread": 20.0, "speed": Vector2(10, 30), "gravity": Vector2(0, 260)})


func _process(_delta: float) -> void:
	queue_redraw()


func is_solid() -> bool:
	return not _gone


## Host's word: the edge goes at level clock `at` (shaking until then).
func crumble_at(at: float) -> void:
	if _gone:
		return
	collapse_at = at
	var me := Lumberjack.local_player
	if me == null or absf(me.global_position.x - global_position.x) < 260.0:
		Audio.play("sq_rattle", -4.0)


## Back as it was (a phase starting over).
func restore() -> void:
	collapse_at = INF
	_gone = false
	_fall = 0.0
	visible = true
	_col.set_deferred("disabled", false)


## 0 while holding, rising to 1 over the warning before it goes.
func warning() -> float:
	var level := Level.current
	if is_inf(collapse_at) or _gone or level == null:
		return 0.0
	return clampf(1.0 - (collapse_at - level.clock) / WARN, 0.0, 1.0)


func _drop() -> void:
	_gone = true
	_fall = 0.0
	_col.set_deferred("disabled", true)
	var parent := get_parent()
	for k in 3:
		Fx.rubble(parent, global_position + Vector2(width * (k + 0.5) / 3.0, 4), Vector2(width / 6.0, 3))
	Fx.burst(parent, global_position + Vector2(width / 2.0, 0), "puff", 10, 1.1, ["6b6580", "555069", "9c96b6"], {
		"spread": 80.0, "speed": Vector2(10, 30), "gravity": Vector2(0, -10), "damping": Vector2(10, 20), "extents": Vector2(width / 2.0, 2)})
	var me := Lumberjack.local_player
	if me == null or absf(me.global_position.x - global_position.x) < 300.0:
		Audio.play("sq_crumble", -2.0)


func _draw() -> void:
	var at := Vector2(-LIP, -TUFT)
	var warn := warning()
	if _gone:
		# The slab drops away into the dark, tipping as it goes.
		if _fall < 1.2:
			var drop := 0.5 * 420.0 * _fall * _fall
			draw_set_transform(Vector2(width / 2.0, drop), _fall * 0.5, Vector2.ONE)
			draw_texture(_tex, at - Vector2(width / 2.0, 0), Color(1, 1, 1, 1.0 - _fall / 1.2))
			draw_set_transform(Vector2.ZERO)
		return
	if warn > 0.0:
		# It shudders, faster as it goes, and its cracks glow with the storm.
		var k := int(_t * lerpf(14.0, 30.0, warn))
		at += Vector2(1 if k % 2 == 0 else -1, 1 if k % 3 == 0 else 0) * (1.0 if warn > 0.3 else 0.0)
	draw_texture(_tex, at)
	draw_texture_rect(Ledge.depth_fade(), Rect2(-LIP, 0, width + LIP * 2, _h), true)
	if crumbly:
		_draw_cracks(at, warn)
	if wet > 0.05:
		_draw_rings()


## Crumbly pieces show where they will break: a jagged seam at each end that
## glows with the storm's light once it starts to go.
func _draw_cracks(at: Vector2, warn: float) -> void:
	var seam := Color(0.07, 0.06, 0.1).lerp(Color(0.75, 0.68, 1.0), warn)
	for side: int in [0, width - 1]:
		for y in range(0, 30):
			var x := side + (1 if (y / 3) % 2 == 0 else 0) * (1 if side == 0 else -1)
			draw_rect(Rect2(at.x + LIP + x, at.y + TUFT + y, 1, 1), seam)


## Rain rings in the puddles: a splash, then a ring spreading out.
func _draw_rings() -> void:
	for i in _puddles.size():
		var phase := fmod(_t * 1.3 + i * 0.61, 1.0)
		var p := _puddles[i] + Vector2(-LIP, -TUFT)
		var c := Color(PUDDLE_HI, wet)
		if phase < 0.12:
			draw_rect(Rect2(p + Vector2(0, -1), Vector2.ONE), c)
		elif phase < 0.3:
			draw_rect(Rect2(p + Vector2(-1, 0), Vector2.ONE), c)
			draw_rect(Rect2(p + Vector2(1, 0), Vector2.ONE), c)
		elif phase < 0.45:
			draw_rect(Rect2(p + Vector2(-2, 0), Vector2.ONE), Color(c, c.a * 0.6))
			draw_rect(Rect2(p + Vector2(2, 0), Vector2.ONE), Color(c, c.a * 0.6))


## Granite: the shared boulder tile turned to cold slate, a rime-touched top
## edge of flat stone, heather and wind-bent grass in tufts, a few puddles.
static func bake_crag(w: int, h: int, s: int, puddles: Array[Vector2], crumbly := false) -> ImageTexture:
	var rng := RandomNumberGenerator.new()
	rng.seed = s * 7717 + w
	var iw := w + LIP * 2
	var img := Image.create_empty(iw, h + TUFT, false, Image.FORMAT_RGBA8)
	var top := TUFT
	# Granite in rough courses, like a tor: slabs of uneven length and depth,
	# their tops tilted a little, lit along the top, a dark bedding plane
	# under each, softer joints between, flecked with feldspar.
	img.fill_rect(Rect2i(LIP, top + 3, iw - LIP * 2, h - 3), MORTAR_C)
	var y := top + 3
	var course := 0
	while y < top + h:
		var bh := rng.randi_range(5, 11)
		var x := LIP - rng.randi_range(0, 18)
		var shade: int = clampi(3 - course / 2, 1, 3)
		while x < iw - LIP:
			var bw := rng.randi_range(12, 34)
			var tilt := rng.randi_range(-1, 1)
			var depth := bh + rng.randi_range(-1, 1)
			var tone := clampi(shade + (1 if rng.randf() < 0.2 else 0) - (1 if rng.randf() < 0.2 else 0), 1, 3)
			for bx in bw:
				var y0 := y + roundi(tilt * float(bx) / bw)
				for by in depth:
					var px := x + bx
					var py := y0 + by
					if px < LIP or px >= iw - LIP or py < top + 3 or py >= top + h:
						continue
					var corner := (bx == 0 or bx == bw - 1) and (by == 0 or by == depth - 1)
					if corner:
						continue
					var col: Color = ROCK_RAMP[tone]
					if by == 0:
						col = ROCK_RAMP[tone + 1]
					elif by == depth - 1:
						col = MORTAR_C
					elif bx == bw - 1:
						col = ROCK_RAMP[tone - 1]
					elif rng.randf() < 0.05:
						col = ROCK_RAMP[tone + 1] if rng.randf() < 0.5 else ROCK_RAMP[tone - 1]
					img.set_pixel(px, py, col)
			x += bw
		y += bh
		course += 1
	# A fracture or two running down through the courses.
	for i in maxi(1, w / 60):
		var fx := rng.randi_range(LIP + 4, iw - LIP - 5)
		for fy in range(top + 4, mini(top + h, top + rng.randi_range(30, 90))):
			Branch.put(img, fx, fy, MORTAR_C)
			if rng.randf() < 0.25:
				fx += rng.randi_range(-1, 1)
	for yy in range(top, top + h):
		# A ragged silhouette: the sides step in and out as they go down.
		var inset := LIP + (1 if rng.randf() < 0.3 else 0)
		for xx in range(LIP, inset):
			img.set_pixel(xx, yy, Color.TRANSPARENT)
			img.set_pixel(iw - 1 - xx, yy, Color.TRANSPARENT)
		img.set_pixel(inset, yy, LIT if yy < top + 60 else ROCK_RAMP[3])
		img.set_pixel(iw - inset - 1, yy, DARK_EDGE)
	# Seams of rime where the frost got into the cracks.
	for i in maxi(1, w / 24):
		var cx := rng.randi_range(LIP + 3, iw - LIP - 4)
		var cy := top + rng.randi_range(6, 34)
		for k in rng.randi_range(4, 12):
			Branch.put(img, cx, cy + k, MORTAR_C)
			if k % 3 == 0:
				Branch.put(img, cx + 1, cy + k, RIME)
			cx += rng.randi_range(-1, 1)
	# The top: a flat edge of stone, lit by the storm, with rime on its lip.
	img.fill_rect(Rect2i(LIP - 1, top, iw - LIP * 2 + 2, 1), LIT)
	img.fill_rect(Rect2i(LIP - 1, top + 1, iw - LIP * 2 + 2, 2), ROCK_RAMP[3])
	for x in range(LIP - 1, iw - LIP + 1):
		if rng.randf() < 0.18:
			Branch.put(img, x, top, RIME)
		if rng.randf() < 0.3:
			Branch.put(img, x, top + 2, ROCK_RAMP[2])
	# Heather and wind-bent grass in clumps, all leaning the same way.
	var x0 := LIP + rng.randi_range(0, 6)
	while x0 < iw - LIP - 2:
		var span := rng.randi_range(4, 11)
		var heather := rng.randf() < 0.55
		for k in span:
			var x := x0 + k
			if x >= iw - LIP:
				break
			var tall := rng.randi_range(1, 3) if k > 0 and k < span - 1 else 1
			for j in tall:
				var lean := 1 if j == 2 else 0
				var col: Color = HEATHER[(k + j) % 3] if heather else BENT[(k + j) % 2]
				Branch.put(img, x - lean, top - 1 - j, col)
			if heather and rng.randf() < 0.25:
				Branch.put(img, x, top - 1 - tall, HEATHER[3])
			Branch.put(img, x, top, HEATHER[2] if heather else BENT[1])
		x0 += span + rng.randi_range(6, 20)
	# Puddles catching the stormy sky.
	if not crumbly:
		for i in maxi(1, w / 64):
			var px := rng.randi_range(LIP + 6, maxi(LIP + 7, iw - LIP - 16))
			var pw := rng.randi_range(5, 10)
			for k in pw:
				img.set_pixel(px + k, top, PUDDLE if k % 4 != 1 else PUDDLE_HI)
				img.set_pixel(px + k, top + 1, ROCK_RAMP[1])
				for j in 2:
					if img.get_pixel(px + k, top - 1 - j).a > 0.0:
						img.set_pixel(px + k, top - 1 - j, Color.TRANSPARENT)
			puddles.append(Vector2(px + pw / 2, top))
	return ImageTexture.create_from_image(img)
