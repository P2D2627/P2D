class_name ImpCountState
extends ImpState

## COUNT: the imp counts its bag, its back to one side, for a count drawn between Count Time Min and Max.

## Physics frames left of the count.
var _frames_left: int = 0


func enter() -> void:
	_frames_left = _imp.stats.get_count_frames(_imp.random_share())


func physics_update(_delta: float) -> void:
	_imp.velocity.x = 0.0
	if _imp.sees_the_man():
		_imp.change_state(Imp.State.GUARD)
		return
	_frames_left -= 1
	if _frames_left <= 0:
		_imp.change_state(Imp.State.LOOK)
