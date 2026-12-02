class_name DemonReturnState
extends DemonState

## RETURN: with Return Speed, from giving up on the man until the demon is back at its post.

## True once a step of its way could not be undone on this way back.
var _way_blocked: bool = false


func enter() -> void:
	_way_blocked = false


func physics_update(delta: float) -> void:
	if _demon.chase_if_it_notices_the_man():
		return
	if not _demon.is_on_floor():
		_demon.velocity.x = 0.0
		return
	if not _way_blocked and not _demon.get_way_back().is_empty():
		if _demon.goes_back_a_step(delta):
			return
		_way_blocked = true
	var gap: float = _demon.get_post().x - _demon.global_position.x
	var direction: float = signf(gap)
	if absf(gap) <= Demon.POST_REACH or _demon.is_edge_ahead(direction) \
			or _demon.is_against_a_wall(direction) or _demon.is_packmate_in_the_way(direction):
		_demon.stop_returning_here()
		return
	_demon.turn_to(direction)
	_demon.velocity.x = direction * minf(_demon.stats.return_speed, absf(gap) / delta)
