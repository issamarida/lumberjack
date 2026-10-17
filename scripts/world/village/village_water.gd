class_name VillageWater
extends Node2D
## Water in the storm village. Origin is the left end of the surface.
##   "pond":  the mill pond. Twigs that drop into it plop and sink; a
##            lumberjack who falls in is put back where the gap began (the
##            level does that, see LevelVillage.tick).
##   "river": the swollen river, running fast and muddy. Falling in is
##            falling out of the level (back to the lantern, or a seed).
##   "brook": the little stream through the square, ankle deep.

const SHADER := preload("res://shaders/backdrops/village_water.gdshader")

var width := 100
var depth := 60
var look := "pond"
var _rect: ColorRect
var _mat: ShaderMaterial
var _rings: Array = []   # [x, age]


func _init(w := 100, d := 60, kind := "pond") -> void:
	width = w
	depth = d
	look = kind
	z_index = 3 if kind != "brook" else -1


func _ready() -> void:
	_rect = ColorRect.new()
	_rect.size = Vector2(width, depth)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.show_behind_parent = true
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_mat.set_shader_parameter("size", Vector2(width, depth))
	_mat.set_shader_parameter("origin", position)
	_mat.set_shader_parameter("flow", 34.0 if look == "river" else (12.0 if look == "brook" else 0.0))
	_mat.set_shader_parameter("muddy", 1.0 if look == "river" else (0.3 if look == "brook" else 0.0))
	_rect.material = _mat
	add_child(_rect)


func _physics_process(delta: float) -> void:
	var level := Level.current
	if level and level.def is LevelVillage:
		_mat.set_shader_parameter("warmth", (level.def as LevelVillage).warmth)
	# Anything falling into the water plops in and is gone (its dropper sends
	# another along).
	for node in get_tree().get_nodes_in_group("faller"):
		var f := node as Node2D
		if f == null or f.is_queued_for_deletion():
			continue
		var x := f.position.x - position.x
		if x >= 0.0 and x <= width and f.position.y > position.y + 2.0:
			_rings.append([x, 0.0])
			if _heard(f.position):
				Audio.play("plip", -10.0, 0.15)
			Fx.burst(get_parent(), Vector2(f.position.x, position.y), "dot", 5, 0.45, Fx.WATER, {"spread": 35.0, "speed": Vector2(25, 55), "gravity": Vector2(0, 280)})
			f.queue_free()
	for r: Array in _rings:
		r[1] = float(r[1]) + delta
	_rings = _rings.filter(func(r: Array) -> bool: return float(r[1]) < 0.9)
	if not _rings.is_empty():
		queue_redraw()


func _heard(at: Vector2) -> bool:
	var me := Lumberjack.local_player
	return me != null and me.global_position.distance_to(at) < 260.0


func _draw() -> void:
	# Rings spreading out where something fell in.
	for r: Array in _rings:
		var age := float(r[1])
		var span := int(2.0 + age * 14.0)
		var a := 1.0 - age / 0.9
		draw_rect(Rect2(float(r[0]) - span, 1, 2, 1), Color(1, 1, 1, a * 0.8))
		draw_rect(Rect2(float(r[0]) + span - 1, 1, 2, 1), Color(1, 1, 1, a * 0.8))
