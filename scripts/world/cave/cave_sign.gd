class_name CaveSign
extends Node2D
## A slab of slate propped by the path, its letters scratched in and
## rubbed with crystal dust, so they glow faintly even in the dark.
## Button names in braces ({JUMP}, {CHOP}) show each player their own keys.

const INK := Color(0.6, 0.86, 1.0, 0.85)

var text: String
var _ink: Node2D


func _init(t := "") -> void:
	text = t
	z_index = -1


func _ready() -> void:
	_ink = Node2D.new()
	_ink.material = CaveLight.unshaded()
	_ink.draw.connect(_draw_ink)
	add_child(_ink)
	Settings.device_changed.connect(_on_device)


func _on_device() -> void:
	queue_redraw()
	_ink.queue_redraw()


func _box() -> Rect2:
	var w := PixelFont.width(Settings.fill(text)) + 8
	return Rect2(-floori(w / 2.0), -17, w, 11)


func _draw() -> void:
	var r := _box()
	# The slab leans on a little cairn of stones.
	draw_rect(Rect2(-3, -6, 7, 6), CaveArt.SLATE[2])
	draw_rect(Rect2(-3, -6, 7, 1), CaveArt.SLATE[4])
	draw_rect(r.grow(1), CaveArt.INK)
	draw_rect(r, CaveArt.SLATE[3])
	draw_rect(Rect2(r.position, Vector2(r.size.x, 1)), CaveArt.SLATE[5])
	draw_rect(Rect2(r.position + Vector2(0, r.size.y - 1), Vector2(r.size.x, 1)), CaveArt.SLATE[1])


func _draw_ink() -> void:
	var r := _box()
	PixelFont.draw(_ink, Settings.fill(text), r.position + Vector2(4, 3), INK)
