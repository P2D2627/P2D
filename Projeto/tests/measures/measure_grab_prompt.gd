extends "res://tests/support/player_test.gd"

const WINDOW_SIZE: Vector2i = Vector2i(1920, 1080)
const SPOT: Vector2 = Vector2(960.0, 760.0)
const FLOOR_HALF: float = 300.0
const WARMUP_FRAMES: int = 90
const SETTLE_FRAMES: int = 30
const MEASURED_FRAMES: int = 3000
const ROUNDS: int = 3


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	DisplayServer.window_set_size(WINDOW_SIZE)
	var settings: GameSettings = root.get_node(^"Settings") as GameSettings
	settings.set_reduce_motion(false)
	settings.set_background_motion(true)
	settings.set_hold_to_escape(false)
	make_platform(SPOT.x - FLOOR_HALF, SPOT.x + FLOOR_HALF, SPOT.y)
	var player: Player = spawn_player(SPOT)
	put_a_stand_in(player)
	var escape: GrabEscape = player.get_node(^"GrabEscape") as GrabEscape
	var viewport: RID = root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(viewport, true)
	await _wait(WARMUP_FRAMES)
	var window: Vector2i = DisplayServer.window_get_size()
	print("The man alone with his grab prompt, window %d x %d, %d frames each, vsync off"
			% [window.x, window.y, MEASURED_FRAMES])
	print("prompt | text size | frame ms | render CPU ms | render GPU ms | draw calls")
	var largest: float = GameSettings.TEXT_SIZES.max()
	for _round: int in ROUNDS:
		settings.set_text_size(GameSettings.DEFAULT_TEXT_SIZE)
		escape.broke_free.emit()
		await _measure("none", GameSettings.DEFAULT_TEXT_SIZE, viewport)
		escape.grabbed.emit()
		await _measure("grab", GameSettings.DEFAULT_TEXT_SIZE, viewport)
		settings.set_text_size(largest)
		await _measure("grab", largest, viewport)
	escape.broke_free.emit()
	settings.set_text_size(GameSettings.DEFAULT_TEXT_SIZE)
	quit(0)


func _measure(what: String, size: float, viewport: RID) -> void:
	await _wait(SETTLE_FRAMES)
	var cpu: float = 0.0
	var gpu: float = 0.0
	var draw_calls: float = 0.0
	var start: int = Time.get_ticks_usec()
	for i: int in MEASURED_FRAMES:
		await process_frame
		cpu += RenderingServer.viewport_get_measured_render_time_cpu(viewport)
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(viewport)
		draw_calls += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	var frame_ms: float = float(Time.get_ticks_usec() - start) / 1000.0 / float(MEASURED_FRAMES)
	print("%s | %.2f | %.3f | %.3f | %.3f | %.1f" % [what, size, frame_ms, cpu / MEASURED_FRAMES,
			gpu / MEASURED_FRAMES, draw_calls / MEASURED_FRAMES])


func _wait(frames: int) -> void:
	for i: int in frames:
		await process_frame
