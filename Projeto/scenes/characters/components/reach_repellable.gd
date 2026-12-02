class_name ReachRepellable
extends Repellable

## A Repellable that moves nothing and only keeps what the push was: where the crucifix is and how
## far it reaches, for what meets that reach as a surface rather than being shoved, such as the
## gluttons' vomit: the stream stops at its edge as on a floor (VomitPour), and the spit bounces off
## it (VomitSpit).

## No physics frame yet.
const NO_FRAME: int = -1

var _origin: Vector2 = Vector2.ZERO
var _reach: float = 0.0
## The physics frame of the last push.
var _frame: int = NO_FRAME


## Keeps the push of a crucifix at origin whose push reaches reach px, and says so with repelled.
## Moves nothing.
func push_away_from(origin: Vector2, _distance: float, reach: float) -> void:
	_origin = origin
	_reach = reach
	_frame = Engine.get_physics_frames()
	repelled.emit(origin)


## True while a crucifix pushed it on this physics frame or the one before, as the crucifix may run
## before or after the stream.
func is_pushed() -> bool:
	return _frame != NO_FRAME and Engine.get_physics_frames() - _frame <= 1


## Where the crucifix that pushes it is, in the world.
func get_origin() -> Vector2:
	return _origin


## How far, in px, that crucifix's push reaches.
func get_reach() -> float:
	return _reach

