class_name ImpCharmedState
extends ImpState

## CHARMED: the imp stares, still, at the man who charmed it, its bag out to be taken from any side; then counts.


func exit() -> void:
	_imp.end_charm()


func physics_update(_delta: float) -> void:
	if not _imp.stay_charmed():
		_imp.change_state(Imp.State.COUNT)
