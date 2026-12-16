extends "res://tests/support/menu_test.gd"

const LevelMap := preload("res://scenes/screens/level_map/level_map.gd")
const MapDiscovery := preload("res://scenes/screens/level_map/map_discovery.gd")
const LEVEL_PATH: String = "res://scenes/levels/lust/level1_lit.tscn"
const ROUTE_PATH: String = "res://tests/support/level1_route.json"
const FOLDER_VARIABLE: String = "SHOOT_DIR"
const TALKS_DONE: Array[StringName] = [&"velvet_met", &"lust_done", &"map_lesson"]
const WINDOW_SIZE: Vector2i = Vector2i(1920, 1080)
const CORNER: Rect2i = Rect2i(1400, 0, 520, 420)
const SPOT_LEGS: Array[int] = [1, 2, 4, 6, 8]
const ABOVE_FLOOR: float = 2.0
const CAMERA_FRAMES: int = 240
const WAYS: Array[Vector2i] = [Vector2i.RIGHT, Vector2i.UP, Vector2i.LEFT, Vector2i.DOWN]


func _initialize() -> void:
	await process_frame
	var folder: String = OS.get_environment(FOLDER_VARIABLE)
	if folder.is_empty():
		folder = OS.get_user_data_dir()
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(WINDOW_SIZE)
	var entry: LevelEntry = LevelEntry.new()
	entry.title = "Level 1"
	entry.scene = load(LEVEL_PATH) as PackedScene
	var entries: Array[LevelEntry] = [entry]
	var main: Node = await new_main(entries)
	for event: StringName in TALKS_DONE:
		(root.get_node(^"GameState") as GameProgress).mark_event(event)
	main.call(&"_play_level", 0, 1)
	await wait_for_the_change(main)
	await play_through_the_opening(main)
	var level: Level = level_in(main) as Level
	for node: Node in level.find_children("*", "ThunderLayer", true, false):
		node.process_mode = Node.PROCESS_MODE_DISABLED
	put_a_stand_in(level.player)
	var map: LevelMap = main.get_node(^"%LevelMap") as LevelMap
	await wait_frames(CAMERA_FRAMES)
	await _shoot(folder, "start")
	var route: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ROUTE_PATH))
	for leg: int in SPOT_LEGS:
		await _walk_to(map, level, _first_floor(route["legs"][leg]))
		await _shoot(folder, "leg_%d" % leg)
	await remove_main(main)
	finish([] as Array[bool])


func _shoot(folder: String, what: String) -> void:
	await RenderingServer.frame_post_draw
	var picture: Image = root.get_texture().get_image()
	picture.save_png(folder.path_join("minimap_%s.png" % what))
	picture.get_region(CORNER).save_png(folder.path_join("minimap_%s_corner.png" % what))
	print("%s: %s" % [what, folder.path_join("minimap_%s.png" % what)])


func _walk_to(map: LevelMap, level: Level, spot: Vector2) -> void:
	var tiles: TileMapLayer = level.get_rock_tiles()
	var above: Vector2 = spot - Vector2(0.0, ABOVE_FLOOR)
	var from: Vector2i = tiles.local_to_map(tiles.to_local(level.get_man_body().global_position))
	var body_above_feet: Vector2 = level.get_man_body().global_position - level.player.global_position
	var to: Vector2i = tiles.local_to_map(tiles.to_local(above + body_above_feet))
	var way: Array[Vector2i] = _way_between(map.get_discovery(), from, to)
	print("%d cells from %s to %s" % [way.size(), from, to])
	for cell: Vector2i in way:
		map.get_painted().reveal(map.get_discovery().walk_to(cell))
	level.player.global_position = above
	level.player.velocity = Vector2.ZERO
	await wait_until_on_floor(level.player)
	await wait_frames(CAMERA_FRAMES)


func _way_between(map: MapDiscovery, from: Vector2i, to: Vector2i) -> Array[Vector2i]:
	var came_from: Dictionary[Vector2i, Vector2i] = {from: from}
	var queue: Array[Vector2i] = [from]
	var at: int = 0
	while at < queue.size() and not came_from.has(to):
		for way: Vector2i in WAYS:
			var cell: Vector2i = queue[at] + way
			var in_grid: Vector2i = cell - map.origin
			if (Rect2i(Vector2i.ZERO, map.size).has_point(in_grid) and not came_from.has(cell)
					and map.is_open_at(in_grid.y * map.size.x + in_grid.x)):
				came_from[cell] = queue[at]
				queue.append(cell)
		at += 1
	var cells: Array[Vector2i] = []
	if came_from.has(to):
		var cell: Vector2i = to
		while cell != from:
			cells.append(cell)
			cell = came_from[cell]
		cells.reverse()
	return cells


func _first_floor(leg: Dictionary) -> Vector2:
	for step: Dictionary in leg["steps"]:
		var move: Dictionary = step["move"]
		if move["kind"] == "jump":
			return Vector2(float(move["x"]), float(move["y"]))
	return Vector2.ZERO
