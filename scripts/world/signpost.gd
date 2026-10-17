class_name Signpost
extends Node2D
## A hand-painted wooden sign. The game's only tutorial. Button names in
## braces ({JUMP}, {CHOP}) show each player their own keys or buttons.

var text: String


func _init(t := "") -> void:
	text = t
	z_index = -1


func _ready() -> void:
	Settings.device_changed.connect(queue_redraw)


func _draw() -> void:
	var shown := Settings.fill(text)
	var w := PixelFont.width(shown) + 6
	var x0 := -floori(w / 2.0)
	draw_rect(Rect2(-1, -14, 2, 14), Color("6b3f22"))
	draw_rect(Rect2(x0, -22, w, 9), Color("d9a36a"))
	draw_rect(Rect2(x0, -22, w, 1), Color("efc58f"))
	draw_rect(Rect2(x0, -14, w, 1), Color("8a5a34"))
	draw_rect(Rect2(x0 + 1, -21, 1, 1), Color("8a5a34"))
	draw_rect(Rect2(x0 + w - 2, -21, 1, 1), Color("8a5a34"))
	PixelFont.draw(self, shown, Vector2(x0 + 3, -20), Color("4a2618"))
