class_name ImpLookState
extends ImpState

## LOOK: for Look Time the imp shows it is about to turn round, then turns and walks its patrol, or counts again.
## Glancing ahead, a tempted imp goes after a neighbour's bag it sees; turned round, a robbed one finds out.

var _frames_left: int = 0
## Drawn once a look, by Rob Chance: whether a neighbour's back tempts it this time.
var _tempted: bool = false


func enter() -> void:
	_frames_left = _imp.stats.get_look_frames()
	_tempted = _imp.random_share() < _imp.stats.rob_chance


func physics_update(_delta: float) -> void:
	_imp.velocity.x = 0.0
	if _imp.sees_the_man():
		_imp.change_state(Imp.State.GUARD)
		return
	if _tempted and _imp.sneak_at_a_back_it_sees():
		return
	_frames_left -= 1
	if _frames_left <= 0:
		_imp.turn_round()
		if not _imp.go_after_its_thief():
			_imp.change_state(Imp.State.PATROL if _imp.stats.patrol_width > 0.0 else Imp.State.COUNT)
