extends "res://tests/support/player_test.gd"

const LightingRig := preload("res://scenes/levels/prototypes/lighting/lighting_rig.gd")
const SCENE_PATH: String = "res://scenes/levels/lust/level1_lit.tscn"
const VELVET_MET: StringName = &"velvet_met"
const PLAYER_NODE: NodePath = ^"Player"
const CHARM_NODE: NodePath = ^"Charm"
const CRUCIFIX_NODE: NodePath = ^"Crucifix"
const DOGS_NODE: NodePath = ^"Dogs"
const NEAR_DOG_OFFSET: Vector2 = Vector2(-260.0, -10.0)
const ABOVE_FLOOR: float = 2.0
const WINDOW_SIZE: Vector2i = Vector2i(1920, 1080)
const HEADLESS: String = "headless"
const RIG_FRAMES: int = 120
const CAMERA_FRAMES: int = 120
const BEFORE_TIME: float = 0.5
const WAVE_TIME: float = 0.6
const CHARMED_TIME: float = 2.0
const RECHARGE_FRAMES: int = 1800
const PRESSES: PackedStringArray = ["cold", "warm"]
const USEC_PER_MS: float = 1000.0

var _viewport: RID


func _initialize() -> void:
	await process_frame
	if DisplayServer.get_name() == HEADLESS:
		print("measure_charm_level1 needs a window: it measures drawing")
		quit(1)
		return
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	DisplayServer.window_set_size(WINDOW_SIZE)
	var progress: GameProgress = root.get_node(^"GameState") as GameProgress
	progress.reset()
	progress.grant_upgrade(Charm.UPGRADE)
	progress.mark_event(VELVET_MET)
	_viewport = root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(_viewport, true)
	var level: Node = (load(SCENE_PATH) as PackedScene).instantiate()
	root.add_child(level)
	var rig: LightingRig = null
	for _frame: int in RIG_FRAMES:
		await process_frame
		rig = level.find_child("LightingRig", true, false) as LightingRig
		if rig != null and rig.is_ready():
			break
	var man: Player = level.get_node_or_null(PLAYER_NODE) as Player
	if rig == null or not rig.is_ready() or man == null:
		printerr("Level 1's rig never set itself up.")
		quit(1)
		return
	var crucifix: Crucifix = man.get_node_or_null(CRUCIFIX_NODE) as Crucifix
	if crucifix != null and not progress.has_crucifix:
		crucifix.lose()
	man.god_mode = true
	var charm: Charm = man.get_node(CHARM_NODE) as Charm
	var uses: Array[int] = [0]
	charm.used.connect(func() -> void: uses[0] += 1)
	var stand_in: StandInInput = put_a_stand_in(man)
	var dogs: Array[Node] = level.get_node(DOGS_NODE).get_children()
	var dog: Node2D = dogs[0] as Node2D
	var window: Vector2i = DisplayServer.window_get_size()
	print("Charm in level 1 lit, window %d x %d, vsync off, by the first of its %d dogs"
			% [window.x, window.y, dogs.size()])
	print("press | phase | frames | frame ms | worst frame ms | render CPU ms | render GPU ms")
	for press: String in PRESSES:
		if not await wait_until(charm.is_ready, RECHARGE_FRAMES):
			printerr("The charm never recharged before the %s press." % press)
			break
		man.global_position = dog.global_position + NEAR_DOG_OFFSET - Vector2(0.0, ABOVE_FLOOR)
		man.velocity = Vector2.ZERO
		await wait_until_on_floor(man)
		await wait_frames(CAMERA_FRAMES)
		await _measure(press, "before the press", BEFORE_TIME)
		await physics_frame
		stand_in.crucifix_held = false
		stand_in.crucifix_held = true
		await _measure(press, "wave", WAVE_TIME)
		var charmed: int = dogs.filter(func(node: Node) -> bool:
				return node is DemonBase and (node as DemonBase).is_charmed()).size()
		await _measure(press, "charmed", CHARMED_TIME)
		stand_in.crucifix_held = false
		print("%s press: %d dogs charmed by the wave" % [press, charmed])
	level.queue_free()
	await process_frame
	if uses[0] != PRESSES.size():
		printerr("The charm was used %d times, not %d." % [uses[0], PRESSES.size()])
	quit(0 if uses[0] == PRESSES.size() else 1)


func _measure(press: String, label: String, seconds: float) -> void:
	var end_frame: int = Engine.get_physics_frames() + ceili(seconds * Engine.physics_ticks_per_second)
	var frames: int = 0
	var worst_usec: int = 0
	var cpu_ms: float = 0.0
	var gpu_ms: float = 0.0
	var start: int = Time.get_ticks_usec()
	var last: int = start
	while Engine.get_physics_frames() < end_frame:
		await process_frame
		var now: int = Time.get_ticks_usec()
		worst_usec = maxi(worst_usec, now - last)
		last = now
		frames += 1
		cpu_ms += RenderingServer.viewport_get_measured_render_time_cpu(_viewport)
		gpu_ms += RenderingServer.viewport_get_measured_render_time_gpu(_viewport)
	var count: float = maxf(float(frames), 1.0)
	print("%s | %s | %d | %.3f | %.3f | %.3f | %.3f" % [press, label, frames,
			(last - start) / USEC_PER_MS / count, worst_usec / USEC_PER_MS, cpu_ms / count, gpu_ms / count])
