extends SceneTree

const BAND_SCENE: PackedScene = preload("res://scenes/levels/prompt_band.tscn")
const WINDOW_SIZE: Vector2i = Vector2i(1920, 1080)
const WARMUP_FRAMES: int = 90
const SETTLE_FRAMES: int = 30
const MEASURED_FRAMES: int = 3000
const ROUNDS: int = 3
const HINT_ACTIONS: Array[StringName] = [&"move_left", &"move_right"]
const HINT_CAPTION: String = "Move"


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	DisplayServer.window_set_size(WINDOW_SIZE)
	var settings: GameSettings = root.get_node(^"Settings") as GameSettings
	settings.set_reduce_motion(false)
	settings.set_background_motion(true)
	var band: PromptBand = BAND_SCENE.instantiate() as PromptBand
	root.add_child(band)
	var viewport: RID = root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(viewport, true)
	await _wait(WARMUP_FRAMES)
	var window: Vector2i = DisplayServer.window_get_size()
	print("The tutorial's band alone, window %d x %d, %d frames each, vsync off"
			% [window.x, window.y, MEASURED_FRAMES])
	print("band | text size | frame ms | render CPU ms | render GPU ms | draw calls")
	var largest: float = GameSettings.TEXT_SIZES.max()
	for _round: int in ROUNDS:
		settings.set_text_size(GameSettings.DEFAULT_TEXT_SIZE)
		band.clear()
		await _measure("none", band, GameSettings.DEFAULT_TEXT_SIZE, viewport)
		band.show_hint(HINT_ACTIONS, HINT_CAPTION)
		await _measure("hint", band, GameSettings.DEFAULT_TEXT_SIZE, viewport)
		settings.set_text_size(largest)
		await _measure("hint", band, largest, viewport)
	settings.set_text_size(GameSettings.DEFAULT_TEXT_SIZE)
	quit(0)


func _measure(what: String, band: PromptBand, size: float, viewport: RID) -> void:
	var drawn: float = 1.0 if band.is_showing() else 0.0
	while not is_equal_approx(band.get_drawn_alpha(), drawn):
		await process_frame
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
