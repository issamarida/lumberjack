class_name CaveLights
extends Node2D
## Keeps the cave's lights in order, on every machine.
##
## Lanterns: every lumberjack (this machine's and everyone else's) carries a
## tiny lantern at the hip, about two tiles of warm light. The crew belongs to
## Main and travels from level to level, so the lanterns belong to the level
## instead: this node follows each lumberjack every frame and is freed with
## the cave. A crew of four sees a little more together, but never the next
## rock: for that they still need the crystals.
##
## Glow-worms: every lip of solid rock (the "cave_footing" group: CaveRock,
## CaveShelf) is home to a few amber glow-worms, clustered at its two ends.
## Any light that reaches them (the "cave_waker" group: crystals, shards,
## bells, bridges, moths, lightning, lanterns) wakes them, and they glow on in
## steps for a moment after it goes (CaveLight.wake). So in the dark the
## edges you just saw stay marked a little longer, a warm glint means
## "you can land here", and loose rock, which they shun, never glints.
## A waker answers wake_point() (global), wake_reach() (px) and
## wake_level() (0..1); footing answers worm_spots() (global pixels, the
## first two of each are the end clusters) and worm_span() (its top, global).
##
## Budget: only the crew's lanterns, plus the crystals (and lit checkpoint
## lanterns) near the camera, may light up at once: about ten lights at
## most, well inside the 16 the Compatibility renderer allows per sprite.
##
## It also dresses the cave's odds and ends: stalactites get a glowing tip and
## a long trickle of grit in the lantern light, checkpoint lanterns really
## shine, mangoes glow warm (breadcrumbs along the jumps), sparkles glow, and
## the leaves a landing kicks up become grit.

## Crystal lights farther than this from the camera are switched off.
const CULL := 340.0
## A lit checkpoint lantern's pool of light.
const CHECKPOINT_RADIUS := 40
const CHECKPOINT_BANDS := [[0.4, 0.9], [0.7, 0.5], [1.0, 0.2]]
## A lantern stirs the glow-worms this close to it.
const LANTERN_WAKE := 26.0
const LANTERN_LEVEL := 0.45

var level: Level
## x -> 0..1, how dark the cave is there (LevelCave sets it).
var darkness: Callable
## This frame, near the camera: the brightest crystal flash, and how charged
## the crystals look before the next one (the backdrop shines along).
var flash := 0.0
var charge := 0.0
## This frame, near the camera: how brightly a bell is ringing, and its
## colour (the geode in the backdrop rings along).
var bell := 0.0
var bell_color := Color(0.62, 0.42, 1.0)
var _carried := {}          # Lumberjack -> PointLight2D
var _hips: Node2D
var _worms: Node2D
var _checkpoints: Array = []  # [Lantern, PointLight2D]
var _stalactites: Array = []  # [Faller, CPUParticles2D]
var _crystals: Array = []
var _shards: Array = []
var _wakers: Array = []       # this frame: [point, reach, level]
var _woken: Array = []        # this frame: [footing, level]
var _crew_root: Node
var _last_pulse := -1
var _drip_t := 3.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_hips = Node2D.new()
	_hips.z_index = 3
	_hips.material = CaveLight.unshaded()
	_hips.draw.connect(_draw_hips)
	add_child(_hips)
	_worms = Node2D.new()
	_worms.z_index = 1
	_worms.material = CaveLight.unshaded()
	_worms.draw.connect(_draw_worms)
	add_child(_worms)
	for child in level.get_children():
		_adopt(child)
	level.child_entered_tree.connect(_on_child)
	_crew_root = level.get_parent().get_node_or_null("Crew") if level.get_parent() else null
	if _crew_root:
		_crew_root.child_entered_tree.connect(_on_child)


func _exit_tree() -> void:
	if _crew_root and is_instance_valid(_crew_root) and _crew_root.child_entered_tree.is_connected(_on_child):
		_crew_root.child_entered_tree.disconnect(_on_child)


func _process(delta: float) -> void:
	var cam := get_viewport().get_camera_2d()
	var center := cam.get_screen_center_position() if cam else Vector2.ZERO
	_follow_crew()
	_cull_and_measure(center)
	_wake_worms(center)
	_dust()
	_sounds(center, delta)
	_hips.queue_redraw()
	_worms.queue_redraw()


# --- lanterns on the crew ---------------------------------------------------------

func _follow_crew() -> void:
	var seen := {}
	for node in get_tree().get_nodes_in_group("player"):
		var j := node as Lumberjack
		if j == null:
			continue
		seen[j] = true
		var light: PointLight2D = _carried.get(j)
		if light == null:
			light = CaveLight.lantern()
			add_child(light)
			_carried[j] = light
		light.position = _lantern_at(j) + (Vector2.ZERO if j.bubbled else Vector2(0, 2))
		# Lit as the level begins: three quick steps up, then a candle flicker.
		var on := ceilf(clampf((level.clock - 0.25) / 0.45, 0.0, 1.0) * 3.0) / 3.0 if level.active else 0.0
		var flicker := 0.92 if sin(level.clock * 13.0 + j.jack) + sin(level.clock * 31.0) > 1.2 else 1.0
		var dark: float = darkness.call(j.global_position.x) if darkness.is_valid() else 1.0
		light.energy = on * flicker * clampf(dark * 1.4, 0.0, 1.0)
		light.enabled = light.energy > 0.02 and j.visible
	for j: Variant in _carried.keys():
		if not is_instance_valid(j) or not seen.has(j):
			(_carried[j] as PointLight2D).queue_free()
			_carried.erase(j)


## Where the lantern swings: in the hand away from the axe, at the hip.
func _lantern_at(j: Lumberjack) -> Vector2:
	if j.bubbled:
		return j.global_position.round()
	var bob := 1.0 if absf(j.velocity.x) > 12.0 and int(level.clock * 8.0 + j.jack) % 2 == 0 else 0.0
	return (j.global_position + Vector2(-j.facing * 6, -8 + bob)).round()


func _draw_hips() -> void:
	var tex := CaveArt.hip_lantern()
	for key: Variant in _carried.keys():
		if not is_instance_valid(key):
			continue
		var j: Lumberjack = key
		if j.bubbled or not j.visible or j.pose != "":
			continue
		var at := _lantern_at(j)
		_hips.draw_texture(tex, at - Vector2(1, 0))
		_hips.draw_rect(Rect2(at + Vector2(0, -2), Vector2(1, 2)), Color("6b4a24"))


# --- crystals: who may shine, and how bright it is round here -----------------------

func _cull_and_measure(center: Vector2) -> void:
	flash = 0.0
	charge = 0.0
	bell = 0.0
	for c: CaveCrystal in _crystals:
		var d := absf(c.global_position.x - center.x)
		c.allow_light = d < CULL
		if darkness.is_valid():
			c.light_scale = clampf(darkness.call(c.global_position.x) * 1.5, 0.4, 1.0)
		if d < 260.0:
			flash = maxf(flash, c.light_level)
			charge = maxf(charge, CaveLight.charge_at(level.clock, c.offset))
	for s: CaveShard in _shards:
		var d := absf(s.global_position.x - center.x)
		s.allow_light = d < CULL
		if d < 260.0:
			flash = maxf(flash, s.light_level)
	for b in get_tree().get_nodes_in_group("cave_bell"):
		var bl := b as CaveBell
		var d := absf(bl.global_position.x - center.x)
		bl.allow_light = d < CULL
		if d < 300.0 and bl.light_level > bell:
			bell = bl.light_level
			bell_color = bl.palette()[3]
	for cp: Array in _checkpoints:
		var lantern: Lantern = cp[0]
		var light: PointLight2D = cp[1]
		var dark: float = darkness.call(lantern.global_position.x) if darkness.is_valid() else 1.0
		light.enabled = lantern.is_lit and absf(lantern.global_position.x - center.x) < CULL and dark > 0.05
		light.energy = clampf(dark * 1.3, 0.0, 1.0) * (0.9 if int(level.clock * 9.0) % 7 == 0 else 1.0)


# --- glow-worms -------------------------------------------------------------------

## How awake the glow-worms on a stretch of rock top (global) are, 0..1.
func wake_at(span: Rect2) -> float:
	var best := 0.0
	for w: Array in _wakers:
		var p: Vector2 = w[0]
		var nearest := Vector2(clampf(p.x, span.position.x, span.end.x), clampf(p.y, span.position.y, span.end.y))
		if p.distance_to(nearest) <= float(w[1]):
			best = maxf(best, float(w[2]))
	return best


## Every light near the camera, this frame: [point, reach, level].
func _gather_wakers(center: Vector2) -> void:
	_wakers.clear()
	for node in get_tree().get_nodes_in_group("cave_waker"):
		var n2 := node as Node2D
		if n2 == null or not n2.is_visible_in_tree():
			continue
		var p: Vector2 = node.call("wake_point")
		if absf(p.x - center.x) > 420.0:
			continue
		var lv: float = node.call("wake_level")
		if lv > 0.0:
			_wakers.append([p, float(node.call("wake_reach")), lv])
	# The crew's own lanterns stir the worms nearest them.
	for key: Variant in _carried.keys():
		var light: PointLight2D = _carried[key]
		if is_instance_valid(key) and light.enabled:
			_wakers.append([light.position, LANTERN_WAKE, LANTERN_LEVEL])
	for cp: Array in _checkpoints:
		var light: PointLight2D = cp[1]
		if light.enabled:
			_wakers.append([light.position, float(CHECKPOINT_RADIUS), 0.7])


func _wake_worms(center: Vector2) -> void:
	_gather_wakers(center)
	_woken.clear()
	var view := Rect2(center - Vector2(180, 110), Vector2(360, 220))
	for node in get_tree().get_nodes_in_group("cave_footing"):
		var span: Rect2 = node.call("worm_span")
		if not view.intersects(span.grow(4)):
			continue
		var lv := wake_at(span)
		if lv > 0.0:
			_woken.append([node, lv])


func _draw_worms() -> void:
	for pair: Array in _woken:
		var node: Node = pair[0]
		if not is_instance_valid(node):
			continue
		var lv: float = pair[1]
		var core := CaveLight.WORM_HI if lv >= 0.95 else (CaveLight.WORM if lv >= 0.45 else CaveLight.WORM_DIM)
		var a := 1.0 if lv >= 0.6 else (0.85 if lv >= 0.4 else 0.7)
		var spots: PackedVector2Array = node.call("worm_spots")
		for i in spots.size():
			var p := spots[i]
			# The clusters at each end shine brightest: they mark the edge.
			var c := core if i < 6 else (CaveLight.WORM if lv >= 0.95 else CaveLight.WORM_DIM)
			_worms.draw_rect(Rect2(p, Vector2.ONE), Color(c, a))


# --- sounds -----------------------------------------------------------------------

func _sounds(center: Vector2, delta: float) -> void:
	# A soft chime as the nearest crystal flashes, picking a note of the
	# chord the music is playing under it.
	var near: CaveCrystal
	var best := 300.0
	for c: CaveCrystal in _crystals:
		var d := absf(c.global_position.x - center.x)
		if d < best:
			best = d
			near = c
	if near:
		var i := CaveLight.pulse_index(level.clock, near.offset)
		if i != _last_pulse and CaveLight.pulse_phase(level.clock, near.offset) < 0.1:
			if _last_pulse >= 0 and level.active:
				Audio.play_note("chime_soft", CaveLight.chime_note(level.clock, i), lerpf(-11.0, -20.0, best / 300.0))
			_last_pulse = i
	# Water drips somewhere in the dark.
	_drip_t -= delta
	if _drip_t <= 0.0:
		_drip_t = _rng.randf_range(2.0, 6.0)
		var dark: float = darkness.call(center.x) if darkness.is_valid() else 1.0
		if dark > 0.5 and level.active:
			Audio.play_note("drip", _rng.randf_range(-3.0, 4.0), _rng.randf_range(-22.0, -14.0))


# --- adopting the cave's odds and ends ------------------------------------------------

func _on_child(node: Node) -> void:
	_adopt(node)


func _adopt(node: Node) -> void:
	if node is CPUParticles2D:
		_restyle(node)
	elif node is ChainPop:
		(node as CanvasItem).material = CaveLight.unshaded()
	elif node is CaveCrystal:
		if (node as CaveCrystal).dead:
			return
		_crystals.append(node)
		node.tree_exiting.connect(func() -> void: _crystals.erase(node))
	elif node is CaveShard:
		_shards.append(node)
		node.tree_exiting.connect(func() -> void: _shards.erase(node))
	elif node is Faller or node is Lantern or node is Carving or node is Mango:
		if node.is_node_ready():
			_dress(node)
		else:
			node.ready.connect(_dress.bind(node), CONNECT_ONE_SHOT)


func _dress(node: Node) -> void:
	if not is_instance_valid(node):
		return
	if node is Faller and (node as Faller).kind == "stalactite":
		_dress_stalactite(node)
	elif node is Lantern:
		_glows_shine(node)
		var light := CaveLight.make(CHECKPOINT_RADIUS, CHECKPOINT_BANDS, Color(1.0, 0.78, 0.45))
		light.position = (node as Node2D).position + Vector2(4, -12)
		add_child(light)
		_checkpoints.append([node, light])
	elif node is Carving:
		_glows_shine(node)
		for child in node.get_children():
			if child is Sprite2D:
				(child as Sprite2D).material = CaveLight.unshaded()
	elif node is Mango:
		_dress_mango(node)


## A mango glows warm in the dark, so a row of them traces a jump's arc.
func _dress_mango(m: Mango) -> void:
	for child in m.get_children():
		if child is Sprite2D:
			var spr := child as Sprite2D
			spr.material = CaveLight.unshaded()
			var halo := Sprite2D.new()
			halo.texture = CaveArt.halo(8, CaveLight.WORM, 0.13)
			halo.material = CaveLight.glow()
			halo.show_behind_parent = true
			spr.add_child(halo)
			break


## A falling stalactite: our own slate-and-crystal look, a self-lit tip so
## you can see it drop in the dark, grit trickling down all the way to the
## floor while it hangs, and a crack you can hear.
func _dress_stalactite(f: Faller) -> void:
	for child in f.get_children():
		if child is Sprite2D:
			(child as Sprite2D).texture = CaveArt.stalactite()
			var tip := Sprite2D.new()
			tip.texture = CaveArt.stalactite_tip()
			tip.material = CaveLight.unshaded()
			child.add_child(tip)
			var halo := Sprite2D.new()
			halo.texture = CaveArt.halo(6, CaveArt.CRYSTAL[3], 0.2)
			halo.material = CaveLight.glow()
			halo.position = Vector2(0, 3)
			child.add_child(halo)
			break
	var floor_y := level.surface_below(f.position.x, f.position.y + 6.0)
	var drop := clampf((floor_y if not is_inf(floor_y) else f.position.y + 160.0) - f.position.y, 30.0, 220.0)
	var dust := CPUParticles2D.new()
	dust.texture = Sprites.tex("dot")
	dust.amount = 10
	dust.lifetime = sqrt(2.0 * drop / 300.0)
	dust.local_coords = false
	dust.position = Vector2(0, 5)
	dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	dust.emission_rect_extents = Vector2(2, 0.5)
	dust.direction = Vector2.DOWN
	dust.spread = 4.0
	dust.initial_velocity_min = 0.0
	dust.initial_velocity_max = 8.0
	dust.gravity = Vector2(0, 300)
	dust.color_initial_ramp = Fx.palette_ramp(["c4cbe0", "9aa3bd", "6d7590"])
	dust.z_index = 5
	f.add_child(dust)
	_stalactites.append([f, dust])
	var me := Lumberjack.local_player
	if me and me.global_position.distance_to(f.global_position) < 240.0:
		Audio.play("crack", lerpf(-3.0, -13.0, me.global_position.distance_to(f.global_position) / 240.0))


func _dust() -> void:
	for i in range(_stalactites.size() - 1, -1, -1):
		var pair: Array = _stalactites[i]
		if not is_instance_valid(pair[0]):
			_stalactites.remove_at(i)
			continue
		(pair[1] as CPUParticles2D).emitting = (pair[0] as Faller).state == Faller.State.HANG


## Glows (additive sprites) shine by themselves, so lanterns and carvings
## still show as a warm halo in the dark.
func _glows_shine(node: Node) -> void:
	for child in node.get_children():
		if child is Sprite2D:
			var mat := (child as Sprite2D).material as CanvasItemMaterial
			if mat and mat.blend_mode == CanvasItemMaterial.BLEND_MODE_ADD:
				(child as Sprite2D).material = CaveLight.glow()
		_glows_shine(child)


## Leaves don't grow down here: a landing kicks up grit instead. Sparkles
## glow by themselves.
func _restyle(p: CPUParticles2D) -> void:
	if p.texture == Sprites.tex("leaf"):
		p.texture = Sprites.tex("dot")
		p.color_initial_ramp = Fx.palette_ramp(["6d7590", "41465d", "9aa3bd", "555b75"])
		p.gravity = Vector2(0, 160)
	elif p.texture == Sprites.tex("plus"):
		p.material = CaveLight.unshaded()
