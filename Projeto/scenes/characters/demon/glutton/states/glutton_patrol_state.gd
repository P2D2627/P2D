class_name GluttonPatrolState
extends GluttonState

## PATROL: the glutton walks at Patrol Speed, facing the way it walks, to the end of Patrol Width
## around where the level put it, and there pauses, standing in IDLE, and turns back; the end of its
## floor and a wall of the world turn it back sooner. It never jumps: in the air it only falls. Its
## wait to vomit runs down meanwhile, and at its end it warns of the vomit (WARNING) if it sees the
## man.

## 1 for right and -1 for left: the way it walks its patrol next. At first, the way it faces where
## the level put it.
var _direction: float = 1.0


func _init(glutton: Glutton) -> void:
	super(glutton)
	_direction = glutton.post_facing()


func enter() -> void:
	_glutton.turn_to(_direction)


func physics_update(delta: float) -> void:
	_glutton.velocity.x = 0.0
	if _glutton.vomits_when_due(false) or not _glutton.is_on_floor():
		return
	var gap: float = _glutton.get_post().x + _direction * _glutton.stats.patrol_width / 2.0 \
			- _glutton.global_position.x
	if absf(gap) <= Glutton.PATROL_END_REACH or signf(gap) != _direction \
			or _glutton.is_edge_ahead(_direction) or _glutton.is_against_a_wall(_direction):
		_direction = -_direction
		_glutton.change_state(Glutton.State.IDLE)
		return
	_glutton.turn_to(_direction)
	_glutton.velocity.x = _direction * minf(_glutton.stats.patrol_speed, absf(gap) / delta)
