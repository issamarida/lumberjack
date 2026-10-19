class_name EndTitles
## Playful titles for the welcome-home card, one per lumberjack in a crew,
## handed out from their tallies: the best chain, the most mangoes, and so
## on (the most chops is the busiest axe; the most floats as a dandelion
## seed, the dandelion drifter). Anyone left over is good company, and
## anyone who joined partway gets that called out too.

## [tally, first line, second line], in the order they are handed out.
const AWARDS := [
	["chain", "CHAIN", "CHAMPION"],
	["mangoes", "MANGO", "MAGNET"],
	["carvings", "CARVING", "KEEPER"],
	["chopped", "BUSIEST", "AXE"],
	["bubbles", "DANDELION", "DRIFTER"],
]
const FALLBACK := ["GOOD", "COMPANY"]


## One PackedStringArray of lines per row, in row order.
static func pick(rows: Array) -> Array:
	var titles: Array = []
	titles.resize(rows.size())
	for award: Array in AWARDS:
		var best := -1
		var best_v := 0
		for i in rows.size():
			var v := int((rows[i] as Dictionary).get(award[0], 0))
			if titles[i] == null and v > best_v:
				best_v = v
				best = i
		if best >= 0:
			titles[best] = PackedStringArray([award[1], award[2]])
	for i in rows.size():
		if titles[i] == null:
			titles[i] = PackedStringArray(FALLBACK)
		var joined := int((rows[i] as Dictionary).get("joined", 1))
		if joined > 1:
			var lines: PackedStringArray = titles[i]
			lines.append("JOINED AT L%d" % joined)
			titles[i] = lines
	return titles
