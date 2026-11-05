class_name GiantThrower
extends Node2D
## Giants throwing spears across one stretch of the level, on a rhythm.
##
## The host decides when each spear is thrown and tells every machine; from
## then on the spear flies by the shared clock (see ThrownSpear), so everyone
## sees it in the same place. Throws only come while a lumberjack is inside
## the zone, and the rhythm pauses when the zone is empty.
##
## Every throw is announced `lead` seconds ahead. Each machine then warns its
## own player in time for the spear reaching its own screen: a hazy giant
## winds up in the background on that side, and 0.75 s before the spear
## comes into view a glint and an arrow flash at that edge (ThrowSigns).
##
## Make one with a Dictionary:
##   zone     Vector2(x0, x1): throws come while anyone stands between these x
##   throws   Array of throw specs, played in order and looped. Each is a
##            ThrownSpear spec ("kind", "style", "y", "from", "to", "y_to",
##            "arc", "speed", "stick", "back", "home", "enter") plus "wait":
##            seconds until the next throw. Several throws can share a
##            moment: give the first "wait": 0. A throw with a run-up
##            ("enter") is thrown that much earlier, so it still passes
##            `from` on the beat.
##   style    the style for throws that do not name one ("giant" or "ice")
##   lead     wind-up before each spear leaves the hand (default 1.0 s)
##   start    pause before the first throw once someone arrives (default 1.0)
##   armed    false: stay quiet until arm() is called (default true)
##   shadow   true: hazy giants wind up at the screen edge. Set false when a
##            giant is standing in view and animates its own throws (the
##            chief; Level 8's friendly giant), listening to `winding`.
##   loop     false: throw the table once and stop (default true)
##
## For example, a friendly giant ferrying the crew over a chasm every 4 s,
## standing in view and throwing for real (from a LevelDef's spawn()):
##   var t := GiantThrower.new({"zone": Vector2(2000, 2400), "shadow": false,
##       "throws": [{"kind": "ride", "y": 96, "from": 1960, "to": 2380,
##       "home": 1960, "wait": 4.0}]})
##   t.level = level
##   var giant := GiantFolk.new("gunnar", "wave")   # placed at its feet
##   giant.throw_with(t)
## The thrower needs `level` set before it enters the tree and a net id
## (Level gives one to anything returned from LevelDef.spawn; otherwise call
## level.register(thrower, "some id") before adding it). Each spear it throws
## is known as "<thrower id>/<n>" on every machine.

## On every machine, as each throw is announced (before the spear flies).
signal winding(spear: ThrownSpear)

var level: Level
var zone := Vector2(0, 320)
var throws: Array = []:
	set(table):
		throws = table
		_run_ups.clear()
var style := "giant"
var lead := 1.0
var start := 1.0
var armed := true
var shadow := true
var loop := true
## Throws announced so far (host); the next one in the table.
var _n := 0
var _i := 0
var _next := 0.0
var _idle := 0.0
var _done := false
## Each throw's run-up in seconds, worked out once: index -> seconds.
var _run_ups := {}


func _init(opts := {}) -> void:
	zone = opts.get("zone", zone)
	throws = opts.get("throws", [])
	style = str(opts.get("style", style))
	lead = float(opts.get("lead", lead))
	start = float(opts.get("start", start))
	armed = bool(opts.get("armed", armed))
	shadow = bool(opts.get("shadow", shadow))
	loop = bool(opts.get("loop", loop))
	_next = start


func _ready() -> void:
	ThrownSpear.ensure_sounds()
	prewarm(throws)


## Bakes the art for a throw table ahead of time (call it for any table
## handed over later, as the chief does between waves).
func prewarm(table: Array) -> void:
	for spec: Dictionary in table:
		var s := spec.duplicate()
		if not s.has("style"):
			s["style"] = style
		ThrownSpear.prewarm_spec(s)


## Wakes the throwers up (on the moot range: once the horn has blown).
func arm() -> void:
	armed = true


func disarm() -> void:
	armed = false


## Host: the table has been thrown once through (and it does not loop).
func finished() -> bool:
	return _done


## Host: start the table over from its first throw.
func restart(delay := -1.0) -> void:
	_i = 0
	_done = false
	_next = start if delay < 0.0 else delay


func _physics_process(delta: float) -> void:
	if level == null or not Net.is_host() or not level.active or not armed or _done or throws.is_empty():
		return
	if not crew_in_zone():
		_idle += delta
		if _idle > 1.5:
			_next = maxf(_next, start)
		return
	_idle = 0.0
	_next -= delta
	while not _done and _next <= _run_up(_i):
		var spec: Dictionary = throws[_i]
		# (Never so late that a run-up would cut its own wind-up short.)
		throw_spec(spec, maxf(_next, _run_up(_i)))
		_next += float(spec.get("wait", 2.0))
		_i += 1
		if _i >= throws.size():
			_i = 0
			_done = not loop


## True while any lumberjack in the run stands in the zone.
func crew_in_zone() -> bool:
	for node in level.lumberjacks():
		var p := node as Lumberjack
		if p and not p.bubbled and p.global_position.x >= zone.x and p.global_position.x <= zone.y:
			return true
	return false


## Seconds of run-up throw `i` has (see ThrownSpear "enter").
func _run_up(i: int) -> float:
	if not _run_ups.has(i):
		_run_ups[i] = ThrownSpear.run_up_of(throws[i])
	return _run_ups[i]


## Host: throws one spear now. It passes `from` (its t0) `lead` + `later`
## seconds from now; a run-up leaves the hand that much before.
func throw_spec(spec: Dictionary, later := 0.0) -> void:
	if not Net.is_host():
		return
	var s := spec.duplicate()
	s.erase("wait")
	if not s.has("style"):
		s["style"] = style
	s["t0"] = level.clock + lead + later
	s["lead"] = lead
	s["shadow"] = shadow
	level.broadcast(self, "_throw", [_n, s])
	_n += 1


func _throw(number: int, spec: Dictionary) -> void:
	var spear := ThrownSpear.spawn(level, spec, "%s/%d" % [str(level.id_of(self)), number])
	winding.emit(spear)
