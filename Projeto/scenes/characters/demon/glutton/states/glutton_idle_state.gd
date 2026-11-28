class_name GluttonIdleState
extends GluttonState

## IDLE: the glutton stands, for a pause drawn between Patrol Pause Min and Max, and then walks its
## patrol again (PATROL); with no Patrol Width it stands on. Its wait to vomit runs down meanwhile,
## and at its end it warns of the vomit (WARNING) if it sees the man.

## Physics frames left of the pause.
var _frames_left: int = 0


func enter() -> void:
	_frames_left = _glutton.stats.get_patrol_pause_frames(_glutton.random_share())


func physics_update(_delta: float) -> void:
	_glutton.velocity.x = 0.0
	if _glutton.vomits_when_due(true):
		return
	if _frames_left > 0:
		_frames_left -= 1
		return
	if _glutton.stats.patrol_width > 0.0:
		_glutton.change_state(Glutton.State.PATROL)
