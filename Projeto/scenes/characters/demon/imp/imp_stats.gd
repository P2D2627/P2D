class_name ImpStats
extends Resource

## What a greed imp is, one per phase: how long it counts its bag and how far it sees.

@export_group("Count")
## Shortest and longest count, in seconds, with its back to one side, drawn anew each time.
@export_range(0.1, 20.0, 0.1, "suffix:s") var count_time_min: float = 3.0
@export_range(0.1, 20.0, 0.1, "suffix:s") var count_time_max: float = 5.0
## Seconds it warns before turning round: the man's time to get away from its back.
@export_range(0.0, 3.0, 0.05, "suffix:s") var look_time: float = 0.5

@export_group("Sight")
## How far, in px, it sees ahead of its middle; never behind.
@export_range(1.0, 2000.0, 10.0, "suffix:px") var sight_distance: float = 420.0:
	set(value):
		sight_distance = value
		emit_changed()
## How tall, in px, its sight is, from its feet up.
@export_range(1.0, 1000.0, 10.0, "suffix:px") var sight_height: float = 160.0:
	set(value):
		sight_height = value
		emit_changed()
## Seconds it keeps its bag hidden after it lost sight of the man.
@export_range(0.0, 10.0, 0.1, "suffix:s") var guard_linger: float = 1.5

@export_group("Bag")
## What its bag holds at first: with the other imp's, its phase's toll.
@export_range(0, 1000000, 500) var bag: int = 5000
## How far behind its back, in px, the man reaches its bag with the Use key.
@export_range(1.0, 300.0, 1.0, "suffix:px") var steal_reach: float = 72.0:
	set(value):
		steal_reach = value
		emit_changed()
## Seconds it squeals once robbed, before it looks for the thief.
@export_range(0.0, 3.0, 0.05, "suffix:s") var robbed_time: float = 0.6
## How near, in px, the other imps hear its squeal and turn to the man.
@export_range(0.0, 3000.0, 10.0, "suffix:px") var alarm_radius: float = 600.0


## A count of share of the way from Count Time Min to Max, share from 0 to 1.
func get_count_frames(share: float) -> int:
	return _to_frames(lerpf(count_time_min, count_time_max, share))


func get_look_frames() -> int:
	return _to_frames(look_time)


func get_guard_frames() -> int:
	return _to_frames(guard_linger)


func get_robbed_frames() -> int:
	return _to_frames(robbed_time)


func _to_frames(seconds: float) -> int:
	return roundi(seconds * Engine.physics_ticks_per_second)
