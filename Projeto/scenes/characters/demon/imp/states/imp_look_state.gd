class_name ImpLookState
extends ImpState

## LOOK: for Look Time the imp shows it is about to turn round, then turns and counts again.

var _frames_left: int = 0


func enter() -> void:
	_frames_left = _imp.stats.get_look_frames()


func physics_update(_delta: float) -> void:
	_imp.velocity.x = 0.0
	if _imp.sees_the_man():
		_imp.change_state(Imp.State.GUARD)
		return
	_frames_left -= 1
	if _frames_left <= 0:
		_imp.turn_round()
		_imp.change_state(Imp.State.COUNT)
