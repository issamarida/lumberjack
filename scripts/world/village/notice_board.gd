class_name NoticeBoard
extends Node2D
## The notice board in the square, under its own little shingled roof. Four
## cards are pinned to it, one per favour: the cat, the logs, the planks and
## the loaf. Each starts as a faded sketch; the one under way twinkles, and a
## finished one is inked in full colour with a red wax seal. Progress at a
## glance, no menu needed. Origin is on the ground at its centre.

const W := 44
const H := 32
const POST := Color("6b4a35")
const BOARD := Color("a8784a")
const BOARD_DK := Color("7a5236")
const PAPER := Color("efe2c4")
const PAPER_OLD := Color("bdb39c")
const SEAL := Color("c0392b")

var tasks: VillageTasks
var _t := 0.0
var _icons: Array[Texture2D] = []


func _init(village: VillageTasks = null) -> void:
	tasks = village
	z_index = -1


func _ready() -> void:
	_icons = [VillageArt.icon_cat(), VillageArt.tex("log"), VillageArt.tex("plank"), VillageArt.tex("loaf")]
	if tasks:
		tasks.changed.connect(func(_t: int, s: int) -> void:
			if s == VillageTasks.DONE:
				Fx.sparkle(get_parent(), global_position + Vector2(0, -H)))


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var x0 := -W / 2
	var top := -H - 22
	# Posts, the board and its little roof.
	draw_rect(Rect2(x0 + 3, top, 3, H + 22), POST)
	draw_rect(Rect2(x0 + W - 6, top, 3, H + 22), POST)
	draw_rect(Rect2(x0, top + 2, W, H), BOARD_DK)
	draw_rect(Rect2(x0 + 1, top + 3, W - 2, H - 2), BOARD)
	for k in range(top + 7, top + H, 5):
		draw_rect(Rect2(x0 + 1, k, W - 2, 1), BOARD_DK.lightened(0.1))
	for k in 5:
		draw_rect(Rect2(x0 - 3 + k, top - 4 + k, W + 6 - k * 2, 1), Color("7a4c3a") if k < 4 else Color("4a2c22"))
	draw_rect(Rect2(x0 - 3, top - 5, W + 6, 1), Color("2b1a17"))
	# A heading: HELP WANTED.
	PixelFont.draw_centered(self, "HELP!", 0, top + 4, Color("4a2618"))
	# Four cards.
	for i in 4:
		var cx := x0 + 3 + (i % 2) * 20
		var cy := top + 11 + (i / 2) * 11
		var state := tasks.state[i] if tasks else VillageTasks.OPEN
		var done := state == VillageTasks.DONE
		draw_rect(Rect2(cx, cy, 18, 10), PAPER if done else PAPER_OLD)
		draw_rect(Rect2(cx + 8, cy - 1, 2, 2), Color("8b8fa3"))
		var icon := _icons[i]
		var s := icon.get_size()
		var fit := Rect2(cx + 9 - minf(s.x, 16) / 2.0, cy + 5 - minf(s.y, 8) / 2.0, minf(s.x, 16), minf(s.y, 8)).abs()
		var at := Vector2(floorf(fit.position.x), floorf(fit.position.y))
		var tint := Color.WHITE if done else Color(0.45, 0.4, 0.36, 0.55)
		if state == VillageTasks.AWAY or state == VillageTasks.FOUND:
			tint = Color.WHITE if fmod(_t, 0.8) < 0.5 else Color(0.6, 0.55, 0.5, 0.8)
		draw_texture_rect_region(icon, Rect2(at, fit.size), Rect2(Vector2.ZERO, fit.size), tint)
		if done:
			draw_rect(Rect2(cx + 14, cy + 6, 3, 3), SEAL)
			draw_rect(Rect2(cx + 15, cy + 5, 1, 1), SEAL.lightened(0.3))
