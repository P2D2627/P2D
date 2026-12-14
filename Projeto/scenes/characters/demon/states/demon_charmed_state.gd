class_name DemonCharmedState
extends DemonState


func enter() -> void:
	_demon.hold_back_bite(true)


func exit() -> void:
	_demon.end_charm()
	_demon.hold_back_bite(false)


func physics_update(delta: float) -> void:
	if _demon.stay_charmed():
		return
	if _demon.has_target():
		_demon.back_off_or_chase(delta)
	else:
		_demon.stand_or_return()
