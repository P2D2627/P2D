class_name ImpRobbedState
extends ImpState

## ROBBED: its bag gone, the imp squeals for Robbed Time, then turns to the thief and chases him while he has money.

var _frames_left: int = 0


func enter() -> void:
	_frames_left = _imp.stats.get_robbed_frames()


func physics_update(_delta: float) -> void:
	_imp.velocity.x = 0.0
	_frames_left -= 1
	if _frames_left <= 0:
		_imp.face_the_thief()
		_imp.change_state(Imp.State.CHASE if _imp.man_has_money() else Imp.State.GUARD)
