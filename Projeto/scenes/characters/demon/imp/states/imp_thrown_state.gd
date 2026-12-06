class_name ImpThrownState
extends ImpState

## THROWN: from the crucifix's touch until the imp lands, thrown as a common dog, then it lies stunned.

## True once the throw has started, on the first physics frame in THROWN.
var _started: bool = false
## 1 when it is thrown off to the right, -1 to the left.
var _direction: float = 0.0
## How far it goes, against a common dog's throw: further for its lighter Weight.
var _share: float = 1.0


## Sets up the throw, right before the imp changes to THROWN.
func aim(direction: float, share: float) -> void:
	_direction = direction
	_share = share


func enter() -> void:
	_started = false


func physics_update(_delta: float) -> void:
	if not _started:
		var fall: float = maxf(_imp.velocity.y, 0.0)
		_imp.velocity = Imp.DOG_STATS.get_throw_velocity() * Vector2(_direction * _share, 1.0)
		if not _imp.is_on_floor():
			_imp.velocity.y = fall
		_started = true
	elif _imp.is_on_floor():
		_imp.velocity.x = 0.0
		_imp.change_state(Imp.State.STUNNED)


func get_gravity() -> Vector2:
	return Vector2.DOWN * Imp.DOG_STATS.get_throw_gravity()
