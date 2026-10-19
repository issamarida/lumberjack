class_name CaveShard
extends Node2D
## A small crystal growing out of the rock right at your feet, down where
## the big crystals have gone dark. Give it a whack with the axe and it
## flashes, lighting the way ahead for the whole crew; then it sits dim for
## four seconds, slowly gathering itself, before it can flash again.
##
## It is "choppable" like a falling coconut, but it is claimed from the
## host: the first swing wins, the host stamps the flash with its clock and
## tells everyone, so every screen lights up together. The host frees the
## claim again once the crystal has recharged. Its flash wakes the glow-worms
## on the rock around it like a great crystal's ("cave_waker").

const FLASH := 0.5
const DIM := 4.0
## The axe's reach gets this much extra around the crystal.
const REACH_BONUS := 5.0

var level: Level
## Read by the lumberjack's axe: added to its reach.
var chop_radius := REACH_BONUS
## Level clock when it last flashed (-1: never).
var flashed_at := -1.0
## 0..1, this frame's light (read by CaveLights for the backdrop).
var light_level := 0.0
var allow_light := true
var _asked_at := -10.0
var _released := true
var _rock: Sprite2D
var _crystal: Sprite2D
var _halo: Sprite2D
var _light: PointLight2D
var _seed := 0
var _was_ready := true


func _init(seed_value := 0) -> void:
	_seed = seed_value
	z_index = 1


func _ready() -> void:
	add_to_group("choppable")
	add_to_group("cave_shard")
	add_to_group("cave_waker")
	var baked := _bake()
	_rock = Sprite2D.new()
	_rock.texture = baked[0]
	_rock.centered = false
	_rock.offset = baked[2]
	add_child(_rock)
	_crystal = Sprite2D.new()
	_crystal.texture = baked[1]
	_crystal.centered = false
	_crystal.offset = baked[2]
	_crystal.material = CaveLight.unshaded()
	add_child(_crystal)
	_halo = Sprite2D.new()
	_halo.texture = CaveArt.halo(14, CaveArt.CRYSTAL[3], 0.12)
	_halo.material = CaveLight.glow()
	add_child(_halo)
	_light = CaveLight.flash_light()
	add_child(_light)
	_update()


## Seconds since the last flash (a big number if it never has).
func since() -> float:
	return (level.clock - flashed_at) if level and flashed_at >= 0.0 else 999.0


func is_ready() -> bool:
	return since() >= FLASH + DIM


func can_chop() -> bool:
	return is_ready() and level != null and level.clock - _asked_at > 0.6


## Called by the axe. Sparks fly here at once; the flash waits for the host.
func chop(by: Lumberjack, dir: int) -> bool:
	if not can_chop():
		return false
	_asked_at = level.clock
	Fx.burst(get_parent(), global_position, "dot", 6, 0.5, ["e9fbff", "98d6ff", "4f93e0"], {"dir": Vector2(dir, -1), "spread": 70.0, "speed": Vector2(30, 70), "gravity": Vector2(0, 260)})
	if by and by.is_local:
		level.claim(self, "chop")
	return true


func on_granted(what: String, _peer: int) -> void:
	if what == "chop" and Net.is_host():
		level.broadcast(self, "flash_at", [level.clock])


func on_denied(what: String) -> void:
	if what == "chop":
		_asked_at = -10.0


## Everyone: the crystal flashes, stamped with the host's clock.
func flash_at(t: float) -> void:
	flashed_at = t
	_released = false
	_was_ready = false
	Audio.play("shard", _volume(-3.0))
	var parent := get_parent()
	_shine(Fx.burst(parent, global_position, "plus", 8, 0.6, ["e9fbff", "98d6ff"], {"spread": 180.0, "speed": Vector2(20, 50), "gravity": Vector2.ZERO, "damping": Vector2(50, 80)}))


func _process(_delta: float) -> void:
	_update()


func _physics_process(_delta: float) -> void:
	# Host: once it has gathered itself again, anyone may claim it.
	if Net.is_host() and not _released and level and is_ready():
		_released = true
		level.release(self, "chop")


func _update() -> void:
	var dt := since()
	var b := CaveLight.envelope(dt, FLASH) if flashed_at >= 0.0 else 0.0
	light_level = b
	_light.energy = b * CaveLight.FLASH_ENERGY
	_light.enabled = allow_light and b > 0.0
	var glow: float
	if is_ready():
		# Ready: a slow, stepped breathing glow, inviting a swing.
		glow = 0.55 + roundf(sin((level.clock if level else 0.0) * 2.4 + _seed) * 1.5) * 0.06
		if not _was_ready:
			_was_ready = true
			Audio.play("recharge", _volume(-12.0))
			_shine(Fx.burst(get_parent(), global_position + Vector2(0, -4), "plus", 4, 0.4, ["e9fbff", "98d6ff"], {"spread": 180.0, "speed": Vector2(10, 24), "gravity": Vector2.ZERO}))
	else:
		# Spent: dark, then gathering itself in three steps near the end.
		var left := FLASH + DIM - dt
		glow = 0.12 + (0.0 if left > 0.9 else ceilf((0.9 - left) / 0.3) * 0.11)
	glow = maxf(glow, b)
	_crystal.modulate = Color(glow, glow, glow)
	_halo.modulate.a = maxf(b, 0.5 if is_ready() else 0.0)


func wake_point() -> Vector2:
	return global_position


func wake_reach() -> float:
	return CaveLight.FLASH_RADIUS * 0.92


func wake_level() -> float:
	return CaveLight.wake(since(), FLASH) if flashed_at >= 0.0 else 0.0


## Quieter the further it is from this machine's lumberjack.
func _volume(db: float) -> float:
	var me := Lumberjack.local_player
	var d := me.global_position.distance_to(global_position) if me else 0.0
	return db - clampf((d - 160.0) / 20.0, 0.0, 30.0)


## Sparkles shine by themselves, even in the dark.
func _shine(p: CPUParticles2D) -> void:
	if p:
		p.material = CaveLight.unshaded()


## [rock nub (lit by the world), crystal (self-lit), offset].
func _bake() -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = _seed * 313 + 5
	var w := 26
	var h := 24
	var foot := Vector2(13, 20)
	var rock := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	for x in range(5, 21):
		var top := 18 + absi(x - 13) / 3
		for y in range(top, h):
			rock.set_pixel(x, y, CaveArt.SLATE[4] if y == top else CaveArt.SLATE[2 + (x + y) % 2])
	var crystal := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	CaveArt.prism(crystal, foot + Vector2(-5, 1), 5.0, 11.0, -0.5)
	CaveArt.prism(crystal, foot + Vector2(5, 1), 5.0, 10.0, 0.55)
	CaveArt.prism(crystal, foot + Vector2(0, 1), 7.0, 17.0, rng.randf_range(-0.12, 0.12))
	# The origin sits at chest height, where the axe looks for it.
	var center := Vector2(13, 11)
	return [ImageTexture.create_from_image(rock), ImageTexture.create_from_image(crystal), -center]
