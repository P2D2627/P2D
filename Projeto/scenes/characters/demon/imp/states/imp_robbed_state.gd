class_name ImpRobbedState
extends ImpState

## ROBBED: its bag gone, the imp squeals for Robbed Time, then turns to the thief: furious, or chasing him while he has money.

var _frames_left: int = 0


func enter() -> void:
	_frames_left = _imp.stats.get_robbed_frames()


func physics_update(_delta: float) -> void:
	_imp.velocity.x = 0.0
	_frames_left -= 1
	if _frames_left > 0:
		return
	_imp.face_the_thief()
	if _imp.is_furious():
		_imp.change_state(Imp.State.FURIOUS)
	elif _imp.man_has_money():
		_imp.change_state(Imp.State.CHASE)
	else:
		_imp.change_state(Imp.State.GUARD)
