class_name Hud
extends Node2D
## Three hearts in one corner; mangoes and this level's carvings in the
## other. In a room, a small arrow at the screen edge points to each
## teammate who is out of view, in the colour of their flannel.
##
## The corners are the screen's own (on a window of another shape the HUD
## frame is wider or taller than 320x180; see View).
##
## When a carving turns up, a small card fades in under the top row for a
## few seconds: the carving, its name and the memory carved into it
## (CarvingLore). In a room it says who found it. It never takes input, so
## play carries straight on underneath.

const SHADOW := Color("4a2618")
const TEXT := Color("fff1cf")
const INK := Color("2b1a17")
const GOLD := Color("ffd76a")
## The carving card: where its top sits, how wide its text may run, and how
## long it stays (fading in and out at the ends).
const TOAST_Y := 18
const TOAST_W := 252
const TOAST_TIME := 4.8
const TOAST_FADE := 0.4

static var instance: Hud

var hp := 3
var max_hp := 3
var mangoes := 0
var carvings := 0
var carving_total := 0
## [[screen position, colour], ...] for teammates out of view.
var marks: Array = []
var _mango_pulse := 0.0
var _carving_pulse := 0.0
## Carving cards waiting to be shown, oldest first:
## {"look", "name", "memory": PackedStringArray, "finder": jack or -1, "t"}.
var _toasts: Array = []


func _init() -> void:
	instance = self


func _exit_tree() -> void:
	if instance == self:
		instance = null


func set_hp(value: int) -> void:
	hp = value
	queue_redraw()


func pulse_mango() -> void:
	_mango_pulse = 0.3


func pulse_carving() -> void:
	_carving_pulse = 0.6


## Shows carving `index` of level `level`, just found by `finder` (named in
## rooms only).
func toast_carving(level: int, index: int, finder: int) -> void:
	var lore := CarvingLore.entry(level, index)
	_toasts.append({
		"look": CarvingLore.look(level, index), "name": lore["name"],
		"memory": Story.wrap(lore["memory"], TOAST_W), "said": str(lore["memory"]),
		"finder": -1 if Story.solo() else finder, "t": 0.0, "read": false,
	})
	# A burst of finds: the older cards make way quickly.
	while _toasts.size() > 3:
		_toasts.pop_front()


func _process(delta: float) -> void:
	_mango_pulse = maxf(_mango_pulse - delta, 0.0)
	_carving_pulse = maxf(_carving_pulse - delta, 0.0)
	if not _toasts.is_empty():
		var toast: Dictionary = _toasts[0]
		var said := str(toast["said"])
		# The narrator reads the memory aloud (unless someone is talking).
		if not toast["read"]:
			toast["read"] = true
			if Narrator.reads(said) and not (DialogueBox.instance and DialogueBox.instance.is_open()):
				Narrator.read(said)
		toast["t"] = float(toast["t"]) + delta * (2.0 if _toasts.size() > 1 else 1.0)
		# The card stays up (fully) while he reads it.
		if Narrator.speaking(said) and _toasts.size() == 1:
			toast["t"] = minf(float(toast["t"]), TOAST_TIME - TOAST_FADE)
		elif float(toast["t"]) >= TOAST_TIME:
			Narrator.stop(said)
			_toasts.pop_front()
		queue_redraw()


func _draw() -> void:
	var screen := View.rect()
	var top := screen.position.y
	for i in max_hp:
		draw_texture(Sprites.tex("heart" if i < hp else "heart_empty"), Vector2(screen.position.x + 6 + i * 9, top + 6))
	var label := str(mangoes)
	var x := int(screen.end.x) - 6 - PixelFont.width(label)
	PixelFont.draw(self, label, Vector2(x, top + 7), TEXT, 1, SHADOW)
	var look := Level.current.def.mango_look if Level.current else "mango"
	draw_texture(Sprites.tex(look), Vector2(x - 10, top + 4 + (-1 if _mango_pulse > 0.0 else 0)))
	if carving_total > 0:
		var c_label := "%d/%d" % [carvings, carving_total]
		var cx := x - 16 - PixelFont.width(c_label)
		var col := TEXT if _carving_pulse <= 0.0 or int(_carving_pulse * 12.0) % 2 == 0 else GOLD
		PixelFont.draw(self, c_label, Vector2(cx, top + 7), col, 1, SHADOW)
		draw_texture(Sprites.tex("carving_bear"), Vector2(cx - 10, top + 4 + (-1 if _carving_pulse > 0.0 else 0)))
	for m: Array in marks:
		_draw_mark(m[0], m[1])
	if not _toasts.is_empty():
		_draw_toast(_toasts[0])


## The carving card, centred under the top row: the carving on the left, its
## name (and in a room, who found it) above the memory.
func _draw_toast(toast: Dictionary) -> void:
	var t: float = toast["t"]
	# Fades in whole steps, like the rest of the pixel UI.
	var a := clampf(minf(t, TOAST_TIME - t) / TOAST_FADE, 0.0, 1.0)
	a = roundf(a * 4.0) / 4.0
	if a <= 0.0:
		return
	var finder: int = toast["finder"]
	var head := "" if finder < 0 else Crew.name_of(finder) + " FOUND "
	var title: String = toast["name"]
	var memory: PackedStringArray = toast["memory"]
	var text_w := PixelFont.width(head + title)
	for row in memory:
		text_w = maxi(text_w, PixelFont.width(row))
	var w := 8 + 4 + text_w + 10
	var h := 12 + memory.size() * 7
	var toast_y := TOAST_Y - View.margin.y
	var box := Rect2(floorf(160.0 - w / 2.0), toast_y, w, h)
	draw_rect(box, Color(INK, 0.8 * a))
	draw_rect(Rect2(box.position.x, box.end.y, w, 1), Color(INK, 0.4 * a))
	var bob := -1.0 if t < 0.6 else 0.0
	draw_texture(Sprites.tex(toast["look"]), box.position + Vector2(4, floorf((h - 8) / 2.0) + bob), Color(1, 1, 1, a))
	var tx := box.position.x + 16
	if head != "":
		# The finder in their flannel colour, then FOUND in cream, so the name
		# never runs into the carving's gold.
		var who := Crew.name_of(finder)
		PixelFont.draw(self, who, Vector2(tx, toast_y + 3), Color(Crew.color_of(finder), a))
		PixelFont.draw(self, "FOUND", Vector2(tx + PixelFont.width(who) + 5, toast_y + 3), Color(TEXT, a))
	var title_x := tx + (PixelFont.width(head) + 1 if head != "" else 0)
	PixelFont.draw(self, title, Vector2(title_x, toast_y + 3), Color(GOLD, a))
	var y := toast_y + 11
	for row in memory:
		PixelFont.draw(self, row, Vector2(tx, y), Color(TEXT, a))
		y += 7


## A little triangle hugging the screen edge, pointing toward a teammate
## out of view, outlined in ink so it reads over any sky.
func _draw_mark(rel: Vector2, color: Color) -> void:
	var screen := View.rect()
	var center := screen.get_center()
	var dir := rel - center
	if dir.length() < 1.0:
		return
	var kx := (screen.size.x / 2.0 - 6.0) / absf(dir.x) if absf(dir.x) > 0.01 else INF
	var ky := (screen.size.y / 2.0 - 6.0) / absf(dir.y) if absf(dir.y) > 0.01 else INF
	var at := (center + dir * minf(kx, ky)).round().clamp(screen.position + Vector2(6, 20), screen.end - Vector2(6, 6))
	var horizontal := kx <= ky
	var s := signf(dir.x) if horizontal else signf(dir.y)
	for pass_i in 2:
		var col := INK if pass_i == 0 else color
		var o := Vector2(1, 1) if pass_i == 0 else Vector2.ZERO
		for k in 3:
			var span := 5 - k * 2
			if horizontal:
				draw_rect(Rect2(at + o + Vector2(k * s, -(span / 2)), Vector2(1, span)), col)
			else:
				draw_rect(Rect2(at + o + Vector2(-(span / 2), k * s), Vector2(span, 1)), col)
