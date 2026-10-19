class_name SquallBubbles
extends Node2D
## Barks in the fight: the Old Squall's few booming words in a big storm-grey
## bubble by its cheek, and the crew's quick shouts in small paper bubbles
## over their own heads. They never stop the action (the dialogue bar is kept
## for the approach and the aftermath) and they fade on their own. Each one
## types out in its speaker's voice (BubbleSpeech), one voice at a time.
##
## Lines are Story specs, resolved on each machine for the crew in the run.

const INK := Color("2b1a17")
const PAPER := Color("fff1cf")
const STORM_INK := Color("120e1e")
const STORM_PAPER := Color("d9d2f2")
const SHOW := 3.0

var squall: OldSquall
## {"text", "who" (jack, -1 for the Squall), "until" (level clock), "say" (BubbleSpeech)}
var _lines: Array = []


func _init() -> void:
	z_index = 9
	z_as_relative = false
	var mat := CanvasItemMaterial.new()
	mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = mat


## Shows one spec as a bubble (the Squall's if it has "npc").
func say(spec: Variant, seconds := SHOW) -> void:
	var line := Story.resolve(spec)
	if line.is_empty() or str(line.get("text", "")) == "":
		return
	var who := int(line.get("who", -1))
	var name := Crew.name_of(who) if who >= 0 else SquallText.SQUALL
	if typeof(spec) == TYPE_DICTIONARY and (spec as Dictionary).has("npc"):
		who = -1
		name = str(spec["npc"])
	# One bubble for the Squall and one for the crew: a new line replaces the old.
	_lines = _lines.filter(func(l: Dictionary) -> bool: return (int(l["who"]) < 0) != (who < 0))
	var say := BubbleSpeech.new(str(line["text"]), name)
	_lines.append({"text": str(line["text"]), "who": who, "until": squall.level.clock + maxf(seconds, say.hold()), "say": say})


func clear() -> void:
	_lines.clear()


func _process(delta: float) -> void:
	if squall == null:
		return
	var now := squall.level.clock
	_lines = _lines.filter(func(l: Dictionary) -> bool: return float(l["until"]) > now)
	for l: Dictionary in _lines:
		(l["say"] as BubbleSpeech).step(delta)
	queue_redraw()


func _draw() -> void:
	for l: Dictionary in _lines:
		if int(l["who"]) < 0:
			_draw_squall(str(l["text"]), l["say"])
		else:
			_draw_crew(str(l["text"]), int(l["who"]), l["say"])


func _draw_squall(text: String, say: BubbleSpeech) -> void:
	var heart := squall.heart_now()
	var rows := Story.wrap(text, 96)
	var size := _size(rows)
	# Out beside its cheek, on whichever side has more room in the arena.
	var right := heart.x < (squall.x0 + squall.x1) / 2.0
	var mouth := heart + Vector2(0, -17)
	var at := mouth + Vector2(44 if right else -44.0 - size.x, -size.y / 2.0)
	at.x = clampf(at.x, squall.x0 + 4.0, squall.x1 - 4.0 - size.x)
	at.y = maxf(at.y, squall.floor_y - 160.0)
	var box := Rect2(at.round(), size)
	draw_rect(box.grow(1), STORM_INK)
	draw_rect(box, STORM_PAPER)
	# A tail of little puffs back toward the mouth.
	var tail := Vector2(box.position.x if right else box.end.x, box.end.y)
	for k in 3:
		var p := tail.lerp(mouth, (k + 1) / 4.0).round()
		draw_rect(Rect2(p - Vector2(1, 1), Vector2(3 - k, 3 - k)), STORM_PAPER)
	_text(say.rows(rows), box, STORM_INK)


func _draw_crew(text: String, jack: int, say: BubbleSpeech) -> void:
	var who: Lumberjack
	for node in squall.level.lumberjacks():
		var p := node as Lumberjack
		if p and p.jack == jack:
			who = p
	if who == null or who.bubbled:
		return
	var rows := Story.wrap(text, 84)
	var size := _size(rows)
	var head := who.global_position + Vector2(0, -Sprites.height(jack) - 4)
	# Over his head as he stands on the crag; while he climbs toward the eye it
	# stays put down there (so it never covers the eye) and points up at him.
	var stand_head := squall.floor_y - Sprites.height(jack) - 4.0
	var at := Vector2(head.x - size.x / 2.0, maxf(head.y, stand_head) - size.y - 4.0)
	if squall.stage != OldSquall.Stage.DONE:
		at.x = clampf(at.x, squall.x0 + 2.0, squall.x1 - 2.0 - size.x)
	var box := Rect2(at.round(), size)
	draw_rect(box.grow(1), INK)
	draw_rect(box, PAPER)
	draw_rect(Rect2(box.position.x, box.position.y, 2, box.size.y), Crew.color_of(jack))
	var up := head.y < box.position.y
	var tip := Vector2(clampf(head.x, box.position.x + 3, box.end.x - 4), box.position.y - 2 if up else box.end.y).round()
	draw_rect(Rect2(tip + (Vector2(0, 1) if up else Vector2.ZERO), Vector2(3, 1)), PAPER)
	draw_rect(Rect2(tip + (Vector2(1, 0) if up else Vector2(1, 1)), Vector2(1, 1)), PAPER)
	_text(say.rows(rows), box.grow_individual(-2, 0, 0, 0), INK)


func _size(rows: PackedStringArray) -> Vector2:
	var w := 0
	for r in rows:
		w = maxi(w, PixelFont.width(r))
	return Vector2(w + 8, rows.size() * 7 + 5)


func _text(rows: PackedStringArray, box: Rect2, ink: Color) -> void:
	var y := box.position.y + 3
	for r in rows:
		PixelFont.draw(self, r, Vector2(box.position.x + 4, y), ink)
		y += 7
