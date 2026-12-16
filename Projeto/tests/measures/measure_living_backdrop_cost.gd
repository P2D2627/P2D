extends SceneTree

const LEVEL_PATH: String = "res://scenes/levels/lust/level1_lit.tscn"
const ROUTE_PATH: String = "res://tests/support/level1_route.json"
const SCRIPT_ARG: String = "--backdrop-script="
const WINDOW_SIZE := Vector2i(1920, 1080)
const BUILD_WAIT_FRAMES: int = 400
const SETTLE_FRAMES: int = 60
const MEASURED_FRAMES: int = 240
const ROUNDS: int = 2
const ROUTE_SHARES: Array[float] = [0.15, 0.4, 0.65, 0.9]
const PAN_REACH: float = 240.0
const PAN_STEP: float = 0.03


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	DisplayServer.window_set_size(WINDOW_SIZE)
	var level := (load(LEVEL_PATH) as PackedScene).instantiate() as Node2D
	var backdrop: Node = level.get_node(^"LivingBackdrop")
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with(SCRIPT_ARG):
			backdrop.set_script(load(argument.trim_prefix(SCRIPT_ARG)))
	root.add_child(level)
	for _frame: int in BUILD_WAIT_FRAMES:
		await process_frame
		if bool(backdrop.get(&"_built")):
			break
	var player := level.get_node(^"Player") as Node2D
	var spots: Array[Vector2] = [player.global_position]
	var names: PackedStringArray = ["start"]
	var route: Array[Vector2] = _route_spots()
	for share: float in ROUTE_SHARES:
		if route.is_empty():
			break
		spots.append(route[mini(int(share * route.size()), route.size() - 1)])
		names.append("route_%02d" % roundi(share * 100.0))
	var game_camera: Camera2D = root.get_viewport().get_camera_2d()
	var camera := Camera2D.new()
	camera.zoom = game_camera.zoom if game_camera != null else Vector2.ONE
	level.add_child(camera)
	camera.make_current()
	player.process_mode = Node.PROCESS_MODE_DISABLED
	var eyes: SightEyes = SightEyes.current
	if eyes != null:
		eyes.process_mode = Node.PROCESS_MODE_ALWAYS
	var viewport: RID = root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(viewport, true)
	var window: Vector2i = DisplayServer.window_get_size()
	print("Level 1 lit, window %d x %d, zoom %s, %d frames each, %d rounds, camera panning %.0f px, vsync off, the man held still at each spot"
			% [window.x, window.y, camera.zoom, MEASURED_FRAMES, ROUNDS, PAN_REACH])
	print("spot | backdrop | frame ms | render CPU ms | render GPU ms | draw calls")
	for k: int in spots.size():
		player.global_position = spots[k]
		for round: int in ROUNDS:
			for on: bool in [false, true]:
				backdrop.set(&"on", on)
				backdrop.call(&"_set_on", on)
				var line: String = await _measure(camera, spots[k], viewport)
				print("%s | %s | %s" % [names[k], "on" if on else "off", line])
	quit(0)


func _measure(camera: Camera2D, spot: Vector2, viewport: RID) -> String:
	for _frame: int in SETTLE_FRAMES:
		camera.global_position = spot
		await process_frame
	var cpu: float = 0.0
	var gpu: float = 0.0
	var draws: float = 0.0
	var start: int = Time.get_ticks_usec()
	for i: int in MEASURED_FRAMES:
		camera.global_position = spot + Vector2(sin(i * PAN_STEP) * PAN_REACH, 0.0)
		await process_frame
		cpu += RenderingServer.viewport_get_measured_render_time_cpu(viewport)
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(viewport)
		draws += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	var frame_ms: float = float(Time.get_ticks_usec() - start) / 1000.0 / float(MEASURED_FRAMES)
	return "%.3f | %.3f | %.3f | %.0f" % [frame_ms, cpu / MEASURED_FRAMES, gpu / MEASURED_FRAMES,
			draws / MEASURED_FRAMES]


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
