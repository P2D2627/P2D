extends "res://tests/support/menu_test.gd"

const WINDOW_SIZE: Vector2i = Vector2i(1600, 900)
const WARMUP_FRAMES: int = 90
const SETTLE_FRAMES: int = 30
const MEASURED_FRAMES: int = 300
const ROUNDS: int = 3
const MOVE_EVERY: int = 15
const USEC_PER_MSEC: float = 1000.0
const REPLACE_DIALOG_PATH: NodePath = ^"%ReplaceSaveDialog"


func _initialize() -> void:
	var main: Node = await new_main()
	settings.preview_window_mode(GameSettings.WINDOW_WINDOWED)
	settings.preview_window_size(WINDOW_SIZE)
	await wait_frames(SETTLE_FRAMES)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	await tap(KEY_DOWN)
	await wait_frames(WARMUP_FRAMES)
	var dialog: MenuDialog = main_menu_node(main, REPLACE_DIALOG_PATH) as MenuDialog
	var window: Vector2i = DisplayServer.window_get_size()
	print("Main menu and a question over it, window %d x %d, %d frames each, vsync off; moving = a move every %d frames"
			% [window.x, window.y, MEASURED_FRAMES, MOVE_EVERY])
	print("case | frame ms | menu render CPU ms | menu render GPU ms | question render CPU ms | question render GPU ms | draw calls")
	for round: int in ROUNDS:
		await _measure("menu, still", [], null)
		await _measure("menu, moving", [KEY_DOWN, KEY_UP], null)
		dialog.popup_centered()
		await _measure("question, still", [], dialog)
		await _measure("question, moving", [KEY_LEFT, KEY_RIGHT], dialog)
		dialog.hide()
		await tap(KEY_DOWN)
	await remove_main(main)
	finish([])


func _measure(label: String, keys: Array[Key], question: Window) -> void:
	await wait_frames(SETTLE_FRAMES)
	var viewports: Array[RID] = [root.get_viewport_rid()]
	if question != null:
		viewports.append(question.get_viewport_rid())
	for viewport: RID in viewports:
		RenderingServer.viewport_set_measure_render_time(viewport, true)
	var cpu: Array[float] = [0.0, 0.0]
	var gpu: Array[float] = [0.0, 0.0]
	var draw_calls: float = 0.0
	var start: int = Time.get_ticks_usec()
	for frame: int in MEASURED_FRAMES:
		if not keys.is_empty() and frame % MOVE_EVERY == 0:
			var key: Key = keys[floori(float(frame) / MOVE_EVERY) % keys.size()]
			Input.parse_input_event(_key_event(key, true))
			Input.parse_input_event(_key_event(key, false))
		await process_frame
		for index: int in viewports.size():
			cpu[index] += RenderingServer.viewport_get_measured_render_time_cpu(viewports[index])
			gpu[index] += RenderingServer.viewport_get_measured_render_time_gpu(viewports[index])
		draw_calls += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	var frame_ms: float = float(Time.get_ticks_usec() - start) / USEC_PER_MSEC / MEASURED_FRAMES
	var question_cpu: String = "%.3f" % (cpu[1] / MEASURED_FRAMES) if question != null else "-"
	var question_gpu: String = "%.3f" % (gpu[1] / MEASURED_FRAMES) if question != null else "-"
	print("%s | %.3f | %.3f | %.3f | %s | %s | %.1f" % [label, frame_ms,
			cpu[0] / MEASURED_FRAMES, gpu[0] / MEASURED_FRAMES,
			question_cpu, question_gpu, draw_calls / MEASURED_FRAMES])
