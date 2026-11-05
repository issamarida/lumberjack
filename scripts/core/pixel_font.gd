class_name PixelFont
## A hand-made 3x5 bitmap font (M and W get 5 columns so they stay legible). All text in the game is drawn with it, so the
## UI sits on exactly the same chunky pixel grid as the world.

const GLYPHS := {
	"A": [".#.", "#.#", "###", "#.#", "#.#"], "B": ["##.", "#.#", "##.", "#.#", "##."],
	"C": [".##", "#..", "#..", "#..", ".##"], "D": ["##.", "#.#", "#.#", "#.#", "##."],
	"E": ["###", "#..", "##.", "#..", "###"], "F": ["###", "#..", "##.", "#..", "#.."],
	"G": [".##", "#..", "#.#", "#.#", ".##"], "H": ["#.#", "#.#", "###", "#.#", "#.#"],
	"I": ["###", ".#.", ".#.", ".#.", "###"], "J": ["..#", "..#", "..#", "#.#", ".#."],
	"K": ["#.#", "#.#", "##.", "#.#", "#.#"], "L": ["#..", "#..", "#..", "#..", "###"],
	"M": ["#...#", "##.##", "#.#.#", "#...#", "#...#"], "N": ["##.", "#.#", "#.#", "#.#", "#.#"],
	"O": [".#.", "#.#", "#.#", "#.#", ".#."], "P": ["##.", "#.#", "##.", "#..", "#.."],
	"Q": [".#.", "#.#", "#.#", "##.", ".##"], "R": ["##.", "#.#", "##.", "#.#", "#.#"],
	"S": [".##", "#..", ".#.", "..#", "##."], "T": ["###", ".#.", ".#.", ".#.", ".#."],
	"U": ["#.#", "#.#", "#.#", "#.#", ".##"], "V": ["#.#", "#.#", "#.#", ".#.", ".#."],
	"W": ["#...#", "#...#", "#.#.#", "##.##", "#...#"], "X": ["#.#", "#.#", ".#.", "#.#", "#.#"],
	"Y": ["#.#", "#.#", ".#.", ".#.", ".#."], "Z": ["###", "..#", ".#.", "#..", "###"],
	"0": ["###", "#.#", "#.#", "#.#", "###"], "1": [".#.", "##.", ".#.", ".#.", "###"],
	"2": ["##.", "..#", ".#.", "#..", "###"], "3": ["##.", "..#", ".#.", "..#", "##."],
	"4": ["#.#", "#.#", "###", "..#", "..#"], "5": ["###", "#..", "##.", "..#", "##."],
	"6": [".##", "#..", "###", "#.#", "###"], "7": ["###", "..#", ".#.", ".#.", ".#."],
	"8": ["###", "#.#", "###", "#.#", "###"], "9": ["###", "#.#", "###", "..#", "##."],
	".": ["...", "...", "...", "...", ".#."], ",": ["...", "...", "...", ".#.", "#.."],
	"!": [".#.", ".#.", ".#.", "...", ".#."], "?": ["##.", "..#", ".#.", "...", ".#."],
	":": ["...", ".#.", "...", ".#.", "..."], "/": ["..#", "..#", ".#.", "#..", "#.."],
	"-": ["...", "...", "###", "...", "..."], "'": [".#.", ".#.", "...", "...", "..."],
	"(": [".#.", "#..", "#..", "#..", ".#."], ")": [".#.", "..#", "..#", "..#", ".#."],
	"+": ["...", ".#.", "###", ".#.", "..."], "<": ["..#", ".#.", "#..", ".#.", "..#"],
	">": ["#..", ".#.", "..#", ".#.", "#.."], " ": ["...", "...", "...", "...", "..."],
}

static var _cache := {}


static func width(text: String, scale := 1) -> int:
	if text.is_empty():
		return 0
	var w := -1
	for ch in text.to_upper():
		w += _advance(ch)
	return w * scale


static func draw(ci: CanvasItem, text: String, pos: Vector2, color: Color, scale := 1, shadow := Color.TRANSPARENT) -> void:
	text = text.to_upper()
	pos = pos.floor()
	if shadow.a > 0.0:
		# Drop straight down so the 1px letter gaps stay open. Big text also
		# gets a hairline outline, which keeps it legible over bright sky.
		_run(ci, text, pos + Vector2(0, scale), shadow, scale)
		if scale > 1:
			for o: Vector2 in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(1, scale), Vector2(-1, scale)]:
				_run(ci, text, pos + o, shadow, scale)
	_run(ci, text, pos, color, scale)


static func draw_centered(ci: CanvasItem, text: String, center_x: float, y: float, color: Color, scale := 1, shadow := Color.TRANSPARENT) -> void:
	draw(ci, text, Vector2(floorf(center_x - width(text, scale) / 2.0), y), color, scale, shadow)


## Each letter bobs on its own little sine wave. Used for the title.
static func draw_wavy(ci: CanvasItem, text: String, center_x: float, y: float, color: Color, scale: int, shadow: Color, t: float) -> void:
	text = text.to_upper()
	var x := floorf(center_x - width(text, scale) / 2.0)
	for i in text.length():
		var bob := roundf(sin(t * 2.2 - i * 0.55) * 1.0) * (scale / 2 + 1)
		draw(ci, text[i], Vector2(x, y + bob), color, scale, shadow)
		x += _advance(text[i]) * scale


## Draws text with some letters in their own colour: tints[i] is a Color for
## letter i, or null for `color` (Story.tints marks the story's key words).
static func draw_tinted(ci: CanvasItem, text: String, pos: Vector2, color: Color, tints: Array) -> void:
	text = text.to_upper()
	var origin := pos.floor()
	for i in text.length():
		var ch := text[i]
		var c: Color = tints[i] if i < tints.size() and tints[i] != null else color
		for p: Vector2 in _pixels(ch):
			ci.draw_rect(Rect2(origin + p, Vector2.ONE), c)
		origin.x += _advance(ch)


static func _run(ci: CanvasItem, text: String, pos: Vector2, color: Color, scale: int) -> void:
	var px := Vector2(scale, scale)
	var origin := pos
	for ch in text:
		for p: Vector2 in _pixels(ch):
			ci.draw_rect(Rect2(origin + p * scale, px), color)
		origin.x += _advance(ch) * scale


static func _advance(ch: String) -> int:
	var rows: Array = GLYPHS.get(ch, GLYPHS["?"])
	return (rows[0] as String).length() + 1


static func _pixels(ch: String) -> PackedVector2Array:
	if _cache.has(ch):
		return _cache[ch]
	var pts := PackedVector2Array()
	var rows: Array = GLYPHS.get(ch, GLYPHS["?"])
	for y in rows.size():
		var row: String = rows[y]
		for x in row.length():
			if row[x] == "#":
				pts.append(Vector2(x, y))
	_cache[ch] = pts
	return pts
