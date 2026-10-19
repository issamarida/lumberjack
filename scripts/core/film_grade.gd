class_name FilmGrade
extends Node2D
## The cinematic, cozy look: one full-screen grade over the finished picture
## (see shaders/post/grade.gdshader), tuned per place.
##
## Main keeps one on its own layer above the world and the god rays and below
## the dialogue and menus; every Cutscene keeps one between its picture and
## its letterbox, so story and play read as one film and text stays crisp.
##
## A place's grade is a list of presets (LevelDef.grade), from its first
## light to its last; `mix` (LevelDef.grade_mix, set by the level's sky())
## slides across them where the light changes: night into dawn, the frost
## into first light, afternoon into dusk. Changes ease in over a second or so
## instead of jumping. An entry is a preset name or a Dictionary of values
## laid over "film", e.g. ["squall", {"base": "golden", "sat": 1.1}].
##
## The CINEMATIC setting turns the whole pass off (Settings.cinematic).

const SHADER := preload("res://shaders/post/grade.gdshader")
## How quickly a new grade eases in (per second).
const EASE := 1.6

## Every value the shader takes, as the neutral-but-warm "film" look.
## lift: added to the shadows. gain: white balance. knee/white: where the
## highlights start to ease off and where pure white ends up. vig_color: what
## the corners fall toward. halo: halation strength above halo_from.
const FILM := {
	"lift": Color(0.024, 0.016, 0.01), "gain": Color(1.0, 0.985, 0.955),
	"sat": 1.03, "contrast": 1.04, "knee": 0.74, "white": 0.955,
	"vignette": 0.28, "vig_color": Color(0.32, 0.18, 0.12),
	"grain": 0.016, "halo": 0.08, "halo_from": 0.88, "halo_color": Color(1.0, 0.78, 0.55),
}

## Each place's look, laid over FILM.
const PRESETS := {
	"film": {},
	# Golden afternoon: warm, a touch more contrast so the bright plains
	# don't wash out, highlights eased into cream.
	"golden": {"gain": Color(1.0, 0.985, 0.95), "contrast": 1.06, "sat": 1.06, "knee": 0.72, "white": 0.95, "vignette": 0.26},
	# The storm front on the plains: the warmth drains, the frame closes in.
	"stormfront": {"lift": Color(0.03, 0.028, 0.034), "gain": Color(0.97, 0.98, 1.0), "sat": 0.9, "contrast": 1.06,
		"vignette": 0.4, "vig_color": Color(0.2, 0.17, 0.2), "halo": 0.05},
	# Night storm: deep blue-violet shadows that are never black, lanterns and
	# lightning with a soft fringe.
	"storm": {"lift": Color(0.022, 0.02, 0.04), "gain": Color(0.98, 0.98, 1.02), "sat": 0.96, "contrast": 1.05,
		"vignette": 0.42, "vig_color": Color(0.16, 0.13, 0.22), "grain": 0.02, "halo": 0.12, "halo_from": 0.78,
		"halo_color": Color(1.0, 0.84, 0.66)},
	# Dawn after the storm: rose and gold.
	"dawn": {"lift": Color(0.03, 0.02, 0.024), "gain": Color(1.0, 0.965, 0.93), "sat": 1.03, "contrast": 1.04,
		"vignette": 0.3, "vig_color": Color(0.3, 0.16, 0.16), "halo": 0.1, "halo_from": 0.84},
	# The flooded village in drizzle: grey, cool, a little closed in.
	"grey": {"lift": Color(0.024, 0.024, 0.03), "gain": Color(0.98, 0.985, 1.0), "sat": 0.92, "contrast": 1.03,
		"vignette": 0.32, "vig_color": Color(0.22, 0.2, 0.24), "halo": 0.06},
	# The village mended, sun out: soft and warm.
	"mended": {"gain": Color(1.0, 0.975, 0.93), "sat": 1.04, "contrast": 1.03, "knee": 0.7, "white": 0.94, "vignette": 0.24},
	# Bright midday on the falls: clean and airy, the cold blues warmed a hair.
	"midday": {"lift": Color(0.022, 0.016, 0.01), "gain": Color(1.0, 0.985, 0.955), "contrast": 1.03, "knee": 0.76,
		"white": 0.96, "vignette": 0.2, "halo": 0.05, "halo_from": 0.92},
	# The dream: violet shadows, glowing mushrooms and stars.
	"dream": {"lift": Color(0.026, 0.014, 0.04), "gain": Color(1.0, 0.97, 1.0), "sat": 1.04, "contrast": 1.03,
		"vignette": 0.36, "vig_color": Color(0.2, 0.1, 0.26), "halo": 0.14, "halo_from": 0.76,
		"halo_color": Color(0.96, 0.76, 1.0)},
	# Misty morning among the giants: more body in the mids, the white mist
	# eased down so it reads as air, not glare.
	"mist": {"lift": Color(0.02, 0.016, 0.012), "gain": Color(1.0, 0.98, 0.94), "sat": 1.05, "contrast": 1.08,
		"knee": 0.64, "white": 0.9, "vignette": 0.3, "halo": 0.04, "halo_from": 0.94},
	# The first frost: a deep blue night, shadows never quite black, a cold
	# moonlit halo on the snow (fire brings its own warmth; nothing else may).
	"frost": {"lift": Color(0.012, 0.018, 0.036), "gain": Color(0.96, 0.99, 1.04), "sat": 1.06, "contrast": 1.07,
		"knee": 0.7, "white": 0.95, "vignette": 0.4, "vig_color": Color(0.06, 0.08, 0.18), "grain": 0.018,
		"halo": 0.1, "halo_from": 0.82, "halo_color": Color(0.82, 0.9, 1.0)},
	# First light at the foot of the pass: pale, clean and cold.
	"first_light": {"lift": Color(0.02, 0.024, 0.036), "gain": Color(0.98, 1.0, 1.03), "sat": 1.0, "contrast": 1.04,
		"vignette": 0.3, "vig_color": Color(0.12, 0.14, 0.24), "halo": 0.06, "halo_color": Color(0.85, 0.92, 1.0)},
	# Sunset in the home woods: amber, with a deeper frame.
	"sunset": {"lift": Color(0.03, 0.016, 0.012), "gain": Color(1.0, 0.95, 0.9), "sat": 1.04, "contrast": 1.05,
		"knee": 0.68, "white": 0.93, "vignette": 0.34, "vig_color": Color(0.32, 0.14, 0.1), "halo": 0.1, "halo_from": 0.84,
		"halo_color": Color(1.0, 0.7, 0.45)},
	# Violet dusk by the lake: lamplight and windows glow.
	"dusk": {"lift": Color(0.026, 0.018, 0.036), "gain": Color(0.99, 0.96, 1.0), "sat": 1.02, "contrast": 1.06,
		"vignette": 0.4, "vig_color": Color(0.2, 0.12, 0.24), "grain": 0.018, "halo": 0.14, "halo_from": 0.74,
		"halo_color": Color(1.0, 0.8, 0.55)},
	# By the fire: amber and close, the hearth glowing softly.
	"hearth": {"lift": Color(0.035, 0.02, 0.012), "gain": Color(1.0, 0.95, 0.89), "sat": 0.96, "contrast": 1.03,
		"knee": 0.66, "white": 0.92, "vignette": 0.46, "vig_color": Color(0.28, 0.12, 0.07), "halo": 0.12,
		"halo_from": 0.8, "halo_color": Color(1.0, 0.66, 0.36)},
	# The Old Squall: storm-dark late afternoon, desaturated and heavy, a cold
	# fringe on the lightning.
	"squall": {"lift": Color(0.022, 0.022, 0.032), "gain": Color(0.96, 0.97, 1.02), "sat": 0.86, "contrast": 1.08,
		"vignette": 0.44, "vig_color": Color(0.16, 0.15, 0.22), "grain": 0.02, "halo": 0.12, "halo_from": 0.8,
		"halo_color": Color(0.85, 0.9, 1.0)},
	# The storm rained out: washed, clean light with the rainbow in it.
	"rainbow": {"gain": Color(1.0, 0.98, 0.94), "sat": 1.06, "contrast": 1.03, "knee": 0.7, "white": 0.94, "vignette": 0.24},
}

## Cutscene scenes by name (a scene spec may also say "grade" itself).
const SCENES := {
	"lake": "golden", "raft": "golden", "storm": "storm", "riverbank": "golden",
	"hearth": "hearth", "glade": "dusk",
}

static var _cache := {}

var _rect: ColorRect
var _mat: ShaderMaterial
var _now := {}
var _target := {}
var _snap := true


func _init() -> void:
	# A fresh copy of the screen just before the grade, even when something
	# earlier on the same layer already read it (the god rays).
	var copy := BackBufferCopy.new()
	copy.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	add_child(copy)
	_rect = ColorRect.new()
	_rect.size = View.size
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_rect.material = _mat
	add_child(_rect)
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	Settings.changed.connect(_apply_setting)
	_apply_setting()


## Aims at a place's look: `stops` from first light to last, `mix` 0..1
## across them. Eases there unless `snap` (or a snap() is pending).
func set_grade(stops: Array, mix := 0.0, snap_now := false) -> void:
	_target = at(stops, mix)
	if snap_now or _snap or _now.is_empty():
		_snap = false
		_now = _target.duplicate()
		_push()


## The next set_grade() jumps straight there (a new level, a new scene).
func snap() -> void:
	_snap = true


func _process(delta: float) -> void:
	# Over the whole screen, whatever its shape, even on a layer that is
	# offset to centre the 320x180 design frame (a cutscene's).
	var layer := get_canvas_layer_node()
	_rect.position = -layer.offset if layer else Vector2.ZERO
	_rect.size = View.size
	if _target.is_empty() or not visible:
		return
	var k := 1.0 - exp(-EASE * delta)
	_now = blend(_now, _target, k)
	_push()


func _push() -> void:
	for key: String in _now:
		var v: Variant = _now[key]
		if v is Color:
			var c: Color = v
			_mat.set_shader_parameter(key, Vector3(c.r, c.g, c.b))
		else:
			_mat.set_shader_parameter(key, v)


func _apply_setting() -> void:
	visible = Settings.cinematic


## One preset (or a Dictionary laid over one, with "base": name), complete.
static func preset(entry: Variant) -> Dictionary:
	if entry is Dictionary:
		var d: Dictionary = entry
		var out := preset(d.get("base", "film")).duplicate()
		for key: String in d:
			if key != "base":
				out[key] = d[key]
		return out
	var name := str(entry)
	if not _cache.has(name):
		var out := FILM.duplicate()
		out.merge(PRESETS.get(name, {}), true)
		_cache[name] = out
	return _cache[name]


## The look `mix` (0..1) of the way across `stops`.
static func at(stops: Array, mix: float) -> Dictionary:
	if stops.is_empty():
		return preset("film")
	if stops.size() == 1:
		return preset(stops[0])
	var f := clampf(mix, 0.0, 1.0) * (stops.size() - 1)
	var i := mini(floori(f), stops.size() - 2)
	return blend(preset(stops[i]), preset(stops[i + 1]), f - i)


static func blend(a: Dictionary, b: Dictionary, t: float) -> Dictionary:
	var out := {}
	for key: String in b:
		var from: Variant = a.get(key, b[key])
		if b[key] is Color:
			out[key] = (from as Color).lerp(b[key], t)
		else:
			out[key] = lerpf(float(from), float(b[key]), t)
	return out
