class_name GluttonStunnedState
extends GluttonState

## STUNNED: the crucifix reached the glutton. It stands still where it is, the crucifix never pushing
## it, for as long as the crucifix reaches it and for Stun Time after, and then walks its patrol
## again. On each physics frame the crucifix reaches it, refresh() starts Stun Time over. Only its
## own physics frames count, so the pause never shortens it.

## Physics frames left before it walks again.
var _frames_left: int = 0


func enter() -> void:
	refresh()


## The crucifix reached it again: Stun Time starts over.
func refresh() -> void:
	_frames_left = _glutton.stats.get_stun_frames()


func physics_update(_delta: float) -> void:
	_glutton.velocity.x = 0.0
	if _frames_left > 0:
		_frames_left -= 1
		return
	_glutton.walk_on()
