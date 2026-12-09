class_name PlayerInput
extends Node

## What the player is told to do on each physics frame: where to run.


## -1 to run left, 1 to run right, 0 to stand.
func get_run_direction() -> float:
	return signf(Input.get_axis(&"move_left", &"move_right"))


## How hard the run is pushed, from -1 to 1: ±1 on the keyboard, any share in between on a stick.
func get_run_strength() -> float:
	return Input.get_axis(&"move_left", &"move_right")


## -1 to go up, 1 to go down, 0 for neither.
func get_vertical_direction() -> float:
	return signf(Input.get_axis(&"move_up", &"move_down"))


## True on the physics frame Jump is pressed.
func is_jump_just_pressed() -> bool:
	return Input.is_action_just_pressed(&"jump")


## True while Jump is held.
func is_jump_held() -> bool:
	return Input.is_action_pressed(&"jump")


## True on the physics frame Crucifix is pressed: only a press raises the crucifix.
func is_crucifix_just_pressed() -> bool:
	return Input.is_action_just_pressed(&"crucifix")


## True while Crucifix is held: the crucifix stays up only while it is.
func is_crucifix_held() -> bool:
	return Input.is_action_pressed(&"crucifix")


## True on the physics frame Previous Power is pressed: the upgrades' power before the active one.
func is_power_previous_just_pressed() -> bool:
	return Input.is_action_just_pressed(&"power_previous")


## True on the physics frame Next Power is pressed: the upgrades' power after the active one.
func is_power_next_just_pressed() -> bool:
	return Input.is_action_just_pressed(&"power_next")
