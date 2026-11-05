class_name GiantArt
## Paints the giants, pixel by pixel, at the same pixel size as everyone else,
## which is why they hardly fit on screen. Big round noses, bushy brows,
## beards like haystacks, flannel with checks you could stand in, and the
## morning mist swallowing them from the waist down.
##
## Shapes are filled with banded, lightly dithered shading (light from the
## upper left, like the rocks and the cabin), then the whole figure gets a
## warm ink outline and a touch of distance haze. Everything is cached.

const INK := Color("3a2620")
const HAZE := Color("d8d0c0")
## Light from the upper left and a little in front.
const LIGHT := Vector3(-0.55, -0.58, 0.6)
const SKIN := Color("eab48a")
const NOSE := Color("e8957a")
const CHEEK := Color("e88a78")
## The background throwers: canvas size and where the head sits in it.
const SHADOW_SIZE := Vector2i(250, 250)
const SHADOW_HEAD := Vector2(78, 92)
## The hazy giant's throwing shoulder, and his hand as he lets go (frame 2):
## ThrowSigns lines that hand up with the spear's flight.
const SHADOW_SHOULDER := SHADOW_HEAD + Vector2(38, 37)
const SHADOW_HAND := SHADOW_SHOULDER + Vector2(30, 4)

## Villagers. "pose" is set when baking.
const FOLK := {
	"gunnar": {
		"name": "GUNNAR", "beard": Color("c4632b"), "hair": Color("a8521f"), "beard_len": 64, "beard_w": 33,
		"shirt": Color("c0392f"), "plaid": Color("3a1f1c"), "line": Color("e86a4a"), "cap": "knit",
		"cap_col": Color("4f7a3a"), "cap_hi": Color("efe2c4"), "straps": Color("4a3226"),
	},
	"ma": {
		"name": "BIG MA", "beard": Color(), "hair": Color("7a4a26"), "beard_len": 0, "beard_w": 0,
		"shirt": Color("4a7ab8"), "plaid": Color("2a4a7a"), "line": Color("9fc4ea"), "cap": "bun",
		"cap_col": Color("7a4a26"), "apron": Color("f2e6cc"), "braids": true,
	},
	"old": {
		"name": "OLD FENWICK", "beard": Color("d9d2c6"), "hair": Color("cfc8ba"), "beard_len": 84, "beard_w": 30,
		"shirt": Color("d9a63a"), "plaid": Color("7a5a1c"), "line": Color("f6d27a"), "cap": "bald",
		"cap_col": Color(), "straps": Color("5e3a22"),
	},
	"young": {
		"name": "TOMAS", "beard": Color("3a2a22"), "hair": Color("2e211b"), "beard_len": 26, "beard_w": 30,
		"shirt": Color("5f9a4a"), "plaid": Color("2c4a24"), "line": Color("b5d77a"), "cap": "shag",
		"cap_col": Color(),
	},
	# The throwers on the moot range.
	"sigrid": {
		"name": "SIGRID", "beard": Color(), "hair": Color("b5492a"), "beard_len": 0, "beard_w": 0,
		"shirt": Color("7a4a9a"), "plaid": Color("3e2450"), "line": Color("c79ae0"), "cap": "knit",
		"cap_col": Color("2f7a74"), "cap_hi": Color("efe2c4"), "braids": true, "straps": Color("4a3226"),
	},
	"bryn": {
		"name": "BRYN", "beard": Color("2a2224"), "hair": Color("1e1a1c"), "beard_len": 70, "beard_w": 34,
		"shirt": Color("3f6f6a"), "plaid": Color("1f3a38"), "line": Color("8fc4b8"), "cap": "knit",
		"cap_col": Color("a8352c"), "cap_hi": Color("efe2c4"), "straps": Color("4a3226"),
	},
	"ulf": {
		"name": "ULF", "beard": Color("8a8a8a"), "hair": Color("6e6e70"), "beard_len": 92, "beard_w": 36,
		"shirt": Color("2f4f8a"), "plaid": Color("162a4e"), "line": Color("8fb0e8"), "cap": "bald",
		"cap_col": Color(), "straps": Color("3a2a20"),
	},
	"astrid": {
		"name": "ASTRID", "beard": Color(), "hair": Color("e8d08a"), "beard_len": 0, "beard_w": 0,
		"shirt": Color("a8402e"), "plaid": Color("4e1a14"), "line": Color("f0a088"), "cap": "bun",
		"cap_col": Color("e8d08a"), "braids": true,
	},
	"ivar": {
		"name": "IVAR", "beard": Color("6a3a20"), "hair": Color("4a2a18"), "beard_len": 54, "beard_w": 32,
		"shirt": Color("6a7a2e"), "plaid": Color("2e3812"), "line": Color("c4d07a"), "cap": "knit",
		"cap_col": Color("d8a03a"), "cap_hi": Color("f6e8c4"), "straps": Color("4a3226"),
	},
	"hakon": {
		"name": "HAKON", "beard": Color("c9a66a"), "hair": Color("b8935a"), "beard_len": 44, "beard_w": 30,
		"shirt": Color("b86a2a"), "plaid": Color("5a2e14"), "line": Color("f0b070"), "cap": "shag",
		"cap_col": Color(),
	},
}

## The giants out on the moot range rather than about the village.
const RANGE_STYLES := ["young", "sigrid", "bryn", "ulf", "astrid", "ivar", "hakon"]

const CHIEF := {
	"name": "CHIEF HALLDOR", "beard": Color("efeae0"), "hair": Color("e2dccf"), "beard_len": 112, "beard_w": 40,
	"shirt": Color("a8352c"), "plaid": Color("2e1a18"), "line": Color("d8604a"), "cap": "crown",
	"cap_col": Color("8a5a34"), "mantle": Color("6b4a32"), "braided": true,
}

## Finished art, by key (main thread only).
static var _cache := {}
## Waiting to be painted in the background, in order; the one being painted
## right now; finished paintings waiting for their textures. All guarded by
## _lock (the painter runs on a worker thread).
static var _queue: Array[String] = []
static var _busy := ""
static var _painted := {}
static var _running := false
static var _task := -1
static var _lock := Mutex.new()


# --- public ---------------------------------------------------------------------

## A villager, waist up, in a pose ("idle", "mug", "axe", "wave", or a throw:
## "windup", "winduplow", "windupride", "throw", "throwhigh").
## Returns {"tex", "img", "eyes": [Vector2, Vector2], "w", "h", "head", "hands"}.
static func folk(style: String, pose: String) -> Dictionary:
	return art("folk/%s/%s" % [style, pose])


## The chief, bigger than all of them. Poses: "idle", "windup" (arm drawn
## back over his head), "winduplow" (held down low: the throw will be low),
## "windupride" (over his head, for a riding spear), the throws "throw"
## (low, at the crew's chests), "throwhigh" (over their hats) and
## "throwride" (slid out underarm), "laugh", "hold", "grind", "point".
## The spear itself is drawn by whoever holds it (see held_spear()).
static func chief(pose: String) -> Dictionary:
	return art("chief/" + pose)


## The wind-up pose that holds a spear of this kind ("war" or "ride").
static func windup_pose(spear_kind: String) -> String:
	return "windupride" if spear_kind == "ride" else "windup"


## Where the chief's throwing hand is in a pose, from the top left of his
## painting (worked out without painting him).
static func chief_hand(pose: String) -> Vector2:
	var head := Vector2(160, 76)
	return (_pose_arms(pose, head.x, head.y + 33.0 + 18.0 * 1.2, 1.2)[0] as Array)[2]


## Where a village giant's throwing hand is in a pose, from the top left of
## the painting (worked out without painting anyone).
static func folk_hand(pose: String) -> Vector2:
	var head := Vector2(88, 46)
	return (_pose_arms(pose, head.x, head.y + 29.0 + 18.0, 1.0)[0] as Array)[2]


## Which way a spear held in a wind-up points: drawn back over the head,
## the point toward the crew (for a figure facing left); or held down low.
const WINDUP_AIM := Vector2(-0.85, 0.53)
const WINDUP_LOW_AIM := Vector2(-0.97, 0.22)
## How far back from the point a giant's hand grips a spear (of its length).
const GRIP := 0.62


## Draws spear `s` held in a giant's hand at `hand` (on `canvas`, in its own
## coordinates), pointing along `aim`: the very spear that will fly, at the
## very size, so the throw hands over without a jump. (Bake the turn first
## with held_spear_art(): a texture made while drawing comes out blank.)
static func held_spear(canvas: CanvasItem, s: ThrownSpear, hand: Vector2, aim: Vector2) -> void:
	var step := _held_step(aim)
	var art: Array = ThrownSpear.art(s.kind, s.style, step, false)
	var centre := hand + Vector2.from_angle(step * TAU / ThrownSpear.STEPS) * s._len * (GRIP - 0.5)
	canvas.draw_texture(art[0], (centre + (art[1] as Vector2)).round())


## Bakes the art of a spear of this kind held along `aim` (see held_spear).
static func held_spear_art(spear_kind: String, aim: Vector2, spear_style := "giant") -> void:
	ThrownSpear.art(spear_kind, spear_style, _held_step(aim), false)


static func _held_step(aim: Vector2) -> int:
	return posmod(roundi(aim.angle() / TAU * ThrownSpear.STEPS), ThrownSpear.STEPS)


## A tiny piece of a giant's face for the dialogue box: it does not fit.
static func portrait(style: String) -> Texture2D:
	var key := "portrait/" + style
	if not _cache.has(key):
		var d: Dictionary = chief("idle") if style == "chief" else folk(style, "idle")
		var head: Vector2 = d["head"]
		var rect := Rect2i(int(head.x) - 15, int(head.y) - 9, 20, 20)
		_cache[key] = ImageTexture.create_from_image((d["img"] as Image).get_region(rect))
	return _cache[key]


## The hazy giant that winds up at the edge of the screen before a throw:
## rising, spear drawn back, letting fly, follow-through. Faces right (thrown
## from the left) unless `from_left` is false.
static func shadow_frames(from_left := true) -> Array:
	return art("shadow/%s" % from_left)["frames"]


# --- painting in the background -----------------------------------------------------
# A giant takes a good fraction of a second to paint, so a level starts them
# all on worker threads as it loads (prefetch) and draws each one as soon as
# it is ready (peek). Asking with art() simply waits for it.

## Queues these keys to be painted in the background, one after another on
## a single worker thread (so the game itself never waits on them).
static func prefetch(keys: Array) -> void:
	_lock.lock()
	for key: String in keys:
		if not _cache.has(key) and not _painted.has(key) and not _queue.has(key) and key != _busy:
			_queue.append(key)
	var start := not _running and not _queue.is_empty()
	if start:
		_running = true
	_lock.unlock()
	if start:
		if _task >= 0:
			WorkerThreadPool.wait_for_task_completion(_task)
		_task = WorkerThreadPool.add_task(GiantArt._work, false, "paint giants")


## The art for `key` once the background painter has finished it; {} until
## then (it never paints here, so asking every frame costs nothing).
static func peek(key: String) -> Dictionary:
	if _cache.has(key):
		return _cache[key]
	_lock.lock()
	var done := _painted.has(key)
	_lock.unlock()
	return art(key) if done else {}


## The art for `key`, painting it here (or waiting for the background
## painter to finish it) if needed.
static func art(key: String) -> Dictionary:
	if _cache.has(key):
		return _cache[key]
	var d := {}
	while true:
		_lock.lock()
		if _painted.has(key):
			d = _painted[key]
			_painted.erase(key)
			_lock.unlock()
			break
		if key == _busy:
			_lock.unlock()
			OS.delay_msec(2)
			continue
		_queue.erase(key)
		_lock.unlock()
		d = _paint_key(key)
		break
	if d.has("img"):
		d["tex"] = ImageTexture.create_from_image(d["img"])
	if d.has("imgs"):
		var frames: Array = []
		for img: Image in d["imgs"]:
			frames.append(ImageTexture.create_from_image(img))
		d["frames"] = frames
	_cache[key] = d
	return d


## The background painter: works through the queue, then stops.
static func _work() -> void:
	while true:
		_lock.lock()
		if _queue.is_empty():
			_running = false
			_busy = ""
			_lock.unlock()
			return
		var key: String = _queue.pop_front()
		_busy = key
		_lock.unlock()
		var d := _paint_key(key)
		_lock.lock()
		_painted[key] = d
		_busy = ""
		_lock.unlock()


## Paints one piece of art from its key (safe on any thread: images only).
static func _paint_key(key: String) -> Dictionary:
	var parts := key.split("/")
	match parts[0]:
		"folk":
			var s: Dictionary = (FOLK[parts[1]] as Dictionary).duplicate()
			s["w"] = 176
			s["h"] = 200
			s["head_r"] = Vector2(27, 29)
			s["head"] = Vector2(88, 46)
			s["pose"] = parts[2]
			# A grin for the throw: it is a good morning's sport.
			s["face"] = "angry" if parts[2] == "angry" else ("grin" if parts[2].begins_with("throw") or parts[2].begins_with("windup") else "calm")
			s["fade_from"] = 128
			# The throwers stand further back on the range, in more of the mist.
			s["haze"] = 0.3 if parts[1] in RANGE_STYLES else 0.12
			return _paint(s)
		"chief":
			var s: Dictionary = CHIEF.duplicate()
			s["w"] = 320
			s["h"] = 262
			s["head_r"] = Vector2(31, 33)
			s["head"] = Vector2(160, 76)
			s["pose"] = parts[1]
			s["face"] = {"laugh": "laugh", "hold": "squint", "throw": "grin", "throwhigh": "grin", "throwride": "grin", "windup": "grin", "winduplow": "grin", "windupride": "grin"}.get(parts[1], "calm")
			s["fade_from"] = 200
			s["haze"] = 0.04
			s["big"] = true
			return _paint(s)
		"shadow":
			var imgs: Array = []
			for f in 4:
				imgs.append(_paint_shadow(f, parts[1] == "true"))
			return {"imgs": imgs}
	return {}


# --- the figure -------------------------------------------------------------------

static func _paint(s: Dictionary) -> Dictionary:
	var w: int = s["w"]
	var h: int = s["h"]
	var big: bool = s.get("big", false)
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	var head: Vector2 = s["head"]
	var hr: Vector2 = s["head_r"]
	var cx := head.x
	var k := 1.2 if big else 1.0
	var pose: String = s["pose"]
	var face: String = s["face"]
	var tilt := Vector2(0, -3) if face == "laugh" else Vector2.ZERO
	head += tilt

	# Arms: [shoulder, elbow, hand] for the figure's right (screen left) and left.
	var sh_y := head.y + hr.y + 18.0 * k
	var shL := Vector2(cx - 50 * k, sh_y + 6)
	var shR := Vector2(cx + 50 * k, sh_y + 6)
	var arms := _pose_arms(pose, cx, sh_y, k)

	# Torso: a broad barrel of flannel.
	var top := int(head.y + hr.y * 0.6)
	for y in range(top, h):
		var t := (y - top) / float(h - top)
		var half := (36.0 + 26.0 * smoothstep(0.0, 0.16, t) - 4.0 * t + 4.0 * sin(t * PI * 1.2)) * k
		for x in range(int(cx - half), int(cx + half) + 1):
			var nx := (x - cx) / half
			var v := clampf(0.62 - nx * 0.42 - (0.18 if t < 0.05 else 0.0), 0.0, 1.0)
			_shirt(img, x, y, s, v)
	# Fur mantle over the chief's shoulders.
	if s.has("mantle"):
		var fur: Color = s["mantle"]
		for y in range(top - 4, int(sh_y + 30 * k)):
			var t := (y - (top - 4)) / (sh_y + 30 * k - top + 4)
			var half := (44.0 + 22.0 * smoothstep(0.0, 0.5, t)) * k
			for x in range(int(cx - half), int(cx + half) + 1):
				if t > 0.84 + 0.07 * sin(x * 0.45) + 0.05 * sin(x * 1.7 + 1.0):
					continue
				var v := clampf(0.6 - (x - cx) / half * 0.4 + (0.25 if (x + y * 2) % 7 == 0 else 0.0), 0.0, 1.0)
				var c := _tone(_ramp(fur), v, x, y)
				if t > 0.66 + 0.05 * sin(x * 0.8):
					c = _tone(_ramp(Color("d9c4a0")), v, x, y)
					if (x * 5 + y * 3) % 9 == 0:
						c = c.darkened(0.15)
				_put(img, x, y, c)
	if s.has("straps"):
		for side: int in [-1, 1]:
			for y in range(int(sh_y - 2), h):
				var sx := cx + side * (24.0 + (y - sh_y) * 0.06) * k
				for dx in range(-3, 4):
					_put(img, int(sx) + dx, y, _tone(_ramp(s["straps"]), 0.5 - side * 0.2 + (0.3 if dx == -3 else 0.0), int(sx) + dx, y))
			_ball(img, Vector2(cx + side * (25.0 + 4.0) * k, sh_y + 36), Vector2(3, 3), Color("e8b830"))
	if s.has("apron"):
		var ap: Color = s["apron"]
		for y in range(int(sh_y + 28), h):
			var half := 34.0 + (y - sh_y) * 0.12
			for x in range(int(cx - half), int(cx + half) + 1):
				var v := 0.7 - (x - cx) / half * 0.25
				_put(img, x, y, _tone(_ramp(ap), v, x, y))
		for x in range(int(cx - 30), int(cx + 31)):
			_put(img, x, int(sh_y + 28), _tone(_ramp(ap), 0.3, x, 0))
		for x in range(int(cx - 10), int(cx + 11)):
			for y in range(int(sh_y + 48), int(sh_y + 62)):
				if absi(x - int(cx)) == 10 or y == int(sh_y + 48) or y == int(sh_y + 61):
					_put(img, x, y, ap.darkened(0.25))

	# Back-most arm pieces first, so hands on the belly sit in front.
	for a: Array in arms:
		_arm(img, a, s, k, false)

	# Ears, head, hair.
	for side: int in [-1, 1]:
		_ball(img, head + Vector2(side * (hr.x - 1), 4), Vector2(6, 9) * (1.0 if not big else 1.1), SKIN.darkened(0.08))
	_ball(img, head, hr, SKIN)
	_hair(img, s, head, hr, k)
	# Cheeks, nose, eyes, brows.
	for side: int in [-1, 1]:
		var cp := head + Vector2(side * 14 * k, 8 * k)
		for y in range(-4, 5):
			for x in range(-6, 7):
				if Vector2(x / 6.0, y / 4.0).length() < 1.0 and Sprites.bayer(int(cp.x) + x, int(cp.y) + y) < 0.5:
					_put(img, int(cp.x) + x, int(cp.y) + y, CHEEK)
	var eyes: Array = []
	for side: int in [-1, 1]:
		var e := head + Vector2(side * 11 * k, -1 * k)
		eyes.append(e)
		_eye(img, e, face, side, k)
		_brow(img, e + Vector2(0, -6 * k), face, side, s, k)
	# Beard (with mustache and mouth) over the chin and chest.
	_beard(img, s, head, hr, face, k)
	_ball(img, head + Vector2(0, 6 * k), Vector2(8, 7) * k, NOSE)
	_put(img, int(head.x - 3 * k), int(head.y + 3 * k), Color("fbd2bc"))
	_put(img, int(head.x - 2 * k), int(head.y + 3 * k), Color("fbd2bc"))

	for a: Array in arms:
		_arm(img, a, s, k, true)
	_props(img, pose, arms, s, k)

	_outline(img)
	_finish(img, s)
	return {"img": img, "eyes": eyes, "head": head, "w": w, "h": h,
		"hands": [arms[0][2], arms[1][2]], "shoulders": [shL, shR]}


## Where the arms go for each pose: [shoulder, elbow, hand] x2. Index 0 is the
## figure's right arm (on the left of the screen), the throwing arm.
static func _pose_arms(pose: String, cx: float, sh_y: float, k: float) -> Array:
	var sL := Vector2(cx - 50 * k, sh_y + 8)
	var sR := Vector2(cx + 50 * k, sh_y + 8)
	match pose:
		"mug":
			return [[sL, sL + Vector2(-10, 46) * k, sL + Vector2(-6, 92) * k], [sR, sR + Vector2(12, 42) * k, Vector2(cx + 24 * k, sh_y + 34 * k)]]
		"axe":
			return [[sL, sL + Vector2(-12, 40) * k, Vector2(cx - 30 * k, sh_y + 30 * k)], [sR, sR + Vector2(10, 46) * k, sR + Vector2(4, 92) * k]]
		"angry":
			return [[sL, sL + Vector2(-16, 40) * k, sL + Vector2(6, 18) * k], [sR, sR + Vector2(16, 40) * k, sR + Vector2(-6, 18) * k]]
		"wave":
			return [[sL, sL + Vector2(-26, -20) * k, sL + Vector2(-28, -58) * k], [sR, sR + Vector2(10, 46) * k, sR + Vector2(4, 92) * k]]
		"windup", "windupride":
			return [[sL, sL + Vector2(-30, -26) * k, sL + Vector2(-6, -66) * k], [sR, sR + Vector2(14, 40) * k, Vector2(cx + 40 * k, sh_y + 70 * k)]]
		"winduplow":
			return [[sL, sL + Vector2(-12, 22) * k, sL + Vector2(6, 30) * k], [sR, sR + Vector2(14, 40) * k, Vector2(cx + 40 * k, sh_y + 70 * k)]]
		"throw":
			return [[sL, sL + Vector2(-40, 14) * k, sL + Vector2(-72, 30) * k], [sR, sR + Vector2(14, 40) * k, Vector2(cx + 40 * k, sh_y + 70 * k)]]
		"throwhigh":
			# A flick from the shoulder, like a dart.
			return [[sL, sL + Vector2(-34, -26) * k, sL + Vector2(-8, -14) * k], [sR, sR + Vector2(14, 40) * k, Vector2(cx + 40 * k, sh_y + 70 * k)]]
		"throwride":
			return [[sL, sL + Vector2(10, 40) * k, sL + Vector2(44, 24.5) * k], [sR, sR + Vector2(14, 40) * k, Vector2(cx + 40 * k, sh_y + 70 * k)]]
		"laugh":
			return [[sL, sL + Vector2(-14, 42) * k, Vector2(cx - 26 * k, sh_y + 66 * k)], [sR, sR + Vector2(14, 42) * k, Vector2(cx + 26 * k, sh_y + 66 * k)]]
		"hold":
			return [[sL, sL + Vector2(-24, 34) * k, Vector2(cx - 34 * k, sh_y - 6 * k)], [sR, sR + Vector2(14, 42) * k, Vector2(cx + 30 * k, sh_y + 66 * k)]]
		"grind":
			return [[sL, sL + Vector2(-14, 42) * k, Vector2(cx - 30 * k, sh_y + 66 * k)], [sR, sR + Vector2(16, 34) * k, sR + Vector2(36, 22) * k]]
		"point":
			return [[sL, sL + Vector2(-14, 42) * k, Vector2(cx - 30 * k, sh_y + 66 * k)], [sR, sR + Vector2(38, -4) * k, sR + Vector2(72, -12) * k]]
	# idle: hands resting on the belly.
	return [[sL, sL + Vector2(-14, 42) * k, Vector2(cx - 24 * k, sh_y + 68 * k)], [sR, sR + Vector2(14, 42) * k, Vector2(cx + 24 * k, sh_y + 68 * k)]]


## Sleeve from the shoulder to a rolled cuff at the elbow, then a hairy
## forearm and a big mitt of a hand. `front` paints the hand pass.
static func _arm(img: Image, a: Array, s: Dictionary, k: float, front: bool) -> void:
	var sh: Vector2 = a[0]
	var el: Vector2 = a[1]
	var hand: Vector2 = a[2]
	if not front:
		var sleeve_rim := (s["plaid"] as Color).darkened(0.4)
		_capsule(img, sh, el, 14.0 * k, func(x: int, y: int, v: float) -> void:
			if v < 0.0:
				_put(img, x, y, sleeve_rim)
			else:
				_shirt(img, x, y, s, v))
		_capsule(img, el, hand, 10.0 * k, func(x: int, y: int, v: float) -> void:
			var c := _tone(_ramp(SKIN), v, x, y) if v >= 0.0 else SKIN.darkened(0.5)
			if v >= 0.0 and (x * 7 + y * 13) % 23 == 0:
				c = c.darkened(0.25)
			_put(img, x, y, c))
		# The rolled-up cuff: a fat band of flannel at the elbow.
		var along := (hand - el).normalized()
		var cuff_col := (s["shirt"] as Color).lerp(s["line"], 0.35)
		_capsule(img, el - along * 1.0 * k, el + along * 7.0 * k, 11.5 * k, func(x: int, y: int, v: float) -> void:
			_put(img, x, y, _tone(_ramp(cuff_col), v, x, y) if v >= 0.0 else cuff_col.darkened(0.5)))
		return
	var r := Vector2(11, 10) * k
	_ball(img, hand, r + Vector2.ONE, SKIN.darkened(0.5))
	_ball(img, hand, r, SKIN)
	# Knuckle creases on the side facing us.
	var across := (hand - el).normalized().orthogonal()
	for i in range(-1, 2):
		var p := hand + (hand - el).normalized() * 4.0 * k + across * i * 4.0 * k
		_put(img, int(p.x), int(p.y), SKIN.darkened(0.3))
		_put(img, int(p.x), int(p.y) + 1, SKIN.darkened(0.3))
	_ball(img, hand - across * 9.0 * k + Vector2(0, -2), Vector2(5, 5) * k, SKIN.lightened(0.04))


static func _hair(img: Image, s: Dictionary, head: Vector2, hr: Vector2, k: float) -> void:
	var hair: Color = s["hair"]
	match s["cap"]:
		"knit":
			var cap: Color = s["cap_col"]
			for y in range(int(head.y - hr.y - 14 * k), int(head.y - hr.y * 0.35)):
				for x in range(int(head.x - hr.x - 3), int(head.x + hr.x + 4)):
					var d := Vector2((x - head.x) / (hr.x + 3), (y - head.y + 2) / (hr.y + 12 * k))
					if d.length() < 1.0:
						var v := clampf(0.65 - d.x * 0.4 - d.y * 0.2, 0.0, 1.0)
						var c := _tone(_ramp(cap), v, x, y)
						if x % 4 == 0:
							c = c.darkened(0.12)
						_put(img, x, y, c)
			for y in range(int(head.y - hr.y * 0.5), int(head.y - hr.y * 0.5 + 7 * k)):
				for x in range(int(head.x - hr.x - 4), int(head.x + hr.x + 5)):
					var v := 0.7 - (x - head.x) / hr.x * 0.4
					_put(img, x, y, _tone(_ramp(cap.darkened(0.15)), v, x, y) if x % 3 else cap.darkened(0.35))
			_ball(img, head + Vector2(4, -hr.y - 16 * k), Vector2(9, 8) * k, s["cap_hi"])
		"bun":
			for y in range(int(head.y - hr.y - 3), int(head.y - 4)):
				for x in range(int(head.x - hr.x - 3), int(head.x + hr.x + 4)):
					var d := Vector2((x - head.x) / (hr.x + 3), (y - head.y + 2) / (hr.y + 3))
					if d.length() < 1.0 and y < head.y - hr.y * 0.42 + absf(x - head.x) * 0.5:
						var c := _tone(_ramp(hair), 0.65 - d.x * 0.4, x, y)
						if (x + y) % 5 == 0:
							c = c.darkened(0.15)
						_put(img, x, y, c)
			_ball(img, head + Vector2(0, -hr.y - 6), Vector2(12, 10), hair)
			# Two braids down over the shoulders.
			for side: int in [-1, 1]:
				for i in 9:
					var p := head + Vector2(side * (hr.x + 2 + i * 1.5), 6 + i * 9)
					_ball(img, p, Vector2(6, 5), hair if i % 2 == 0 else hair.lightened(0.08))
				_ball(img, head + Vector2(side * (hr.x + 16), 92), Vector2(4, 3), Color("d0463b"))
		"bald":
			_put(img, int(head.x - 8), int(head.y - hr.y + 5), Color("fbe0c4"))
			_put(img, int(head.x - 7), int(head.y - hr.y + 5), Color("fbe0c4"))
			for side: int in [-1, 1]:
				_ball(img, head + Vector2(side * (hr.x - 3), -6), Vector2(6, 10), hair)
		"shag":
			for y in range(int(head.y - hr.y - 6), int(head.y - 6)):
				for x in range(int(head.x - hr.x - 5), int(head.x + hr.x + 6)):
					var d := Vector2((x - head.x) / (hr.x + 5), (y - head.y + 3) / (hr.y + 6))
					var fringe := head.y - hr.y * 0.4 + 6.0 * absf(sin(x * 0.55))
					if d.length() < 1.0 and y < fringe:
						var c := _tone(_ramp(hair), 0.6 - d.x * 0.4, x, y)
						if (x * 3 + y) % 6 == 0:
							c = c.lightened(0.15)
						_put(img, x, y, c)
		"crown":
			# A band of carved oak with tall pegs and brass studs.
			var wood: Color = s["cap_col"]
			for side: int in [-1, 1]:
				_ball(img, head + Vector2(side * (hr.x - 2), -4), Vector2(7, 12), hair)
			var band_y := int(head.y - hr.y * 0.55)
			for x in range(int(head.x - hr.x + 2), int(head.x + hr.x - 1)):
				for y in range(band_y - 1, band_y + 7):
					_put(img, x, y, _tone(_ramp(wood), 0.7 - (x - head.x) / hr.x * 0.4, x, y))
				_put(img, x, band_y - 2, INK)
			for i in 7:
				var px := int(head.x - hr.x + 6 + i * (hr.x * 2 - 10) / 6.0)
				var tall := 10 if i % 2 == 0 else 6
				if i == 3:
					tall = 15
				for y in range(band_y - tall, band_y):
					for dx in range(-2, 3):
						_put(img, px + dx, y, _tone(_ramp(wood), 0.75 - dx * 0.2, px + dx, y))
				_ball(img, Vector2(px, band_y - tall), Vector2(3, 3), Color("e8b830"))
				_ball(img, Vector2(px, band_y + 3), Vector2(2, 2), Color("e8b830"))


static func _eye(img: Image, e: Vector2, face: String, _side: int, k: float) -> void:
	var x := int(e.x)
	var y := int(e.y)
	match face:
		"laugh", "squint":
			# Happy closed eyes, little upside-down smiles.
			for dx in range(-3, 4):
				_put(img, x + dx, y - (1 if absi(dx) < 2 else 0), INK)
			_put(img, x - 4, y + 1, INK)
			_put(img, x + 4, y + 1, INK)
		_:
			var ew := 3 if k > 1.0 else 2
			img.fill_rect(Rect2i(x - 1, y - 2, ew, 4), Color("2b1a17"))
			_put(img, x - 1, y - 2, Color("ffffff"))
			if face == "angry":
				img.fill_rect(Rect2i(x - 2, y - 3, ew + 2, 1), SKIN.darkened(0.2))


static func _brow(img: Image, at: Vector2, face: String, side: int, s: Dictionary, k: float) -> void:
	var c: Color = s["beard"] if (s["beard_len"] as int) > 0 else s["hair"]
	if s["cap"] == "bun":
		c = s["hair"]
	var half := int(6 * k)
	for dx in range(-half, half + 1):
		var lift := 0.0
		match face:
			"angry":
				lift = -dx * side * 0.45
			"laugh", "squint":
				lift = -2.0 + absf(dx) * 0.2
			_:
				lift = absf(dx) * 0.25
		var y := int(roundf(at.y + lift))
		_put(img, int(at.x) + dx, y, c.darkened(0.15))
		_put(img, int(at.x) + dx, y - 1, c)
		_put(img, int(at.x) + dx, y - 2 + (dx % 2), c.lightened(0.1))


static func _beard(img: Image, s: Dictionary, head: Vector2, hr: Vector2, face: String, k: float) -> void:
	var length: int = s["beard_len"]
	var mouth := head + Vector2(0, 15 * k)
	if length <= 0:
		# Big Ma: a warm smile and a dimpled chin.
		if face == "angry":
			for dx in range(-6, 7):
				_put(img, int(mouth.x) + dx, int(mouth.y) + 1, INK)
		else:
			for dx in range(-7, 8):
				_put(img, int(mouth.x) + dx, int(mouth.y) - int(absf(dx) * 0.3) + 2, INK)
			_put(img, int(mouth.x) - 8, int(mouth.y) - 1, INK)
			_put(img, int(mouth.x) + 8, int(mouth.y) - 1, INK)
		return
	var col: Color = s["beard"]
	var ramp := _ramp(col)
	var bw: float = s["beard_w"]
	var top := head.y + 2 * k
	var braided: bool = s.get("braided", false)
	for y in range(int(top), int(top + length)):
		var t := (y - top) / float(length)
		var half := bw * sqrt(maxf(0.0, 1.0 - t * t)) * (1.0 + 0.18 * sin(t * PI)) + sin(y * 0.8) * 1.2
		if braided and t > 0.45:
			# Two thick braids, bound in brass rings.
			var u := (t - 0.45) / 0.55
			for side: int in [-1, 1]:
				var bx := head.x + side * (13.0 - 4.0 * u) * k
				var bh := (9.0 - 4.0 * u) * k
				for x in range(int(bx - bh), int(bx + bh) + 1):
					var v := 0.6 - (x - bx) / bh * 0.4
					var c := _tone(ramp, v, x, y)
					if (y + int(absf(x - bx))) % 6 < 2:
						c = c.darkened(0.12)
					if int(u * 100) % 22 < 3:
						c = Color("e8b830") if x % 3 else Color("b8862a")
					_put(img, x, y, c)
			continue
		for x in range(int(head.x - half), int(head.x + half) + 1):
			var nx := (x - head.x) / maxf(half, 1.0)
			var v := clampf(0.7 - nx * 0.45 - t * 0.25, 0.0, 1.0)
			var c := _tone(ramp, v, x, y)
			# Strands.
			if (x + int(sin(y * 0.2) * 2.0)) % 4 == 0 and t > 0.1:
				c = c.darkened(0.1)
			if y < head.y + 10 * k and absf(x - head.x) < hr.x * 0.55 and y < head.y + 8 * k + absf(x - head.x) * 0.2:
				continue  # keep the cheeks and nose clear
			_put(img, x, y, c)
	# Mouth, then a big mustache over it.
	match face:
		"laugh":
			for y in range(-1, int(11 * k)):
				for x in range(int(-9 * k), int(9 * k) + 1):
					if Vector2(x / (9.0 * k), (y - 4 * k) / (6.0 * k)).length() < 1.0:
						var c := Color("6a1f22")
						if y > 6 * k:
							c = Color("d0606a")
						_put(img, int(mouth.x) + x, int(mouth.y) + y, c)
			for x in range(int(-7 * k), int(7 * k) + 1):
				_put(img, int(mouth.x) + x, int(mouth.y), Color("fff1cf"))
		"angry", "grin":
			for x in range(-7, 8):
				_put(img, int(mouth.x) + x, int(mouth.y) + 1, Color("fff1cf"))
				_put(img, int(mouth.x) + x, int(mouth.y) + 2, Color("fff1cf") if x % 3 else INK)
				_put(img, int(mouth.x) + x, int(mouth.y) + 3, INK)
		_:
			for x in range(-5, 6):
				_put(img, int(mouth.x) + x, int(mouth.y) + 2, Color("6a3a2a"))
	for side: int in [-1, 1]:
		var m := head + Vector2(side * 9 * k, 11 * k)
		_ball(img, m, Vector2(11, 5) * k, col.darkened(0.05))
		_ball(img, m + Vector2(side * 11 * k, -3 * k), Vector2(4, 3) * k, col.lightened(0.05))


## The flannel: big checks, a thin bright line, and the shading on top.
static func _shirt(img: Image, x: int, y: int, s: Dictionary, v: float) -> void:
	var cell := 18
	var a := posmod(x, cell) < 7
	var b := posmod(y + 5, cell) < 7
	var c: Color = s["shirt"]
	if a and b:
		c = s["plaid"]
	elif a or b:
		c = (s["shirt"] as Color).lerp(s["plaid"], 0.5)
	if posmod(x + 11, cell) == 0 or posmod(y - 2, cell) == 0:
		c = c.lerp(s["line"], 0.6)
	var f := 1.0
	var q := clampf(v, 0.0, 1.0) * 3.0
	var i := int(q)
	var frac := q - i
	if clampf((frac - 0.5) * 3.0 + 0.5, 0.0, 1.0) > Sprites.bayer(x, y):
		i += 1
	f = [0.62, 0.8, 0.95, 1.08][mini(i, 3)]
	_put(img, x, y, Color(c.r * f, c.g * f, c.b * f))


# --- props ----------------------------------------------------------------------

static func _props(img: Image, pose: String, arms: Array, _s: Dictionary, k: float) -> void:
	match pose:
		"mug":
			# A tankard as big as a barrel, foaming over.
			var hand: Vector2 = arms[1][2]
			var r := Rect2i(int(hand.x - 4), int(hand.y - 30), 24, 30)
			for y in range(r.position.y, r.end.y):
				for x in range(r.position.x, r.end.x):
					var v := 0.75 - (x - r.position.x) / 24.0 * 0.6
					var c := _tone(_ramp(Color("a8703a")), v, x, y)
					if (x - r.position.x) % 6 == 0:
						c = c.darkened(0.2)
					if (y - r.position.y) % 13 == 3:
						c = Color("8b8fa3")
					_put(img, x, y, c)
			for i in 9:
				_ball(img, Vector2(r.position.x + 2 + i * 2.6, r.position.y - 1 + (i % 2)), Vector2(4, 3), Color("fff8ea"))
			_ball(img, Vector2(r.end.x + 3, r.position.y + 14), Vector2(5, 8), Color("8a5a34"))
			_ball(img, hand, Vector2(10, 9), SKIN)
		"axe":
			# The family axe, over his shoulder: the head alone outweighs a cabin.
			var hand: Vector2 = arms[0][2]
			var tip := hand + Vector2(-34, -96) * k
			_capsule(img, hand + Vector2(10, 18), tip, 4.0, func(x: int, y: int, v: float) -> void:
				_put(img, x, y, _tone(_ramp(Color("b07a42")), v, x, y) if v >= 0.0 else INK))
			for y in range(int(tip.y - 6), int(tip.y + 28)):
				for x in range(int(tip.x - 26), int(tip.x + 4)):
					var u := (x - (tip.x - 26)) / 30.0
					var reach := 10.0 + 12.0 * (1.0 - u)
					if absf(y - (tip.y + 10)) < reach * 0.6 + 4:
						var c := Color("9da1b2") if u > 0.2 else Color("e3e4ea")
						if u < 0.08:
							c = Color("ffffff")
						if u > 0.75:
							c = Color("6e7282")
						_put(img, x, y, c)
			_ball(img, hand, Vector2(11, 10) * k, SKIN)
		"grind":
			pass
	# (A spear in hand is drawn over the painting by whoever holds it, the
	# very spear that will fly: see held_spear.)


# --- the silhouettes ------------------------------------------------------------

## A giant in the mist: one flat hazy shape with a warm rim of morning light
## on the side facing the sun. Baked facing right (thrown from the left).
## Frames: rising (spear held up), wind-up (drawn back over the head, point
## toward the screen), the swing through (arm out level at the height the
## spear flies, hand open: the real spear is what leaves it), and the
## follow-through.
static func _paint_shadow(frame: int, from_left: bool) -> Image:
	var w := SHADOW_SIZE.x
	var h := SHADOW_SIZE.y
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	var mask := Image.create_empty(w, h, false, Image.FORMAT_L8)
	var cx := SHADOW_HEAD.x
	var head := SHADOW_HEAD
	var sh_y := head.y + 32.0
	var ell := func(c: Vector2, r: Vector2) -> void:
		for y in range(int(c.y - r.y), int(c.y + r.y) + 1):
			for x in range(int(c.x - r.x), int(c.x + r.x) + 1):
				if x >= 0 and y >= 0 and x < w and y < h and Vector2((x - c.x) / r.x, (y - c.y) / r.y).length() < 1.0:
					mask.set_pixel(x, y, Color.WHITE)
	# Knit cap and pom-pom, head, ears, a haystack of a beard, a big nose.
	ell.call(head + Vector2(0, -13), Vector2(20, 16))
	ell.call(head + Vector2(4, -32), Vector2(6, 6))
	ell.call(head, Vector2(19, 21))
	ell.call(head + Vector2(-19, 3), Vector2(4, 6))
	ell.call(head + Vector2(21, 2), Vector2(4, 4))
	for y in range(int(head.y), int(head.y + 56)):
		var t := (y - head.y) / 56.0
		var half := 25.0 * sqrt(maxf(0.0, 1.0 - t * t)) + 1.2 * sin(y * 0.33)
		for x in range(int(cx - half), int(cx + half) + 1):
			mask.set_pixel(x, y, Color.WHITE)
	# Round shoulders and a barrel of a body.
	ell.call(Vector2(cx - 32, sh_y + 5), Vector2(18, 14))
	ell.call(Vector2(cx + 32, sh_y + 5), Vector2(18, 14))
	for y in range(int(sh_y), h):
		var t := (y - sh_y) / float(h - sh_y)
		var half := 45.0 + 5.0 * sin(t * PI)
		for x in range(int(cx - half), int(cx + half) + 1):
			if x >= 0 and x < w:
				mask.set_pixel(x, y, Color.WHITE)
	# The far arm hangs; the throwing arm moves with the frame.
	var shoulder := SHADOW_SHOULDER
	var other := Vector2(cx - 38, sh_y + 5)
	var elbow: Vector2
	var hand: Vector2
	# Which way the spear points, held (none once it has gone).
	var aim := Vector2.ZERO
	match frame:
		0:
			elbow = shoulder + Vector2(14, 32)
			hand = shoulder + Vector2(13, 64)
			aim = Vector2(0.3, -1.0)
		1:
			elbow = shoulder + Vector2(10, -32)
			hand = shoulder + Vector2(-4, -64)
			aim = Vector2(1.0, 0.18)
		2:
			elbow = shoulder + Vector2(16, -2)
			hand = SHADOW_HAND
		_:
			elbow = shoulder + Vector2(20, 20)
			hand = shoulder + Vector2(26, 46)
	_capsule_mask(mask, other, other + Vector2(-8, 36), 11.0)
	_capsule_mask(mask, other + Vector2(-8, 36), other + Vector2(-5, 72), 9.0)
	_capsule_mask(mask, shoulder, elbow, 11.0)
	_capsule_mask(mask, elbow, hand, 9.0)
	ell.call(hand, Vector2(9, 8))
	if frame == 2:
		# Fingers spread as it leaves them.
		for i in 3:
			_capsule_mask(mask, hand + Vector2(6, -4 + i * 4), hand + Vector2(13, -6 + i * 6), 1.6)
	# The spear: a haft through the fist and a leaf-shaped point.
	if aim != Vector2.ZERO:
		var along := aim.normalized()
		var side := along.orthogonal()
		var tip := hand + along * 36.0
		_capsule_mask(mask, hand - along * 22.0, tip - along * 11.0, 1.6)
		for i in 12:
			var wide := 3.6 * pow(sin(PI * i / 11.0), 0.7) + 0.5
			for j in range(-int(wide), int(wide) + 1):
				var p := tip - along * (11 - i) + side * j
				if p.x >= 0.0 and p.y >= 0.0 and p.x < w and p.y < h:
					mask.set_pixel(int(p.x), int(p.y), Color.WHITE)
	if not from_left:
		mask.flip_x()
	# Colour: flat blue haze, a rim of warm light on the top and on the side
	# facing the sun (upper left), the mist eating the bottom. ThrowSigns
	# draws it see-through.
	var body := Color(0.38, 0.41, 0.48).lerp(HAZE, 0.32)
	var rim := Color(1.0, 0.86, 0.62)
	for y in h:
		for x in w:
			if mask.get_pixel(x, y).r < 0.5:
				continue
			var c := body
			var top_open := y == 0 or mask.get_pixel(x, y - 1).r < 0.5
			var left_open := x == 0 or mask.get_pixel(x - 1, y).r < 0.5
			if top_open or left_open:
				c = body.lerp(rim, 0.6)
			elif (y > 1 and mask.get_pixel(x, y - 2).r < 0.5) or (x > 1 and mask.get_pixel(x - 2, y).r < 0.5):
				c = body.lerp(rim, 0.22)
			var fade := clampf((y - head.y - 80.0) / 60.0, 0.0, 1.0)
			if fade > 0.0 and Sprites.bayer(x, y) < fade * 0.9:
				continue
			img.set_pixel(x, y, c.lerp(HAZE, fade * 0.5 + 0.08))
	return img


static func _capsule_mask(mask: Image, a: Vector2, b: Vector2, r: float) -> void:
	var lo := a.min(b) - Vector2(r, r)
	var hi := a.max(b) + Vector2(r, r)
	for y in range(int(lo.y), int(hi.y) + 1):
		for x in range(int(lo.x), int(hi.x) + 1):
			if x < 0 or y < 0 or x >= mask.get_width() or y >= mask.get_height():
				continue
			if Geometry2D.get_closest_point_to_segment(Vector2(x, y), a, b).distance_to(Vector2(x, y)) <= r:
				mask.set_pixel(x, y, Color.WHITE)


# --- painting helpers -------------------------------------------------------------

static func _put(img: Image, x: int, y: int, c: Color) -> void:
	if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
		img.set_pixel(x, y, c)


## Four tones from shadow to highlight.
static func _ramp(base: Color) -> Array:
	return [base.darkened(0.36), base.darkened(0.16), base, base.lightened(0.16)]


## Picks a tone for brightness v (0..1), dithering only near band edges.
static func _tone(ramp: Array, v: float, x: int, y: int) -> Color:
	var q := clampf(v, 0.0, 1.0) * (ramp.size() - 1)
	var i := int(q)
	var frac := q - i
	if i + 1 < ramp.size() and clampf((frac - 0.5) * 3.0 + 0.5, 0.0, 1.0) > Sprites.bayer(x, y):
		i += 1
	return ramp[mini(i, ramp.size() - 1)]


## A shaded ball (head, nose, hand, pom-pom).
static func _ball(img: Image, c: Vector2, r: Vector2, base: Color) -> void:
	var ramp := _ramp(base)
	var l := LIGHT.normalized()
	for y in range(int(c.y - r.y), int(c.y + r.y) + 1):
		for x in range(int(c.x - r.x), int(c.x + r.x) + 1):
			var n := Vector2((x - c.x) / maxf(r.x, 1.0), (y - c.y) / maxf(r.y, 1.0))
			var d := n.length_squared()
			if d >= 1.0:
				continue
			var nz := sqrt(1.0 - d)
			var v := clampf(Vector3(n.x, n.y, nz).dot(l) * 0.75 + 0.3, 0.0, 1.0)
			_put(img, x, y, _tone(ramp, v, x, y))


## A shaded tube from a to b; `paint(x, y, v)` colours each pixel (v < 0 on
## the outermost ring, for an edge line).
static func _capsule(img: Image, a: Vector2, b: Vector2, r: float, paint: Callable) -> void:
	var lo := a.min(b) - Vector2(r, r)
	var hi := a.max(b) + Vector2(r, r)
	var l := LIGHT.normalized()
	for y in range(int(lo.y), int(hi.y) + 1):
		for x in range(int(lo.x), int(hi.x) + 1):
			if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height():
				continue
			var p := Vector2(x, y)
			var q := Geometry2D.get_closest_point_to_segment(p, a, b)
			var d := p.distance_to(q)
			if d > r:
				continue
			if d > r - 1.0:
				paint.call(x, y, -1.0)  # the rim: callers draw a dark edge
				continue
			var n2 := (p - q) / r
			var nz := sqrt(maxf(0.0, 1.0 - n2.length_squared()))
			var v := clampf(Vector3(n2.x, n2.y, nz).dot(l) * 0.75 + 0.3, 0.0, 1.0)
			paint.call(x, y, v)


## A warm ink line around the whole figure.
static func _outline(img: Image) -> void:
	var w := img.get_width()
	var h := img.get_height()
	var src := img.duplicate() as Image
	for y in h:
		for x in w:
			if src.get_pixel(x, y).a > 0.0:
				continue
			for o: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var q := Vector2i(x, y) + o
				if q.x >= 0 and q.y >= 0 and q.x < w and q.y < h and src.get_pixel(q.x, q.y).a > 0.0:
					img.set_pixel(x, y, INK)
					break


## Distance haze over everything, and the mist rising to swallow the legs.
static func _finish(img: Image, s: Dictionary) -> void:
	var haze: float = s["haze"]
	var from: int = s["fade_from"]
	var h := img.get_height()
	for y in h:
		var fade := clampf((y - from) / float(h - from), 0.0, 1.0)
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a <= 0.0:
				continue
			if fade > 0.0 and Sprites.bayer(x, y) < fade * 0.95:
				img.set_pixel(x, y, Color(0, 0, 0, 0))
				continue
			c = c.lerp(HAZE, haze + fade * 0.45)
			img.set_pixel(x, y, Color(c, 1.0))
