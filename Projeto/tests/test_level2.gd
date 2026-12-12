# Checks level 2, gluttony, built from its text map: what it holds, its cannons, and that the man and every glutton land.
extends "res://tests/support/player_test.gd"

const Checks = preload("res://tests/support/level_camera_checks.gd")
const SCENE_PATH: String = "res://scenes/levels/gluttony/level2.tscn"
const MAP_PATH: String = "res://scenes/levels/gluttony/builders/level2.txt"
## Two seconds: long enough for anything put a little over its floor to land.
const SETTLE_FRAMES: int = 120
## How far, in px, a glutton may be from where the map stands it once it has landed: it may patrol a little.
const LANDED_DROP: float = 4.0
const TILE: float = 48.0
## The dangers the man must see from a floor: up to this many tiles across and down, with no rock between.
const SEEN_ACROSS: int = 8
const SEEN_BELOW: int = 10
## How tall a glutton is, in px.
const GLUTTON_HEIGHT: float = 118.0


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
	results.append(_every_danger_under_him_is_on_the_screen(map, zones, camera))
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


## Standing on any floor, he sees the bushes and the gluttons' heads under him before he jumps.
func _every_danger_under_him_is_on_the_screen(map: String, zones: Array[CameraZone], camera: GameCamera) -> bool:
	var rows: PackedStringArray = map.strip_edges().split("\n")
	var hidden: Array[String] = []
	var floors: int = 0
	for y: int in range(1, rows.size() - 1):
		for x: int in rows[y].length():
			if "#^<>-=".contains(rows[y][x]) or not "#-=".contains(rows[y + 1][x]) or rows[y - 1][x] == "#":
				continue
			floors += 1
			var bottom: float = _screen_bottom(Vector2((x + 0.5) * TILE, (y + 1) * TILE - 1.0), zones, camera)
			for danger: Vector2i in _dangers_under(rows, Vector2i(x, y)):
				var top: float = danger.y * TILE + TILE / 2.0
				if rows[danger.y][danger.x] == "g":
					top = (danger.y + 1) * TILE - GLUTTON_HEIGHT + TILE / 2.0
				if top > bottom:
					hidden.append("%s from %s" % [danger, Vector2i(x, y)])
	return report(floors > 0 and hidden.is_empty(), "%d floors, dangers under them off the screen: %s"
			% [floors, hidden if not hidden.is_empty() else "none"])


## The lowest the screen shows, in px, with the man still at feet: in the smallest of the zones he is in.
func _screen_bottom(feet: Vector2, zones: Array[CameraZone], camera: GameCamera) -> float:
	var smallest: CameraZone = null
	for zone: CameraZone in zones:
		if zone.has_point(feet) and (smallest == null or zone.get_area() < smallest.get_area()):
			smallest = zone
	if smallest == null:
		return -INF
	var view_zoom: float = camera.get_zone_view(smallest)["zoom"]
	var centres: GameCamera.CentreRange = camera._centre_range_in(smallest, view_zoom)
	return clampf(feet.y, centres.low.y, centres.high.y) + camera.get_viewport_rect().size.y / (2.0 * view_zoom)


## The bushes and gluttons in reach of a jump down from cell, with no rock in between.
func _dangers_under(rows: PackedStringArray, cell: Vector2i) -> Array[Vector2i]:
	var dangers: Array[Vector2i] = []
	for y: int in range(cell.y + 1, mini(cell.y + SEEN_BELOW, rows.size() - 1) + 1):
		for x: int in range(maxi(cell.x - SEEN_ACROSS, 0), mini(cell.x + SEEN_ACROSS, rows[y].length() - 1) + 1):
			if "^<>g".contains(rows[y][x]) and _sees(rows, cell, Vector2i(x, y)):
				dangers.append(Vector2i(x, y))
	return dangers


func _sees(rows: PackedStringArray, from: Vector2i, to: Vector2i) -> bool:
	var steps: int = 3 * maxi(absi(to.x - from.x), absi(to.y - from.y))
	for step: int in range(1, steps):
		var at: Vector2i = Vector2i((Vector2(from) + Vector2(0.5, 0.5)).lerp(Vector2(to) + Vector2(0.5, 0.5),
				float(step) / steps))
		if rows[at.y][at.x] == "#":
			return false
	return true


func _every_glutton_stands_where_the_map_puts_it(posts: Dictionary[Glutton, float]) -> bool:
	var fallen: Array[String] = []
	for glutton: Glutton in posts:
		if not glutton.is_on_floor() or absf(glutton.global_position.y - posts[glutton]) > LANDED_DROP:
			fallen.append("%s %.0f -> %.0f" % [glutton.name, posts[glutton], glutton.global_position.y])
	return report(fallen.is_empty(), "Every glutton stands where the map puts it %s" % [fallen])
