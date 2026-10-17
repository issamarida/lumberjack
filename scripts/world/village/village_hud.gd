class_name VillageHud
extends CanvasLayer
## A small counter at the top of the screen while the crew is off on a
## favour: the thing being gathered and how many, e.g. a log and "LOGS 2/3".
## Once the goal is in hand it says who to take it back to. Back in the
## square it hides (the notice board does that job there).

const TEXT := Color("fff1cf")
const SHADOW := Color("4a2618")
const GOLD := Color("ffd76a")

var def: LevelVillage
var _ui: Node2D
var _pulse := 0.0
var _t := 0.0
var _icons: Array[Texture2D] = []


func _init(level_def: LevelVillage = null) -> void:
	def = level_def
	layer = 10


func _ready() -> void:
	_icons = [VillageArt.icon_cat(), VillageArt.tex("log"), VillageArt.tex("plank"), VillageArt.tex("loaf")]
	_ui = Node2D.new()
	_ui.draw.connect(_draw_ui)
	add_child(_ui)
	def.tasks.counted.connect(func(_t: int, _n: int, _j: int) -> void: _pulse = 0.6)


func _process(delta: float) -> void:
	_t += delta
	_pulse = maxf(_pulse - delta, 0.0)
	_ui.queue_redraw()


func _draw_ui() -> void:
	var tasks := def.tasks
	var t := tasks.active
	if t < 0 or not get_viewport().get_camera_2d():
		return
	var label: String = "%s %d/%d" % [VillageLines.COUNTER[t], tasks.count[t], VillageTasks.NEED[t]] if t != VillageTasks.CAT else VillageLines.COUNTER[t]
	var col := TEXT
	if tasks.state[t] == VillageTasks.FOUND:
		label = VillageLines.COUNTER_DONE[t]
		col = GOLD if fmod(_t, 0.9) < 0.6 else TEXT
	elif _pulse > 0.0 and int(_pulse * 12.0) % 2 == 0:
		col = GOLD
	var icon := _icons[t]
	var w := PixelFont.width(label) + icon.get_width() + 4
	var x := floorf(160.0 - w / 2.0)
	_ui.draw_texture(icon, Vector2(x, 5 + (-1 if _pulse > 0.3 else 0)))
	PixelFont.draw(_ui, label, Vector2(x + icon.get_width() + 4, 7), col, 1, SHADOW)
