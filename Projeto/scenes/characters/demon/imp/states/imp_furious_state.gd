class_name ImpFuriousState
extends ImpChaseState

## FURIOUS: just robbed, the imp hounds the man for Fury Time, money or not, faster and further; then it calms to CHASE.


func _ends() -> bool:
	if _imp.is_furious():
		return false
	_imp.change_state(Imp.State.CHASE if _imp.man_has_money() else Imp.State.RETURN)
	return true


func _speed() -> float:
	return _imp.stats.fury_chase_speed


func _give_up_frames() -> int:
	return _imp.stats.get_fury_give_up_frames()
