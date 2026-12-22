class_name DemonGrabState
extends DemonState

## GRAB: while the demon's hit holds the man (ADR 0028).


func physics_update(_delta: float) -> void:
	_demon.velocity.x = 0.0
	if not _demon.has_target():
		_demon.stand_or_return()
	elif not _demon.is_on_floor() and _demon.is_target_in_the_air():
		_demon.velocity.y = _demon.get_target_velocity().y
