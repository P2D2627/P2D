class_name RotationLimit
extends Node

## Phase 3's limit: so many turns of the rotating gates to hold the last toll's price, or he dies.

## How many turns are left, the one under way included.
signal changed(left: int)

## What a death by the limit is put down to, in the run's numbers.
const CAUSE: StringName = &"rotation_limit"

## Turns he has, from the maze's start.
@export_range(1, 500) var rotations: int = 28
@export var route_rotation: RouteRotation
## The maze's start: the turns count from here, and a death brings him back here without stopping them.
@export var start: SavePoint
## The toll whose price he needs by the last turn; once paid, the turns no longer count.
@export var toll: TollGate
@export var player: Player

var _left: int = 0
## True from the maze's start until the toll is paid, the turns run out or not.
var _in_maze: bool = false
var _ran_out: bool = false

@onready var _progress: GameProgress = get_node(^"/root/GameState") as GameProgress


func _ready() -> void:
	assert(route_rotation != null and start != null and toll != null and player != null,
			"RotationLimit: assign the Route Rotation, the Start, the Toll and the Player.")
	route_rotation.rotated.connect(_on_rotated)
	toll.paid.connect(_stop)
	start.reached.connect(_begin)
	if _progress.has_event(start.event) and not _progress.has_event(toll.paid_event):
		if _progress.rotation_clock.is_empty():
			_begin()
		else:
			_go_on(_progress.rotation_clock)


## Turns left, the one under way included; 0 while they do not count.
func left() -> int:
	return _left


func is_in_maze() -> bool:
	return _in_maze


## True once he died for want of the price when the turns ran out.
func has_run_out() -> bool:
	return _ran_out


## Leaves the clock in GameState, so the copy of the level after a death goes on from it.
func keep_clock() -> void:
	_progress.rotation_clock = {"left": _left, "turn": route_rotation.turn(),
			"time": route_rotation.time_left()}


func forget_clock() -> void:
	_progress.rotation_clock = {}


func _begin() -> void:
	_in_maze = true
	_left = rotations
	route_rotation.restart()
	changed.emit(_left)


func _go_on(clock: Dictionary) -> void:
	_in_maze = true
	_left = int(clock.get("left", rotations))
	route_rotation.resume(int(clock.get("turn", 0)), float(clock.get("time", route_rotation.rotation_time)))
	changed.emit(_left)


func _stop() -> void:
	_in_maze = false
	_left = 0
	forget_clock()
	changed.emit(_left)


func _on_rotated(_color: RouteGate.RouteColor) -> void:
	if _left <= 0:
		return
	_left -= 1
	changed.emit(_left)
	if _left == 0 and _progress.ledger.man_total() < toll.price:
		player.die(CAUSE)
		# Already dead of something else, it still counts; in God Mode he lives.
		_ran_out = player.is_dead()
