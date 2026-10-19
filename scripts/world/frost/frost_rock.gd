class_name FrostRock
extends Ledge
## The First Frost Pass: a column of blue-black slate under a heavy cap of
## new snow, icicles hanging off its lips, moonlight on its western edge.
## Solid on every side, like every pillar; it sinks into the dark of the
## gorge below.


func _ready() -> void:
	_h = Ledge.depth() - position.y
	var shape := RectangleShape2D.new()
	shape.size = Vector2(width, _h)
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = Vector2(width / 2.0, _h / 2.0)
	add_child(col)
	# Painted only as deep as the dark lets you see; below that it is night.
	_tex = FrostArt.bake_rock(width, int(minf(_h, PAINTED)), seed_id)


## How far down a pillar is painted (the gorge's dark has it long before).
const PAINTED := 220.0


func _process(_delta: float) -> void:
	pass


func _draw() -> void:
	draw_texture(_tex, Vector2(-FrostArt.LIP, -FrostArt.CAP))
	var fade_h := minf(_h, FrostArt.FADE_H)
	draw_texture_rect(FrostArt.depth_fade(), Rect2(-FrostArt.LIP, 0, width + FrostArt.LIP * 2, fade_h), true)
	if _h > fade_h:
		draw_rect(Rect2(-FrostArt.LIP, fade_h, width + FrostArt.LIP * 2, _h - fade_h), FrostArt.ABYSS)
