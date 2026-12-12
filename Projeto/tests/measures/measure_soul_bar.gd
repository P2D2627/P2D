extends "res://tests/support/player_test.gd"

const HUD_SCENE: PackedScene = preload("res://scenes/screens/soul_hud/soul_hud.tscn")
const BarFeedback = preload("res://scenes/screens/soul_hud/soul_bar_feedback.gd")
const WINDOW_SIZE: Vector2i = Vector2i(1920, 1080)
const BURN_HIT: float = 30.0
const BURN_SECONDS: float = 3.0
const MEASURED_FRAMES: int = 600
const ROUNDS: int = 3
const SETTLE_SECONDS: float = 1.0
const REGEN_WAIT_FRAMES: int = 240
const SHOWN_SP: float = 60.0
const MS_PER_SECOND: float = 1000.0
const USEC_PER_SECOND: float = 1000000.0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	DisplayServer.window_set_size(WINDOW_SIZE)
	await process_frame
	Engine.max_fps = 0
	make_platform(-2000.0, 2000.0)
	var player: Player = await spawn_on_floor(Vector2.ZERO)
	if player == null:
		printerr("The player never landed")
		quit(1)
		return
	put_a_stand_in(player)
	player.hide()
	var soul_points: SoulPoints = player.soul_points
	var settings: GameSettings = root.get_node(^"Settings") as GameSettings
	var motion_was: bool = settings.is_reduce_motion_on()
	settings.set_reduce_motion(false)
	var hud: SoulHud = HUD_SCENE.instantiate() as SoulHud
	hud.player = player
	root.add_child(hud)
	var viewport: RID = root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(viewport, true)
	await _wait_seconds(SETTLE_SECONDS)
	var window: Vector2i = DisplayServer.window_get_size()
	print("The soul bar alone at %.0f of %.0f SP, the man hidden, window %d x %d, %d frames each, vsync off"
			% [SHOWN_SP, soul_points.get_max_sp(), window.x, window.y, MEASURED_FRAMES])
	print("bar | frame ms | render CPU ms | render GPU ms | draw calls")
	for _round: int in ROUNDS:
		await _hold_at(soul_points, SHOWN_SP)
		hud.hide()
		await _measure("hidden", viewport)
		hud.show()
		await _measure("still, no regeneration", viewport)
		soul_points.set_physics_process(true)
		var regenerating: bool = await wait_until(func() -> bool: return soul_points.get_regen_rate() > 0.0,
				REGEN_WAIT_FRAMES)
		await _measure("regenerating" if regenerating else "regeneration never started", viewport)
		await _hold_at(soul_points, SHOWN_SP)
		await _measure_the_burn(hud, soul_points, viewport)
		await _hold_at(soul_points, SHOWN_SP)
		await _measure_the_cross_light(hud, viewport)
		settings.set_reduce_motion(true)
		await _measure("still, Reduce motion", viewport)
		settings.set_reduce_motion(false)
	settings.set_reduce_motion(motion_was)
	quit(0)


func _hold_at(soul_points: SoulPoints, sp: float) -> void:
	soul_points.set_physics_process(false)
	if soul_points.get_sp() > sp:
		soul_points.take_damage(soul_points.get_sp() - sp)
	else:
		soul_points.heal(sp - soul_points.get_sp())
	await _wait_seconds(SETTLE_SECONDS)


func _measure_the_burn(hud: SoulHud, soul_points: SoulPoints, viewport: RID) -> void:
	var feedback: BarFeedback = hud.get_node(^"%BarFeedback") as BarFeedback
	var trail: ColorRect = hud.get_node(^"%BarTrail") as ColorRect
	var drain_was: float = feedback.trail_drain
	var burn_frames: int = ceili(BURN_SECONDS * Engine.physics_ticks_per_second)
	feedback.trail_drain = BURN_SECONDS
	soul_points.take_damage(BURN_HIT)
	var burning: bool = await wait_until(func() -> bool: return trail.material != null, burn_frames)
	await _measure("burning, the lost piece draining" if burning else "the burn never started", viewport)
	feedback.trail_drain = drain_was
	await wait_until(func() -> bool: return trail.material == null, burn_frames)


func _measure_the_cross_light(hud: SoulHud, viewport: RID) -> void:
	var light: CanvasItem = hud.get_node(^"%CrossLight") as CanvasItem
	var shader: ShaderMaterial = light.material as ShaderMaterial
	shader.set_shader_parameter(SoulHud.LIGHT_STRENGTH, hud.reveal_light_peak)
	shader.set_shader_parameter(SoulHud.LIGHT_MOTION, 1.0)
	light.show()
	await _measure("the cross's light lit at its first raise's peak", viewport)
	light.hide()
	shader.set_shader_parameter(SoulHud.LIGHT_STRENGTH, 0.0)


func _measure(bar: String, viewport: RID) -> void:
	var cpu: float = 0.0
	var gpu: float = 0.0
	var draw_calls: float = 0.0
	var start: int = Time.get_ticks_usec()
	for _frame: int in MEASURED_FRAMES:
		await process_frame
		cpu += RenderingServer.viewport_get_measured_render_time_cpu(viewport)
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(viewport)
		draw_calls += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	var frame_ms: float = float(Time.get_ticks_usec() - start) / MS_PER_SECOND / float(MEASURED_FRAMES)
	print("%s | %.3f | %.3f | %.3f | %.1f" % [bar, frame_ms, cpu / MEASURED_FRAMES, gpu / MEASURED_FRAMES,
			draw_calls / MEASURED_FRAMES])


func _wait_seconds(seconds: float) -> void:
	var until: int = Time.get_ticks_usec() + int(seconds * USEC_PER_SECOND)
	while Time.get_ticks_usec() < until:
		await process_frame
