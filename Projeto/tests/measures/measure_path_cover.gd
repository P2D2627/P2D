extends "res://tests/support/player_test.gd"

const LevelStretches := preload("res://scenes/others/path_cover/level_stretches.gd")
const PathCover := preload("res://scenes/others/path_cover/path_cover.gd")
const PathRule := preload("res://scenes/others/path_cover/path_rule.gd")
const LEVELS: PackedStringArray = [
	"res://scenes/levels/lust/level1_lit.tscn",
	"res://scenes/levels/gluttony/level2_lit.tscn",
	"res://scenes/levels/greed/level3_lit.tscn",
]
const WINDOW_SIZE: Vector2i = Vector2i(1920, 1080)
const READY_FRAMES: int = 90
const SETTLE_FRAMES: int = 6
const MEASURED_FRAMES: int = 40
const ROUNDS: int = 15
const CALLS: int = 400
const RESTARTS: int = 15
const MS_PER_SECOND: float = 1000.0

const BLANK_MASK: String = "shader_type canvas_item; render_mode unshaded; void fragment() { COLOR = vec4(1.0); }"

enum Drawn { NOTHING, COVER, COVER_AND_BLANK_MASK, COVER_AND_MASK }


func _initialize() -> void:
	await process_frame
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	DisplayServer.window_set_size(WINDOW_SIZE)
	Engine.max_fps = 0
	print("%s, window %s" % [RenderingServer.get_video_adapter_name(), DisplayServer.window_get_size()])
	for path: String in LEVELS:
		var level: Level = (load(path) as PackedScene).instantiate() as Level
		root.add_child(level)
		level.player.god_mode = true
		await wait_frames(READY_FRAMES)
		print(path.get_file())
		_time_the_start(level)
		_time_a_frame(level)
		await _time_the_drawing(level.get_path_cover())
		level.queue_free()
		await wait_frames(SETTLE_FRAMES)
	finish([] as Array[bool])


func _time_the_start(level: Level) -> void:
	var tiles: TileMapLayer = level.get_rock_tiles()
	var first: PackedFloat64Array = []
	var again: PackedFloat64Array = []
	for _restart: int in RESTARTS:
		for times: PackedFloat64Array in [first, again]:
			if times == first:
				PathCover._checked_keys.clear()
			var start: int = Time.get_ticks_usec()
			var cover: PathCover = Level.PATH_COVER_SCENE.instantiate() as PathCover
			level.add_child(cover)
			cover.set_up(level.stretches, tiles, level.get_man_body(), level._get_gates())
			times.append((Time.get_ticks_usec() - start) / MS_PER_SECOND)
			cover.free()
	print("  start: %.2f ms the first time, which checks the rock; %.2f ms after a death" % [_median(first), _median(again)])


func _time_a_frame(level: Level) -> void:
	var cover: PathCover = level.get_path_cover()
	var still: PackedFloat64Array = []
	var fading: PackedFloat64Array = []
	var rule: PackedFloat64Array = []
	var rules: PathRule = PathRule.new(level.stretches)
	var cells: Array[Vector2i] = _some_cells(level.stretches)
	for cell: Vector2i in cells:
		var start: int = Time.get_ticks_usec()
		cover._process(0.0)
		still.append(Time.get_ticks_usec() - start)
		start = Time.get_ticks_usec()
		rules.look_from([cell] as Array[Vector2i], {} as Dictionary[int, bool])
		rule.append(Time.get_ticks_usec() - start)
		for label: int in rules.shown:
			cover._changing[label] = true
		start = Time.get_ticks_usec()
		cover._process(0.0)
		fading.append(Time.get_ticks_usec() - start)
		cover._changing.clear()
	print("  script, us (median, worst of %d): still %s, a new tile's rule %s, a fading frame %s"
			% [CALLS, _median_and_worst(still), _median_and_worst(rule), _median_and_worst(fading)])


func _time_the_drawing(cover: PathCover) -> void:
	var mask: SubViewport = cover.get_node(^"%Mask") as SubViewport
	for viewport: RID in [root.get_viewport_rid(), mask.get_viewport_rid()]:
		RenderingServer.viewport_set_measure_render_time(viewport, true)
	var material: ShaderMaterial = (cover.get_node(^"%MaskRect") as ColorRect).material as ShaderMaterial
	var shader: Shader = material.shader
	var blank: Shader = Shader.new()
	blank.code = BLANK_MASK
	var costs: Array[Array] = [[], [], [], []]
	paused = true
	for _round: int in ROUNDS:
		for drawn: int in Drawn.values():
			cover.enabled = drawn != Drawn.NOTHING
			material.shader = blank if drawn == Drawn.COVER_AND_BLANK_MASK else shader
			costs[drawn].append(await _measure(cover, mask, drawn >= Drawn.COVER_AND_BLANK_MASK))
	paused = false
	print("  drawing, medians of %d rounds of %d frames: frame ms | render CPU ms | GPU ms of the screen | GPU ms of the mask, over no cover" % [ROUNDS, MEASURED_FRAMES])
	for drawn: int in Drawn.values():
		var line: String = "    %s" % ["no cover", "cover", "cover and a blank mask, each frame", "cover and mask, each frame"][drawn]
		for axis: int in 4:
			var values: PackedFloat64Array = []
			var more: PackedFloat64Array = []
			for index: int in ROUNDS:
				values.append(costs[drawn][index][axis])
				more.append(costs[drawn][index][axis] - costs[Drawn.NOTHING][index][axis])
			line += " | %.3f (%+.3f)" % [_median(values), _median(more)]
		print(line)


func _measure(cover: PathCover, mask: SubViewport, redraws: bool) -> Vector4:
	for _frame: int in SETTLE_FRAMES:
		cover._mask_is_old = redraws
		await process_frame
	var cost: Vector4 = Vector4.ZERO
	var start: int = Time.get_ticks_usec()
	for _frame: int in MEASURED_FRAMES:
		cover._mask_is_old = redraws
		await process_frame
		cost.y += RenderingServer.viewport_get_measured_render_time_cpu(root.get_viewport_rid())
		cost.z += RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid())
		if redraws:
			cost.y += RenderingServer.viewport_get_measured_render_time_cpu(mask.get_viewport_rid())
			cost.w += RenderingServer.viewport_get_measured_render_time_gpu(mask.get_viewport_rid())
	cost.x = (Time.get_ticks_usec() - start) / MS_PER_SECOND
	return cost / MEASURED_FRAMES


func _some_cells(stretches: LevelStretches) -> Array[Vector2i]:
	var open: Array[Vector2i] = []
	for y: int in stretches.size.y:
		for x: int in stretches.size.x:
			if stretches.label_at(Vector2i(x, y)) > 0:
				open.append(Vector2i(x, y))
	var cells: Array[Vector2i] = []
	for index: int in CALLS:
		cells.append(open[index * open.size() / CALLS])
	return cells


func _median_and_worst(values: PackedFloat64Array) -> String:
	var middle: float = _median(values)
	return "%.0f, %.0f" % [middle, values[-1]]


func _median(values: PackedFloat64Array) -> float:
	values.sort()
	@warning_ignore("integer_division")
	return values[values.size() / 2]
