class_name CaveLake
extends Node2D
## The underground lake: still black water between the stepping stones that
## mirrors everything above it, so every crystal flash, every lantern and
## every glass bridge shows twice (shaders/backdrops/cave_lake.gdshader).
## Drops fall from the roof on the beat and spread rings; anyone who falls
## in makes a splash and wakes at the last lantern (LevelCave.is_out reads
## `surface_y` and the span).
##
## Origin: the left end of the surface. Drawn over the crew (it hides
## whatever sinks below the surface) and under the falling things.

const SHADER := preload("res://shaders/backdrops/cave_lake.gdshader")
const DEPTH := 120
## A drop falls somewhere on the lake every this many beats.
const DROP_BEATS := 2

var level: Level
var width := 400
var lights: CaveLights
var _mat: ShaderMaterial
var _rect: ColorRect
var _rings: Array = []     # [x local, clock, strength]
var _above := {}           # Node2D -> true while above the surface
var _last_drop := -1


func _init(w := 400) -> void:
	width = w
	z_index = 4


func _ready() -> void:
	add_to_group("cave_lake")
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_mat.set_shader_parameter("size", Vector2(width, DEPTH))
	_mat.set_shader_parameter("origin", global_position)
	_rect = ColorRect.new()
	_rect.size = Vector2(width, DEPTH)
	_rect.material = _mat
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_rect)


## The surface (world y) and whether world x is over the water.
func surface_y() -> float:
	return global_position.y


func covers(x: float) -> bool:
	return x > global_position.x and x < global_position.x + width


func _process(_delta: float) -> void:
	if level == null:
		return
	var cam := get_viewport().get_camera_2d()
	var cx := cam.get_screen_center_position().x if cam else 0.0
	visible = cx + 200.0 > global_position.x and cx - 200.0 < global_position.x + width
	if not visible:
		return
	_drops(cx)
	_splashes()
	var packed: Array[Vector3] = []
	for r: Array in _rings:
		packed.append(Vector3(r[0], r[1], r[2]))
	while packed.size() < 6:
		packed.append(Vector3.ZERO)
	_mat.set_shader_parameter("rings", packed)
	_mat.set_shader_parameter("clock", level.clock)
	_mat.set_shader_parameter("flash", lights.flash if lights else 0.0)


## On every other beat a drop falls from the roof somewhere near the
## middle of the screen (the same spot on every machine).
func _drops(cx: float) -> void:
	var beat := floori(level.clock / CaveLight.BEAT)
	if beat == _last_drop or beat % DROP_BEATS != 0:
		return
	_last_drop = beat
	var h := fposmod(sin(beat * 12.9898) * 43758.5453, 1.0)
	var x := clampf(cx - global_position.x - 140.0 + h * 280.0, 4.0, width - 4.0)
	_ring(x, 0.6)


func _ring(x: float, strength: float) -> void:
	_rings.append([x, level.clock, strength])
	while _rings.size() > 6:
		_rings.pop_front()


## Anything that drops through the surface splashes.
func _splashes() -> void:
	var things: Array = level.lumberjacks()
	for node in level.get_children():
		if node is Faller and (node as Faller).visible:
			things.append(node)
	for node: Variant in things:
		var n2 := node as Node2D
		if n2 == null or not is_instance_valid(n2):
			continue
		var p := n2.global_position
		var above := p.y < surface_y() + 1.0
		var was: bool = _above.get(n2, true)
		_above[n2] = above
		if was and not above and covers(p.x) and p.y < surface_y() + 24.0:
			var big := n2 is Lumberjack
			_ring(p.x - global_position.x, 1.0 if big else 0.7)
			var burst := Fx.burst(get_parent(), Vector2(p.x, surface_y()), "dot", 12 if big else 5, 0.6, ["d6f0ff", "a8d8f0", "6db0ff"], {"spread": 40.0, "speed": Vector2(40, 90) if big else Vector2(20, 50), "gravity": Vector2(0, 360)})
			if burst:
				burst.material = CaveLight.unshaded()
				burst.z_index = 5
			var me := Lumberjack.local_player
			if me and me.global_position.distance_to(p) < 260.0:
				Audio.play("splash", -2.0 if big else -9.0)
	for key: Variant in _above.keys():
		if not is_instance_valid(key):
			_above.erase(key)
