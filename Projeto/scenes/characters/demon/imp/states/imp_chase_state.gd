class_name ImpChaseState
extends ImpState

## CHASE: the robbed imp runs after the man while he has money, within its Leash; its hand snatches on touch.

## Physics frames left before it gives up on a man it no longer sees within its Leash.
var _frames_left: int = 0
## Where it last saw him within its Leash: where it runs.
var _target_x: float = 0.0


func enter() -> void:
	_frames_left = _imp.stats.get_give_up_frames()
	_target_x = _imp.global_position.x


func physics_update(delta: float) -> void:
	if not _imp.man_has_money():
		_imp.change_state(Imp.State.RETURN)
		return
	if _imp.sees_the_man_within_leash():
		_frames_left = _imp.stats.get_give_up_frames()
		_target_x = _imp.get_man_x()
	else:
		_frames_left -= 1
		if _frames_left <= 0:
			_imp.change_state(Imp.State.RETURN)
			return
	_imp.walk_toward(_target_x, _imp.stats.chase_speed, delta)
