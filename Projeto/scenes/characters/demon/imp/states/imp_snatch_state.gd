class_name ImpSnatchState
extends ImpState

## SNATCH: a coin just snatched, the imp stops for Snatch Time, then hounds on while furious, chases on, or goes back to its post.

var _frames_left: int = 0


func enter() -> void:
	_frames_left = _imp.stats.get_fury_snatch_frames() if _imp.is_furious() else _imp.stats.get_snatch_frames()


func physics_update(_delta: float) -> void:
	_imp.velocity.x = 0.0
	_frames_left -= 1
	if _frames_left > 0:
		return
	if _imp.is_furious():
		_imp.change_state(Imp.State.FURIOUS)
	elif _imp.man_has_money() and _imp.sees_the_man_within_leash():
		_imp.change_state(Imp.State.CHASE)
	else:
		_imp.change_state(Imp.State.RETURN)
