extends Node
## Checks every line of text in the game. Each Story spec is resolved for a
## solo run and for every crew Barnaby can lead (eight in all), wrapped the
## way its box wraps it, and checked: only the 3x5 font's characters, no
## {TAG} left unfilled, no row wider than its box, and never more than three
## rows (two is the aim). Carving names and memories, the end card's titles,
## signs, level titles and HUD labels are checked too. And every line the
## voice reads must have its recorded clip in assets/voice: the storyteller's
## for narration, each speaker's own for what they say (see tools/narrate.py).
##
##   godot --headless --path . res://tools/check_lines.tscn
##
## A spec table it does not know by name is still found (any constant in
## res://scripts holding Story specs) and checked at the dialogue width.
## Prints a summary; exits with code 1 if a rule is broken.

const MAX_ROWS := 3
## The giants' chief's speech bubble (GiantChief._draw_bubble).
const BUBBLE_W := 112
## One column of the welcome-home card (Overlay._draw_home).
const CARD_COL_W := 50
## The mantel caption in the ending's top letterbox, clear of the end
## card's prompt at the right.
const CAPTION_W := 230
## Words that tell each carving's look in its name or memory.
const LOOK_WORDS := {
	"carving_bear": ["BEAR"], "carving_owl": ["OWL"],
	"carving_fish": ["FISH", "TROUT", "SALMON", "PIKE"], "carving_cat": ["CAT", "MOSS"],
}
## A last row narrower than this is reported as an orphan (not an error).
const ORPHAN_W := 64
## Barnaby plus each set of crewmates (Barnaby always leads).
const CREWS := [[0], [0, 1], [0, 2], [0, 3], [0, 1, 2], [0, 1, 3], [0, 2, 3], [0, 1, 2, 3]]

var _errors: PackedStringArray = []
var _threes: PackedStringArray = []
var _orphans: PackedStringArray = []
## rows -> how many distinct lines take that many rows.
var _rows := {}
var _seen := {}
var _specs := 0
var _known := {}
var _report: PackedStringArray = []
## Every line read aloud, by whoever says it: "SPEAKER|text" -> {"speaker",
## "text", "table"} (speaker "" for the storyteller).
var _spoken := {}


func _ready() -> void:
	# A script that fails to compile stops the run part way: fail, don't hang.
	get_tree().create_timer(60.0).timeout.connect(func() -> void:
		print("CHECK DID NOT FINISH (a script error above?)")
		get_tree().quit(2))
	_run.call_deferred()


func _run() -> void:
	_story_tables()
	_auto_tables()
	_carvings()
	_labels()
	_set_crew([0])
	# The settings menu's sample of the cast's voices (Narrator.preview_cast).
	_speak("HOME AT LAST.", "BARNABY", "Settings VOICES preview")
	_export_spoken()
	_check_clips()
	print("")
	for r in _report:
		print(r)
	print("")
	print("SPECS %d, DISTINCT LINES %d" % [_specs, _seen.size()])
	var keys := _rows.keys()
	keys.sort()
	for k: int in keys:
		print("  %d ROW%s: %d" % [k, "" if k == 1 else "S", _rows[k]])
	for t in _threes:
		print("  3 ROWS: " + t)
	print("ORPHANED LAST ROWS: %d" % _orphans.size())
	for o in _orphans:
		print("  " + o)
	if _errors.is_empty():
		print("ALL LINES OK")
	else:
		for e in _errors:
			print("BAD " + e)
		print("%d PROBLEMS" % _errors.size())
	get_tree().quit(0 if _errors.is_empty() else 1)


# --- the tables -----------------------------------------------------------------

func _story_tables() -> void:
	var cut := Cutscene.TEXT_W
	var talk := DialogueBox.TEXT_W
	for sc: Dictionary in Cutscene.INTRO:
		_table("Cutscene.INTRO " + str(sc["name"]), sc["lines"], cut)
	for sc: Dictionary in Cutscene.ENDING:
		_table("Cutscene.ENDING " + str(sc["name"]), sc["lines"], cut)
	_known["Cutscene.INTRO"] = true
	_known["Cutscene.ENDING"] = true
	for f in DirAccess.get_files_at("res://scripts/story/scenes"):
		if f.ends_with(".gd"):
			var s: Script = load("res://scripts/story/scenes/" + f)
			for sc: Dictionary in s.call("scenes"):
				_table("scenes/%s %s" % [f.get_basename(), sc["name"]], sc["lines"], cut)
	for key: String in ["START", "SPOTS", "SNAP", "CHOP", "CHOP_TWO", "GROAN", "RUN", "RUN_AGAIN", "DAWN"]:
		_table("StormText." + key, _const(StormText, key), talk)
	for key: String in ["WELCOME", "ELDER_WAIT", "ELDER_DONE", "FOUND_CAT", "FINALE"]:
		_table("VillageLines." + key, _const(VillageLines, key), talk)
	for left in range(1, 4):
		_table("VillageLines.ELDER_SOME %d LEFT" % left, VillageLines.fill(VillageLines.ELDER_SOME, left), talk)
	for key: String in ["ASK", "THANKS", "AFTER"]:
		var lists: Array = _const(VillageLines, key)
		for i in lists.size():
			_table("VillageLines.%s[%d]" % [key, i], lists[i], talk)
	for key: String in ["WAKE", "BOOT", "MOOT", "LAUGH", "OFFER", "OFFER_NONE", "SEND_OFF"]:
		_table("GiantsLines." + key, _const(GiantsLines, key), talk)
	var looks: Array = GiantsLines.LOOKS.values()
	looks.append("GIANT")
	for look: String in looks:
		_table("GiantsLines.ADMIRE " + look, GiantsLines.with_look(GiantsLines.ADMIRE, look), talk)
	_table("GiantsLines.TAUNTS", GiantsLines.TAUNTS.values(), BUBBLE_W, GiantsLines.CHIEF)
	for key: String in LevelPlains.LINES:
		_table("LevelPlains.LINES " + key, LevelPlains.LINES[key], talk)
	_table("LevelFalls.LINES arrive", LevelFalls.LINES["arrive"], talk)
	_table("LevelFalls.LINES summit", func() -> Array: return LevelFalls._summit_lines(), talk)
	var dream := LevelDream.new()
	_table("LevelDream.LINES moss", func() -> Array: return dream._moss_lines(), talk)
	_table("LevelDream.LINES white", LevelDream.LINES["white"], talk)
	for key: String in LevelHome.LINES:
		_table("LevelHome.LINES " + key, LevelHome.LINES[key], talk)
	for name: String in ["StormText", "VillageLines", "GiantsLines", "LevelPlains", "LevelFalls", "LevelDream", "LevelHome", "LevelStorm.CUES"]:
		_known[name] = true


## Any other constant in res://scripts that holds Story specs (a level's
## LINES table, say), checked at the dialogue width.
func _auto_tables() -> void:
	var found := []
	_walk_scripts("res://scripts", found)
	for item: Array in found:
		_table(item[0] + " (found)", item[1], DialogueBox.TEXT_W)


func _walk_scripts(dir: String, out: Array) -> void:
	for f in DirAccess.get_files_at(dir):
		if not f.ends_with(".gd") or dir.ends_with("/story/scenes"):
			continue
		var s: Script = load(dir + "/" + f)
		if s == null:
			continue
		var cls := s.get_global_name()
		var owner := str(cls) if cls != &"" else f.get_basename()
		if _known.has(owner):
			continue
		var consts := s.get_script_constant_map()
		for key: String in consts:
			if _known.has(owner + "." + key):
				continue
			var specs: Array = []
			_gather(consts[key], specs)
			if not specs.is_empty():
				out.append(["%s.%s" % [owner, key], specs])
	for d in DirAccess.get_directories_at(dir):
		_walk_scripts(dir + "/" + d, out)


## Collects Story specs nested anywhere in `v`: dictionaries with "text",
## "solo" or "crew", and plain strings sitting beside them.
func _gather(v: Variant, out: Array) -> void:
	if typeof(v) == TYPE_DICTIONARY:
		var d: Dictionary = v
		if d.has("text") or d.has("solo") or d.has("crew"):
			out.append(d)
			return
		var has_spec := d.values().any(func(x: Variant) -> bool: return _is_spec(x))
		for x: Variant in d.values():
			if has_spec and typeof(x) == TYPE_STRING:
				out.append(x)
			else:
				_gather(x, out)
	elif typeof(v) == TYPE_ARRAY:
		var a: Array = v
		var has_spec := a.any(func(x: Variant) -> bool: return _is_spec(x))
		for x: Variant in a:
			if has_spec and typeof(x) == TYPE_STRING:
				out.append(x)
			else:
				_gather(x, out)


func _is_spec(v: Variant) -> bool:
	return typeof(v) == TYPE_DICTIONARY and ((v as Dictionary).has("text") or (v as Dictionary).has("solo") or (v as Dictionary).has("crew"))


## Every carving's name (alone, and with each finder's name in front, as the
## HUD shows it in a room) and memory, for every crew; and the mantel caption.
func _carvings() -> void:
	var n := 0
	for level: int in CarvingLore.LORE:
		for index in (CarvingLore.LORE[level] as Array).size():
			n += 1
			for crew: Array in CREWS:
				_set_crew(crew)
				var e := CarvingLore.entry(level, index)
				for who: int in crew:
					var head := "" if crew.size() == 1 else Crew.name_of(who) + " FOUND "
					_text("CarvingLore %d:%d name" % [level, index], head + str(e["name"]), Hud.TOAST_W, 1)
				_text("CarvingLore %d:%d memory" % [level, index], e["memory"], Hud.TOAST_W, 2)
				_speak(str(e["memory"]), "-", "CarvingLore %d:%d memory" % [level, index])
				if OS.get_environment("LINES_DUMP") == "1":
					print("CarvingLore %d:%d [%s]  %s - %s" % [level, index, Crew.join_names(crew), e["name"], e["memory"]])
				_text("CarvingLore %d:%d mantel" % [level, index], "ON THE MANTEL: " + str(e["name"]), CAPTION_W, 1)
				# The name and memory must say what the carving looks like.
				var look := CarvingLore.look(level, index)
				var said := str(e["name"]) + " " + str(e["memory"])
				if not (LOOK_WORDS[look] as Array).any(func(w: String) -> bool: return w in said):
					_errors.append("CarvingLore %d:%d is a %s: %s" % [level, index, CarvingLore.WORDS[look], said])
	_report.append("CARVINGS: %d with lore (%d levels)" % [n, CarvingLore.LORE.size()])


## Signs, level titles, the end card's titles and the village counters.
func _labels() -> void:
	_set_crew([0])
	for lvl in range(1, Campaign.LEVELS + 1):
		var def := Campaign.make(lvl)
		# The level card draws the title at twice the size, in a 196 px panel.
		_text("L%d title" % lvl, def.title, 98, 1)
		_text("L%d subtitle" % lvl, def.subtitle, 196, 1)
		for e: Array in def.layout:
			if e.size() > 3 and (e[0] == "sign" or e[0] == "csign"):
				_text("L%d sign" % lvl, Settings.fill(str(e[3])), 160, 1)
	for award: Array in EndTitles.AWARDS:
		_text("EndTitles", award[1], CARD_COL_W, 1)
		_text("EndTitles", award[2], CARD_COL_W, 1)
	for word: String in EndTitles.FALLBACK:
		_text("EndTitles", word, CARD_COL_W, 1)
	_text("EndTitles", "JOINED AT L%d" % Campaign.LEVELS, CARD_COL_W, 1)
	for label: String in VillageLines.COUNTER + VillageLines.COUNTER_DONE:
		_text("VillageLines counter", label + " 10/10", 200, 1)


# --- checking -------------------------------------------------------------------

## `specs` is an Array of Story specs, or a Callable returning one (for
## tables that are put together for the crew at hand).
## `voice`: who says the lines that name no one (a giant's bubble taunts).
func _table(label: String, specs: Variant, width: int, voice := "") -> void:
	var first: Array = specs.call() if specs is Callable else specs
	_specs += first.size()
	var most := 0
	for crew: Array in CREWS:
		_set_crew(crew)
		var list: Array = specs.call() if specs is Callable else specs
		var finders: Array = [-1]
		if str(list).contains("finder") or str(list).contains("{FINDER}"):
			finders = crew
		var play: PackedStringArray = []
		for finder: int in finders:
			for line: Dictionary in Story.lines(list, finder):
				most = maxi(most, _text(label, str(line["text"]), width, MAX_ROWS))
				var who := _speaker(list, line)
				if who == "-" and voice != "":
					who = voice
				play.append("    %s: %s" % [who, line["text"]])
				_speak(str(line["text"]), who, label)
		# LINES_DUMP=1 prints each table as it reads for every crew, to proofread.
		if OS.get_environment("LINES_DUMP") == "1":
			print("%s  [%s]" % [label, Crew.join_names(crew)])
			print("\n".join(play))
	_report.append("%-40s %3d SPECS  MOST ROWS %d  (%d PX)" % [label, first.size(), most, width])


## Who says a resolved line: a crewmate, a villager or giant, or narration.
func _speaker(specs: Array, line: Dictionary) -> String:
	if int(line["who"]) >= 0:
		return Crew.name_of(int(line["who"]))
	for spec: Variant in specs:
		if typeof(spec) == TYPE_DICTIONARY and (spec as Dictionary).has("npc"):
			var d: Dictionary = spec
			if line["text"] in [str(d.get("text", "")), str(d.get("solo", "")), str(d.get("crew", ""))]:
				return str(d["npc"])
	return "-"


## Checks one line; returns how many rows it wraps to.
func _text(label: String, text: String, width: int, max_rows: int) -> int:
	if text == "":
		return 0
	if "{" in text or "}" in text:
		_errors.append("%s: unfilled tag: %s" % [label, text])
	for ch in text:
		if not PixelFont.GLYPHS.has(ch):
			_errors.append("%s: no glyph for '%s': %s" % [label, ch, text])
			break
	var rows := Story.wrap(text, width)
	for r in rows:
		if PixelFont.width(r) > width:
			_errors.append("%s: row %d px wide (box %d): %s" % [label, PixelFont.width(r), width, r])
	if rows.size() > max_rows:
		_errors.append("%s: %d rows (most %d): %s" % [label, rows.size(), max_rows, text])
	var key := "%d|%s" % [width, text]
	if not _seen.has(key):
		_seen[key] = true
		_rows[rows.size()] = int(_rows.get(rows.size(), 0)) + 1
		if rows.size() == 3:
			_threes.append("%s: %s" % [label, text])
		# A wrapped line ending in a word or two on its own reads badly.
		if rows.size() > 1 and PixelFont.width(rows[-1]) < mini(ORPHAN_W, width / 4):
			_orphans.append("%s: ...%s" % [label, rows[-1]])
	return rows.size()


## Remembers a line read aloud, and by whom ("-": the storyteller), the
## first table it is met in.
func _speak(text: String, speaker: String, label: String) -> void:
	var who := "" if speaker == "-" else speaker
	if text != "" and not _spoken.has(who + "|" + text):
		_spoken[who + "|" + text] = {"speaker": who, "text": text, "table": label}


## LINES_EXPORT=<file> writes every spoken line as JSON for the narration
## tool (tools/narrate.py): [{"key", "text", "speaker", "table"}...].
func _export_spoken() -> void:
	var path := OS.get_environment("LINES_EXPORT")
	if path == "":
		return
	var out: Array = []
	for k: String in _spoken:
		var d: Dictionary = _spoken[k]
		out.append({"key": Narrator.key_of(d["text"], d["speaker"]), "text": d["text"], "speaker": d["speaker"], "table": d["table"]})
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(out, "\t"))
	f.close()
	_report.append("SPOKEN LINES: %d (written to %s)" % [out.size(), path])


## Every line read aloud has its clip (Narrator finds it by the same key).
func _check_clips() -> void:
	var missing := 0
	for k: String in _spoken:
		var d: Dictionary = _spoken[k]
		if not Narrator.voiced(d["speaker"]):
			continue
		var path := Narrator.DIR + Narrator.key_of(d["text"], d["speaker"]) + ".ogg"
		if not ResourceLoader.exists(path):
			missing += 1
			_errors.append("no voice clip (%s) for %s: %s" % [path.get_file(), d["speaker"] if d["speaker"] != "" else "the storyteller", d["text"]])
	_report.append("VOICES: %d of %d lines have their clip" % [_spoken.size() - missing, _spoken.size()])


func _const(script: Script, key: String) -> Variant:
	return script.get_script_constant_map()[key]


## Fakes a room holding this crew.
func _set_crew(crew: Array) -> void:
	Net.roster.clear()
	for i in crew.size():
		Net.roster[1 if i == 0 else 100 + i] = {"name": Crew.name_of(crew[i]), "jack": crew[i], "ready": true, "waiting": false}
