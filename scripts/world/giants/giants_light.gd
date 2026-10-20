class_name GiantsLight
extends Node2D
## Morning sun in the giants' wood, in the world rather than painted over
## it. The living giants' boughs hang overhead (a canopy of heavy leaf with
## real gaps in it), and where there is a gap, a shaft of sun comes slanting
## down through the misty air, at the sun's angle, until it meets something
## solid: a bank, a stump, the fallen giant, a trunk. There it stops, and
## lights what it falls on (a warm pool on the grass or a stripe up a face).
## Shafts hang in the air behind the path and everything on it, so a stump
## or a lumberjack stands in front of the light, and anyone walking through
## a shaft is lit by it. Dust turns slowly in every beam.
##
## Baked once from the level's own ground (Level platforms and the trunks
## given in `trunks`), so a shaft ends exactly where the ground is. Shown
## when the SUN RAYS setting is on.

## Which way the light travels (down and to the right: the sun is low in
## the upper left of the sky).
const SUN_DIR := Vector2(0.38, 1.0)
## The underside of the canopy, where the shafts come out of it.
const CANOPY_Y := -6.0
const CANOPY_TOP := -150.0
## Shafts and canopy stop short of the chief's clearing (open sky there).
const COLOR := Color(1.0, 0.9, 0.66)
const POOL := Color(1.0, 0.86, 0.55)
## Leaves, near and dark, lit at the rims of the gaps.
const LEAF := [Color("26321f"), Color("2f3e27"), Color("3a4b2e")]
const LEAF_LIT := Color("7f8a42")
const LEAF_HI := Color("b6b25a")

var level: Level
## World x where the canopy (and its light) ends.
var end_x := 4000.0
## Trunks that stop light: Rect2s in world space.
var trunks: Array = []
## Each shaft: {"x", "w", "ends": PackedFloat32Array (px down each line),
## "tex", "at", "pool", "pool_at", "motes": Array}.
var _shafts: Array = []
var _canopy: Array = []   # [Texture2D, Vector2]
var _shaft_layer: Node2D
var _pool_layer: Node2D
var _canopy_layer: Node2D
var _glows := {}   # lumberjack -> Sprite2D
var _t := 0.0
var _add: CanvasItemMaterial


func _ready() -> void:
	_add = CanvasItemMaterial.new()
	_add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	# The shafts and their dust: behind the path and everything on it.
	_shaft_layer = Node2D.new()
	_shaft_layer.z_index = -2
	_shaft_layer.material = _add
	_shaft_layer.draw.connect(_draw_shafts)
	add_child(_shaft_layer)
	# Where they land: on top of the ground, under the crew.
	_pool_layer = Node2D.new()
	_pool_layer.z_index = 1
	_pool_layer.material = _add
	_pool_layer.draw.connect(_draw_pools)
	add_child(_pool_layer)
	# The boughs overhead, in front of it all.
	_canopy_layer = Node2D.new()
	_canopy_layer.z_index = 6
	_canopy_layer.draw.connect(_draw_canopy)
	add_child(_canopy_layer)
	_build.call_deferred()
	Settings.changed.connect(_apply_setting)
	_apply_setting()


func _apply_setting() -> void:
	_shaft_layer.visible = Settings.sun_rays
	_pool_layer.visible = Settings.sun_rays
	for g: Sprite2D in _glows.values():
		g.visible = false


# --- building ----------------------------------------------------------------------

func _build() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 6606
	var blocks := _occluders()
	var gaps: Array = []
	var x := 70.0
	while x < end_x - 40.0:
		gaps.append(Vector2(roundf(x), rng.randi_range(14, 32)))
		x += rng.randf_range(120.0, 220.0)
	for g: Vector2 in gaps:
		_shafts.append(_bake_shaft(g.x, int(g.y), blocks, rng))
	_bake_canopy(gaps, rng)
	_shaft_layer.queue_redraw()
	_pool_layer.queue_redraw()
	_canopy_layer.queue_redraw()


## Everything solid, as rects: the ground under each walkable top (down into
## the mist), the fallen giant's own thickness, the trunks.
func _occluders() -> Array:
	var out: Array = []
	for p in level._platforms:
		if not is_instance_valid(p) or not p.call("is_solid"):
			continue
		var r: Rect2 = p.call("surface")
		var depth := 600.0
		if p is GiantLog:
			depth = 16.0
		elif p is GiantBoot:
			depth = 48.0
		out.append(Rect2(r.position, Vector2(r.size.x, depth)))
	out.append_array(trunks)
	return out


static func _blocked(p: Vector2, blocks: Array) -> bool:
	for r: Rect2 in blocks:
		if r.has_point(p):
			return true
	return false


## One shaft from the gap at x (w px wide): each pixel line of it runs down
## at the sun's slant until it meets something solid. Baked into a texture,
## brightest in its core, faint where it comes out of the leaves, dithered
## in four steps like every glow in the game; and the pool where it lands.
func _bake_shaft(gx: float, w: int, blocks: Array, rng: RandomNumberGenerator) -> Dictionary:
	var dir := SUN_DIR.normalized()
	var slant := SUN_DIR.x / SUN_DIR.y
	var ends := PackedFloat32Array()
	var hits: Array = []   # [world point, "top" | "side"]
	var deepest := 0.0
	for k in w:
		var start := Vector2(gx + k, CANOPY_Y)
		var t := 0.0
		var hit := ""
		while t < 420.0:
			var p := start + dir * t
			if _blocked(p, blocks):
				# Came down onto a top (straight down from the last point would
				# have hit too), or into a side?
				var prev := p - dir
				hit = "top" if _blocked(Vector2(prev.x, p.y), blocks) else "side"
				break
			t += 1.0
		var drop := (start + dir * t).y - CANOPY_Y
		ends.append(drop)
		deepest = maxf(deepest, drop)
		if hit != "":
			hits.append([(start + dir * t).round(), hit])
	# The shaft's picture.
	var bw := int(ceilf(w + deepest * slant)) + 2
	var bh := int(ceilf(deepest)) + 2
	var img := Image.create_empty(bw, bh, false, Image.FORMAT_RGBA8)
	var phase := rng.randf() * TAU
	for y in bh:
		var shift := y * slant
		for xi in bw:
			var k := xi - shift
			if k < 0.0 or k >= w:
				continue
			var line := int(k)
			if y > ends[line]:
				continue
			var across := 1.0 - pow(absf(k / w * 2.0 - 1.0), 1.6)
			var along := smoothstep(0.0, 22.0, y) * (0.75 + 0.25 * smoothstep(ends[line] - 30.0, ends[line], y))
			var ripple := 0.85 + 0.15 * sin(k * 0.9 + phase + y * 0.02)
			var v := across * along * ripple
			var q := floorf(v * 3.0 + Sprites.bayer(int(gx) + xi, y)) / 3.0
			if q > 0.0:
				img.set_pixel(xi, y, Color(COLOR, q * 0.5))
	var tex := ImageTexture.create_from_image(img)
	var pool := _bake_pool(hits)
	var motes: Array = []
	for i in clampi(w / 2, 6, 12):
		motes.append([rng.randf(), rng.randf_range(0.15, 0.85), rng.randf_range(4.0, 9.0), rng.randf() * TAU])
	return {"x": gx, "w": w, "ends": ends, "tex": tex, "at": Vector2(gx, CANOPY_Y),
		"pool": pool[0], "pool_at": pool[1], "motes": motes}


## The light where a shaft lands: a bright band on the grass where it falls
## on a top, a soft glow standing over it, or a stripe up a face it strikes.
func _bake_pool(hits: Array) -> Array:
	if hits.is_empty():
		return [null, Vector2.ZERO]
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for h: Array in hits:
		lo = lo.min(h[0])
		hi = hi.max(h[0])
	var origin := lo - Vector2(6, 14)
	var size := Vector2i(int(hi.x - lo.x) + 13, int(hi.y - lo.y) + 24)
	var img := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	var span := maxf(hi.x - lo.x, 1.0)
	for h: Array in hits:
		var p: Vector2 = (h[0] as Vector2) - origin
		var mid := 1.0 - absf(((h[0] as Vector2).x - lo.x) / span * 2.0 - 1.0)
		if h[1] == "top":
			# The lit grass, and a glow hanging just over it.
			for dy in range(-1, 3):
				_add_px(img, int(p.x), int(p.y) + dy, 0.55 if dy < 1 else 0.3)
			for dy in range(2, 12):
				var a := (1.0 - dy / 12.0) * 0.22 * (0.4 + 0.6 * mid)
				if Sprites.bayer(int(p.x), int(p.y) - dy) < a * 4.0:
					_add_px(img, int(p.x), int(p.y) - dy, 0.25)
		else:
			# Up the face it strikes.
			for dy in range(-6, 6):
				_add_px(img, int(p.x), int(p.y) + dy, 0.45 * (1.0 - absf(dy) / 6.0))
				_add_px(img, int(p.x) + 1, int(p.y) + dy, 0.25 * (1.0 - absf(dy) / 6.0))
	return [ImageTexture.create_from_image(img), origin]


static func _add_px(img: Image, x: int, y: int, a: float) -> void:
	if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height():
		return
	var c := img.get_pixel(x, y)
	img.set_pixel(x, y, Color(POOL, clampf(c.a + a, 0.0, 0.7)))


## The boughs overhead: heavy masses of leaf hanging from the giants out of
## sight above, a ragged underside with clumps and moss trailing from it,
## and an opening at every gap, its rim lit by the sun coming through.
func _bake_canopy(gaps: Array, rng: RandomNumberGenerator) -> void:
	const STRIP := 256
	var h := int(CANOPY_Y - CANOPY_TOP) + 40
	var x := 0
	var w_all := int(end_x) + 60
	while x < w_all:
		var w := mini(STRIP, w_all - x)
		var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
		for i in w:
			var wx := x + i
			# The underside: a ragged line with clumps bulging down.
			var under := CANOPY_Y + 3.0 * sin(wx * 0.11) + 2.0 * sin(wx * 0.37) + 7.0 * maxf(sin(wx * 0.045 + 1.7), 0.0)
			# Thinning out toward the clearing.
			under -= 60.0 * smoothstep(end_x - 140.0, end_x + 40.0, wx)
			# An opening over each gap.
			var open := INF
			for g: Vector2 in gaps:
				var d := wx - (g.x + g.y / 2.0)
				var half := g.y / 2.0 + 3.0
				if absf(d) < half + 10.0:
					var rim := sqrt(maxf(1.0 - pow(d / (half + 10.0), 2.0), 0.0))
					open = minf(open, CANOPY_Y - 70.0 * rim - (8.0 if absf(d) < half else 0.0))
			for y in h:
				var wy := CANOPY_TOP + y
				if wy > under:
					break
				var in_gap := not is_inf(open) and wy > open
				if in_gap:
					continue
				var shade: Color = LEAF[(int(wx / 3.0) + int(wy / 4.0) + int(sin(wx * 0.7 + wy * 0.3) * 2.0)) % 3]
				# Lit where the sun gets at it: the rims of the openings and the
				# underside's upper-left edges.
				if not is_inf(open) and wy > open - 3.0:
					shade = LEAF_LIT if wy > open - 2.0 else shade.lerp(LEAF_LIT, 0.5)
				elif wy > under - 1.5:
					shade = LEAF[0].darkened(0.2)
				if (wx * 7 + int(wy) * 13) % 61 == 0:
					shade = LEAF_LIT
				img.set_pixel(i, y, shade)
			# Moss and leaves trailing from the underside.
			if is_inf(open) and rng.randf() < 0.06 and under > CANOPY_TOP + 10.0:
				var drop := rng.randi_range(4, 16)
				for k in drop:
					var yy := int(under - CANOPY_TOP) + k
					if yy < h:
						img.set_pixel(i, yy, LEAF[1] if k % 3 else LEAF_LIT)
		_canopy.append([ImageTexture.create_from_image(img), Vector2(x, CANOPY_TOP)])
		x += w


# --- every frame ---------------------------------------------------------------------

func _process(delta: float) -> void:
	_t += delta
	if _shafts.is_empty():
		return
	_shaft_layer.queue_redraw()
	_pool_layer.modulate.a = 0.85 + 0.15 * sin(_t * 0.7)
	_light_the_crew()


## Anyone standing in a shaft is lit by it (a warm glow over them).
func _light_the_crew() -> void:
	for node in level.lumberjacks():
		var j := node as Lumberjack
		if j == null:
			continue
		var g: Sprite2D = _glows.get(j)
		if g == null or not is_instance_valid(g):
			g = Sprite2D.new()
			g.texture = Sprites.glow(11, COLOR)
			g.material = _add
			g.z_index = 3
			add_child(g)
			_glows[j] = g
		var inside := Settings.sun_rays and j.visible and in_light(j.global_position + Vector2(0, -7))
		g.visible = inside
		if inside:
			g.position = (j.global_position + Vector2(0, -8)).round()
			g.modulate.a = 0.42


## True if world point p is inside a shaft of light.
func in_light(p: Vector2) -> bool:
	var slant := SUN_DIR.x / SUN_DIR.y
	for s: Dictionary in _shafts:
		var down := p.y - CANOPY_Y
		if down < 0.0:
			continue
		var k := p.x - float(s["x"]) - down * slant
		if k < 0.0 or k >= float(s["w"]):
			continue
		if down <= (s["ends"] as PackedFloat32Array)[int(k)]:
			return true
	return false


func _draw_shafts() -> void:
	var view := _view()
	var dir := SUN_DIR.normalized()
	for s: Dictionary in _shafts:
		var tex: Texture2D = s["tex"]
		var at: Vector2 = s["at"]
		if at.x > view.end.x + 20.0 or at.x + tex.get_width() < view.position.x - 20.0:
			continue
		# A slow breathing of the light as the mist moves through it.
		var breath := 0.82 + 0.18 * sin(_t * 0.5 + at.x * 0.013)
		_shaft_layer.draw_texture(tex, at, Color(1, 1, 1, breath))
		# Dust turning over in the beam: drifting down it, swaying.
		var ends: PackedFloat32Array = s["ends"]
		var w := float(s["w"])
		for m: Array in s["motes"]:
			var k := float(m[1]) * w
			var len := ends[clampi(int(k), 0, ends.size() - 1)]
			var u := fposmod(float(m[0]) * len + _t * float(m[2]), maxf(len - 4.0, 1.0)) + 2.0
			var p := at + Vector2(k + sin(_t * 0.8 + float(m[3])) * 2.0, 0) + dir * (u / dir.y)
			var tw := 0.5 + 0.5 * sin(_t * 2.3 + float(m[3]) * 5.0)
			if tw > 0.2:
				_shaft_layer.draw_rect(Rect2(p.round(), Vector2.ONE), Color(1.0, 0.97, 0.85, 0.5 + 0.4 * tw))


func _draw_pools() -> void:
	for s: Dictionary in _shafts:
		if s["pool"]:
			_pool_layer.draw_texture(s["pool"], s["pool_at"])


func _draw_canopy() -> void:
	for c: Array in _canopy:
		_canopy_layer.draw_texture(c[0], c[1])


func _view() -> Rect2:
	var cam := get_viewport().get_camera_2d()
	if cam == null:
		return Rect2(-1e6, -1e6, 2e6, 2e6)
	return Rect2(cam.get_screen_center_position() - View.size / 2.0, View.size)
