class_name RouteRotation
extends Node

## Level 3's rotating routes: every Rotation Time another colour's gates open and the rest close.

## Another colour's turn began.
signal rotated(color: RouteGate.RouteColor)

## Seconds each colour's gates stay open.
@export_range(0.5, 300.0, 0.5, "suffix:s") var rotation_time: float = 15.0
## The colours in the order they take turns, then from the first again.
@export var order: Array[RouteGate.RouteColor] = [RouteGate.RouteColor.GREEN,
		RouteGate.RouteColor.BLUE, RouteGate.RouteColor.YELLOW]
## The rock, and the man no gate may trap: without both, gates close with him between them.
@export var tiles: TileMapLayer
@export var player: Player
## A closed-off stretch of more tiles than this is not one that traps him.
@export_range(1, 5000) var largest_segment: int = 600

## The turn the level starts with, 0 being Order's first.
var first_turn: int = 0

var _turn: int = 0
var _time_left: float = 0.0
var _gates: Array[RouteGate] = []


func _ready() -> void:
	assert(not order.is_empty(), "RouteRotation: put at least one colour in Order.")
	var level: Node = owner if owner != null else get_parent()
	for node: Node in get_tree().get_nodes_in_group(RouteGate.GROUP):
		if node is RouteGate and level.is_ancestor_of(node):
			_gates.append(node as RouteGate)
	if tiles != null and player != null:
		RouteSegment.find_all(_gates, tiles, player, largest_segment)
	_begin(first_turn)


func _physics_process(delta: float) -> void:
	_time_left -= delta
	if _time_left > 0.0:
		return
	_time_left += rotation_time
	_turn = (_turn + 1) % order.size()
	_turn_the_gates()
	rotated.emit(color())


## The first colour's turn, from its beginning.
func restart() -> void:
	_begin(0)


## Goes on from a turn under way, as after a death that does not stop the clock.
func resume(turn: int, seconds: float) -> void:
	_begin(turn)
	_time_left = seconds


func turn() -> int:
	return _turn


## The colour whose gates are open.
func color() -> RouteGate.RouteColor:
	return order[_turn]


## Seconds until the next turn.
func time_left() -> float:
	return _time_left


func _begin(turn: int) -> void:
	_turn = turn % order.size()
	_time_left = rotation_time
	_turn_the_gates()


func _turn_the_gates() -> void:
	for gate: RouteGate in _gates:
		gate.set_open(gate.route_color == color())
