class_name SquallStrike
extends StrikeSpot
## A scorch mark on the crag where the Old Squall's lightning keeps landing:
## Level 2's StrikeSpot (a second of sparks crackling up out of the mark,
## then the bolt; anyone in the column takes a hit), lighting up the whole
## fight instead of a forest when it lands. The squall arms them (one per
## lumberjack in reach, never aimed at anyone, only ever on these marks).

var squall: OldSquall


func _fire() -> void:
	super()
	if squall:
		squall.lightning(global_position.x, _near_me())


## Calls off a strike that is armed but has not landed (a round starting over).
func disarm() -> void:
	strike_at = -INF
	_fired = true
