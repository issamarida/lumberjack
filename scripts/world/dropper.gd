class_name Dropper
extends Node2D
## Keeps falling things coming down over a gap, so a chop-boost chain can
## always be made: storm debris, twigs, stalactites, shooting stars.
##
## It never runs out. It keeps one object in the air per lumberjack in the
## run, and each one used (chopped, landed or lost) is replaced within
## `every` seconds. Objects cycle through `lanes` (x offsets across `width`).
## Run by the host; every machine sees the same objects.
##
## opts: "every" (s, default 1.2), "lanes" (Array of x offsets),
## "harm" (override whether they hurt), "per_player" (objects per
## lumberjack, default 1), "start" (delay before the first, s).

var level: Level
var width := 60
var kind := "debris"
var every := 1.2
var lanes: Array = []
var per_player := 1
var _opts := {}
var _live := {}     # faller id -> slot
var _wait: Array[float] = []
var _lane := 0


func _init(w := 60, faller_kind := "debris", opts := {}) -> void:
	width = w
	kind = faller_kind
	every = float(opts.get("every", 1.2))
	lanes = opts.get("lanes", [])
	per_player = int(opts.get("per_player", 1))
	if lanes.is_empty():
		var n := maxi(1, width / 18)
		for i in n:
			lanes.append(roundf((i + 0.5) * width / float(n)))
	if opts.has("harm"):
		_opts["harm"] = opts["harm"]
	if opts.has("tint"):
		_opts["tint"] = opts["tint"]
	_wait.resize(4 * per_player)
	_wait.fill(float(opts.get("start", 0.0)))


func _ready() -> void:
	level.faller_gone.connect(_on_gone)


func _physics_process(delta: float) -> void:
	if not Net.is_host() or not level.active:
		return
	var slots := clampi(Net.players().size(), 1, 4) * per_player
	for slot in slots:
		if _live.values().has(slot):
			continue
		_wait[slot] -= delta
		if _wait[slot] > 0.0:
			continue
		var x: float = lanes[_lane % lanes.size()]
		_lane += 1
		var id := level.spawn_faller(kind, position + Vector2(x, 0), _opts)
		_live[id] = slot


func _on_gone(id: String) -> void:
	if _live.has(id):
		var slot: int = _live[id]
		_live.erase(id)
		_wait[slot] = every
