class_name GluttonPourState
extends GluttonState

## POUR: for Pour Time a stream runs from the glutton's mouth down to the floor below it
## (VomitPour), taking SP from the man in it, and then it walks on. Leaving it any other way, as
## when the glutton leaves the tree, stops its mouth, and the stream falls on by itself.

## Physics frames left of the stream.
var _frames_left: int = 0


func enter() -> void:
	_glutton.start_pour()
	_frames_left = _glutton.stats.get_pour_frames()


func exit() -> void:
	_glutton.stop_pour()


func physics_update(_delta: float) -> void:
	_glutton.velocity.x = 0.0
	if _frames_left > 0:
		_frames_left -= 1
		return
	_glutton.walk_on()
