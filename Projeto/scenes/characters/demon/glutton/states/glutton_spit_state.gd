class_name GluttonSpitState
extends GluttonState

## SPIT: as it starts, the spit leaves the glutton's mouth in an arc onto the man's feet, or onto
## where they were when it last saw him (VomitSpit); then the glutton stands for Recover Time and
## walks on.

## Physics frames left before it walks on.
var _frames_left: int = 0


func enter() -> void:
	_glutton.spit()
	_frames_left = _glutton.stats.get_recover_frames()


func physics_update(_delta: float) -> void:
	_glutton.velocity.x = 0.0
	if _frames_left > 0:
		_frames_left -= 1
		return
	_glutton.walk_on()
