class_name DemonThrownState
extends DemonState

## THROWN: from the man breaking free or the crucifix's touch until the demon lands.

## True once the throw has started, on the first physics frame in THROWN.
var _started: bool = false
## 1 when the demon is thrown off to the right, -1 to the left.
var _direction: float = 0.0
## True when the crucifix threw the demon off: once it lands, it stays still for Repelled Time.
var _repelled_on_landing: bool = false
## How far it goes, against Throw Distance: less for a heavy dog the crucifix throws.
var _share: float = 1.0


## Sets up the throw, right before the demon changes to THROWN.
func aim(direction: float, repelled_on_landing: bool, share: float = 1.0) -> void:
	_direction = direction
	_repelled_on_landing = repelled_on_landing
	_share = share


func enter() -> void:
	_started = false


func physics_update(delta: float) -> void:
	if not _started:
		var fall: float = maxf(_demon.velocity.y, 0.0)
		_demon.velocity = _demon.stats.get_throw_velocity() * Vector2(_direction * _share, 1.0)
		if not _demon.is_on_floor():
			_demon.velocity.y = fall
		_started = true
	elif _demon.is_on_floor():
		_demon.velocity.x = 0.0
		if _repelled_on_landing:
			_demon.change_state(Demon.State.REPELLED)
		elif _demon.stats.get_stunned_frames() > 0:
			_demon.change_state(Demon.State.STUNNED)
		else:
			_demon.back_off_or_chase(delta)


func get_gravity() -> Vector2:
	return Vector2.DOWN * _demon.stats.get_throw_gravity()
