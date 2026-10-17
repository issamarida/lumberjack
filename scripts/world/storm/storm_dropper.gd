class_name StormDropper
extends Dropper
## Storm-torn branches, splintered limbs and leafy twigs tumbling out of the
## broken canopy over a gap, for the axe to meet in mid-air (chop-boost).
##
## They come in volleys: every lane drops one piece at the same moment, each
## lane a little higher than the one before, so the pieces arrive one after
## another at just the height a chain of chops needs. Like any Dropper it
## never runs out: one volley in the air per lumberjack in the run (times
## `per_player`), each replaced `every` seconds after its last piece is gone.
## Pieces that miss crack on an unseen ledge below the gap, so the next
## volley never waits on a long fall into the dark. Every piece wears a warm
## rim of light (see Rim), so it reads against the night.
##
## opts: "volley" ([[x, y], ...] offsets per lane), "catch" (depth below the
## dropper where missed pieces break), plus Dropper's "every", "per_player",
## "start", "harm" (false unless set).

## Three looks for the falling pieces (registered as sprites on first use).
const LIMB := [
	"........KGK",
	".....KKKWK.",
	"KKKKKWWWK..",
	"MDWWWWwwK..",
	"MDwwwwwK...",
	"KKKKKKK....",
]
const SPLINTER := [
	".K.K.K..",
	"KMKMKMK.",
	"KMMDDDWK",
	"KDDWWWwK",
	"KwwwwwwK",
	".KKKKKK.",
]
const LEAFY := [
	".KK..KK.",
	"KGGK.KGK",
	"KgGGKGgK",
	".KgWWKK.",
	"..KWwK..",
	"..KwWDK.",
	"...KKMK.",
	"....KK..",
]
const LOOKS := ["storm_limb", "storm_splinter", "storm_leafy"]

var volley: Array[Vector2] = []
var _slot_live: Array[int] = []
var _look := 0
var _catcher: Node2D


func _init(w := 60, faller_kind := "debris", opts := {}) -> void:
	super(w, faller_kind, opts)
	# Harmless unless told otherwise: a knock from a falling branch would fling
	# a lumberjack forward and up, and the gaps are cut to need the axe.
	if not opts.has("harm"):
		_opts["harm"] = false
	for lane: Array in opts.get("volley", []):
		volley.append(Vector2(lane[0], lane[1]))
	if volley.is_empty():
		for x: float in lanes:
			volley.append(Vector2(x, 0))
	_slot_live.resize(4 * per_player)
	_slot_live.fill(0)
	# Each player's volleys take turns, spread evenly through `every`.
	for i in _wait.size():
		_wait[i] = float(opts.get("start", 0.0)) + (i % per_player) * (every + 1.2) / per_player
	var depth := float(opts.get("catch", 0.0))
	if depth > 0.0:
		_catcher = Catcher.new(w, depth)
		add_child(_catcher)
	StormDropper.register_looks()


func _ready() -> void:
	super()
	if _catcher:
		level.add_platform(_catcher)


static func register_looks() -> void:
	if Sprites._cache.has(LOOKS[0]):
		return
	Sprites._cache[LOOKS[0]] = Sprites.make(LIMB)
	Sprites._cache[LOOKS[1]] = Sprites.make(SPLINTER)
	Sprites._cache[LOOKS[2]] = Sprites.make(LEAFY)


func _physics_process(delta: float) -> void:
	if not Net.is_host() or not level.active:
		return
	var slots := clampi(Net.players().size(), 1, 4) * per_player
	for slot in slots:
		if _slot_live[slot] > 0:
			continue
		_wait[slot] -= delta
		if _wait[slot] > 0.0:
			continue
		for lane in volley:
			var opts := _opts.duplicate()
			opts["sprite"] = LOOKS[_look % LOOKS.size()]
			_look += 1
			var id := level.spawn_faller(kind, position + lane, opts)
			_live[id] = slot
			_slot_live[slot] += 1


func _on_gone(id: String) -> void:
	if not _live.has(id):
		return
	var slot: int = _live[id]
	_live.erase(id)
	_slot_live[slot] -= 1
	if _slot_live[slot] <= 0:
		_slot_live[slot] = 0
		_wait[slot] = every


## An unseen ledge deep in a gap where missed pieces break (only falling
## things know it is there).
class Catcher extends Node2D:
	var width := 60.0

	func _init(w: float, depth: float) -> void:
		width = w
		position = Vector2(0, depth)

	func is_solid() -> bool:
		return true

	func surface() -> Rect2:
		return Rect2(global_position, Vector2(width, 6))


## A warm outline around a falling piece of storm debris, drawn behind it
## and unshaded, so the things you can chop stand out in the dark the way
## the lumberjacks do.
class Rim extends Node2D:
	var sprite: Sprite2D
	var _mat: ShaderMaterial

	func _init(of: Sprite2D) -> void:
		sprite = of
		z_index = -1

	func _ready() -> void:
		_mat = ShaderMaterial.new()
		_mat.shader = RimLight.silhouette()
		_mat.set_shader_parameter("rim", Color(1.0, 0.7, 0.38, 0.85))
		material = _mat

	func _process(_delta: float) -> void:
		queue_redraw()

	func _draw() -> void:
		if not is_instance_valid(sprite) or sprite.texture == null:
			return
		var tex := sprite.texture
		var at := -tex.get_size() / 2.0
		draw_set_transform(sprite.position, sprite.rotation, Vector2.ONE)
		for o: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			draw_texture(tex, at + o)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
