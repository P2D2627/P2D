extends "res://tests/support/player_test.gd"

const DrawnTiles := preload("res://tests/support/drawn_tiles.gd")
const LevelMaps := preload("res://scenes/screens/level_map/level_maps.gd")
const MapDiscovery := preload("res://scenes/screens/level_map/map_discovery.gd")
const FIRST: StringName = &"level1"
const SECOND: StringName = &"level2"
const HALL: PackedStringArray = [
	"##############################",
	"#............................#",
	"##############################",
]
const CELLAR: PackedStringArray = [
	"########",
	"#......#",
	"#......#",
	"########",
]


func _initialize() -> void:
	var results: Array[bool] = [
		_check_a_new_copy_of_the_level(),
		_check_one_map_per_level(),
		_check_the_save(),
		_check_a_level_that_changed(),
		_check_a_broken_save(),
		_check_a_new_game(),
	]
	finish(results)


func _check_a_new_copy_of_the_level() -> bool:
	var maps: LevelMaps = LevelMaps.new()
	var before: MapDiscovery = maps.open(FIRST, _rocks_of(HALL))
	before.walk_to(Vector2i(1, 1))
	var after: MapDiscovery = maps.open(FIRST, _rocks_of(HALL))
	return report(after != before and _seen(after) == _seen(before) and _count(after) > 0,
			"a death makes the level again and its map stays: %d cells seen, %d before" % [_count(after), _count(before)])


func _check_one_map_per_level() -> bool:
	var maps: LevelMaps = LevelMaps.new()
	maps.open(FIRST, _rocks_of(HALL)).walk_to(Vector2i(1, 1))
	var next: MapDiscovery = maps.open(SECOND, _rocks_of(CELLAR))
	var next_starts_empty: bool = _count(next) == 0
	next.walk_to(Vector2i(1, 1))
	var cellar: int = _count(next)
	var hall: int = _count(maps.open(FIRST, _rocks_of(HALL)))
	var cellar_again: int = _count(maps.open(SECOND, _rocks_of(CELLAR)))
	return report(next_starts_empty and hall == 16 and cellar_again == cellar,
			"each level has its own map: the next one starts empty %s, the first keeps %d cells (expected 16), the second %d of %d"
			% [next_starts_empty, hall, cellar_again, cellar])


func _check_the_save() -> bool:
	var maps: LevelMaps = LevelMaps.new()
	maps.open(SECOND, _rocks_of(CELLAR)).walk_to(Vector2i(1, 1))
	var hall: MapDiscovery = maps.open(FIRST, _rocks_of(HALL))
	hall.walk_to(Vector2i(1, 1))
	var saved: Dictionary = maps.to_save()
	var seen_when_saved: PackedFloat32Array = _seen(hall)
	hall.walk_to(Vector2i(20, 1))
	var loaded: LevelMaps = LevelMaps.new()
	loaded.from_save(str_to_var(var_to_str(saved)))
	var same: bool = _seen(loaded.open(FIRST, _rocks_of(HALL))) == seen_when_saved
	var both: bool = _count(loaded.open(SECOND, _rocks_of(CELLAR))) > 0
	return report(same and both, "loaded, the open level's map is as it was saved %s and the other level's too %s" % [same, both])


func _check_a_level_that_changed() -> bool:
	var maps: LevelMaps = LevelMaps.new()
	maps.open(FIRST, _rocks_of(HALL)).walk_to(Vector2i(1, 1))
	var changed: MapDiscovery = maps.open(FIRST, _rocks_of(CELLAR))
	var ignored: bool = _count(changed) == 0
	changed.walk_to(Vector2i(1, 1))
	var kept: bool = _count(maps.open(FIRST, _rocks_of(CELLAR))) > 0
	return report(ignored and kept,
			"the map of another grid is ignored %s, and the new one is kept from then on %s" % [ignored, kept])


func _check_a_broken_save() -> bool:
	var maps: LevelMaps = LevelMaps.new()
	maps.from_save({"level1": 7, 3: {}, "level2": {"size": "big"}})
	var seen: int = _count(maps.open(FIRST, _rocks_of(HALL))) + _count(maps.open(SECOND, _rocks_of(CELLAR)))
	maps.from_save({})
	seen += _count(maps.open(FIRST, _rocks_of(HALL)))
	return report(seen == 0, "a broken save and an empty one open with nothing seen: %d cells (expected 0)" % seen)


func _check_a_new_game() -> bool:
	var maps: LevelMaps = LevelMaps.new()
	maps.open(FIRST, _rocks_of(HALL)).walk_to(Vector2i(1, 1))
	maps.reset()
	var saved: Dictionary = maps.to_save()
	var seen: int = _count(maps.open(FIRST, _rocks_of(HALL)))
	return report(seen == 0 and saved.is_empty(),
			"a new game forgets the maps: %d cells seen (expected 0), the save empty %s" % [seen, saved.is_empty()])


func _rocks_of(rows: PackedStringArray) -> RockMap:
	var tiles: TileMapLayer = DrawnTiles.tiles_of(rows)
	var rocks: RockMap = RockMap.new(tiles)
	tiles.free()
	return rocks


func _seen(map: MapDiscovery) -> PackedFloat32Array:
	var values: PackedFloat32Array = []
	for index: int in map.size.x * map.size.y:
		values.append(map.seen_at(index))
	return values


func _count(map: MapDiscovery) -> int:
	return map.seen_cells().size()
