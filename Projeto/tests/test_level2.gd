# Checks level 2, gluttony, built from its text map: what it holds, its cannons, and that the man and every glutton land.
extends "res://tests/support/player_test.gd"

const Checks = preload("res://tests/support/level_camera_checks.gd")
const SCENE_PATH: String = "res://scenes/levels/gluttony/level2.tscn"
const MAP_PATH: String = "res://scenes/levels/gluttony/builders/level2.txt"
## Two seconds: long enough for anything put a little over its floor to land.
const SETTLE_FRAMES: int = 120
## How far, in px, a glutton may be from where the map stands it once it has landed: it may patrol a little.
const LANDED_DROP: float = 4.0


func _initialize() -> void:
	# The headless window is 64 × 64, which the stretch makes a 1920 × 1920 screen.
	await process_frame
	root.size = Vector2i(int(ProjectSettings.get_setting("display/window/size/viewport_width")),
			int(ProjectSettings.get_setting("display/window/size/viewport_height")))
	await process_frame
	var level: Node = (load(SCENE_PATH) as PackedScene).instantiate()
	root.add_child(level)
	await process_frame
	var results: Array[bool] = []
	var map: String = FileAccess.get_file_as_string(MAP_PATH).split("---", true, 1)[1]
	results.append(_the_scene_holds_what_the_map_says(level, map))
	var tiles: TileMapLayer = level.get_node("Tiles") as TileMapLayer
	results.append(_every_vent_blows_off_its_rock(level, tiles))
	var zones: Array[CameraZone] = Checks.zones_of(level)
	var camera: GameCamera = level.get_node("GameCamera") as GameCamera
	for check: Array in [Checks.overlapping_zones_differ_in_area(zones),
			Checks.every_floor_is_in_a_zone(tiles, zones),
			Checks.no_zone_shows_another_path(tiles, zones, camera),
			Checks.every_zone_shows_wall_past_its_sides(tiles, zones, camera),
			Checks.every_floor_is_the_lower_limit(tiles, zones)]:
		results.append(report(check[0], check[1]))
	var posts: Dictionary[Glutton, float] = {}
	for node: Node in level.get_node("Gluttons").get_children():
		posts[node as Glutton] = (node as Glutton).global_position.y
	await wait_frames(SETTLE_FRAMES)
	results.append(_every_glutton_stands_where_the_map_puts_it(posts))
	var player: Player = level.get_node("Player") as Player
	results.append(report(player.is_on_floor(), "The man stands on the floor at the start"))
	level.queue_free()
	await process_frame
	finish(results)


func _the_scene_holds_what_the_map_says(level: Node, map: String) -> bool:
	var spike_tiles: int = 0
	for node: Node in level.get_node("Spikes").get_children():
		spike_tiles += (node as LethalSpikes).width_tiles
	var collapsing_tiles: int = 0
	for node: Node in level.get_node("CollapsingPlatforms").get_children():
		collapsing_tiles += (node as CollapsingPlatform).width_tiles
	var bush_tiles: int = map.count("^") + map.count("<") + map.count(">")
	var vents: int = map.count("n") + map.count("s") + map.count("e") + map.count("w")
	var expected: Array[int] = [map.count("g"), bush_tiles, map.count("="), vents, 2, 2, 1]
	var found: Array[int] = [level.get_node("Gluttons").get_child_count(), spike_tiles, collapsing_tiles,
			level.get_node("WindVents").get_child_count(), level.get_node("Gates").get_child_count(),
			level.get_node("GateUnlockers").get_child_count(), level.get_tree().get_nodes_in_group(PhaseExit.GROUP).size()]
	return report(found == expected and not expected.has(0), "Contents: gluttons, spike tiles, collapsing tiles, "
			+ "wind cannons, gates, keys, exits %s, the map says %s" % [found, expected])


## Each wind cannon has rock right behind its mouth and air right in front of it.
func _every_vent_blows_off_its_rock(level: Node, tiles: TileMapLayer) -> bool:
	var wrong: Array[String] = []
	for node: Node in level.get_node("WindVents").get_children():
		var vent: WindVent = node as WindVent
		var way: Vector2 = vent.get_blow_direction()
		var behind: Vector2i = tiles.local_to_map(tiles.to_local(vent.global_position - way * 24.0))
		var ahead: Vector2i = tiles.local_to_map(tiles.to_local(vent.global_position + way * 24.0))
		if tiles.get_cell_source_id(behind) == -1 or tiles.get_cell_source_id(ahead) != -1:
			wrong.append(String(vent.name))
	return report(wrong.is_empty(), "Every wind cannon blows off its rock into air %s" % [wrong])


func _every_glutton_stands_where_the_map_puts_it(posts: Dictionary[Glutton, float]) -> bool:
	var fallen: Array[String] = []
	for glutton: Glutton in posts:
		if not glutton.is_on_floor() or absf(glutton.global_position.y - posts[glutton]) > LANDED_DROP:
			fallen.append("%s %.0f -> %.0f" % [glutton.name, posts[glutton], glutton.global_position.y])
	return report(fallen.is_empty(), "Every glutton stands where the map puts it %s" % [fallen])
