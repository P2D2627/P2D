class_name ImpSneakState
extends ImpState

## SNEAK: the imp tiptoes to its neighbour's back at Sneak Speed, robs it, and flees.
## Should the neighbour turn round on it, or the man show up ahead, it freezes and feigns.


func physics_update(delta: float) -> void:
	var mark: Imp = _imp.get_rival()
	if not is_instance_valid(mark) or not mark.can_be_robbed():
		_imp.change_state(Imp.State.RETURN)
		return
	if _imp.sees_the_man() or _imp.is_faced_by(mark):
		_imp.change_state(Imp.State.FEIGN)
		return
	var back_x: float = _imp.back_x_of(mark)
	if not _imp.walk_toward(back_x, _imp.stats.sneak_speed, delta):
		return
	if absf(back_x - _imp.global_position.x) <= Imp.ARRIVE_REACH:
		_imp.rob(mark)
		_imp.change_state(Imp.State.FLEE)
	else:
		_imp.change_state(Imp.State.RETURN)
