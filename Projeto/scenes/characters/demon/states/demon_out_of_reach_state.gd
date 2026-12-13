class_name DemonOutOfReachState
extends DemonState

## OUT_OF_REACH: while the man stands out of the demon's reach (ADR 0033).

## The x the demon paces around: where it stopped, or where it stopped going after him.
var _anchor_x: float = 0.0
## True while it runs after the man to where it last saw him, or Out Of Reach Stand Off px aside.
var _follows: bool = false
var _settled_spot_x: float = 0.0
## 1 for right and -1 for left: the way it paces next, drawn as it stops.
var _direction: float = 1.0
## Physics frames it still pauses where it stopped or at the end it reached, turned to the man.
var _pause_frames_left: int = 0
## True through the first pause, which ends with a bark as it sets off.
var _barks_as_it_sets_off: bool = false


func enter() -> void:
	_anchor_x = _demon.global_position.x
	_settled_spot_x = _anchor_x
	_follows = false
	_pause_frames_left = 0
	_barks_as_it_sets_off = false
	if _demon.stats.out_of_reach_pace_width > 0.0:
		_direction = 1.0 if _demon.random_share() < 0.5 else -1.0
		_pause_frames_left = _demon.stats.get_out_of_reach_pause_frames(_demon.random_share())
		_barks_as_it_sets_off = true


func physics_update(delta: float) -> void:
	_demon.velocity.x = 0.0
	if not _demon.keeps_after_target(true):
		return
	if _demon.may_leap_at_the_man():
		var gap: float = _demon.get_gap_to_target()
		var attack: DemonAttack = _demon.attack_to_start(gap, delta)
		if attack != null:
			_demon.turn_to(gap)
			_demon.warn_of(attack)
			return
	if _demon.has_trail_to_follow():
		_demon.change_state_and_act(Demon.State.CHASE, delta)
		return
	if _demon.get_target_height() <= _demon.stats.get_reach_height():
		_demon.change_state(Demon.State.CHASE)
		return
	if _demon.stats.out_of_reach_pace_width <= 0.0 or _pause_frames_left > 0:
		_pause_frames_left = maxi(_pause_frames_left - 1, 0)
		_demon.turn_to(_demon.get_gap_to_target())
		if _pause_frames_left == 0 and _barks_as_it_sets_off:
			_barks_as_it_sets_off = false
			_bark()
		return
	if not _demon.is_on_floor():
		return
	if _follows or (absf(_spot_x() - _settled_spot_x) \
			> _demon.stats.out_of_reach_pace_width / 2.0 and not _packmate_holds_its_spot()):
		_follow(delta)
	else:
		_pace(delta)


## Walks to the end of the stretch it paces to, and stops there.
func _pace(delta: float) -> void:
	var gap: float = _anchor_x + _direction * _demon.stats.out_of_reach_pace_width / 2.0 \
			- _demon.global_position.x
	if _demon.is_edge_ahead(_direction) or _demon.is_against_a_wall(_direction) \
			or _demon.is_packmate_in_the_way(_direction) \
			or absf(gap) <= Demon.POST_REACH or signf(gap) != _direction:
		_stop(-_direction)
		return
	_demon.turn_to(_direction)
	_demon.velocity.x = _direction * minf(_demon.stats.patrol_speed, absf(gap) / delta)


## Runs after the man as the chase does, to where it last saw him, or Out Of Reach Stand Off px
## aside, and stops there, or where a wall, the end of its floor or a packmate stops it.
func _follow(delta: float) -> void:
	_follows = true
	var spot_x: float = _spot_x()
	var gap: float = spot_x - _demon.global_position.x
	var direction: float = signf(gap)
	if absf(gap) > Demon.POST_REACH and not _demon.is_against_a_wall(direction) \
			and not _demon.is_packmate_in_the_way(direction):
		_demon.turn_to(direction)
		_demon.go_after(gap, delta)
		# No further in a frame than Pack Spacing from a packmate that way.
		_demon.velocity.x = direction * minf(absf(_demon.velocity.x),
				_demon.room_before_a_packmate(direction) / delta)
		if _demon.velocity.x != 0.0:
			return
	_demon.velocity.x = 0.0
	_follows = false
	_anchor_x = _demon.global_position.x
	_settled_spot_x = spot_x
	_stop(-direction if direction != 0.0 else _direction)


func _spot_x() -> float:
	var seen_x: float = _demon.get_last_seen_x()
	var side: float = signf(_demon.global_position.x - seen_x)
	return seen_x + (side if side != 0.0 else _direction) * _demon.stats.out_of_reach_stand_off


## True when, with Pack Spacing, another demon stands between it and the spot it runs to.
func _packmate_holds_its_spot() -> bool:
	var way: float = signf(_spot_x() - _demon.global_position.x)
	return way != 0.0 and _demon.is_packmate_in_the_way(way)


## Pauses where it stopped and barks, to set off the way given next, 1 for right and -1 for left.
func _stop(way_next: float) -> void:
	_bark()
	_direction = way_next
	_pause_frames_left = _demon.stats.get_out_of_reach_pause_frames(_demon.random_share())


## Barks turned to the man, hopping if a wall or the end of its floor stops it on his side.
func _bark() -> void:
	var to_the_man: float = signf(_demon.get_gap_to_target())
	_demon.turn_to(to_the_man)
	_demon.bark(to_the_man != 0.0
			and (_demon.is_edge_ahead(to_the_man) or _demon.is_against_a_wall(to_the_man)))
