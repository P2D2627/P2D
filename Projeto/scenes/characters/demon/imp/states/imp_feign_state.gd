class_name ImpFeignState
extends ImpState

## FEIGN: caught sneaking, the imp freezes and looks away for Feign Time, as if it were nothing, then goes back to its post.

var _frames_left: int = 0


func enter() -> void:
	_frames_left = _imp.stats.get_feign_frames()
	_imp.look_away_from_its_rival()


func physics_update(_delta: float) -> void:
	_imp.velocity.x = 0.0
	_frames_left -= 1
	if _frames_left <= 0:
		_imp.change_state(Imp.State.RETURN)
