class_name Willow
extends Node2D
## A weeping willow standing in the mill pond, knocked about by the storm.
## Its crown hangs over the water in long trailing curtains, and from some
## of the strands dangle the snapped twigs the crew chops for chop-boosts
## (see TwigBranch). Every so often a gust gets into it: the whole tree
## shudders, leaves fly, and its twigs drop into the pond (on the shared
## clock, in step with its twigs). The middle one, the great old willow, was
## split by lightning: half its trunk torn open, pale heartwood showing.
## Scenery only. Origin is where the trunk meets the water.

const W := 320
const H := 172
const BASE := 160
const CROWN_Y := 26
const LEAVES := [Color("a7c04a"), Color("8fae3c"), Color("6f8f2e"), Color("c3cf5a")]
const LEAF_DK := Color("4f6d24")
const BARK := Color("6e5a48")
const BARK_LIT := Color("94806a")
const BARK_DK := Color("46382c")
const HEART := Color("e8d2a6")
const PHASES := [0.0, 4.0, 8.0]

var index := 0
## Strand tips (world positions) that must end right over a twig.
var tips: Array = []
var _tex: Texture2D
var _last_until := 99.0
var _shake := 0


func _init(i := 0) -> void:
	index = i
	z_index = -5


func _ready() -> void:
	_tex = _bake()


func _process(_delta: float) -> void:
	var level := Level.current
	if level == null:
		return
	var until := TwigBranch.until_gust(level.clock, PHASES[index])
	# The gust: a shudder building for half a second, then leaves let go.
	var shake := 0
	if until < 0.6 and level.active:
		shake = 1 if int(until * 30.0) % 2 == 0 else -1
	if until > _last_until + 1.0 and level.active:
		var me := Lumberjack.local_player
		if me and absf(me.global_position.x - global_position.x) < 400.0:
			Fx.burst(get_parent(), global_position + Vector2(0, -BASE + CROWN_Y + 30), "leaf", 16, 2.2, Fx.LEAVES,
				{"spread": 180.0, "speed": Vector2(20, 60), "gravity": Vector2(30, 40), "damping": Vector2(10, 20), "spin": 200.0, "extents": Vector2(110, 20)})
			Audio.play("rustle", -2.0)
	_last_until = until
	if shake != _shake:
		_shake = shake
		queue_redraw()


func _draw() -> void:
	draw_texture(_tex, Vector2(-W / 2.0 + _shake, -BASE))


func _bake() -> ImageTexture:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2207 + index * 41
	var img := Image.create_empty(W, H, false, Image.FORMAT_RGBA8)
	var cx := W / 2
	var great := index == 1
	var lean: float = [-0.1, 0.04, 0.12][index]
	# The trunk: gnarled and furrowed, flaring into roots at the water.
	for y in range(CROWN_Y + 20, H):
		var k := float(y - CROWN_Y - 20) / (H - CROWN_Y - 20)
		var half := int(5 + k * k * (12 if great else 8) + (2 if great else 0))
		var x := cx + int(roundf((BASE - y) * lean))
		for xx in range(-half, half + 1):
			var c := BARK
			if xx < -half + 2:
				c = BARK_LIT
			elif xx > half - 3:
				c = BARK_DK
			elif (xx + 40 + int(sin(y * 0.2) * 1.5)) % 4 == 0:
				c = BARK_DK.lerp(BARK, 0.3)
			Branch.put(img, x + xx, y, c)
		Branch.put(img, x - half - 1, y, Color("2b1a17"))
		Branch.put(img, x + half + 1, y, Color("2b1a17"))
		if great and y > CROWN_Y + 34 and y < BASE - 20:
			# The lightning split: a jagged seam of pale heartwood.
			var seam := x + int(roundf(sin(y * 0.35) * 2.0)) - 1
			Branch.put(img, seam - 1, y, Color("2b1a17"))
			Branch.put(img, seam, y, HEART)
			Branch.put(img, seam + 1, y, HEART.darkened(0.12))
			Branch.put(img, seam + 2, y, HEART.darkened(0.25))
			Branch.put(img, seam + 3, y, Color("2b1a17"))
	# A hollow knot.
	var kx := cx + int(roundf((BASE - 100) * lean)) - 3
	VillagePaint.rect(img, kx, 98, 5, 7, Color("2b1a17"))
	VillagePaint.rect(img, kx + 1, 99, 3, 5, Color("1e1612"))
	# Limbs reaching out under the crown.
	for side: int in [-1, 1]:
		var length := 70 + rng.randi_range(0, 30)
		for k in length:
			var x := cx + side * k
			var y := CROWN_Y + 26 - int(sin(float(k) / length * PI) * 8.0) + (k * k) / 700
			Branch.put(img, x, y, BARK)
			Branch.put(img, x, y + 1, BARK_DK)
			if k < 20:
				Branch.put(img, x, y + 2, BARK_DK)
	if great:
		# A limb torn off, hanging by a strip of bark.
		for k in 44:
			Branch.put(img, cx + 18 + k / 4, CROWN_Y + 30 + k, BARK_LIT)
			Branch.put(img, cx + 19 + k / 4, CROWN_Y + 30 + k, BARK_DK)
		for k in 6:
			Branch.put(img, cx + 28 - k, CROWN_Y + 74 + k / 2, HEART)
	# The crown: a broad, low dome of small leafy clumps, lit on top.
	for i in 300:
		var a := rng.randf_range(PI, TAU)
		var r := sqrt(rng.randf())
		var bx := cx + int(cos(a) * r * (W / 2.0 - 30))
		var by := CROWN_Y + 18 + int(sin(a) * r * 24.0)
		var rr := rng.randi_range(4, 7)
		for yy in range(-rr, rr + 1):
			for xx in range(-rr, rr + 1):
				if Vector2(xx, yy * 1.4).length() > rr:
					continue
				var c: Color = LEAVES[1]
				if yy < -rr / 2:
					c = LEAVES[3] if xx < 0 else LEAVES[0]
				elif yy > rr / 3:
					c = LEAVES[2]
				if Sprites.bayer(bx + xx, by + yy) < 0.12:
					c = LEAF_DK
				Branch.put(img, bx + xx, by + yy, c)
	# Curtains of strands trailing down from the crown's rim.
	var strands: Array = []
	for x in range(18, W - 18, 3):
		var u := absf(x - cx) / (W / 2.0 - 18)
		var rim := CROWN_Y + 18 + int(sqrt(maxf(0.0, 1.0 - u * u)) * 20.0)
		var length := rng.randi_range(14, 44) + int((1.0 - u) * 16.0)
		strands.append([x, rim, rim + length])
	var origin := position - Vector2(W / 2.0, BASE)
	for tip: Variant in tips:
		var t := (tip as Vector2) - origin
		if t.x > 6 and t.x < W - 6:
			var u := absf(t.x - cx) / (W / 2.0 - 18)
			var rim := CROWN_Y + 18 + int(sqrt(maxf(0.0, 1.0 - u * u)) * 20.0)
			strands.append([int(t.x), rim, int(t.y) - 3])
	for s: Array in strands:
		var sx: int = s[0]
		for y in range(int(s[1]), int(s[2])):
			var sway := int(roundf(sin(y * 0.12 + sx * 0.7) * 0.7))
			Branch.put(img, sx + sway, y, LEAVES[2] if y % 3 else LEAVES[0])
			if y % 3 == 0:
				Branch.put(img, sx + sway + (1 if (y / 3) % 2 == 0 else -1), y, LEAVES[1])
		Branch.put(img, sx, int(s[2]), LEAVES[3])
	return ImageTexture.create_from_image(img)
