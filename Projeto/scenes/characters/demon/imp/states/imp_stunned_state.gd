class_name ImpStunnedState
extends ImpState

## STUNNED: landed from the crucifix's throw, the imp lies still for Stunned Time, then counts with its back to the man.

var _frames_left: int = 0


func enter() -> void:
	_frames_left = _imp.stats.get_stunned_frames()


func physics_update(_delta: float) -> void:
	_imp.velocity.x = 0.0
	_frames_left -= 1
	if _frames_left <= 0:
		_imp.turn_back_on_the_crucifix()
		_imp.change_state(Imp.State.COUNT)
