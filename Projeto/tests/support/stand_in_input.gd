# A PlayerInput a test drives by hand: it never reads the keyboard, the mouse or the gamepad.
extends PlayerInput

## What a press frame holds before the first press.
const NO_PRESS: int = -1

var run_direction: float = 0.0
var hold_jump: bool = false
## Whether Crucifix is held.
var crucifix_held: bool = false:
	set(value):
		if value and not crucifix_held:
			_crucifix_press_frame = Engine.get_physics_frames()
		crucifix_held = value

## The physics frame of the last press of Jump.
var _jump_press_frame: int = NO_PRESS
## The physics frame of the last press of Crucifix.
var _crucifix_press_frame: int = NO_PRESS
## The physics frames of the last presses of Previous Power and Next Power.
var _previous_press_frame: int = NO_PRESS
var _next_press_frame: int = NO_PRESS


## Jump counts as just pressed for the whole of the current physics frame, as on the keyboard.
func press_jump() -> void:
	_jump_press_frame = Engine.get_physics_frames()


## Next Power with step 1, Previous Power with -1, just pressed for the current physics frame.
func press_power(step: int) -> void:
	if step > 0:
		_next_press_frame = Engine.get_physics_frames()
	else:
		_previous_press_frame = Engine.get_physics_frames()


func get_run_direction() -> float:
	return run_direction


func is_jump_just_pressed() -> bool:
	return Engine.get_physics_frames() == _jump_press_frame


func is_jump_held() -> bool:
	return hold_jump


func is_crucifix_just_pressed() -> bool:
	return Engine.get_physics_frames() == _crucifix_press_frame


func is_crucifix_held() -> bool:
	return crucifix_held


func is_power_previous_just_pressed() -> bool:
	return Engine.get_physics_frames() == _previous_press_frame


func is_power_next_just_pressed() -> bool:
	return Engine.get_physics_frames() == _next_press_frame
