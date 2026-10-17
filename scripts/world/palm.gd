class_name Palm
extends Node2D
## A coconut palm rising through the canopy. When anyone in the crew
## wanders beneath it, it starts to (politely) drop coconuts on them.
## The host decides when; the coconuts fall the same on every machine.

const REACH := 150.0

var level: Level
## Coconuts hang this far either side of the crown.
var spread := 16.0
## Seconds between drops while someone is near: [min, max].
var every := [1.5, 2.8]
## Passed on to each coconut (e.g. "hang": a longer warning wiggle).
var coconut := {}
## -1 or 1: the trunk leans that way, so the crown hangs out over a gap.
var lean := 0
var _rng := RandomNumberGenerator.new()
var _crown: Texture2D
var _trunk: Texture2D
var _coconut: Texture2D
var _timer := 1.2
var _t := 0.0


func _init(s := 0, opts := {}) -> void:
	_rng.seed = s * 131 + 17
	z_index = -3
	spread = float(opts.get("spread", spread))
	every = opts.get("every", every)
	lean = int(opts.get("lean", 0))
	if opts.has("hang"):
		coconut["hang"] = float(opts["hang"])


func _ready() -> void:
	_crown = _bake_crown()
	_trunk = _bake_trunk(int(level.death_y - position.y) + 20)
	_coconut = Sprites.tex("coconut")
	_t = _rng.randf() * 10.0


func _process(delta: float) -> void:
	_t += delta
	if Net.is_host() and level.active and level.anyone_near(global_position.x, REACH):
		_timer -= delta
		if _timer <= 0.0:
			_timer = _rng.randf_range(every[0], every[1])
			_drop()
	queue_redraw()


func _drop() -> void:
	level.spawn_faller("coconut", position + Vector2(_rng.randf_range(-spread, spread), 6.0).round(), coconut)


func _draw() -> void:
	var sway := roundf(sin(_t * 1.1) * 1.0)
	draw_texture(_trunk, Vector2(-12, 2))
	draw_texture(_coconut, Vector2(-6, 0))
	draw_texture(_coconut, Vector2(0, 1))
	draw_texture(_crown, Vector2(-34 + sway, -16))
	draw_texture(_coconut, Vector2(-3, 3))


func _bake_trunk(h: int) -> ImageTexture:
	var img := Image.create_empty(24, h, false, Image.FORMAT_RGBA8)
	var ring := Color("7d5330")
	var bark := Color("a7743f")
	var lit := Color("c99558")
	var phase := _rng.randf() * TAU
	for y in h:
		var x := 12 + int(roundf(sin(y * 0.018 + phase) * 4.0 * clampf(y / 40.0, 0.0, 1.0)))
		if lean != 0:
			x = 12 - lean * mini(y / 3, 8) + int(roundf(sin(y * 0.03) * 1.0))
		var half := 2 if y < 6 else 3
		var col := ring if y % 5 == 0 else bark
		img.fill_rect(Rect2i(x - half, y, half * 2, 1), col)
		if y % 5 != 0:
			Branch.put(img, x - half, y, lit)
			Branch.put(img, x + half - 1, y, ring)
	return ImageTexture.create_from_image(img)


func _bake_crown() -> ImageTexture:
	var img := Image.create_empty(68, 34, false, Image.FORMAT_RGBA8)
	var spine := Color("4f6d24")
	var leaf := Color("7d9f35")
	var leaf_hi := Color("a7c04a")
	var tip := Color("c3cf5a")
	var c := Vector2(34, 14)
	for f in 8:
		var ang := lerpf(-PI + 0.15, -0.15, f / 7.0) + _rng.randf_range(-0.12, 0.12)
		var dir := Vector2(cos(ang), sin(ang) * 0.55)
		var length := _rng.randf_range(22.0, 30.0)
		for s in int(length):
			var t := s / length
			var p := (c + dir * s + Vector2(0, t * t * 16.0)).round()
			var fronds := int(lerpf(4.0, 1.0, t))
			for k in range(1, fronds + 1):
				Branch.put(img, int(p.x), int(p.y) + k, leaf if k < fronds else (tip if t > 0.7 else leaf))
			Branch.put(img, int(p.x), int(p.y) - 1, leaf_hi)
			Branch.put(img, int(p.x), int(p.y), spine)
	# Dark heart of the crown where the coconuts hang.
	img.fill_rect(Rect2i(31, 13, 7, 4), spine)
	return ImageTexture.create_from_image(img)
