class_name VomitPour
extends SpDrainArea

## The glutton's pour (S3.28): a stream from its mouth in the shape of an L, the foot Pour Reach px
## ahead of the mouth at its height, and then straight down to the first floor under its end, or Pour
## Max Length down. The stream runs along it as liquid does: its front leaves the mouth at Pour Speed
## and, past the foot, falls from no speed down at Pour Gravity, so it takes a while to get to the
## floor. Once stop() is called, as the glutton stops pouring, its tail leaves the mouth and runs the
## same way, so the last drop makes the whole trip, and the stream is gone once the tail is down. Only
## what lies between its tail and its front takes Pour SP Per Second from the man in it, so the man
## below loses SP only once the front gets to him and until the tail goes past. It goes in the world,
## by the glutton, as the spit does, so it falls on whatever the glutton does next. Its origin is the
## mouth; only its own physics frames count, so the pause never shortens it.

var _stats: GluttonStats
## 1 when it pours to the right, -1 to the left.
var _way: float = 1.0
## How long its foot and its fall are, in px.
var _reach: float = 0.0
var _fall: float = 0.0
## Seconds since it started, and since it was stopped; -1 while its mouth still pours.
var _time: float = 0.0
var _stopped_at: float = -1.0

## The stream's two pieces: the foot of the L, ahead of the mouth, and its fall.
@onready var _foot: CollisionShape2D = $Foot
@onready var _drop: CollisionShape2D = $Drop
@onready var _foot_drawing: Polygon2D = $FootDrawing
@onready var _drop_drawing: Polygon2D = $DropDrawing
## Looks down from the end of the foot for the floor the stream falls on.
@onready var _floor_check: RayCast2D = $FloorCheck


## How the stream's front and tail stand along its L, in px from the mouth, at t seconds since they
## left it: Pour Speed along the foot, reach px long, and past it a fall from no speed down at
## gravity px/s².
static func distance_at(t: float, speed: float, gravity: float, reach: float) -> float:
	if t <= 0.0:
		return 0.0
	var along_time: float = reach / speed
	if t <= along_time:
		return speed * t
	var falling: float = t - along_time
	return reach + gravity * falling * falling / 2.0


func _ready() -> void:
	super()
	_foot.shape = RectangleShape2D.new()
	_drop.shape = RectangleShape2D.new()
	draining = false
	_show(0.0, 0.0)


## Starts the stream at its mouth, where it is in the world, going way, 1 right or -1 left, with
## the glutton's stats: finds how far it falls, and starts its front off.
func start(stats: GluttonStats, way: float) -> void:
	_stats = stats
	_way = way
	_reach = stats.pour_reach
	sp_per_second = stats.pour_sp_per_second
	_floor_check.position = Vector2(_way * _reach, 0.0)
	_floor_check.target_position = Vector2(0.0, stats.pour_max_length)
	_floor_check.force_raycast_update()
	_fall = stats.pour_max_length
	if _floor_check.is_colliding():
		_fall = maxf(_floor_check.get_collision_point().y - _floor_check.global_position.y, 1.0)
	_time = 0.0
	_stopped_at = -1.0
	draining = true


## Its mouth stops pouring: the tail leaves it now, and the stream is gone once that is down.
func stop() -> void:
	if _stats != null and _stopped_at < 0.0:
		_stopped_at = _time


## How long the whole L is, in px: its foot and its fall.
func get_length() -> float:
	return _reach + _fall


## Where its front and its tail stand along its L now, in px from the mouth.
func get_front() -> float:
	return minf(_along(_time), get_length())


func get_tail() -> float:
	return 0.0 if _stopped_at < 0.0 else minf(_along(_time - _stopped_at), get_length())


## Where its two pieces lie in the world now, the foot of the L and its fall; an empty one where
## there is none of the stream yet, or none left.
func get_world_pieces() -> Array[Rect2]:
	var pieces: Array[Rect2] = []
	for shape: CollisionShape2D in [_foot, _drop]:
		if shape.disabled:
			pieces.append(Rect2())
		else:
			var size: Vector2 = (shape.shape as RectangleShape2D).size
			pieces.append(Rect2(shape.global_position - size / 2.0, size))
	return pieces


## The stream runs on: front and tail move, its pieces follow them, and it takes the SP. Gone once
## its tail is down.
func _physics_process(delta: float) -> void:
	if _stats == null:
		return
	_time += delta
	var tail: float = get_tail()
	if tail >= get_length():
		set_physics_process(false)
		queue_free()
		return
	_show(tail, get_front())
	super(delta)


## Lays its pieces, shapes and drawings, along what lies between tail and front.
func _show(tail: float, front: float) -> void:
	var foot: Rect2 = Rect2()
	var drop: Rect2 = Rect2()
	if _stats != null:
		var half: float = _stats.pour_width / 2.0
		var foot_from: float = maxf(tail, 0.0)
		var foot_to: float = minf(front, _reach)
		if foot_to > foot_from:
			var left: float = minf(_way * foot_from, _way * foot_to)
			foot = Rect2(left, -half, foot_to - foot_from, 2.0 * half)
		var drop_from: float = maxf(tail, _reach) - _reach
		var drop_to: float = minf(front, _reach + _fall) - _reach
		if drop_to > drop_from:
			drop = Rect2(_way * _reach - half, drop_from, 2.0 * half, drop_to - drop_from)
	_lay(_foot, _foot_drawing, foot)
	_lay(_drop, _drop_drawing, drop)


## Puts shape and drawing on rect, or turns them off for an empty one.
func _lay(shape: CollisionShape2D, drawing: Polygon2D, rect: Rect2) -> void:
	var empty: bool = rect.size.x <= 0.0 or rect.size.y <= 0.0
	shape.disabled = empty
	drawing.visible = not empty
	if empty:
		return
	(shape.shape as RectangleShape2D).size = rect.size
	shape.position = rect.get_center()
	drawing.polygon = PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y),
			rect.end, Vector2(rect.position.x, rect.end.y)])


func _along(t: float) -> float:
	return distance_at(t, _stats.pour_speed, _stats.pour_gravity, _reach)
