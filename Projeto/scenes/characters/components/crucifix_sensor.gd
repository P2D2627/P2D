class_name CrucifixSensor
extends Repellable

## Something the crucifix reaches but does not move, such as a gate's unlocker.


## Nothing to check: unlike a Repellable, it has no Target to move.
func _ready() -> void:
	pass


## Says the crucifix at origin reached it, and moves nothing.
func push_away_from(origin: Vector2, _distance: float, _reach: float) -> void:
	repelled.emit(origin)
