class_name ImpReturnState
extends ImpState

## RETURN: the imp walks back to its post at Return Speed, then faces its post's side and counts.


func physics_update(delta: float) -> void:
	if _imp.walk_toward(_imp.get_post_x(), _imp.stats.return_speed, delta):
		_imp.turn_to(_imp.post_facing())
		_imp.change_state(Imp.State.COUNT)
