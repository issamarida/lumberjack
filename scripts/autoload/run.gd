extends Node
## The campaign in progress: which level the crew is on, what it has found
## along the way, and who did what.
##
## The host owns this. It saves after each level (on the host's computer
## only) and hands a copy to anyone who joins. Mangoes and carvings count for
## the whole team; the per-player tallies feed the end card.

signal changed

const SAVE := "user://campaign.cfg"
const LEVELS := 9
const CARVINGS_PER_LEVEL := 3

var level := 1
var time := 0.0
## "level:index" -> crew member (jack) who found that carving.
var carvings := {}
var mangoes := 0
var sharp_axe := false
## One carving went to the giants' chief in trade (it isn't on the mantel).
var traded := false
## jack -> {"name", "mangoes", "chopped", "carvings", "chain", "boosts", "bubbles", "joined"}
var stats := {}
var playing := false
## A chapter replay (picked from the solo menu): plays on from that level
## but leaves the campaign save alone.
var chapter := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func reset() -> void:
	level = 1
	time = 0.0
	carvings.clear()
	mangoes = 0
	sharp_axe = false
	traded = false
	stats.clear()
	chapter = false
	changed.emit()


## A fresh run from level `n` of the road, for the chapter menu. The axe
## comes sharpened from the giants' whetstone (Level 6) past their village.
func start_chapter(n: int) -> void:
	reset()
	level = clampi(n, 1, LEVELS)
	sharp_axe = level > 6
	chapter = true
	changed.emit()


## Picks the campaign up after the last level it completed.
func continue_saved() -> void:
	reset()
	var cfg := ConfigFile.new()
	if cfg.load(SAVE) != OK:
		return
	level = clampi(int(cfg.get_value("run", "completed", 0)) + 1, 1, LEVELS)
	time = float(cfg.get_value("run", "time", 0.0))
	mangoes = int(cfg.get_value("run", "mangoes", 0))
	sharp_axe = bool(cfg.get_value("run", "sharp_axe", false))
	traded = bool(cfg.get_value("run", "traded", false))
	var found: Variant = cfg.get_value("run", "carvings", {})
	if typeof(found) == TYPE_DICTIONARY:
		carvings = found
	changed.emit()


func has_save() -> bool:
	return saved_level() > 0


## The last level the host's crew completed (0 = none).
func saved_level() -> int:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE) != OK:
		return 0
	return clampi(int(cfg.get_value("run", "completed", 0)), 0, LEVELS - 1)


## The furthest level this computer's crews have ever reached: the chapter
## menu offers every level up to it.
func reached() -> int:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE) != OK:
		return 1
	# Saves from before the chapter menu only know what was completed.
	var reached_at := maxi(int(cfg.get_value("run", "reached", 1)), int(cfg.get_value("run", "completed", 0)) + 1)
	return clampi(reached_at, 1, LEVELS)


## Host: a level has been reached; remember it for the chapter menu.
func note_reached(n: int) -> void:
	if not Net.is_host() or n <= reached():
		return
	var cfg := ConfigFile.new()
	cfg.load(SAVE)
	cfg.set_value("run", "reached", clampi(n, 1, LEVELS))
	cfg.save(SAVE)


## Host: called as each level is completed (not in a chapter replay).
func save_progress(completed: int) -> void:
	if not Net.is_host() or chapter:
		return
	var cfg := ConfigFile.new()
	cfg.set_value("run", "reached", maxi(reached(), mini(completed + 1, LEVELS)))
	cfg.set_value("run", "completed", mini(completed, LEVELS - 1) if completed < LEVELS else 0)
	cfg.set_value("run", "time", time)
	cfg.set_value("run", "mangoes", mangoes)
	cfg.set_value("run", "sharp_axe", sharp_axe)
	cfg.set_value("run", "traded", traded)
	cfg.set_value("run", "carvings", carvings)
	cfg.save(SAVE)


# --- tallies ------------------------------------------------------------------

func ensure(jack: int, joined_at := 1) -> Dictionary:
	if not stats.has(jack):
		stats[jack] = {
			"name": Crew.name_of(jack), "mangoes": 0, "chopped": 0, "carvings": 0,
			"chain": 0, "boosts": 0, "bubbles": 0, "joined": joined_at,
		}
	return stats[jack]


func add(jack: int, key: String, amount := 1) -> void:
	var s := ensure(jack, level)
	s[key] = int(s.get(key, 0)) + amount
	changed.emit()


func best(jack: int, key: String, value: int) -> void:
	var s := ensure(jack, level)
	s[key] = maxi(int(s.get(key, 0)), value)
	changed.emit()


func carving_key(lvl: int, index: int) -> String:
	return "%d:%d" % [lvl, index]


func carving_found(lvl: int, index: int) -> bool:
	return carvings.has(carving_key(lvl, index))


func carvings_total() -> int:
	return carvings.size()


func carvings_in(lvl: int) -> int:
	var n := 0
	for key: String in carvings:
		if key.begins_with("%d:" % lvl):
			n += 1
	return n


# --- for joiners --------------------------------------------------------------

func snapshot() -> Dictionary:
	return {"level": level, "time": time, "carvings": carvings, "mangoes": mangoes, "sharp_axe": sharp_axe, "traded": traded, "stats": stats}


func apply_snapshot(d: Dictionary) -> void:
	level = int(d.get("level", 1))
	time = float(d.get("time", 0.0))
	carvings = d.get("carvings", {})
	mangoes = int(d.get("mangoes", 0))
	sharp_axe = bool(d.get("sharp_axe", false))
	traded = bool(d.get("traded", false))
	stats = d.get("stats", {})
	changed.emit()
