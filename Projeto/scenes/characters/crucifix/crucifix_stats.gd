class_name CrucifixStats
extends Resource


@export_group("Movement")
## Share of the running speed kept while the crucifix is up.
@export_range(0.05, 1.0, 0.05) var speed_multiplier: float = 0.25:
	set(value):
		speed_multiplier = value
		emit_changed()

@export_group("Timing")
## Seconds a press of Crucifix is kept while the crucifix cannot go up.
@export_range(0.0, 0.5, 0.01, "suffix:s") var raise_buffer_time: float = 0.1
## The crucifix's charge: the longest it stays up from full, in seconds.
@export_range(0.1, 30.0, 0.1, "suffix:s") var max_use_time: float = 5.0
## Seconds the charge takes to fill from empty to full while the crucifix is down.
@export_range(0.0, 60.0, 0.5, "suffix:s") var cooldown_time: float = 15.0
## Seconds the crucifix stays down after it is lowered with charge left, before it can go up again.
@export_range(0.0, 1.0, 0.05, "suffix:s") var min_down_time: float = 0.35

@export_group("Warning")
## Seconds of charge left from which the crucifix, while up, warns that it is about to come down.
@export_range(0.0, 5.0, 0.1, "suffix:s") var warning_time: float = 1.5
## How many times a second the light dims and comes back while it warns: 3 at most.
@export_range(0.5, 3.0, 0.1, "suffix:Hz") var warning_pulse_rate: float = 2.0
## How far the light dims at the bottom of each pulse as the use ends, out of its brightness.
@export_range(0.0, 1.0, 0.05) var warning_dim_depth: float = 0.6

@export_group("Repel")
## Distance from the crucifix, in px.
@export_range(10.0, 1000.0, 10.0, "suffix:px") var repel_radius: float = 200.0:
	set(value):
		repel_radius = value
		emit_changed()
## How hard whatever is inside the radius is pushed out of it.
@export_range(0.0, 100000.0, 500.0) var repel_force: float = 15000.0


## raise_buffer_time in whole physics frames, rounded to the nearest one.
func get_raise_buffer_frames() -> int:
	return roundi(raise_buffer_time * Engine.physics_ticks_per_second)


## max_use_time in whole physics frames, rounded to the nearest one, at least one.
func get_max_use_frames() -> int:
	return maxi(1, roundi(max_use_time * Engine.physics_ticks_per_second))


## cooldown_time in whole physics frames, rounded to the nearest one.
func get_cooldown_frames() -> int:
	return roundi(cooldown_time * Engine.physics_ticks_per_second)


## min_down_time in whole physics frames, rounded to the nearest one.
func get_min_down_frames() -> int:
	return roundi(min_down_time * Engine.physics_ticks_per_second)
