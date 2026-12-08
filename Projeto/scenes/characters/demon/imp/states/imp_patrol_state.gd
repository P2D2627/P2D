class_name ImpPatrolState
extends ImpState

## PATROL: as a dog's, the imp walks at Patrol Speed to the end of its patrol it faces, its bag out, then counts there.
## Walking, a tempted imp may go after a neighbour's back it sees, even a walking one.

## Drawn once a walk, by Rob Chance: whether a neighbour's back tempts it this time.
var _tempted: bool = false


func enter() -> void:
	_tempted = _imp.random_share() < _imp.stats.rob_chance


func physics_update(delta: float) -> void:
	if _imp.sees_the_man():
		_imp.velocity.x = 0.0
		_imp.change_state(Imp.State.GUARD)
		return
	if _tempted and _imp.sneak_at_a_back_it_sees():
		return
	var direction: float = _imp.get_facing()
	var end_x: float = _imp.get_post_x() + direction * _imp.stats.patrol_width / 2.0
	if signf(end_x - _imp.global_position.x) != direction \
			or _imp.walk_toward(end_x, _imp.stats.patrol_speed, delta):
		_imp.velocity.x = 0.0
		_imp.change_state(Imp.State.COUNT)
