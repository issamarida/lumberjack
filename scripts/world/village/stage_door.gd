class_name StageDoor
extends Node2D
## The way back to the village square from a task's stage: a gap in the
## hedge between two posts, a lantern hung over it and a little sign
## pointing back to the VILLAGE. It stays dark until the task's goal is in
## hand; then the lantern lights, an arrow bobs over it, and anyone who
## steps through brings the whole crew back (the host decides, once).

const SIZE := Vector2(26, 34)

var task := 0
var tasks: VillageTasks
var _asked := false
var _t := 0.0
var _glow: Sprite2D


func _init(task_index := 0, village: VillageTasks = null) -> void:
	task = task_index
	tasks = village
	z_index = -1


func _ready() -> void:
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow = Sprite2D.new()
	_glow.texture = Sprites.glow(22, Color("ffcf6b"))
	_glow.material = mat
	_glow.position = Vector2(0, -30)
	_glow.visible = false
	add_child(_glow)
	if tasks:
		tasks.changed.connect(func(t: int, _s: int) -> void:
			if t == task:
				_asked = false)


func _ready_to_go() -> bool:
	return tasks != null and tasks.state[task] == VillageTasks.FOUND


func _physics_process(delta: float) -> void:
	_t += delta
	var open := _ready_to_go()
	if _glow.visible != open:
		_glow.visible = open
		if open:
			Audio.play("lantern", -4.0)
			Fx.sparkle(get_parent(), global_position + Vector2(0, -30))
	if open:
		_glow.modulate.a = 0.75 + roundf(sin(_t * 9.0) + sin(_t * 23.0) * 0.5) * 0.12
	var me := Lumberjack.local_player
	if open and not _asked and me and not me.bubbled and me.controllable:
		var d := me.global_position - global_position
		if absf(d.x) < SIZE.x / 2.0 and d.y < 4.0 and d.y > -SIZE.y:
			_asked = true
			Audio.play("ok", -4.0)
			Level.current.ask_host(self, "use")
	queue_redraw()


## Host: someone stepped through the open way home.
func use() -> void:
	if Net.is_host() and tasks:
		tasks.request_return(task)


func _draw() -> void:
	var wood := Color("6b4a35")
	var wood_hi := Color("9a6a3e")
	var leaf := Color("4f7a34")
	var leaf_hi := Color("7da040")
	# Two hedge clumps and their posts.
	for side: int in [-1, 1]:
		var x := side * 13
		draw_rect(Rect2(x - 2, -26, 4, 26), wood)
		draw_rect(Rect2(x - 2, -26, 1, 26), wood_hi)
		for k in 5:
			var cx := x + side * (4 + (k % 2) * 3)
			var cy := -4 - k * 4
			draw_rect(Rect2(cx - 3, cy - 2, 6, 4), leaf)
			draw_rect(Rect2(cx - 2, cy - 2, 3, 1), leaf_hi)
	# The crossbar, the lantern and the sign.
	draw_rect(Rect2(-15, -28, 30, 3), wood)
	draw_rect(Rect2(-15, -28, 30, 1), wood_hi)
	draw_rect(Rect2(0, -25, 1, 2), Color("2b1a17"))
	draw_texture(Sprites.tex("lantern_lit" if _ready_to_go() else "lantern_dark"), Vector2(-3, -24))
	var label := "VILLAGE" if task != 0 else ""
	if label != "":
		var w := PixelFont.width(label) + 4
		draw_rect(Rect2(-w / 2.0, -38, w, 8), Color("d9a36a"))
		draw_rect(Rect2(-w / 2.0, -31, w, 1), Color("8a5a34"))
		PixelFont.draw(self, label, Vector2(-w / 2.0 + 2, -37), Color("4a2618"))
	if _ready_to_go():
		# A bobbing arrow: in here.
		var bob := roundf(sin(_t * 5.0) * 1.5)
		var a := Vector2(0, -50 + bob)
		for pass_i in 2:
			var c := Color("2b1a17") if pass_i == 0 else Color("fff1cf")
			var o := Vector2(0, 1) if pass_i == 0 else Vector2.ZERO
			draw_rect(Rect2(a + o + Vector2(-1, -5), Vector2(3, 5)), c)
			for k in 3:
				draw_rect(Rect2(a + o + Vector2(-3 + k, k), Vector2(7 - k * 2, 1)), c)
