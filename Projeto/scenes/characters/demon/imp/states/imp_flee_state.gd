class_name ImpFleeState
extends ImpReturnState

## FLEE: a neighbour's bag robbed, the imp runs back to its post at Flee Speed, then counts as if nothing happened.


func _speed() -> float:
	return _imp.stats.flee_speed
