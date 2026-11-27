class_name VomitPour
extends SpDrainArea

## The glutton's pour (S3.28): a stream that falls from its mouth's height straight down to the
## first floor under it, or Pour Max Length down, and takes Pour SP Per Second from the man in it
## while it runs. At the edge of its floor, it falls past it to the floor below. start() measures
## the fall with FloorCheck and stretches its shape and its drawing to it; stop() ends it. Stopped,
## it is hidden and takes nothing.

@onready var _shape: CollisionShape2D = $CollisionShape2D
## Looks down from the top of the stream for the floor it falls on: world and one-way platforms.
@onready var _floor_check: RayCast2D = $FloorCheck
@onready var _drawing: Polygon2D = $Drawing


func _ready() -> void:
	super()
	stop()


## Starts the stream at at, in the glutton's space, width px wide, taking sp_per_second_now each
## second from the man in it, down to the first floor under at or max_length down.
func start(at: Vector2, width: float, max_length: float, sp_per_second_now: float) -> void:
	position = at
	_floor_check.target_position = Vector2(0.0, max_length)
	_floor_check.force_raycast_update()
	var length: float = max_length
	if _floor_check.is_colliding():
		length = maxf(_floor_check.get_collision_point().y - _floor_check.global_position.y, 1.0)
	(_shape.shape as RectangleShape2D).size = Vector2(width, length)
	_shape.position = Vector2(0.0, length / 2.0)
	var half: float = width / 2.0
	_drawing.polygon = PackedVector2Array([Vector2(-half, 0.0), Vector2(half, 0.0),
			Vector2(half, length), Vector2(-half, length)])
	sp_per_second = sp_per_second_now
	draining = true
	visible = true


## Ends the stream at once: it takes nothing more, and is hidden.
func stop() -> void:
	draining = false
	visible = false


## How far the stream falls, in px, as start() last measured it.
func get_length() -> float:
	return (_shape.shape as RectangleShape2D).size.y
