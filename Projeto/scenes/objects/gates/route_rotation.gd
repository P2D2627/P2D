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

@export_group("Gate Sounds")
## How many of the gates that move on one turn are heard at most: the nearest to the screen's middle.
@export_range(0, 8) var sounds_at_once: int = 2
## Seconds the gates that move on one turn are gathered, before the nearest are heard: those that
## close start a physics frame after those that open.
@export_range(0.0, 0.5, 0.01, "suffix:s") var sound_gather_time: float = 0.05

## The turn the level starts with, 0 being Order's first.
var first_turn: int = 0

var _turn: int = 0
var _time_left: float = 0.0
var _gates: Array[RouteGate] = []
## The gates that moved on a turn and wait to be heard, and seconds left to gather more.
var _moved: Array[RouteGate] = []
var _gather_left: float = 0.0


func _ready() -> void:
	assert(not order.is_empty(), "RouteRotation: put at least one colour in Order.")
	var level: Node = owner if owner != null else get_parent()
	for node: Node in get_tree().get_nodes_in_group(RouteGate.GROUP):
		if node is RouteGate and level.is_ancestor_of(node):
			_gates.append(node as RouteGate)
	for gate: RouteGate in _gates:
		gate.moved_on_a_turn.connect(_on_gate_moved.bind(gate))
	if tiles != null and player != null:
		RouteSegment.find_all(_gates, tiles, player, largest_segment)
	_begin(first_turn)


func _physics_process(delta: float) -> void:
	_hear_the_gates(delta)
	_time_left -= delta
	if _time_left > 0.0:
		return
	_time_left += rotation_time
	_turn = (_turn + 1) % order.size()
	_turn_the_gates(true)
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
	_turn_the_gates(false)


## Opens this turn's gates and closes the rest; heard, on a turn, not as the level starts or resumes.
func _turn_the_gates(heard: bool) -> void:
	for gate: RouteGate in _gates:
		gate.set_open(gate.route_color == color(), heard)


func _on_gate_moved(gate: RouteGate) -> void:
	if _moved.is_empty():
		_gather_left = sound_gather_time
	if not _moved.has(gate):
		_moved.append(gate)


## Once the gathering is over, the Sounds At Once nearest of the gates that moved play their sound.
func _hear_the_gates(delta: float) -> void:
	if _moved.is_empty():
		return
	_gather_left -= delta
	if _gather_left > 0.0:
		return
	var ear: Vector2 = _ear()
	var heard: Array[RouteGate] = []
	for gate: RouteGate in _moved:
		if is_instance_valid(gate):
			heard.append(gate)
	_moved.clear()
	heard.sort_custom(func(a: RouteGate, b: RouteGate) -> bool:
		return a.global_position.distance_squared_to(ear) < b.global_position.distance_squared_to(ear))
	for index: int in mini(sounds_at_once, heard.size()):
		heard[index].play_move_sound()


## Where Godot's 2D audio listens from, in the world: the middle of the screen, without a listener.
func _ear() -> Vector2:
	var viewport: Viewport = get_viewport()
	var listener: AudioListener2D = viewport.get_audio_listener_2d()
	if listener != null:
		return listener.global_position
	var canvas: Transform2D = viewport.get_global_canvas_transform() * viewport.get_canvas_transform()
	return canvas.affine_inverse() * (viewport.get_visible_rect().size * 0.5)
