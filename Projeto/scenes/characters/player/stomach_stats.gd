class_name StomachStats
extends Resource

## The demon's stomach, Beelzebub's gift: how far it reaches, how long a bite takes and how long it digests.

@export_group("Reach")
## How far ahead of the man's middle, in px, a bite reaches.
@export_range(1.0, 400.0, 1.0, "suffix:px") var reach: float = 110.0:
	set(value):
		reach = value
		emit_changed()
## How tall, in px, what a bite reaches is, half above and half below the man's middle.
@export_range(1.0, 400.0, 1.0, "suffix:px") var reach_height: float = 160.0:
	set(value):
		reach_height = value
		emit_changed()

@export_group("Bite")
## Seconds a bite that eats keeps him still and unhurt.
@export_range(0.0, 3.0, 0.05, "suffix:s") var bite_time: float = 0.45
## Seconds a bite at nothing keeps him still; it costs no digestion.
@export_range(0.0, 3.0, 0.05, "suffix:s") var miss_time: float = 0.25

@export_group("Digestion")
## Seconds after a meal before he can eat again.
@export_range(0.0, 120.0, 0.5, "suffix:s") var digest_time: float = 20.0
## Seconds after a meal his full belly slows him.
@export_range(0.0, 30.0, 0.1, "suffix:s") var full_time: float = 3.0
## Share of his running speed kept while full.
@export_range(0.0, 1.0, 0.05) var full_speed: float = 0.8
## Share of his jump's height kept while full.
@export_range(0.0, 1.0, 0.05) var full_jump: float = 0.85


func get_bite_frames() -> int:
	return _frames(bite_time)


func get_miss_frames() -> int:
	return _frames(miss_time)


func get_digest_frames() -> int:
	return _frames(digest_time)


func get_full_frames() -> int:
	return _frames(full_time)


## seconds in whole physics frames, rounded to the nearest one.
func _frames(seconds: float) -> int:
	return roundi(seconds * Engine.physics_ticks_per_second)
