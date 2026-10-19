class_name SquallDrip
extends Node2D
## Icicles letting go of an overhang, one after another, while anyone is
## near: the lesson before the fight. Strike one in the air for a boost, or
## step out from under it. Run by the host; the ice itself is the Squall's
## (SquallIce, through OldSquall), so it falls the same on every screen.
##
## Origin: where the icicles form. `lanes`: x offsets they cycle through.

const EAR := 170.0

var level: Level
var squall: OldSquall
var lanes: Array = [0.0]
var every := 1.5
var hang := 1.1
var _next := 1.0
var _lane := 0


func _init(lane_xs: Array = [0.0], interval := 1.5) -> void:
	lanes = lane_xs
	every = interval


func _physics_process(_delta: float) -> void:
	if level == null or squall == null or not level.active or not Net.is_host():
		return
	if level.clock < _next or squall.stage == OldSquall.Stage.FINALE or squall.stage == OldSquall.Stage.DONE:
		return
	if not level.anyone_near(global_position.x, EAR):
		return
	var crew := clampi(Net.players().size(), 1, 4)
	_next = level.clock + every / sqrt(float(crew))
	var x: float = global_position.x + float(lanes[_lane % lanes.size()])
	_lane += 1
	squall.drip(Vector2(x, global_position.y), hang)
