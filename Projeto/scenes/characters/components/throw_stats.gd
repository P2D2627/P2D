class_name ThrowStats
extends Resource

## How the demons that walk are thrown off, by the crucifix or by the man breaking free: the same arc for all, only further for a lighter Weight.

## How far, in px along the floor, a common dog's weight is thrown.
@export_range(0.0, 1000.0, 10.0, "suffix:px") var distance: float = 200.0
## Highest point of the throw, in px above where it was.
@export_range(1.0, 200.0, 1.0, "suffix:px") var height: float = 40.0
## Seconds from the throw to its highest point; on flat floor, the way down takes as long.
@export_range(0.05, 1.0, 0.01, "suffix:s") var time_to_peak: float = 0.15


## Downward acceleration while thrown, in px/s².
func get_gravity() -> float:
	return 2.0 * height / (time_to_peak * time_to_peak)


## The velocity of a throw going right.
func get_velocity() -> Vector2:
	var frame_time: float = 1.0 / Engine.physics_ticks_per_second
	var time_across: float = 2.0 * time_to_peak + frame_time / 2.0
	return Vector2(distance / time_across, -get_gravity() * (time_to_peak - frame_time / 2.0))
