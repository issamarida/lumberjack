class_name CoconutDropper
extends Dropper
## Coconuts for a chop chain, hanging under a CoconutPalm's crown. Same rules
## as any Dropper (one in the air per lumberjack in the run, each replaced
## within `every` seconds, decided by the host and seen the same by
## everyone), tuned for chains: each coconut wiggles on its stalk for a long
## `hang` before it drops (the palm shivers just before), so it is nearly
## always sitting right where the chain needs it, and nothing comes down
## unless a lumberjack is near.
##
## Its origin is the hanging spot itself; lanes are small offsets around it,
## so a crew's coconuts cluster under the crown instead of stacking.
##
## opts: "every" (s, default 0.35), "hang" (s, default 4.0), "lanes"
## (default [0, -5, 5, -2]), "start" (s).

const NEAR := 240.0


func _init(opts := {}) -> void:
	var o := opts.duplicate()
	o["every"] = float(opts.get("every", 0.35))
	o["lanes"] = opts.get("lanes", [0.0, -5.0, 5.0, -2.0])
	super(1, "coconut", o)
	_opts["hang"] = float(opts.get("hang", 4.0))


func _physics_process(delta: float) -> void:
	if level and level.anyone_near(position.x, NEAR):
		super(delta)
