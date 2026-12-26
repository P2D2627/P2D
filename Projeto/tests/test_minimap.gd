extends "res://tests/support/menu_test.gd"

const DrawnTiles := preload("res://tests/support/drawn_tiles.gd")
const LevelMap := preload("res://scenes/screens/level_map/level_map.gd")
const MapDiscovery := preload("res://scenes/screens/level_map/map_discovery.gd")
const MapTexture := preload("res://scenes/screens/level_map/map_texture.gd")
const Minimap := preload("res://scenes/screens/level_map/minimap.gd")
const COIN_COUNTER: PackedScene = preload("res://scenes/screens/coin_counter/coin_counter.tscn")
const LEVEL_PATH: String = "res://scenes/levels/lust/level1.tscn"
const SCREENS: Array[Vector2i] = [Vector2i(1920, 1080), Vector2i(1920, 1200), Vector2i(1440, 1080), Vector2i(2560, 1080)]
const A_SOURCE: StringName = &"test_minimap"
const STEP: float = 0.08
const CLOSE: float = 0.01
const HALL: PackedStringArray = [
	"##############################",
	"#............................#",
	"##############################",
]


func _initialize() -> void:
	await process_frame
	var results: Array[bool] = []
	results.append(_the_picture_of_the_map())
	results.append(_the_reveal_is_continuous())
	var main: Node = await _main_in_the_level()
	results.append(await _it_follows_the_man(main))
	results.append(await _it_hides_with_the_hud(main))
	results.append(await _its_smoke_stays_still_when_asked(main))
	results.append(await _it_stops_with_the_pause(main))
	results.append(await _it_keeps_to_the_corner(main))
	results.append(await _it_goes_with_the_level(main))
	await remove_main(main)
	finish(results)


func _the_picture_of_the_map() -> bool:
	var map: MapDiscovery = _hall()
	map.walk_to(Vector2i(1, 1))
	var painted: MapTexture = MapTexture.new(map)
	var image: Image = painted.texture.get_image()
	var wrong: int = 0
	for y: int in map.size.y:
		for x: int in map.size.x:
			var index: int = y * map.size.x + x
			var texel: Color = image.get_pixel(x, y)
			if absf(texel.r - (1.0 if map.is_open_at(index) else 0.0)) > CLOSE or absf(texel.g - map.seen_at(index)) > CLOSE:
				wrong += 1
	return report(wrong == 0 and image.get_size() == map.size and not painted.is_moving(),
			"a map opens with all he knows at once, one texel per cell: %s for %s cells, %d wrong"
			% [image.get_size(), map.size, wrong])


func _the_reveal_is_continuous() -> bool:
	var map: MapDiscovery = _hall()
	map.walk_to(Vector2i(1, 1))
	var painted: MapTexture = MapTexture.new(map)
	var changed: PackedInt32Array = map.walk_to(Vector2i(20, 1))
	painted.reveal(changed)
	painted.reveal(changed)
	var biggest: float = 0.0
	var went_back: bool = false
	var steps: int = 0
	while painted.is_moving() and steps < MAX_FRAMES:
		var before: PackedFloat32Array = _shown(painted, map)
		painted.advance(STEP)
		steps += 1
		var after: PackedFloat32Array = _shown(painted, map)
		for index: int in after.size():
			biggest = maxf(biggest, after[index] - before[index])
			went_back = went_back or after[index] < before[index]
	var off: float = 0.0
	var image: Image = painted.get(&"_image") as Image
	for index: int in map.size.x * map.size.y:
		off = maxf(off, absf(painted.shown_at(index) - map.seen_at(index)))
		@warning_ignore("integer_division")
		off = maxf(off, absf(image.get_pixel(index % map.size.x, index / map.size.x).g - map.seen_at(index)))
	return report(steps > 10 and steps < MAX_FRAMES and biggest <= STEP + CLOSE and not went_back and off < CLOSE,
			("what he finds comes in over %d frames, by %.3f at most in one (expected %.2f or less), never back %s, "
			+ "and ends %.4f from what he saw") % [steps, biggest, STEP, not went_back, off])


func _it_follows_the_man(main: Node) -> bool:
	var minimap: Minimap = _minimap_of(main)
	var level: Level = level_in(main) as Level
	var map: LevelMap = main.get_node(^"%LevelMap") as LevelMap
	var shown: bool = minimap.is_shown()
	var tiles: TileMapLayer = level.get_rock_tiles()
	var expected: Vector2 = (tiles.to_local(level.get_man_body().global_position) / Vector2(tiles.tile_set.tile_size)
			- Vector2(map.get_discovery().origin))
	var off: float = (_uniform(minimap, &"place") as Vector2).distance_to(expected)
	var before: Vector2 = _uniform(minimap, &"place")
	var player: Player = level.player
	player.global_position += Vector2(96.0, -96.0)
	player.reset_physics_interpolation()
	await wait_frames(2)
	var moved: Vector2 = _uniform(minimap, &"place") - before
	var cells_wide: int = (_uniform(minimap, &"cells") as Texture2D).get_width()
	return report(shown and off < 0.1 and absf(moved.x - 2.0) < 0.3 and moved.y < -1.5
			and cells_wide == map.get_discovery().size.x,
			("in the level it shows %s, %.3f cells from the man (expected 0); moved by 2 cells right and 2 up, it "
			+ "moves by %s") % [shown, off, moved])


func _it_hides_with_the_hud(main: Node) -> bool:
	var minimap: Minimap = _minimap_of(main)
	var hud: SoulHud = _hud_of(main)
	call_group(&"hidden_during_dialogue", &"set_visible", false)
	await process_frame
	var in_a_talk: bool = minimap.is_shown()
	call_group(&"hidden_during_dialogue", &"set_visible", true)
	await process_frame
	var after_the_talk: bool = minimap.is_shown()
	hud.hold_hidden(A_SOURCE)
	await wait_frames(2)
	var held: float = _uniform(minimap, &"opacity")
	var cave: CanvasItem = minimap.get_node(^"%Cave") as CanvasItem
	var drawn: bool = cave.visible
	hud.release_hidden(A_SOURCE)
	var back: bool = await wait_until(func() -> bool:
		return float(_uniform(minimap, &"opacity")) >= 1.0 and cave.visible)
	return report(not in_a_talk and after_the_talk and held == 0.0 and not drawn and back,
			("in a talk it shows %s, after it %s; with the soul bar held hidden its opacity is %.2f, its cave is "
			+ "drawn %s, and it comes back %s") % [in_a_talk, after_the_talk, held, drawn, back])


func _its_smoke_stays_still_when_asked(main: Node) -> bool:
	var minimap: Minimap = _minimap_of(main)
	var motion_was: bool = settings.is_reduce_motion_on()
	var background_was: bool = settings.is_background_motion_on()
	settings.set_reduce_motion(false)
	settings.set_background_motion(true)
	var drifts: float = await _smoke_moves(minimap)
	settings.set_reduce_motion(true)
	var held: float = await _smoke_moves(minimap)
	settings.set_reduce_motion(false)
	settings.set_background_motion(false)
	var held_behind: float = await _smoke_moves(minimap)
	settings.set_reduce_motion(motion_was)
	settings.set_background_motion(background_was)
	return report(drifts > 0.0 and held == 0.0 and held_behind == 0.0,
			("its smoke drifts by %.3f, by %.3f with Reduce motion and by %.3f without Background motion "
			+ "(expected some, 0, 0)") % [drifts, held, held_behind])


func _it_stops_with_the_pause(main: Node) -> bool:
	var minimap: Minimap = _minimap_of(main)
	var map: LevelMap = main.get_node(^"%LevelMap") as LevelMap
	var changed: PackedInt32Array = map.get_discovery().walk_to(_farthest_seen(map.get_discovery()))
	map.get_painted().reveal(changed)
	await wait_frames(2)
	var moving: bool = map.get_painted().is_moving()
	paused = true
	await wait_frames(2)
	var before: Array = [_shown(map.get_painted(), map.get_discovery()), _uniform(minimap, &"place"),
			_uniform(minimap, &"phase")]
	await wait_frames(10)
	var after: Array = [_shown(map.get_painted(), map.get_discovery()), _uniform(minimap, &"place"),
			_uniform(minimap, &"phase")]
	paused = false
	var ends: bool = await wait_until(func() -> bool: return not map.get_painted().is_moving())
	return report(moving and before == after and ends,
			"paused while %d cells come in, all stays as it was %s, and they come in after it %s"
			% [changed.size(), before == after, ends])


func _it_keeps_to_the_corner(main: Node) -> bool:
	var minimap: Minimap = _minimap_of(main)
	var disc: Control = minimap.get_node(^"%Disc") as Control
	var counter: CanvasLayer = COIN_COUNTER.instantiate() as CanvasLayer
	counter.set_script(null)
	root.add_child(counter)
	var count: Control = counter.get_node(^"%Count") as Control
	var radius: float = _uniform(minimap, &"radius")
	var inside: bool = true
	var clear: float = INF
	var shown: Array[Vector2] = []
	var game_aspect: Window.ContentScaleAspect = root.content_scale_aspect
	for aspect: Window.ContentScaleAspect in [game_aspect, Window.CONTENT_SCALE_ASPECT_EXPAND]:
		root.content_scale_aspect = aspect
		for screen: Vector2i in SCREENS:
			root.size = screen
			await wait_frames(2)
			var seen: Rect2 = root.get_visible_rect()
			var middle: Vector2 = disc.get_global_rect().get_center()
			inside = (inside and seen.encloses(Rect2(middle - Vector2.ONE * radius, Vector2.ONE * radius * 2.0))
					and middle.x > seen.get_center().x and middle.y < seen.get_center().y)
			clear = minf(clear, count.get_global_rect().position.y - middle.y - radius)
			shown.append(seen.size)
	root.content_scale_aspect = game_aspect
	counter.queue_free()
	await process_frame
	return report(inside and clear >= 0.0,
			"with %s of the game on screen it stays whole in the top right corner %s, and the coin counter is %.0f px below it (expected 0 or more)"
			% [shown, inside, clear])


func _it_goes_with_the_level(main: Node) -> bool:
	var minimap: Minimap = _minimap_of(main)
	var before: bool = minimap.is_shown()
	main.call(&"_on_main_menu_requested")
	await wait_for_the_change(main)
	var in_the_menu: bool = minimap.is_shown()
	return report(before and not in_the_menu, "in the level it shows %s, back in the menu %s" % [before, in_the_menu])


func _main_in_the_level() -> Node:
	var entry: LevelEntry = LevelEntry.new()
	entry.title = "Level"
	entry.scene = load(LEVEL_PATH) as PackedScene
	var entries: Array[LevelEntry] = [entry]
	var main: Node = await new_main(entries)
	root.size = SCREENS[0]
	(root.get_node(^"GameState") as GameProgress).mark_event(&"map_lesson")
	main.call(&"_play_level", 0, 1)
	await wait_for_the_change(main)
	await play_through_the_opening(main)
	await wait_until_on_floor((level_in(main) as Level).player)
	var minimap: Minimap = _minimap_of(main)
	await wait_until(func() -> bool: return minimap.get_opacity() >= 1.0)
	await wait_frames(3)
	return main


func _minimap_of(main: Node) -> Minimap:
	return main.get_node(^"%Minimap") as Minimap


func _hud_of(main: Node) -> SoulHud:
	for node: Node in level_in(main).find_children("*", "CanvasLayer", true, false):
		if node is SoulHud:
			return node as SoulHud
	return null


func _uniform(minimap: Minimap, uniform_name: StringName) -> Variant:
	return ((minimap.get_node(^"%Cave") as ColorRect).material as ShaderMaterial).get_shader_parameter(uniform_name)


func _smoke_moves(minimap: Minimap) -> float:
	await wait_frames(2)
	var before: Variant = _uniform(minimap, &"phase")
	await wait_frames(10)
	return float(_uniform(minimap, &"phase")) - (float(before) if before != null else 0.0)


func _farthest_seen(map: MapDiscovery) -> Vector2i:
	var farthest: int = -1
	var least: float = 1.0
	for index: int in map.seen_cells():
		if map.is_open_at(index) and map.seen_at(index) <= least:
			least = map.seen_at(index)
			farthest = index
	@warning_ignore("integer_division")
	return map.origin + Vector2i(farthest % map.size.x, farthest / map.size.x)


func _hall() -> MapDiscovery:
	var tiles: TileMapLayer = DrawnTiles.tiles_of(HALL)
	var map: MapDiscovery = MapDiscovery.new(RockMap.new(tiles))
	tiles.free()
	return map


func _shown(painted: MapTexture, map: MapDiscovery) -> PackedFloat32Array:
	var values: PackedFloat32Array = []
	for index: int in map.size.x * map.size.y:
		values.append(painted.shown_at(index))
	return values
