extends Node

signal opened
signal closed

const LevelMaps := preload("res://scenes/screens/level_map/level_maps.gd")
const MapDiscovery := preload("res://scenes/screens/level_map/map_discovery.gd")
const MapTexture := preload("res://scenes/screens/level_map/map_texture.gd")

@export_group("Discovery")
@export_range(1, MapDiscovery.MAX_REACH, 1, "suffix:cells") var reach: int = MapDiscovery.DEFAULT_REACH
@export_range(1, MapDiscovery.MAX_REACH, 1, "suffix:cells") var fade: int = MapDiscovery.DEFAULT_FADE
@export_range(0.5, 30.0, 0.5, "suffix:/s") var reveal_speed: float = 5.0

var _maps: LevelMaps = LevelMaps.new()
var _level: Level = null
var _rocks: RockMap = null
var _discovery: MapDiscovery = null
var _painted: MapTexture = null
var _man: Node2D = null
var _man_before: Vector2 = Vector2.ZERO
var _man_now: Vector2 = Vector2.ZERO
var _fraction: float = 1.0
var _last_cell: Vector2i = Vector2i.MAX
var _last_rocks: RockMap = null
var _last_tile_set: TileSet = null
var _last_tiles: PackedByteArray = PackedByteArray()


func _process(delta: float) -> void:
	if _painted != null:
		_painted.advance(1.0 - exp(-reveal_speed * delta))


func _physics_process(_delta: float) -> void:
	if not is_open():
		return
	_man_before = _man_now
	_man_now = _man.global_position
	_painted.reveal(_walk())


func follow(level: Level) -> void:
	let_go()
	var tiles: TileMapLayer = level.get_rock_tiles() if level != null else null
	if tiles == null or level.get_man_body() == null:
		return
	_level = level
	_rocks = _rocks_of(tiles)
	_man = level.get_man_body()
	_man_now = _man.global_position
	_man_before = _man_now
	_discovery = _maps.open(level.get_run_id(), _rocks, reach, fade)
	_walk()
	_painted = MapTexture.new(_discovery)
	opened.emit()


func let_go() -> void:
	if _discovery == null:
		return
	_level = null
	_rocks = null
	_discovery = null
	_painted = null
	_man = null
	_last_cell = Vector2i.MAX
	closed.emit()


func is_open() -> bool:
	return _discovery != null and is_instance_valid(_man) and is_instance_valid(_rocks.tiles)


func get_level() -> Level:
	return _level


func get_discovery() -> MapDiscovery:
	return _discovery


func get_painted() -> MapTexture:
	return _painted


func get_fraction() -> float:
	if not get_tree().paused:
		_fraction = Engine.get_physics_interpolation_fraction()
	return _fraction


func man_place() -> Vector2:
	return place_of(_man_before.lerp(_man_now, get_fraction()))


func place_of(point: Vector2) -> Vector2:
	var tiles: TileMapLayer = _rocks.tiles
	return tiles.to_local(point) / Vector2(tiles.tile_set.tile_size) - Vector2(_rocks.origin)


func shown_at(place: Vector2) -> float:
	var cell: Vector2i = Vector2i(place.floor())
	if not Rect2i(Vector2i.ZERO, _discovery.size).has_point(cell):
		return 0.0
	return _painted.shown_at(cell.y * _discovery.size.x + cell.x)


func to_save() -> Dictionary:
	return _maps.to_save()


func from_save(saved: Dictionary) -> void:
	_maps.from_save(saved)


func reset() -> void:
	_maps.reset()


func _rocks_of(tiles: TileMapLayer) -> RockMap:
	var cells: PackedByteArray = tiles.tile_map_data
	if _last_rocks == null or _last_tile_set != tiles.tile_set or _last_tiles != cells:
		_last_rocks = RockMap.new(tiles)
		_last_tile_set = tiles.tile_set
		_last_tiles = cells
	_last_rocks.tiles = tiles
	return _last_rocks


func _walk() -> PackedInt32Array:
	var cell: Vector2i = _rocks.cell_at(_man.global_position)
	if cell == _last_cell:
		return PackedInt32Array()
	_last_cell = cell
	return _discovery.walk_to(cell)
