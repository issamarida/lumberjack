class_name StarDropper
extends Dropper
## Shooting stars over a gap, for the chop-boost: a Dropper of "star"
## Fallers that drift down slowly and almost straight, so a lumberjack can
## read where one will be and meet it in the air. Like every Dropper it
## never runs out: one star per lumberjack in the run, each replaced within
## `every` seconds. They never hurt anyone.


func _init(w := 60, opts := {}) -> void:
	super(w, "star", opts)
	_opts["flutter"] = float(opts.get("flutter", 4.0))
	_opts["hang"] = float(opts.get("hang", 0.35))
	_opts["gravity"] = float(opts.get("gravity", 110.0))
	_opts["max"] = float(opts.get("max", 54.0))
	_opts["harm"] = false
