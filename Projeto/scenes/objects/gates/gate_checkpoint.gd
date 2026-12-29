extends Node

signal reached

const ArrivalShield = preload("res://scenes/levels/arrival_shield.gd")
const SafeFloor = preload("res://scenes/objects/gates/safe_floor.gd")
const GROUP: StringName = &"gate_checkpoints"
const ID_PREFIX: String = "gate:"
## How far below his feet the floor is looked for, in px.
const FLOOR_PROBE: float = 4.0
## How far above the spot he comes back, in px: the floor joins the physics a frame after him.
const ARRIVAL_LIFT: float = 4.0

@export_range(0.0, 2.0, 0.05, "suffix:s") var settle_time: float = 0.3
@export_range(0.0, 192.0, 1.0, "suffix:px") var reach: float = 48.0
## Nothing hits him this near the spot he comes back to, for as long as he stays.
@export_range(0.0, 480.0, 1.0, "suffix:px") var shield_radius: float = 144.0
## Seconds nothing hits him after he comes back, even if he walks away at once.
@export_range(0.0, 5.0, 0.1, "suffix:s") var arrival_grace: float = 2.0
## Seconds nothing hits him after he walks away.
@export_range(0.0, 5.0, 0.1, "suffix:s") var leave_grace: float = 1.0
## It never saves nearer than this to where a demon starts.
@export_range(0.0, 960.0, 1.0, "suffix:px") var demon_distance: float = 96.0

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
## Where the level's demons start, and are again when he comes back.
var _demon_starts: PackedVector2Array = []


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
	if _falls_through() and _save_below():
		return
	if _is_settled():
		_settled_for += delta
	else:
		_settled_for = 0.0
	if _settled_for >= settle_time and _is_on_rock():
		_save_at(_player.position)


func watch(level: Level) -> void:
	_gate = get_parent() as Gate
	_level = level
	_progress = get_node_or_null(^"/root/GameState") as GameProgress
	if _gate == null or _level == null or _progress == null:
		return
	if _progress.has_event(get_id()):
		_open_as_before()
		_settle_his_arrival()
		return
	_player = _level.player
	if _player == null or _progress.difficulty != GameProgress.Difficulty.EASY:
		return
	var shut: Rect2 = _gate.shut_rect()
	_middle = shut.get_center()
	_span = shut.grow(reach)
	_across_x = _gate.slide_way == Gate.SlideWay.UP
	for node: Node in _level.find_children("*", "CharacterBody2D", true, false):
		if node is DemonBase:
			_demon_starts.append((node as DemonBase).global_position)
	set_physics_process(true)


func get_id() -> StringName:
	return id_of(_gate, _level)


func _is_settled() -> bool:
	return (_player.is_on_floor() and not _player.is_dead()
			and _player.get_platform_velocity().is_zero_approx())


## Rock holds him, not a platform that falls, and no demon starts on him.
func _is_on_rock() -> bool:
	var rock: TileMapLayer = _level.get_rock_tiles()
	if rock == null:
		return true
	var below: Vector2 = _player.global_position + Vector2.DOWN * FLOOR_PROBE
	return (_is_rock(rock, rock.local_to_map(rock.to_local(below)))
			and SafeFloor.is_clear_of(_demon_starts, _player.global_position, demon_distance))


func _falls_through() -> bool:
	return not _across_x and _last_side > 0.0 and not _player.is_dead()


## Down a hatch it saves as he passes, and he comes back on the first safe floor below it.
func _save_below() -> bool:
	var rock: TileMapLayer = _level.get_rock_tiles()
	if rock == null:
		return false
	var under: Vector2 = Vector2(_middle.x, _gate.shut_rect().end.y + Gate.TILE / 2.0)
	var floor_at: Vector2 = SafeFloor.below(rock, under, _demon_starts, demon_distance)
	if not floor_at.is_finite():
		return false
	_save_at((_player.get_parent() as Node2D).to_local(floor_at))
	return true


func _is_rock(tiles: TileMapLayer, cell: Vector2i) -> bool:
	var tile: TileData = tiles.get_cell_tile_data(cell)
	if tile == null:
		return false
	for layer: int in tiles.tile_set.get_physics_layers_count():
		for polygon: int in tile.get_collision_polygons_count(layer):
			if not tile.is_collision_polygon_one_way(layer, polygon):
				return true
	return false


func _save_at(spot: Vector2) -> void:
	set_physics_process(false)
	_progress.mark_event(get_id())
	_progress.arrival_point = get_id()
	_progress.arrival_spot = spot
	reached.emit()


func _settle_his_arrival() -> void:
	if _progress.arrival_point != get_id() or _level.player == null:
		return
	_level.player.position.y -= ARRIVAL_LIFT
	var hurtbox: Hurtbox = _level.player.get_node_or_null(^"Hurtbox") as Hurtbox
	if hurtbox == null:
		return
	var shield := ArrivalShield.new()
	add_child(shield)
	shield.shield(_level.player, hurtbox, shield_radius, arrival_grace, leave_grace)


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
