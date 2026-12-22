class_name DemonChaseState
extends DemonState

## CHASE: the demon goes after the man at its Chase Speed, along its own floor, facing him.


## Leaving the chase ends a bite under way, and the backing off after it.
func exit() -> void:
	_demon.end_bite()


func physics_update(delta: float) -> void:
	if not _demon.keeps_after_target():
		return
	var gap: float = _demon.get_gap_to_target()
	var may_leap: bool = _demon.may_leap_at_the_man()
	if may_leap and _warns(_demon.attack_to_start(gap, delta), gap):
		return
	if _demon.goes_by_trail(delta):
		return
	if _demon.is_man_out_of_reach():
		_demon.turn_to(gap)
		if not _demon.follows_off_its_floor(gap, delta):
			_demon.velocity.x = 0.0
			_demon.change_state(Demon.State.OUT_OF_REACH)
		return
	if _demon.should_back_off_after_bite():
		_demon.back_off_or_chase(delta)
		return
	_demon.turn_to(gap)
	if not may_leap and _warns(_demon.attack_to_start(gap, delta), gap):
		return
	_demon.go_after_or_pace(gap, delta)


## Warns of attack, if any, turned to the man gap px away.
func _warns(attack: DemonAttack, gap: float) -> bool:
	if attack == null:
		return false
	_demon.turn_to(gap)
	_demon.warn_of(attack)
	if attack.keeps_chasing:
		return false
	_demon.velocity.x = 0.0
	return true
