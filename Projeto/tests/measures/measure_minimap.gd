extends "res://tests/support/menu_test.gd"

const BigMap := preload("res://scenes/screens/level_map/big_map.gd")
const LevelMap := preload("res://scenes/screens/level_map/level_map.gd")
const LevelMaps := preload("res://scenes/screens/level_map/level_maps.gd")
const MapDiscovery := preload("res://scenes/screens/level_map/map_discovery.gd")
const MapTexture := preload("res://scenes/screens/level_map/map_texture.gd")
const Minimap := preload("res://scenes/screens/level_map/minimap.gd")
const LEVEL_PATH: String = "res://scenes/levels/lust/level1_lit.tscn"
const SAVE_PATH: String = "user://measure_minimap.cfg"
const WINDOW_SIZE: Vector2i = Vector2i(1920, 1080)
const SCREEN_LINE: String = "uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap, repeat_disable;"
const BLUR_READ: String = "textureLod(screen, uv + offset * uv_per_px, blur_level).rgb"
const WALKED_CELLS: int = 400
const MEASURED_FRAMES: int = 100
const ROUNDS: int = 25
const SETTLE_FRAMES: int = 15
const FRAME: float = 1.0 / 60.0
const MS_PER_SECOND: float = 1000.0


func _initialize() -> void:
	await process_frame
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	DisplayServer.window_set_size(WINDOW_SIZE)
	Engine.max_fps = 0
	var entry: LevelEntry = LevelEntry.new()
	entry.title = "Level 1"
	entry.scene = load(LEVEL_PATH) as PackedScene
	var entries: Array[LevelEntry] = [entry]
	var main: Node = await new_main(entries)
	(root.get_node(^"GameState") as GameProgress).mark_event(&"map_lesson")
	main.call(&"_play_level", 0, 1)
	while main.call(&"is_changing"):
		await process_frame
	var level: Level = level_in(main) as Level
	_time_the_parts(level)
	_time_the_restart(main, level)
	await _time_the_frames(main)
	await _time_the_big_map(main)
	await remove_main(main)
	finish([] as Array[bool])


func _time_the_parts(level: Level) -> void:
	var tiles: TileMapLayer = level.get_rock_tiles()
	var start: int = Time.get_ticks_usec()
	var rocks: RockMap = RockMap.new(tiles)
	var rocks_usec: int = Time.get_ticks_usec() - start
	var maps: LevelMaps = LevelMaps.new()
	var map: MapDiscovery = maps.open(&"measured", rocks)
	start = Time.get_ticks_usec()
	var painted: MapTexture = MapTexture.new(map)
	var paint_usec: int = Time.get_ticks_usec() - start
	var walk: PackedInt64Array = []
	var advance: PackedInt64Array = []
	for cell: Vector2i in _a_walk(map, rocks.cell_at(level.get_man_body().global_position)):
		start = Time.get_ticks_usec()
		var changed: PackedInt32Array = map.walk_to(cell)
		walk.append(Time.get_ticks_usec() - start)
		painted.reveal(changed)
		for _frame: int in 6:
			start = Time.get_ticks_usec()
			painted.advance(1.0 - exp(-5.0 * FRAME))
			advance.append(Time.get_ticks_usec() - start)
	start = Time.get_ticks_usec()
	var saved: Dictionary = maps.to_save()
	var save_usec: int = Time.get_ticks_usec() - start
	start = Time.get_ticks_usec()
	_rebuild(rocks, saved)
	var restore_usec: int = Time.get_ticks_usec() - start
	print("level 1: %s cells; reading the rocks %d us, the texture %d us, opening again from a save %d us" % [
			map.size, rocks_usec, paint_usec, restore_usec])
	print("one new cell of %d walked: %.0f us on average, %d at most; the reveal's frame %.0f us on average, %d at most" % [
			walk.size(), _mean(walk), _most(walk), _mean(advance), _most(advance)])
	print("putting the map in the save: %d us, %d characters" % [save_usec, var_to_str(saved).length()])
	_time_the_whole_map(level, rocks)


func _time_the_whole_map(level: Level, rocks: RockMap) -> void:
	var maps: LevelMaps = LevelMaps.new()
	var map: MapDiscovery = maps.open(&"measured", rocks)
	var all: Array[Vector2i] = _a_walk(map, rocks.cell_at(level.get_man_body().global_position), map.size.x * map.size.y)
	for cell: Vector2i in all:
		map.walk_to(cell)
	var file: SaveFile = SaveFile.new()
	file.path = SAVE_PATH
	var start: int = Time.get_ticks_usec()
	file.write_run({"deaths": 0})
	var without_usec: int = Time.get_ticks_usec() - start
	start = Time.get_ticks_usec()
	file.write_run({"deaths": 0}, maps.to_save())
	var with_usec: int = Time.get_ticks_usec() - start
	var bytes: int = FileAccess.get_file_as_bytes(file.get_run_path()).size()
	for path: String in [file.get_run_path(), file.get_run_path() + SaveFile.COPY_SUFFIX]:
		DirAccess.remove_absolute(path)
	print("all of level 1 walked, %d cells: the run's file takes %d us to write, %d without the map, and %d bytes" % [
			all.size(), with_usec, without_usec, bytes])


func _time_the_restart(main: Node, level: Level) -> void:
	var map: LevelMap = main.get_node(^"%LevelMap") as LevelMap
	var start: int = Time.get_ticks_usec()
	map.follow(level)
	print("opening the same level again, as a death does: %d us" % (Time.get_ticks_usec() - start))


func _rebuild(rocks: RockMap, saved: Dictionary) -> void:
	var loaded: LevelMaps = LevelMaps.new()
	loaded.from_save(saved)
	MapTexture.new(loaded.open(&"measured", rocks))


func _time_the_frames(main: Node) -> void:
	var minimap: Minimap = main.get_node(^"%Minimap") as Minimap
	var cave: ColorRect = minimap.get_node(^"%Cave") as ColorRect
	var material: ShaderMaterial = cave.material as ShaderMaterial
	var blurred: Shader = material.shader
	var plain: Shader = Shader.new()
	plain.code = blurred.code.replace(SCREEN_LINE, "").replace(BLUR_READ, "vec3(0.0)")
	material.set_shader_parameter(&"blur", 12.0)
	var viewport: RID = root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(viewport, true)
	print("window %s, %d rounds of %d frames each, vsync off; medians" % [DisplayServer.window_get_size(), ROUNDS,
			MEASURED_FRAMES])
	var none: Array[Vector3] = []
	var with_blur: Array[Vector3] = []
	var without_blur: Array[Vector3] = []
	for _round: int in ROUNDS:
		_let_the_map_run(main, false)
		none.append(await _measure(viewport))
		_let_the_map_run(main, true)
		with_blur.append(await _measure(viewport))
		material.shader = plain
		material.set_shader_parameter(&"blur", 0.0)
		without_blur.append(await _measure(viewport))
		material.shader = blurred
		material.set_shader_parameter(&"blur", 12.0)
	print("minimap | frame ms | render CPU ms | render GPU ms")
	_print_medians("none", none, [])
	_print_medians("with blur", with_blur, none)
	_print_medians("without blur", without_blur, none)


func _time_the_big_map(main: Node) -> void:
	main.set(&"pause_on_focus_loss", false)
	await play_through_the_opening(main)
	var big_map: BigMap = main.get_node(^"%BigMap") as BigMap
	var viewport: RID = root.get_viewport_rid()
	var bare: Array[Vector3] = []
	var game: Array[Vector3] = []
	var still: Array[Vector3] = []
	var open: Array[Vector3] = []
	var opening: Array[Vector3] = []
	for _round: int in ROUNDS:
		_let_the_map_run(main, false)
		bare.append(await _measure(viewport))
		_let_the_map_run(main, true)
		game.append(await _measure(viewport))
		paused = true
		still.append(await _measure(viewport))
		big_map.open()
		opening.append(await _measure_while(viewport, func() -> bool: return big_map.get_growth() < 1.0))
		open.append(await _measure(viewport))
		big_map.close()
		while big_map.visible or paused:
			await process_frame
	print("big map | frame ms | render CPU ms | render GPU ms")
	_print_medians("the game, without the minimap", bare, [])
	_print_medians("the game, with the minimap", game, bare)
	_print_medians("stopped, with the minimap", still, [])
	_print_medians("the big map opening", opening, still)
	_print_medians("the big map open", open, still)


func _let_the_map_run(main: Node, on: bool) -> void:
	var minimap: Minimap = main.get_node(^"%Minimap") as Minimap
	minimap.visible = on
	for part: Node in [minimap, main.get_node(^"%LevelMap")]:
		part.process_mode = Node.PROCESS_MODE_PAUSABLE if on else Node.PROCESS_MODE_DISABLED


func _measure_while(viewport: RID, goes_on: Callable) -> Vector3:
	var cpu: float = 0.0
	var gpu: float = 0.0
	var frames: int = 0
	var start: int = Time.get_ticks_usec()
	while goes_on.call():
		await process_frame
		cpu += RenderingServer.viewport_get_measured_render_time_cpu(viewport)
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(viewport)
		frames += 1
	return Vector3(float(Time.get_ticks_usec() - start) / MS_PER_SECOND, cpu, gpu) / maxi(frames, 1)


func _measure(viewport: RID) -> Vector3:
	for _frame: int in SETTLE_FRAMES:
		await process_frame
	var cpu: float = 0.0
	var gpu: float = 0.0
	var start: int = Time.get_ticks_usec()
	for _frame: int in MEASURED_FRAMES:
		await process_frame
		cpu += RenderingServer.viewport_get_measured_render_time_cpu(viewport)
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(viewport)
	var frame_ms: float = float(Time.get_ticks_usec() - start) / MS_PER_SECOND
	return Vector3(frame_ms, cpu, gpu) / MEASURED_FRAMES


func _print_medians(what: String, costs: Array[Vector3], base: Array[Vector3]) -> void:
	var line: String = what
	for axis: int in 3:
		var values: Array[float] = []
		var more: Array[float] = []
		for index: int in costs.size():
			values.append(costs[index][axis])
			if not base.is_empty():
				more.append(costs[index][axis] - base[index][axis])
		line += " | %.3f" % _median(values)
		line += " (%+.3f)" % _median(more) if not more.is_empty() else ""
	print(line)


func _median(values: Array[float]) -> float:
	values.sort()
	@warning_ignore("integer_division")
	return values[values.size() / 2]


func _a_walk(map: MapDiscovery, from: Vector2i, most: int = WALKED_CELLS) -> Array[Vector2i]:
	var walk: Array[Vector2i] = [from]
	var been: Dictionary[Vector2i, bool] = {from: true}
	var at: int = 0
	while at < walk.size() and walk.size() < most:
		for way: Vector2i in [Vector2i.RIGHT, Vector2i.UP, Vector2i.LEFT, Vector2i.DOWN]:
			var cell: Vector2i = walk[at] + way
			var in_grid: Vector2i = cell - map.origin
			if (in_grid.x >= 0 and in_grid.y >= 0 and in_grid.x < map.size.x and in_grid.y < map.size.y
					and not been.has(cell) and map.is_open_at(in_grid.y * map.size.x + in_grid.x)):
				been[cell] = true
				walk.append(cell)
		at += 1
	return walk


func _mean(values: PackedInt64Array) -> float:
	var sum: float = 0.0
	for value: int in values:
		sum += value
	return sum / maxi(values.size(), 1)


func _most(values: PackedInt64Array) -> int:
	var most: int = 0
	for value: int in values:
		most = maxi(most, value)
	return most
