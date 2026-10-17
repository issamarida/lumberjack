class_name RimLight
extends Node2D
## A warm one-pixel rim of light along a lumberjack's top and back edge,
## as if the embers and the amber lightning were behind him. It is the
## lumberjack's own frame drawn again one pixel up and one pixel over, as a
## flat warm silhouette tucked behind him, so only the edge shows. It flares
## when lightning lands and turns gold at dawn. Unshaded, so the night tint
## never dulls it.

const SHADER := "shader_type canvas_item;\nrender_mode unshaded;\nuniform vec4 rim : source_color = vec4(1.0);\nvoid fragment() { COLOR = vec4(rim.rgb, texture(TEXTURE, UV).a * rim.a); }"
const AMBER := Color(1.0, 0.66, 0.32)
const FLASH := Color(1.0, 0.93, 0.78)
const DAWN := Color(1.0, 0.82, 0.55)

static var _shader: Shader

var target: Lumberjack
var director: StormDirector
var _mat: ShaderMaterial


func _init(who: Lumberjack, storm: StormDirector) -> void:
	target = who
	director = storm
	z_index = 1
	z_as_relative = false


func _ready() -> void:
	_mat = ShaderMaterial.new()
	_mat.shader = RimLight.silhouette()
	material = _mat


## A flat, unshaded silhouette of whatever texture is drawn with it.
static func silhouette() -> Shader:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SHADER
	return _shader


func _process(_delta: float) -> void:
	if not is_instance_valid(target):
		return
	global_position = target.global_position
	var flash := director.flash if director else 0.0
	var dawn := director.storm.dawn if director else 0.0
	var col := AMBER.lerp(DAWN, dawn).lerp(FLASH, flash)
	_mat.set_shader_parameter("rim", Color(col, roundf(lerpf(0.6, 1.0, maxf(flash, dawn * 0.6)) * 4.0) / 4.0))
	queue_redraw()


func _draw() -> void:
	if not is_instance_valid(target) or target.bubbled:
		return
	var rig: Node2D = target._rig
	var body: Sprite2D = target._body
	if rig == null or body == null or not rig.visible or rig.modulate.a < 0.5 or body.texture == null:
		return
	draw_set_transform(rig.position, rig.rotation, rig.scale)
	# Light from the upper right in the world, whichever way he faces.
	var side := 1.0 if rig.scale.x >= 0.0 else -1.0
	draw_texture(body.texture, body.offset + Vector2(side, 0))
	draw_texture(body.texture, body.offset + Vector2(0, -1))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
