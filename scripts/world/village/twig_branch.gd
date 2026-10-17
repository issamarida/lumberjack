class_name TwigBranch
extends Dropper
## A strand of a storm-battered willow over the mill pond, with a snapped
## twig dangling from its tip: a stepping stone for chop-boost chains. The
## twigs are harmless and come back half a second after they are chopped.
##
## Every GUST seconds the wind gets into that willow and shakes all its
## twigs loose at once; they drop into the pond and fresh ones swing back.
## The gusts are on the shared level clock, so the rhythm is the same on
## every screen and easy to learn: right after a gust you have the whole
## stretch to cross. Neighbouring willows gust at different moments.
##
## A Dropper, so there is always one twig per lumberjack in the run. It only
## drops while someone is at the pond (the square cannot hear it).

const GUST := 12.0
const EVERY := 0.45
const EAR := 420.0

## Seconds into the gust cycle this willow starts (staggers the pond).
var phase := 0.0


func _init(gust_phase := 0.0) -> void:
	super._init(8, "twig", {"lanes": [0.0], "every": EVERY, "harm": false})
	phase = gust_phase
	_opts["max"] = 46.0


## Seconds until this willow's next gust.
static func until_gust(clock: float, at_phase: float) -> float:
	return GUST - fmod(clock + GUST - at_phase, GUST)


func _physics_process(delta: float) -> void:
	if level == null or not level.anyone_near(global_position.x, EAR):
		return
	# A twig hangs on until the next gust shakes it down.
	_opts["hang"] = maxf(0.25, until_gust(level.clock, phase))
	super._physics_process(delta)
