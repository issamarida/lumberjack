class_name CaveBell
extends Node2D
## A bell crystal: a cluster of amethyst (or emerald) growing out of the
## rock by the path, humming faintly. Give it a whack and it rings: rings of
## sound spread out of it, it flashes its own colour, and every glass bridge
## of the same colour nearby (CaveBridge, within RANGE) grows across the dark
## for a few seconds. It can be rung again a moment later, which keeps the
## bridges standing.
##
## It is "choppable" like a CaveShard, and claimed from the host the same
## way: the first swing wins, the host stamps the ring with its clock and
## tells everyone, so the bridges grow on every screen together. The host
## frees the claim once the bell has settled (COOLDOWN).
##
## With "hang" it hangs from the roof instead, point down, to be rung with a
## swing in the air.

## Bridges of its colour this close (x) answer it.
const RANGE := 480.0
## Its own flash: violet light over the bridges it wakes.
const FLASH := 0.5
const LIGHT_RADIUS := 110
const LIGHT_BANDS := [[0.4, 0.95], [0.7, 0.6], [1.0, 0.28]]
## Seconds before it can be rung again.
const COOLDOWN := 1.0
## The axe's reach gets this much extra around the bell.
const REACH_BONUS := 6.0

var level: Level
## "violet" or "green": which bridges answer it.
var tone := "violet"
var hang := false
## Read by the lumberjack's axe: added to its reach.
var chop_radius := REACH_BONUS
## Level clock when it last rang (-1: never).
var rung_at := -1.0
## 0..1, this frame's light (CaveLights reads it for the backdrop's geode).
var light_level := 0.0
var allow_light := true
var _asked_at := -10.0
var _released := true
var _crystal: Sprite2D
var _halo: Sprite2D
var _rings: Node2D
var _light: PointLight2D
var _seed := 0


func _init(bell_tone := "violet", seed_value := 0, opts := {}) -> void:
	tone = bell_tone
	_seed = seed_value
	hang = bool(opts.get("hang", false))
	z_index = 1


func _ready() -> void:
	add_to_group("choppable")
	add_to_group("cave_bell")
	add_to_group("cave_waker")
	var baked := _bake()
	var rock := Sprite2D.new()
	rock.texture = baked[0]
	rock.centered = false
	rock.offset = baked[2]
	add_child(rock)
	_crystal = Sprite2D.new()
	_crystal.texture = baked[1]
	_crystal.centered = false
	_crystal.offset = baked[2]
	_crystal.material = CaveLight.unshaded()
	add_child(_crystal)
	_halo = Sprite2D.new()
	_halo.texture = CaveArt.halo(16, palette()[3], 0.12)
	_halo.material = CaveLight.glow()
	add_child(_halo)
	_rings = Node2D.new()
	_rings.material = CaveLight.unshaded()
	_rings.draw.connect(_draw_rings)
	add_child(_rings)
	_light = CaveLight.make(LIGHT_RADIUS, LIGHT_BANDS, palette()[3])
	add_child(_light)
	_update()


func palette() -> Array:
	return CaveArt.tone(tone)


## Seconds since it last rang (a big number if it never has).
func since() -> float:
	return (level.clock - rung_at) if level and rung_at >= 0.0 else 999.0


func is_ready() -> bool:
	return since() >= COOLDOWN


func can_chop() -> bool:
	return is_ready() and level != null and level.clock - _asked_at > 0.5


## Called by the axe. Sparks fly here at once; the ring waits for the host.
func chop(by: Lumberjack, dir: int) -> bool:
	if not can_chop():
		return false
	_asked_at = level.clock
	var p := palette()
	Fx.burst(get_parent(), global_position, "dot", 6, 0.5, [p[4].to_html(false), p[3].to_html(false), p[2].to_html(false)], {"dir": Vector2(dir, -1), "spread": 70.0, "speed": Vector2(30, 70), "gravity": Vector2(0, 260)})
	if by and by.is_local:
		level.claim(self, "ring")
	return true


func on_granted(what: String, _peer: int) -> void:
	if what == "ring" and Net.is_host():
		level.broadcast(self, "ring_at", [level.clock])


func on_denied(what: String) -> void:
	if what == "ring":
		_asked_at = -10.0


## Everyone: the bell rings, stamped with the host's clock, and its bridges
## answer.
func ring_at(t: float) -> void:
	rung_at = t
	_released = false
	Audio.play_note("bell_ring", 0.0 if tone == "violet" else 5.0, _volume(-2.0))
	var p := palette()
	_shine(Fx.burst(get_parent(), global_position + Vector2(0, -6 if not hang else 6), "plus", 8, 0.7, [p[4].to_html(false), p[3].to_html(false)], {"spread": 180.0, "speed": Vector2(18, 46), "gravity": Vector2.ZERO, "damping": Vector2(40, 70)}))
	for node in get_tree().get_nodes_in_group("cave_bridge"):
		var bridge := node as CaveBridge
		if bridge and bridge.tone == tone and absf(bridge.center_x() - global_position.x) < RANGE:
			bridge.grow(t, global_position.x)


func _process(_delta: float) -> void:
	_update()


func _physics_process(_delta: float) -> void:
	# Host: once it has settled, anyone may ring it again.
	if Net.is_host() and not _released and level and is_ready():
		_released = true
		level.release(self, "ring")


func _update() -> void:
	var dt := since()
	var b := CaveLight.envelope(dt, FLASH) if rung_at >= 0.0 else 0.0
	light_level = b
	_light.energy = b * 1.2
	_light.enabled = allow_light and b > 0.0
	var glow: float
	if is_ready():
		# Ready: a slow, stepped hum, inviting a swing.
		glow = 0.6 + roundf(sin((level.clock if level else 0.0) * 2.0 + _seed) * 1.5) * 0.07
	else:
		glow = 0.45
	glow = maxf(glow, b)
	_crystal.modulate = Color(glow, glow, glow)
	_halo.modulate.a = maxf(b, 0.45 if is_ready() else 0.2)
	_rings.visible = rung_at >= 0.0 and dt < 1.4
	if _rings.visible:
		_rings.queue_redraw()


## Rings of sound spreading out of it, in hard pixels, for a moment.
func _draw_rings() -> void:
	var dt := since()
	var c: Color = palette()[3]
	var center := Vector2(0, -8 if not hang else 8)
	for k in 3:
		var t := dt - k * 0.22
		if t < 0.0 or t > 0.9:
			continue
		var r := 6.0 + t * 70.0
		var a := (1.0 - t / 0.9)
		# Every other step of the circle, so it reads as a ringing wave.
		var steps := int(r * 1.6)
		for i in steps:
			if i % 2 == 1:
				continue
			var ang := TAU * i / steps
			var q := (center + Vector2(cos(ang), sin(ang) * 0.75) * r).round()
			_rings.draw_rect(Rect2(q, Vector2.ONE), Color(c, roundf(a * 3.0) / 3.0))


func wake_point() -> Vector2:
	return global_position


func wake_reach() -> float:
	return LIGHT_RADIUS * 0.9


func wake_level() -> float:
	return CaveLight.wake(since(), FLASH) if rung_at >= 0.0 else 0.0


## Quieter the further it is from this machine's lumberjack.
func _volume(db: float) -> float:
	var me := Lumberjack.local_player
	var d := me.global_position.distance_to(global_position) if me else 0.0
	return db - clampf((d - 160.0) / 20.0, 0.0, 30.0)


func _shine(p: CPUParticles2D) -> void:
	if p:
		p.material = CaveLight.unshaded()


## [rock nub (lit by the world), crystal (self-lit), offset]. The origin
## sits at chest height, where the axe looks for it.
func _bake() -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = _seed * 517 + 11
	var w := 30
	var h := 30
	var foot := Vector2(15, 26)
	var shades := palette()
	var rock := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	for x in range(6, 25):
		var top := 24 + absi(x - 15) / 3
		for y in range(top, h):
			rock.set_pixel(x, y, CaveArt.SLATE[4] if y == top else CaveArt.SLATE[2 + (x + y) % 2])
	var crystal := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	# A tall bell-shaped heart with two leaning sisters, and a few chips.
	CaveArt.prism(crystal, foot + Vector2(-6, 1), 5.0, 12.0, -0.55, shades)
	CaveArt.prism(crystal, foot + Vector2(6, 1), 5.0, 13.0, 0.5, shades)
	CaveArt.prism(crystal, foot + Vector2(0, 1), 9.0, 22.0, rng.randf_range(-0.08, 0.08), shades)
	CaveArt.prism(crystal, foot + Vector2(-10, 1), 3.0, 6.0, -0.9, shades)
	CaveArt.prism(crystal, foot + Vector2(10, 1), 3.0, 5.0, 0.9, shades)
	var center := Vector2(15, 14)
	if hang:
		rock.flip_y()
		crystal.flip_y()
		center.y = h - center.y
	return [ImageTexture.create_from_image(rock), ImageTexture.create_from_image(crystal), -center]
