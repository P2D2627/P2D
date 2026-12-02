class_name PlayerMovementStats
extends Resource

@export_group("Run")
## Top running speed, in px/s.
@export_range(0.0, 2000.0, 10.0, "suffix:px/s") var max_run_speed: float = 600.0
## Seconds to go from standing still to top speed.
@export_range(0.01, 1.0, 0.01, "suffix:s") var time_to_max_speed: float = 0.18
## Seconds to stop from top speed after letting go.
@export_range(0.01, 1.0, 0.01, "suffix:s") var time_to_stop: float = 0.15
## Share of the running acceleration and braking kept in the air: 1 is the same as on the floor.
@export_range(0.0, 1.0, 0.05) var air_control: float = 0.7

@export_group("Gravity")
## Downward acceleration while falling, in px/s².
@export_range(0.0, 20000.0, 10.0, "suffix:px/s²") var fall_gravity: float = 6600.0
## Top falling speed, in px/s.
@export_range(0.0, 5000.0, 10.0, "suffix:px/s") var max_fall_speed: float = 1400.0
## Top falling speed while a demon holds him in the air (GRABBED), in px/s: slow.
@export_range(10.0, 2000.0, 10.0, "suffix:px/s") var grabbed_fall_speed: float = 250.0

@export_group("Jump")
## Height of a full jump, from the floor to the top, in px.
@export_range(1.0, 1000.0, 1.0, "suffix:px") var jump_height: float = 240.0
## Seconds from leaving the floor to the top of a full jump.
@export_range(0.05, 1.0, 0.01, "suffix:s") var time_to_peak: float = 0.45
## Height of the lowest jump, from a quick tap on Jump, in px.
@export_range(1.0, 1000.0, 1.0, "suffix:px") var min_jump_height: float = 80.0
## Seconds after leaving the floor without jumping in which Jump still works as on the floor.
@export_range(0.0, 0.2, 0.01, "suffix:s") var coyote_time: float = 0.1
## Seconds a press of Jump is kept while the player cannot jump, so it still jumps on landing.
@export_range(0.0, 0.2, 0.01, "suffix:s") var jump_buffer_time: float = 0.1
## Most px the feet may be below the top of a ledge he falls into.
@export_range(0.0, 48.0, 1.0, "suffix:px") var ledge_assist_height: float = 16.0

@export_group("Wall")
## Top falling speed while sliding down a wall, in px/s.
@export_range(0.0, 2000.0, 10.0, "suffix:px/s") var wall_slide_speed: float = 350.0
## Seconds after a wall jump in which the run does nothing.
@export_range(0.0, 0.5, 0.01, "suffix:s") var wall_jump_lock_time: float = 0.2

@export_group("Knockback")
## Most seconds a hit's knockback takes the run and the jump away (ADR 0021).
@export_range(0.0, 1.0, 0.01, "suffix:s") var knockback_max_time: float = 0.4
## Speed across, in px/s, at which landing on a body the player can't stand on, such as a demon.
@export_range(1.0, 2000.0, 10.0, "suffix:px/s") var knock_off_speed: float = 720.0

@export_group("Wind")
## Share of the top speed taken off a run against the wind on the floor, per px/s of wind.
@export_range(0.0, 0.005, 0.0001, "suffix:/(px/s)") var ground_drag: float = 0.0008
## How much wind across the floor holds back, in px/s: on the floor a wind only pushes him.
@export_range(0.0, 3000.0, 10.0, "suffix:px/s") var ground_friction: float = 450.0
## His weight against a wind blowing up, in px/s: a wind stronger than it lifts him.
@export_range(0.0, 3000.0, 10.0, "suffix:px/s") var body_weight: float = 400.0
## The least share of the top speed a run against the wind on the floor keeps, however strong.
@export_range(0.0, 1.0, 0.05) var min_ground_share: float = 0.35
## Share of the floor's acceleration with which the wind takes him across in the air.
@export_range(0.0, 2.0, 0.05) var wind_grip: float = 0.7
## Acceleration, in px/s², with which a wind blowing up or down brings his speed up or down to.
@export_range(0.0, 30000.0, 100.0, "suffix:px/s²") var wind_lift_accel: float = 9000.0


## Upward speed when leaving the floor, in px/s.
func get_jump_velocity() -> float:
	return 2.0 * jump_height / _get_rounded_time_to_peak()


## Downward acceleration while going up, in px/s².
func get_rise_gravity() -> float:
	var time: float = _get_rounded_time_to_peak()
	return 2.0 * jump_height / (time * time)


## Downward acceleration while going up after letting go of Jump, in px/s².
func get_jump_cut_gravity() -> float:
	return get_rise_gravity() * jump_height / minf(min_jump_height, jump_height)


## coyote_time in whole physics frames, rounded to the nearest one.
func get_coyote_frames() -> int:
	return roundi(coyote_time * Engine.physics_ticks_per_second)


## jump_buffer_time in whole physics frames, rounded to the nearest one.
func get_jump_buffer_frames() -> int:
	return roundi(jump_buffer_time * Engine.physics_ticks_per_second)


## wall_jump_lock_time in whole physics frames, rounded to the nearest one.
func get_wall_jump_lock_frames() -> int:
	return roundi(wall_jump_lock_time * Engine.physics_ticks_per_second)


## knockback_max_time in whole physics frames, rounded to the nearest one.
func get_knockback_max_frames() -> int:
	return roundi(knockback_max_time * Engine.physics_ticks_per_second)


## The velocity, going right, of a knockback that throws the player height px up and lands him.
func get_knockback_velocity(distance: float, height: float) -> Vector2:
	assert(height > 0.0, "PlayerMovementStats: a knockback must throw the player up.")
	assert(fall_gravity > 0.0, "PlayerMovementStats: a knockback needs Fall Gravity above 0.")
	var rise_speed: float = sqrt(2.0 * fall_gravity * height)
	var frame_time: float = 1.0 / Engine.physics_ticks_per_second
	var time_in_air: float = 2.0 * rise_speed / fall_gravity + frame_time / 2.0
	return Vector2(distance / time_in_air, -(rise_speed - fall_gravity * frame_time / 2.0))


## time_to_peak rounded to the nearest whole physics frame, at least one.
func _get_rounded_time_to_peak() -> float:
	var ticks_per_second: int = Engine.physics_ticks_per_second
	var frames: int = maxi(1, roundi(time_to_peak * ticks_per_second))
	return float(frames) / ticks_per_second
