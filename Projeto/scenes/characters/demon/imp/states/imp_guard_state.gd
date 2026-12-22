class_name ImpGuardState
extends ImpState

## GUARD: the imp saw the man and hides its bag, until Guard Linger after it lost sight of him.

var _frames_left: int = 0


func enter() -> void:
	_frames_left = _imp.stats.get_guard_frames()


func physics_update(_delta: float) -> void:
	_imp.velocity.x = 0.0
	if _imp.sees_the_man():
		_frames_left = _imp.stats.get_guard_frames()
		return
	_frames_left -= 1
	if _frames_left <= 0:
		_imp.change_state(Imp.State.COUNT)
