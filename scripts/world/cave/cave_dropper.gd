class_name CaveDropper
extends Dropper
## Stalactites cracking off the ceiling over a gap, so a chop-boost can
## always be made in the dark. Same rules as any Dropper (one in the air per
## lumberjack, each replaced within `every` seconds, run by the host); the
## extra opts tune the fall: "hang" (warning seconds), "max" (top speed),
## "gravity". It only works while someone is near, so the cave is quiet
## elsewhere.

const NEAR := 260.0


func _init(w := 60, opts := {}) -> void:
	super(w, "stalactite", opts)
	for key: String in ["hang", "max", "gravity"]:
		if opts.has(key):
			_opts[key] = float(opts[key])


func _physics_process(delta: float) -> void:
	if level and level.anyone_near(position.x + width / 2.0, NEAR):
		super(delta)
