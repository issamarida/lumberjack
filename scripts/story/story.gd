class_name Story
## Every line the game says, fitted to who is actually in the run.
##
## Only the lumberjacks present are named, solo runs read in the singular and
## crews in the plural, and a line that belongs to an absent crewmate goes to
## someone who is here (or is dropped). A line spec is one of:
##
##   "TEXT"                                   the same for any crew
##   {"solo": "...", "crew": "..."}           narration, by crew size
##   {"who": "pip", "text": "...", "else": "barnaby"}
##        a crew member speaks. If Pip is not in the run the line goes to
##        `else`: a name, "any" (whoever is here), or "drop" (skip it).
##        "who" may also be "finder" (whoever triggered the moment).
##   Any of the above may add "only": "solo" or "crew".
##
## Text can use {CREW} (every name present), {OTHERS} (everyone but Barnaby),
## {WHO} (the speaker) and {FINDER}. The 3x5 font is capitals only, so lines
## are written in capitals; wrap() keeps long ones inside the screen.

## The story's key words, picked out in colour wherever they are said, so a
## glance at a line tells you what it is about: the storm, home, the giants,
## the road north, the carvings. Longest first (so OLD SQUALL wins over
## SQUALL); whole words only, and their plurals and possessives.
const KEYWORDS := [
	["OLD SQUALL", Color("c9b0ff")], ["SQUALL", Color("c9b0ff")], ["STORM", Color("c9b0ff")],
	["MOSS", Color("ffd27a")], ["KETTLE", Color("ffd27a")], ["CABIN", Color("ffd27a")], ["HOME", Color("ffd27a")], ["LAKE", Color("ffd27a")],
	["GIANT", Color("ff9e6e")], ["CHIEF", Color("ff9e6e")], ["MOOT", Color("ff9e6e")], ["SPEAR", Color("ff9e6e")],
	["HIGH PASS", Color("a8e4ff")], ["NORTH", Color("a8e4ff")], ["STORMCRAG", Color("a8e4ff")], ["SNOW", Color("a8e4ff")],
	["CARVING", Color("e8b07a")],
]


## One colour (or null) per letter of `text`, for the key words in it.
static func tints(text: String) -> Array:
	var out: Array = []
	out.resize(text.length())
	for kw: Array in KEYWORDS:
		var word: String = kw[0]
		var from := 0
		while true:
			var at := text.find(word, from)
			if at < 0:
				break
			from = at + 1
			var end := at + word.length()
			# Whole words, with an S or 'S on the end at most.
			if at > 0 and _letter(text[at - 1]):
				continue
			if end < text.length() and text[end] == "S":
				end += 1
			elif end + 1 < text.length() and text[end] == "'" and text[end + 1] == "S":
				end += 2
			if end < text.length() and _letter(text[end]):
				continue
			var free := true
			for i in range(at, end):
				free = free and out[i] == null
			if free:
				for i in range(at, end):
					out[i] = kw[1]
	return out


static func _letter(ch: String) -> bool:
	return (ch >= "A" and ch <= "Z") or (ch >= "0" and ch <= "9")


## Crew members present, in order (indices into Crew).
static func crew() -> Array:
	return Net.crew()


static func solo() -> bool:
	return crew().size() <= 1


## Resolves one spec to {"who": jack or -1 for narration, "text": String},
## or {} if it does not belong in this run.
static func resolve(spec: Variant, finder := -1) -> Dictionary:
	var present := crew()
	if typeof(spec) == TYPE_STRING:
		return {"who": -1, "text": _fill(spec, present, -1, finder)}
	var d: Dictionary = spec
	var only: String = d.get("only", "")
	if (only == "solo" and present.size() > 1) or (only == "crew" and present.size() <= 1):
		return {}
	var text: String = d.get("text", "")
	if d.has("solo") or d.has("crew"):
		text = d.get("solo" if present.size() <= 1 else "crew", d.get("solo", text))
	var who := -1
	if d.has("who"):
		who = _speaker(str(d["who"]), present, finder)
		if who < 0:
			var fallback := str(d.get("else", "barnaby"))
			if fallback == "drop":
				return {}
			who = _speaker(fallback, present, finder)
			if who < 0:
				who = present[0] if present.size() > 0 else Crew.BARNABY
	return {"who": who, "text": _fill(text, present, who, finder)}


## Resolves a list of specs, leaving out the ones that do not apply.
static func lines(specs: Array, finder := -1) -> Array:
	var out: Array = []
	for spec: Variant in specs:
		var line := resolve(spec, finder)
		if not line.is_empty():
			out.append(line)
	return out


## Splits text into rows no wider than `max_w` pixels in the 3x5 font.
static func wrap(text: String, max_w: int) -> PackedStringArray:
	var rows := PackedStringArray()
	var row := ""
	for word in text.split(" ", false):
		var trial := word if row == "" else row + " " + word
		if PixelFont.width(trial) > max_w and row != "":
			rows.append(row)
			row = word
		else:
			row = trial
	if row != "":
		rows.append(row)
	return rows


static func _speaker(key: String, present: Array, finder: int) -> int:
	if key == "any":
		return present[0] if present.size() > 0 else -1
	if key == "finder":
		return finder if finder in present else -1
	var jack := Crew.index_of(key)
	return jack if jack in present else -1


static func _fill(text: String, present: Array, who: int, finder: int) -> String:
	var others: Array = present.filter(func(j: int) -> bool: return j != Crew.BARNABY)
	return text.replace("{CREW}", Crew.join_names(present)) \
		.replace("{OTHERS}", Crew.join_names(others)) \
		.replace("{WHO}", Crew.name_of(who) if who >= 0 else "") \
		.replace("{FINDER}", Crew.name_of(finder) if finder >= 0 else Crew.join_names(present))
