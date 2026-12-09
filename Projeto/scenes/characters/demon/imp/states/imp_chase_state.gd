class_name ImpChaseState
extends ImpState

## CHASE: the robbed imp runs after the man while he has money, within its Leash; its hand snatches on touch.

## Physics frames left before it gives up on a man it no longer sees within its Leash.
var _frames_left: int = 0
## Where it last saw him within its Leash: where it runs.
var _target_x: float = 0.0


func enter() -> void:
	_frames_left = _give_up_frames()
	_target_x = _imp.get_robber_x()


func physics_update(delta: float) -> void:
	if _ends():
		return
	if _imp.sees_the_man_within_leash():
		_frames_left = _give_up_frames()
		_target_x = _imp.get_man_x()
	else:
		_frames_left -= 1
		if _frames_left <= 0:
			_imp.change_state(Imp.State.RETURN)
			return
	_imp.walk_toward(_target_x, _speed(), delta)


## True once it changed state: a man with no money is not worth the run.
func _ends() -> bool:
	if _imp.man_has_money():
		return false
	_imp.change_state(Imp.State.RETURN)
	return true


func _speed() -> float:
	return _imp.stats.chase_speed


func _give_up_frames() -> int:
	return _imp.stats.get_give_up_frames()
