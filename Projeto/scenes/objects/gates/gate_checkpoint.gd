extends Node

signal reached

const GROUP: StringName = &"gate_checkpoints"
const ID_PREFIX: String = "gate:"

@export_range(0.0, 2.0, 0.05, "suffix:s") var settle_time: float = 0.3
@export_range(0.0, 192.0, 1.0, "suffix:px") var reach: float = 48.0

var _progress: GameProgress
var _gate: Gate
var _level: Level
var _player: Player
var _span: Rect2 = Rect2()
var _middle: Vector2 = Vector2.ZERO
var _across_x: bool = true
var _last_side: float = 0.0
var _crossed: bool = false
var _settled_for: float = 0.0


static func is_checkpoint_id(point_id: StringName) -> bool:
	return String(point_id).begins_with(ID_PREFIX)


static func id_of(gate: Gate, level: Node) -> StringName:
	return StringName("%s%s/%s" % [ID_PREFIX, level.scene_file_path.get_file().get_basename(),
			level.get_path_to(gate)])


static func is_in(level: Node, point_id: StringName) -> bool:
	if not is_checkpoint_id(point_id):
		return false
	for node: Node in level.find_children("*", "AnimatableBody2D", true, false):
		if node is Gate and id_of(node as Gate, level) == point_id:
			return true
	return false


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	set_physics_process(false)


func _physics_process(delta: float) -> void:
	var side: float = _side_of(_player.global_position)
	if side != 0.0 and side != _last_side:
		_crossed = (not _crossed and _last_side != 0.0 and _gate.is_unlocked()
				and _span.has_point(_player.global_position))
		_last_side = side
		_settled_for = 0.0
	if not _crossed:
		return
	if not _gate.is_unlocked():
		_crossed = false
		return
	if _is_settled():
		_settled_for += delta
	else:
		_settled_for = 0.0
	if _settled_for >= settle_time:
		_save_here()


func watch(level: Level) -> void:
	_gate = get_parent() as Gate
	_level = level
	_progress = get_node_or_null(^"/root/GameState") as GameProgress
	if _gate == null or _level == null or _progress == null:
		return
	if _progress.has_event(get_id()):
		_open_as_before()
		return
	_player = _level.player
	if _player == null or _progress.difficulty != GameProgress.Difficulty.EASY:
		return
	var shut: Rect2 = _gate.shut_rect()
	_middle = shut.get_center()
	_span = shut.grow(reach)
	_across_x = _gate.slide_way == Gate.SlideWay.UP
	set_physics_process(true)


func get_id() -> StringName:
	return id_of(_gate, _level)


func _is_settled() -> bool:
	return (_player.is_on_floor() and not _player.is_dead()
			and _player.get_platform_velocity().is_zero_approx())


func _save_here() -> void:
	set_physics_process(false)
	_progress.mark_event(get_id())
	_progress.arrival_point = get_id()
	_progress.arrival_spot = _player.position
	reached.emit()


func _side_of(point: Vector2) -> float:
	var offset: Vector2 = point - _middle
	return signf(offset.x if _across_x else offset.y)


func _open_as_before() -> void:
	var opened: bool = false
	for node: Node in _level.find_children("*", "", true, false):
		if node is GateUnlocker and (node as GateUnlocker).gates.has(_gate):
			(node as GateUnlocker).open_as_before()
			opened = true
	if not opened:
		_gate.open_now()
