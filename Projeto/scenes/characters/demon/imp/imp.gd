class_name Imp
extends DemonBase

## The common demon of level 3, greed: small, counting its bag with its back to one side.

## The imp changed from previous to current this physics frame.
signal state_changed(previous: State, current: State)

## What the imp is doing.
enum State { COUNT, LOOK, GUARD }

@export var stats: ImpStats

var _state: State = State.COUNT
## One ImpState of each State, at its State's index, and the one it is in.
var _states: Array[ImpState] = []
var _current: ImpState = null
## Draws its counts.
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
## The man while his body is inside its sight.
var _man: Player = null

## Sees ahead of it only: the code puts it on the side it faces.
@onready var _sight_area: Area2D = %SightArea
@onready var _sight_shape: CollisionShape2D = %SightShape
## Its drawing, drawn facing right, mirrored with it.
@onready var _art: Node2D = %Art
## Shown while it counts, hidden while it guards.
@onready var _bag: CanvasItem = %Bag


func _ready() -> void:
	assert(stats != null, "Imp: assign an ImpStats to Stats.")
	assert(stats.count_time_min <= stats.count_time_max,
			"Imp: Count Time Min must be no more than Count Time Max.")
	_rng.seed = randi()
	_make_states()
	_sight_area.body_entered.connect(_on_sight_area_body_entered)
	_sight_area.body_exited.connect(_on_sight_area_body_exited)
	stats.changed.connect(_apply_stats)
	turn_to(post_facing())
	_current.enter()
	_show_state()


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta
	_current.physics_update(delta)
	move_and_slide()


func get_state() -> State:
	return _state


## For its states, and the only way the imp changes state.
func change_state(new_state: State) -> void:
	var previous: State = _state
	_current.exit()
	_state = new_state
	_current = _states[new_state]
	_current.enter()
	_show_state()
	state_changed.emit(previous, new_state)


## For its states: a draw from 0 to 1 from the imp's own generator.
func random_share() -> float:
	return _rng.randf()


## True while the man, alive, is inside its sight.
func sees_the_man() -> bool:
	return is_instance_valid(_man) and not _man.is_dead()


## For LOOK: faces the other side.
func turn_round() -> void:
	turn_to(-_facing)


## For the debug view: what it sees, in the world.
func get_sight_rect() -> Rect2:
	var left: float = global_position.x if _facing > 0.0 else global_position.x - stats.sight_distance
	return Rect2(left, global_position.y - stats.sight_height, stats.sight_distance, stats.sight_height)


## Faces gap's side, and its sight and drawing with it.
func turn_to(gap: float) -> void:
	super.turn_to(gap)
	_art.scale.x = _facing
	_apply_stats()


func _make_states() -> void:
	_states.resize(State.size())
	_states[State.COUNT] = ImpCountState.new(self)
	_states[State.LOOK] = ImpLookState.new(self)
	_states[State.GUARD] = ImpGuardState.new(self)
	assert(not _states.has(null), "Imp: every State needs its object in _make_states.")
	_current = _states[_state]


## Its sight: Sight Distance ahead of its middle, Sight Height tall from its feet, on the side it faces.
func _apply_stats() -> void:
	var rectangle: RectangleShape2D = _sight_shape.shape as RectangleShape2D
	rectangle.size = Vector2(stats.sight_distance, stats.sight_height)
	_sight_shape.position = Vector2(stats.sight_distance / 2.0 * _facing, -stats.sight_height / 2.0)


func _show_state() -> void:
	_bag.visible = _state != State.GUARD


func _on_sight_area_body_entered(body: Node2D) -> void:
	var man: Player = body as Player
	if man != null:
		_man = man


func _on_sight_area_body_exited(body: Node2D) -> void:
	if body == _man:
		_man = null
