extends "res://tests/support/menu_test.gd"

const LevelMap := preload("res://scenes/screens/level_map/level_map.gd")
const MapDiscovery := preload("res://scenes/screens/level_map/map_discovery.gd")
const MapLesson := preload("res://scenes/levels/map_lesson/map_lesson.gd")
const Minimap := preload("res://scenes/screens/level_map/minimap.gd")
const LEVEL_PATH: String = "res://scenes/levels/lust/level1.tscn"
const SCREEN: Vector2i = Vector2i(1920, 1080)
const HALF_A_TILE: Vector2 = Vector2(0.0, -24.0)


func main_in_the_level(events: Array[StringName] = [], has_the_map: bool = true) -> Node:
	var entry: LevelEntry = LevelEntry.new()
	entry.title = "Level"
	entry.scene = load(LEVEL_PATH) as PackedScene
	var entries: Array[LevelEntry] = [entry]
	var main: Node = await new_main(entries)
	root.size = SCREEN
	await wait_frames(1)
	var progress: GameProgress = root.get_node(^"GameState") as GameProgress
	for event: StringName in events:
		progress.mark_event(event)
	if has_the_map:
		progress.mark_event(MapLesson.EVENT)
	main.call(&"_play_level", 0, 1)
	await wait_for_the_change(main)
	await play_through_the_opening(main)
	await wait_until_on_floor((level_in(main) as Level).player)
	if has_the_map:
		await wait_until(func() -> bool: return minimap_of(main).get_opacity() >= 1.0)
	await wait_frames(3)
	return main


func minimap_of(main: Node) -> Minimap:
	return main.get_node(^"%Minimap") as Minimap


func map_of(main: Node) -> LevelMap:
	return main.get_node(^"%LevelMap") as LevelMap


func uniform(minimap: Minimap, uniform_name: StringName) -> Variant:
	return ((minimap.get_node(^"%Cave") as ColorRect).material as ShaderMaterial).get_shader_parameter(uniform_name)


func show_to_him(map: LevelMap, point: Vector2) -> void:
	var discovery: MapDiscovery = map.get_discovery()
	var place: Vector2 = map.place_of(point)
	map.get_painted().reveal(discovery.walk_to(Vector2i(place.floor()) + discovery.origin))
	await wait_until(func() -> bool: return not map.get_painted().is_moving())


func bring_him_to(main: Node, point: Vector2) -> void:
	var player: Player = (level_in(main) as Level).player
	player.global_position = point
	player.velocity = Vector2.ZERO
	player.reset_physics_interpolation()
	await wait_until_on_floor(player)
