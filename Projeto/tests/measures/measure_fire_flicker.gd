extends "res://tests/support/base_test.gd"

const LEVEL_PATH: String = "res://scenes/levels/lust/level1_lit.tscn"
const ROUTE_PATH: String = "res://tests/support/level1_route.json"
const ThunderLayerScript := preload("res://scenes/others/ambience/thunder_layer.gd")
const SETTINGS_PATH: NodePath = ^"/root/Settings"
const BACKDROP_NODE: NodePath = ^"LivingBackdrop"
const PLAYER_PATH: NodePath = ^"Player"
const OUT_ARG: String = "--out="
const SHARES_ARG: String = "--shares="
const DEFAULT_SHARES: Array[float] = [0.0, 0.2, 0.35, 0.95]
const BUILD_WAIT_FRAMES: int = 400
const SETTLE_FRAMES: int = 90
const RECORD_FRAMES: int = 360
const FPS: float = 60.0
const SHRINKS: int = 6
const LUMA := Vector3(0.2126, 0.7152, 0.0722)
const LIMIT_HZ: float = 3.0
const MOVING_STD: float = 0.5
const BACKDROP_CELL: float = 2.0
const TOP_CELLS: int = 60
const SPIKE_LUMA: float = 2.0
const STRIP_FRAMES: int = 6
const STRIP_GAP: int = 10
const STRIP_SHARE: float = 0.5
const STRIP_SCALE: float = 0.5

var _grid := Vector2i.ZERO
var _cosines := PackedFloat32Array()
var _sines := PackedFloat32Array()
var _window := PackedFloat32Array()


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out: String = ""
	var shares: Array[float] = DEFAULT_SHARES.duplicate()
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with(OUT_ARG):
			out = argument.trim_prefix(OUT_ARG)
		elif argument.begins_with(SHARES_ARG):
			shares.clear()
			for share: String in argument.trim_prefix(SHARES_ARG).split(","):
				shares.append(share.to_float())
	if out.is_empty():
		push_error("measure_fire_flicker: give --out=<dir>")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(out)
	var settings := root.get_node(SETTINGS_PATH) as GameSettings
	settings.set_reduce_motion(false)
	settings.set_background_motion(true)
	settings.set_reduced_particles(false)
	var level := (load(LEVEL_PATH) as PackedScene).instantiate() as Node2D
	var backdrop: Node = level.get_node(BACKDROP_NODE)
	root.add_child(level)
	for node: Node in level.find_children("*", "", true, false):
		if node is ThunderLayerScript:
			(node as ThunderLayerScript).stop()
	for _frame: int in BUILD_WAIT_FRAMES:
		await process_frame
		if bool(backdrop.get(&"_built")):
			break
	for node: Node in level.find_children("*", "CanvasLayer", true, false):
		var layer := node as CanvasLayer
		if not layer.follow_viewport_enabled:
			layer.visible = false
	var player := level.get_node(PLAYER_PATH) as Node2D
	var game_camera: Camera2D = root.get_viewport().get_camera_2d()
	var camera := Camera2D.new()
	camera.zoom = game_camera.zoom if game_camera != null else Vector2.ONE
	level.add_child(camera)
	camera.make_current()
	player.process_mode = Node.PROCESS_MODE_DISABLED
	if SightEyes.current != null:
		SightEyes.current.process_mode = Node.PROCESS_MODE_ALWAYS
	_make_tables(RECORD_FRAMES)
	var route: Array[Vector2] = _route_spots()
	var start: Vector2 = player.global_position
	print("measure_fire_flicker: %d frames per mode at %.0f fps, cells of %d px, limit %.1f Hz" % [RECORD_FRAMES,
			FPS, 1 << SHRINKS, LIMIT_HZ])
	for share: float in shares:
		var spot: Vector2 = start if share <= 0.0 or route.is_empty() \
				else route[mini(int(share * route.size()), route.size() - 1)]
		var name: String = "start" if share <= 0.0 else "route_%02d" % roundi(share * 100.0)
		camera.global_position = spot
		player.global_position = spot
		backdrop.set(&"on", true)
		backdrop.call(&"_set_on", true)
		await _frames(SETTLE_FRAMES)
		var strips: Array[Image] = []
		var playing: PackedFloat32Array = await _record(strips)
		settings.set_reduce_motion(true)
		var still: PackedFloat32Array = await _record(strips)
		settings.set_reduce_motion(false)
		backdrop.set(&"on", false)
		backdrop.call(&"_set_on", false)
		await _frames(SETTLE_FRAMES)
		var unused: Array[Image] = []
		var off: PackedFloat32Array = await _record(unused)
		backdrop.set(&"on", true)
		backdrop.call(&"_set_on", true)
		_strip(strips).save_png(out.path_join("strip_%s.png" % name))
		_report(name, spot, {"on": playing, "still": still, "off": off})
	quit(0)


func _record(strips: Array[Image]) -> PackedFloat32Array:
	var series := PackedFloat32Array()
	for index: int in RECORD_FRAMES:
		await RenderingServer.frame_post_draw
		var shot: Image = root.get_texture().get_image()
		if index % STRIP_GAP == 0 and index < STRIP_GAP * STRIP_FRAMES:
			strips.append(_crop(shot))
		series.append_array(_cells(shot))
	return series


func _cells(shot: Image) -> PackedFloat32Array:
	for _step: int in SHRINKS:
		shot.shrink_x2()
	_grid = shot.get_size()
	var values := PackedFloat32Array()
	values.resize(_grid.x * _grid.y)
	for y: int in _grid.y:
		for x: int in _grid.x:
			var pixel: Color = shot.get_pixel(x, y)
			values[y * _grid.x + x] = (pixel.r * LUMA.x + pixel.g * LUMA.y + pixel.b * LUMA.z) * 255.0
	return values


func _crop(shot: Image) -> Image:
	var size := Vector2i(Vector2(shot.get_size()) * STRIP_SHARE)
	var corner := Vector2i(Vector2(shot.get_size() - size) * 0.5)
	var part: Image = shot.get_region(Rect2i(corner, size))
	part.resize(roundi(size.x * STRIP_SCALE), roundi(size.y * STRIP_SCALE), Image.INTERPOLATE_BILINEAR)
	return part


func _strip(frames: Array[Image]) -> Image:
	var size: Vector2i = frames[0].get_size()
	var rows: int = ceili(float(frames.size()) / STRIP_FRAMES)
	var strip := Image.create(size.x * STRIP_FRAMES, size.y * rows, false, frames[0].get_format())
	for index: int in frames.size():
		strip.blit_rect(frames[index], Rect2i(Vector2i.ZERO, size),
				Vector2i(size.x * (index % STRIP_FRAMES), size.y * floori(float(index) / STRIP_FRAMES)))
	return strip


func _report(name: String, spot: Vector2, runs: Dictionary) -> void:
	var cells: int = _grid.x * _grid.y
	var means: Dictionary = {}
	var spreads: Dictionary = {}
	for mode: String in runs:
		var stats: Array[PackedFloat32Array] = _cell_stats(runs[mode], cells)
		means[mode] = stats[0]
		spreads[mode] = stats[1]
	var everywhere := PackedInt32Array()
	var backdrop := PackedInt32Array()
	for cell: int in cells:
		everywhere.append(cell)
		if absf((means["on"] as PackedFloat32Array)[cell] - (means["off"] as PackedFloat32Array)[cell]) > BACKDROP_CELL:
			backdrop.append(cell)
	print("%s at %s, grid %d x %d, %d cells where the backdrop shows (mean luma moved by more than %.1f):"
			% [name, spot, _grid.x, _grid.y, backdrop.size(), BACKDROP_CELL])
	for selection: String in ["all cells", "backdrop cells"]:
		var picked: PackedInt32Array = everywhere if selection == "all cells" else backdrop
		for mode: String in runs:
			print("  %s, %s: %s" % [selection, mode, _summary(runs[mode], cells, picked, spreads[mode])])
	var playing: PackedFloat32Array = runs["on"]
	var still: PackedFloat32Array = runs["still"]
	var last: int = (RECORD_FRAMES - 1) * cells
	var jump: float = 0.0
	var step: float = 0.0
	for cell: int in cells:
		jump = maxf(jump, absf(still[cell] - playing[last + cell]))
		for frame: int in range(1, RECORD_FRAMES):
			step = maxf(step, absf(playing[frame * cells + cell] - playing[(frame - 1) * cells + cell]))
	print(("  Reduce motion switched on: a cell changes %.1f luma at most between the frames before and after"
			+ " (in play, from one frame to the next, %.1f at most)") % [jump, step])


func _cell_stats(series: PackedFloat32Array, cells: int) -> Array[PackedFloat32Array]:
	var means := PackedFloat32Array()
	var spreads := PackedFloat32Array()
	means.resize(cells)
	spreads.resize(cells)
	for cell: int in cells:
		var total: float = 0.0
		for frame: int in RECORD_FRAMES:
			total += series[frame * cells + cell]
		var mean: float = total / RECORD_FRAMES
		var square: float = 0.0
		for frame: int in RECORD_FRAMES:
			var away: float = series[frame * cells + cell] - mean
			square += away * away
		means[cell] = mean
		spreads[cell] = sqrt(square / RECORD_FRAMES)
	return [means, spreads]


func _summary(series: PackedFloat32Array, cells: int, picked: PackedInt32Array, spreads: PackedFloat32Array) -> String:
	var moving: Array[int] = []
	for cell: int in picked:
		if spreads[cell] > MOVING_STD:
			moving.append(cell)
	if moving.is_empty():
		return "no cell moves (luma spread above %.1f)" % MOVING_STD
	moving.sort_custom(func(a: int, b: int) -> bool: return spreads[a] > spreads[b])
	var looked: Array[int] = moving.slice(0, TOP_CELLS)
	var below: float = 0.0
	var above: float = 0.0
	var worst: float = 0.0
	var worst_peak: float = 0.0
	var worst_cell: int = looked[0]
	var swing: float = 0.0
	for cell: int in looked:
		var split: Vector3 = _split(series, cells, cell)
		below += split.x
		above += split.y
		var share: float = split.y / maxf(split.x + split.y, 0.000001)
		if share > worst:
			worst = share
			worst_peak = split.z
			worst_cell = cell
		var low: float = INF
		var high: float = -INF
		for frame: int in RECORD_FRAMES:
			low = minf(low, series[frame * cells + cell])
			high = maxf(high, series[frame * cells + cell])
		swing = maxf(swing, high - low)
	return ("%d cells move; in the %d that move most, %.1f %% of the change is above %.0f Hz, at most %.1f %% in"
			+ " one cell (its peak at %.2f Hz, %s); a cell swings %.1f luma at most") % [moving.size(), looked.size(),
			above / maxf(below + above, 0.000001) * 100.0, LIMIT_HZ, worst * 100.0, worst_peak,
			_steps(series, cells, worst_cell), swing]


func _steps(series: PackedFloat32Array, cells: int, cell: int) -> String:
	var biggest: float = 0.0
	var at: int = 0
	var shared: int = 0
	var counted: int = 0
	for frame: int in range(1, RECORD_FRAMES):
		var step: float = absf(series[frame * cells + cell] - series[(frame - 1) * cells + cell])
		if step > biggest:
			biggest = step
			at = frame
		if step > SPIKE_LUMA:
			counted += 1
	for other: int in cells:
		if absf(series[at * cells + other] - series[(at - 1) * cells + other]) > SPIKE_LUMA:
			shared += 1
	return "cell (%d, %d), %d steps above %.0f luma, the biggest %.1f at frame %d, when %d of %d cells step" % [
			cell % _grid.x, floori(float(cell) / _grid.x), counted, SPIKE_LUMA, biggest, at, shared, cells]


func _split(series: PackedFloat32Array, cells: int, cell: int) -> Vector3:
	var values := PackedFloat32Array()
	values.resize(RECORD_FRAMES)
	var total: float = 0.0
	for frame: int in RECORD_FRAMES:
		total += series[frame * cells + cell]
	var mean: float = total / RECORD_FRAMES
	for frame: int in RECORD_FRAMES:
		values[frame] = (series[frame * cells + cell] - mean) * _window[frame]
	var below: float = 0.0
	var above: float = 0.0
	var peak: float = 0.0
	var peak_hz: float = 0.0
	for k: int in range(1, (RECORD_FRAMES >> 1) + 1):
		var real: float = 0.0
		var imaginary: float = 0.0
		var base: int = k * RECORD_FRAMES
		for frame: int in RECORD_FRAMES:
			real += values[frame] * _cosines[base + frame]
			imaginary += values[frame] * _sines[base + frame]
		var power: float = real * real + imaginary * imaginary
		var hz: float = k * FPS / RECORD_FRAMES
		if hz <= LIMIT_HZ:
			below += power
		else:
			above += power
		if power > peak:
			peak = power
			peak_hz = hz
	return Vector3(below, above, peak_hz)


func _make_tables(frames: int) -> void:
	_window.resize(frames)
	for frame: int in frames:
		_window[frame] = 0.5 - 0.5 * cos(TAU * frame / (frames - 1))
	var bins: int = (frames >> 1) + 1
	_cosines.resize(bins * frames)
	_sines.resize(bins * frames)
	for k: int in bins:
		for frame: int in frames:
			var angle: float = TAU * k * frame / frames
			_cosines[k * frames + frame] = cos(angle)
			_sines[k * frames + frame] = sin(angle)


func _route_spots() -> Array[Vector2]:
	var spots: Array[Vector2] = []
	var route: Variant = JSON.parse_string(FileAccess.get_file_as_string(ROUTE_PATH))
	if not route is Dictionary:
		return spots
	for leg: Variant in (route as Dictionary).get("legs", []):
		for step: Variant in (leg as Dictionary).get("steps", []):
			var move: Dictionary = (step as Dictionary).get("move", {})
			if move.has("x") and move.has("y"):
				spots.append(Vector2(float(move["x"]), float(move["y"])))
	return spots


func _frames(count: int) -> void:
	for _frame: int in count:
		await process_frame
