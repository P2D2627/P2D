class_name GluttonWarningState
extends GluttonState

## WARNING: for Warning Time the glutton stands, turned to the man, showing what is coming, and then
## vomits whichever was drawn: the spit (SPIT) or the pour (POUR). The crucifix cuts it short.

## Physics frames left of the warning.
var _frames_left: int = 0


func enter() -> void:
	_frames_left = _glutton.stats.get_warning_frames()
	_glutton.face_the_man()


func physics_update(_delta: float) -> void:
	_glutton.velocity.x = 0.0
	if _frames_left > 0:
		_frames_left -= 1
		return
	if _glutton.get_coming_vomit() == Glutton.Vomit.POUR:
		_glutton.change_state(Glutton.State.POUR)
	else:
		_glutton.change_state(Glutton.State.SPIT)
