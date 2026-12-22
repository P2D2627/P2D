class_name DemonIdleState
extends DemonState

## IDLE: the demon stands.

## Physics frames the demon still pauses, standing, before it walks across its patrol.
var _pause_frames_left: int = -1


func enter() -> void:
	_pause_frames_left = -1


func physics_update(_delta: float) -> void:
	_demon.velocity.x = 0.0
	if _demon.chase_if_it_notices_the_man() or _demon.stats.patrol_width <= 0.0:
		return
	if _pause_frames_left < 0:
		_pause_frames_left = _demon.stats.get_patrol_pause_frames(_demon.random_share())
	_pause_frames_left -= 1
	if _pause_frames_left > 0:
		return
	_demon.change_state(Demon.State.PATROL)
