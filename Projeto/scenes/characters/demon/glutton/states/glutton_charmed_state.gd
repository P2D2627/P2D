class_name GluttonCharmedState
extends GluttonState


func exit() -> void:
	_glutton.end_charm()


func physics_update(_delta: float) -> void:
	if not _glutton.stay_charmed():
		_glutton.walk_on()
