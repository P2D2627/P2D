class_name DemonJumpState
extends DemonState

## JUMP: with Jump Height, from take-off at a step in its way.

## How much higher than where it took off, in px, the demon has to land to have got up the step.
const LANDED_HIGHER: float = 1.0

## The demon's speed across, + to the right, kept up through the jump.
var _speed_x: float = 0.0
## The y of the floor it took off from.
var _take_off_y: float = 0.0
## The state it jumped in.
var _for_state: Demon.State = Demon.State.CHASE


## Sets up the jump, right before the demon changes to JUMP: speed_x across, + to the right.
func aim(speed_x: float, take_off_y: float, for_state: Demon.State) -> void:
	_speed_x = speed_x
	_take_off_y = take_off_y
	_for_state = for_state


## The demon's physics_update runs only on the frames after the one it took off on.
func physics_update(_delta: float) -> void:
	if not _demon.is_on_floor():
		_demon.velocity.x = _speed_x
		return
	_demon.land_off_its_floor(_for_state,
			_take_off_y - _demon.global_position.y >= LANDED_HIGHER)


func get_gravity() -> Vector2:
	return Vector2.DOWN * _demon.stats.get_jump_gravity()
