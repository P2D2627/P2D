extends SceneTree

const BALLOON_SCENE: PackedScene = preload("res://scenes/screens/dialogue_balloon.tscn")
const WINDOW_SIZE: Vector2i = Vector2i(1920, 1080)
const WARMUP_FRAMES: int = 90
const SETTLE_FRAMES: int = 30
const MEASURED_FRAMES: int = 300
const ROUNDS: int = 3
const ANSWERS: Array[String] = ["Ask who she is", "Ask what happened", "Ask if you're dead", "Skip to the way out"]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	DisplayServer.window_set_size(WINDOW_SIZE)
	var settings: GameSettings = root.get_node(^"Settings") as GameSettings
	var balloon: DialogueBalloon = BALLOON_SCENE.instantiate()
	root.add_child(balloon)
	var wheel: DialogueWheel = balloon.get_node(^"%Wheel") as DialogueWheel
	wheel.responses = _answers()
	(balloon.get_node(^"%Balloon") as Control).show()
	wheel.show()
	var viewport: RID = root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(viewport, true)
	await _wait(WARMUP_FRAMES)
	var window: Vector2i = DisplayServer.window_get_size()
	print("The answer wheel alone, %d answers, none pointed at, window %d x %d, %d frames each, vsync off"
			% [ANSWERS.size(), window.x, window.y, MEASURED_FRAMES])
	print("text size | mists on show | frame ms | render CPU ms | render GPU ms | draw calls")
	for round: int in ROUNDS:
		for size: float in GameSettings.TEXT_SIZES:
			settings.set_text_size(size)
			await _measure(size, wheel, viewport)
	settings.set_text_size(GameSettings.DEFAULT_TEXT_SIZE)
	quit(0)


func _measure(size: float, wheel: DialogueWheel, viewport: RID) -> void:
	await _wait(SETTLE_FRAMES)
	var mists: int = 0
	for slot: Control in wheel.slots:
		if (slot.get_node(^"Plate/Shadow") as CanvasItem).is_visible_in_tree():
			mists += 1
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
	print("%.2f | %d | %.3f | %.3f | %.3f | %.1f" % [size, mists, frame_ms, cpu / MEASURED_FRAMES,
			gpu / MEASURED_FRAMES, draw_calls / MEASURED_FRAMES])


func _wait(frames: int) -> void:
	for i: int in frames:
		await process_frame


func _answers() -> Array:
	var answers: Array = []
	for text: String in ANSWERS:
		var answer: DialogueResponse = DialogueResponse.new()
		answer.text = text
		answer.next_id = DMConstants.ID_END
		answers.append(answer)
	return answers
