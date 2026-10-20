class_name LevelDef
extends RefCounted
## One level of the campaign: a LAYOUT table plus a few hooks. Level builds
## the table; Main reads the rest (camera, sky, music, leash).
##
## Every level keeps the same conventions as the original ridge path: the
## route is one readable table, art is baked in code, the day is driven by
## progress, and anything with a timer reads `Level.clock` (shared by every
## machine in a room) instead of counting its own frames.
##
## Core LAYOUT kinds (see Level._spawn):
##   ["trunk", x, w]                background trunk
##   ["ledge", x, y, w]             earth-and-stone pillar (solid)
##   ["brittle", x, y, w]           rubble spire that collapses
##   ["snaplog", x, y, w]           log that cracks and snaps under you
##   ["log", x, y, w]               a safe fallen log (one-way)
##   ["branch", x, y, w]            a mossy branch (one-way)
##   ["spring", x, y, w]            giant leaf bounce pad
##   ["mushroom", x, y, w, style]   bounce mushroom ("red", "purple")
##   ["mover", x, y, w, dx, dy, period]   vine-slung log
##   ["palm", x, y]                 coconut palm (drops while anyone is near)
##   ["dropper", x, y, w, kind, {opts}]   keeps falling things coming
##   ["lantern", x, y, lit]         checkpoint, shared by the crew
##   ["mango", x, y]                collectible, for joy
##   ["carving", x, y, index]       one of the level's three carvings (0..2)
##   ["sign", x, y, "TEXT"]         {JUMP}/{CHOP} become each player's buttons
##   ["butterfly", x, y]
##   ["exit", x, y]                 reaching it ends the level
## Anything else is handed to spawn() below.

var number := 1
var title := "LEVEL"
## Shown under the title on the level card, e.g. "GOLDEN AFTERNOON".
var subtitle := ""
var width := 3440
var top := -90.0
var bottom := 200.0
var death_y := 250.0
var start := Vector2(40, 132)
## "side": follows with a look-ahead. "vertical": x locked to camera_x.
var camera := "side"
var camera_x := 160.0
## Rooms: fall this far behind the furthest teammate and you are carried to
## the crew as a seed. 0 = never (hubs, exploration).
var leash := 480.0
var music := "canopy"
## A cutscene to play when the level loads (see Cutscene), or "".
var opening := ""
var backdrop: Shader = preload("res://shaders/backdrop.gdshader")
var rays := true
## The film look (FilmGrade presets), from the level's first light to its
## last, e.g. ["storm", "dawn"]. sky() slides grade_mix 0..1 across them
## where the light changes.
var grade: Array = ["film"]
var grade_mix := 0.0
## Pillar tops: "jungle" (the original ridge path) or "plains" (tufts and
## wildflowers).
var ledge_style := "jungle"
## Background forest of trunks and crowns, plus vines (the jungle look).
var forest := true
## Stretches (Vector2(x0, x1)) kept clear of that forest and its vines, for
## woods of the level's own.
var forest_clear: Array = []
## Ambient particles that follow the camera: "leaves", "none", or a level's
## own via make_ambient().
var ambient := "leaves"
var layout: Array = []
## What the level's mangoes look like ("mango", or "frostberry" up on the
## pass, where fire is the only warm colour). They count the same.
var mango_look := "mango"


## Where crew member `i` (0..3) starts, relative to `start`.
func start_offset(i: int) -> Vector2:
	return Vector2(i * 15, 0)


## 0 at the start of the level, 1 at its end, from the view's top-left.
func progress(view: Vector2) -> float:
	if camera == "vertical":
		return clampf((start.y - (view.y + 90.0)) / maxf(start.y - top - 180.0, 1.0), 0.0, 1.0)
	return clampf(view.x / maxf(width - 320.0, 1.0), 0.0, 1.0)


## How far along the route a position is (rooms use this for the leash).
func distance_along(pos: Vector2) -> float:
	return -pos.y if camera == "vertical" else pos.x


## Out of the level: back to the checkpoint (solo) or a seed (rooms).
func is_out(pos: Vector2, _checkpoint: Vector2) -> bool:
	return pos.y > death_y


## Pushes this moment's sky, sun and light into the shaders; returns the
## world tint (the scene's one CanvasModulate).
func sky(backdrop_mat: ShaderMaterial, rays_mat: ShaderMaterial, p: float, _view: Vector2) -> Color:
	var day := Daylight.journey(p)
	Daylight.apply(backdrop_mat, rays_mat, day.x, day.y, day.z)
	grade_mix = day.x
	return Daylight.tint_at(day.x)


## 0..1: how strongly dusk fireflies show.
func fireflies(_p: float) -> float:
	return 0.0


## Where the camera should look instead of at the player (a scripted pan),
## or null to follow the player as usual.
func camera_focus(_level: Level) -> Variant:
	return null


## 0..1: tilts the camera up (the cabin reveal at the very end).
func camera_tilt(_p: float) -> float:
	return 0.0


## A level's own ambient particles, attached to the camera. Null to use
## `ambient` ("leaves" or "none").
func make_ambient() -> Node2D:
	return null


## Dark silhouettes at the edge of the screen: "jungle" ferns and curtains,
## "ferns" (open country, nothing to hang from), or "none".
var foreground := "jungle"


## Builds a LAYOUT kind this level adds itself. Return null if unknown.
func spawn(_level: Level, _kind: String, _e: Array, _at: Vector2) -> Node:
	return null


## After the layout is built: extra decor, scripted set pieces.
func build(_level: Level) -> void:
	pass


## On every machine, once every machine has loaded the level. Returns how
## many seconds to wait before handing over control (a scripted opening).
func begin(_level: Level) -> float:
	return 0.0


## Every physics frame while the level runs (host-only logic can check
## Net.is_host()).
func tick(_level: Level, _delta: float) -> void:
	pass
