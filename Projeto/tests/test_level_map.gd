extends "res://tests/support/menu_test.gd"

const DrawnTiles := preload("res://tests/support/drawn_tiles.gd")
const LevelMap := preload("res://scenes/screens/level_map/level_map.gd")
const MapDiscovery := preload("res://scenes/screens/level_map/map_discovery.gd")
const SAVE_PATH: String = "user://test_level_map.cfg"
const LEVEL_PATH: String = "res://scenes/levels/lust/LustLevel_Phase1_Cave.tscn"
const NO_TILES_PATH: String = "res://scenes/levels/gluttony/level2.tscn"
const ROOM: PackedStringArray = ["#####", "#...#", "#####"]
const OTHER_ROOM: PackedStringArray = ["#####", "#.#.#", "#####"]


func _initialize() -> void:
	await process_frame
	SaveFile.default_path = SAVE_PATH
	var results: Array[bool] = []
	results.append(await _a_death_and_a_load_keep_the_map())
	results.append(await _an_old_save_opens())
	results.append(await _a_new_game_starts_the_map_again())
	results.append(await _a_level_without_tiles_has_no_map())
	results.append(_the_same_rocks_are_read_once())
	_delete_save()
	_run_stats().reset()
	_progress().reset()
	SaveFile.default_path = ""
	finish(results)


func _a_death_and_a_load_keep_the_map() -> bool:
	_delete_save()
	var main: Node = await _main_in_a_new_game(LEVEL_PATH)
	var map: LevelMap = _map_of(main)
	var at_first: PackedFloat32Array = _seen(map)
	var went: bool = await _go_to_a_new_place(main)
	var explored: PackedFloat32Array = _seen(map)
	var more: bool = _count(explored) > _count(at_first)
	var restarted: bool = await _die_and_wait_for_the_new_copy(main)
	await wait_frames(3)
	var lost_dying: int = _lost(explored, _seen(map))
	main.call(&"_on_main_menu_requested")
	await wait_for_the_change(main)
	var closed: bool = not map.is_open()
	await remove_main(main)
	main = await new_main(_entry_of(LEVEL_PATH))
	await tap(KEY_ENTER)
	await wait_for_the_change(main)
	await wait_frames(3)
	var loaded: PackedFloat32Array = _seen(_map_of(main))
	var lost_loading: int = _lost(explored, loaded)
	await remove_main(main)
	return report(went and more and restarted and lost_dying == 0 and closed and lost_loading == 0
			and not loaded.is_empty(),
			("%d cells seen at the start, %d after walking on; cells lost by dying %d and by loading in a new "
			+ "game window %d (expected 0); no map in the menu %s")
			% [_count(at_first), _count(explored), lost_dying, lost_loading, closed])


func _an_old_save_opens() -> bool:
	_delete_save()
	var file: SaveFile = SaveFile.new()
	file.write(LEVEL_PATH, _progress().to_save(), 1)
	file.write_run({"deaths": 3})
	var no_maps: bool = file.read_maps().is_empty() and not file.read_run().is_empty()
	var main: Node = await new_main(_entry_of(LEVEL_PATH))
	await tap(KEY_ENTER)
	await wait_for_the_change(main)
	await wait_frames(3)
	var map: LevelMap = _map_of(main)
	var seen: int = _count(_seen(map))
	var open: bool = map.is_open()
	await remove_main(main)
	_delete_save()
	main = await _main_in_a_new_game(LEVEL_PATH)
	var expected: int = _count(_seen(_map_of(main)))
	await remove_main(main)
	return report(no_maps and open and seen == expected and expected > 0,
			"a save from before the maps opens %s, with only what he sees from where he is: %d cells (expected %d)"
			% [open, seen, expected])


func _a_new_game_starts_the_map_again() -> bool:
	_delete_save()
	var main: Node = await _main_in_a_new_game(LEVEL_PATH)
	var at_first: int = _count(_seen(_map_of(main)))
	await _go_to_a_new_place(main)
	var explored: int = _count(_seen(_map_of(main)))
	main.call(&"_on_main_menu_requested")
	await wait_for_the_change(main)
	main.call(&"_play_level", 0, 2)
	await wait_for_the_change(main)
	await wait_frames(3)
	var again: int = _count(_seen(_map_of(main)))
	await remove_main(main)
	return report(again == at_first and at_first > 0 and explored > at_first,
			"a new game forgets the map of the one before: %d cells seen, %d at the start of the first and %d at its end"
			% [again, at_first, explored])


func _a_level_without_tiles_has_no_map() -> bool:
	_delete_save()
	var main: Node = await _main_in_a_new_game(NO_TILES_PATH)
	var in_level: bool = level_in(main) != null
	var open: bool = _map_of(main).is_open()
	await remove_main(main)
	return report(in_level and not open, "a level without tiles opens %s and has no map %s" % [in_level, not open])


func _the_same_rocks_are_read_once() -> bool:
	var map: LevelMap = LevelMap.new()
	var tiles: TileMapLayer = DrawnTiles.tiles_of(ROOM)
	var copy: TileMapLayer = DrawnTiles.tiles_of(ROOM)
	var other: TileMapLayer = DrawnTiles.tiles_of(OTHER_ROOM)
	var first: RockMap = map.call(&"_rocks_of", tiles) as RockMap
	var again: RockMap = map.call(&"_rocks_of", copy) as RockMap
	var kept: bool = again == first and again.tiles == copy
	var next: RockMap = map.call(&"_rocks_of", other) as RockMap
	var changed: bool = next != first and next.is_rock(Vector2i(2, 1)) and not first.is_rock(Vector2i(2, 1))
	for node: Node in [map, tiles, copy, other]:
		node.free()
	return report(kept and changed, "the same level made again keeps its rocks %s, and another one reads its own %s"
			% [kept, changed])


func _main_in_a_new_game(path: String) -> Node:
	var main: Node = await new_main(_entry_of(path))
	main.call(&"_play_level", 0, 1)
	await wait_for_the_change(main)
	await wait_frames(3)
	return main


func _entry_of(path: String) -> Array[LevelEntry]:
	var entry: LevelEntry = LevelEntry.new()
	entry.title = "Level"
	entry.scene = load(path) as PackedScene
	entry.starts_game = true
	var entries: Array[LevelEntry] = [entry]
	return entries


func _map_of(main: Node) -> LevelMap:
	return main.get_node(^"%LevelMap") as LevelMap


func _go_to_a_new_place(main: Node) -> bool:
	var level: Level = level_in(main) as Level
	var map: MapDiscovery = _map_of(main).get_discovery()
	var tiles: TileMapLayer = level.get_rock_tiles()
	var up: Vector2 = level.get_man_body().global_position - level.player.global_position
	for y: int in range(2, map.size.y - 2):
		for x: int in range(2, map.size.x - 2):
			var cell: Vector2i = map.origin + Vector2i(x, y)
			if map.is_open_at(y * map.size.x + x) and map.seen(cell) == 0.0:
				level.player.global_position = tiles.to_global(tiles.map_to_local(cell)) - up
				return await wait_until(func() -> bool: return map.seen(cell) == 1.0, 30)
	return false


func _die_and_wait_for_the_new_copy(main: Node) -> bool:
	var level: Level = level_in(main) as Level
	var level_id: int = level.get_instance_id()
	(level.player.get_node(^"GrabEscape") as GrabEscape).died.emit()
	return await wait_until(func() -> bool:
		var now: Node = level_in(main)
		return now != null and now.get_instance_id() != level_id)


func _seen(map: LevelMap) -> PackedFloat32Array:
	var values: PackedFloat32Array = []
	var discovery: MapDiscovery = map.get_discovery()
	if discovery != null:
		for index: int in discovery.size.x * discovery.size.y:
			values.append(discovery.seen_at(index))
	return values


func _count(seen: PackedFloat32Array) -> int:
	var count: int = 0
	for value: float in seen:
		count += 1 if value > 0.0 else 0
	return count


func _lost(before: PackedFloat32Array, after: PackedFloat32Array) -> int:
	if before.size() != after.size():
		return before.size()
	var lost: int = 0
	for index: int in before.size():
		lost += 1 if after[index] < before[index] else 0
	return lost


func _delete_save() -> void:
	for slot: int in range(1, SaveSlots.COUNT + 1):
		var file: SaveFile = SaveSlots.file_of(slot)
		for path: String in [file.path, file.get_run_path()]:
			DirAccess.remove_absolute(path)
			DirAccess.remove_absolute(path + SaveFile.COPY_SUFFIX)


func _progress() -> GameProgress:
	return root.get_node(^"GameState") as GameProgress


func _run_stats() -> GameRunStats:
	return root.get_node(^"RunStats") as GameRunStats
