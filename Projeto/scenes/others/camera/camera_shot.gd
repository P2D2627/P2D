@tool
class_name CameraShot
extends Node2D

## One framing of a CameraCutscene, its parent, which cuts or moves to it. The times and Keep Zoom are for the move.

## The camera got to the shot: what it shows can happen now.
@warning_ignore("unused_signal")
signal arrived

## Seconds the camera takes to get here from the shot before (or from the man, for the first).
@export_range(0.1, 10.0, 0.1, "suffix:s") var travel_time: float = 2.0
## Seconds the camera stays on the shot once there.
@export_range(0.0, 10.0, 0.1, "suffix:s") var hold_time: float = 1.5
## On: the camera keeps the zoom it had on the man and only moves to put the View's middle in the screen's.
@export var keep_zoom: bool = false


## The View in global coordinates: the first ReferenceRect child.
func get_view() -> Rect2:
	for child: Node in get_children():
		if child is ReferenceRect:
			return (child as ReferenceRect).get_global_rect()
	return Rect2()


func _get_configuration_warnings() -> PackedStringArray:
	if not get_view().has_area():
		return ["Add a ReferenceRect child: the View the camera shows."]
	return []
