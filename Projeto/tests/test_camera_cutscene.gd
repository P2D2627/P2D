# Checks the camera cutscene, CameraCutscene with CameraShot children.
extends "res://tests/support/player_test.gd"

const CAMERA_SCENE: PackedScene = preload("res://scenes/others/camera/game_camera.tscn")
const GATE_SCENE: PackedScene = preload("res://scenes/objects/gates/gate.tscn")
const UNLOCKER_SCENE: PackedScene = preload("res://scenes/objects/gates/gate_unlocker.tscn")
const LEVEL1_SCENE: String = "res://scenes/levels/lust/level1.tscn"
const START: Vector2 = Vector2(0.0, -2.0)
## The trigger zone, a little to the man's right.
const TRIGGER: Rect2 = Rect2(300.0, -600.0, 600.0, 600.0)
## Two framings far apart: no screen shows both.
const VIEW_A: Rect2 = Rect2(6000.0, -1400.0, 1600.0, 900.0)
const VIEW_B: Rect2 = Rect2(30000.0, -1400.0, 3200.0, 1800.0)
const TRAVEL: float = 1.0
const HOLD: float = 0.5
const RETURN: float = 1.0
## How far the arrival may be from Travel Time, in frames, and the camera from where it should be.
const FRAME_TOLERANCE: int = 2
const PLACE_TOLERANCE: float = 0.5
const EVENT: StringName = &"test_cutscene_seen"
const PAN_EVENT: StringName = &"test_pan_seen"
const REPLAY_EVENT: StringName = &"test_phase_2_intro_replayed"
## Frames the man is held while running against it, and frames given for him to move again.
const HELD_FRAMES: int = 30
const MOVE_FRAMES: int = 10
## Presses of Crucifix made while it plays, and the physics frames each is held, then let go.
const PRESSES: int = 3
const PRESS_FRAMES: int = 4
## Where the man respawns in level 1's phase 2: inside ZoneP2StartRoom.
const PHASE_2_START: Vector2 = Vector2(16872.0, 11856.0)
## How long level 1's quick looks at gate B last in all, phase 2's and unlocker B's, in s.
const PHASE_2_TOTAL: float = 3.2
const TOTAL_TOLERANCE: float = 0.05
const LEAN_TIME: float = 0.5
const LEAN_DISTANCE: float = 220.0
const FIXED_NAME: String = "Fixed"
const ASIDE: float = 60.0
const FAR_AWAY: float = 1000.0
const JUMPED: float = 60.0
const LANDING_TOLERANCE: float = 0.1
const REST_FRAMES: int = 120
const AFTER_FRAMES: int = 60
const HALFWAY_FRAMES: int = 60
const SKIP_BEFORE_IT_OPENS: float = 0.6
const SKIP_WHILE_IT_SLIDES: float = 1.2
const LONG_SETTLE: float = 1.0
const SHORT_CLOSE_IN: float = 0.8
## The streak for the small world's look with no zoom.
const BLUR: float = 0.5
const MAX_BLUR: float = 30.0
const GATE_SLIDE: float = 1.25
const TALK_ASIDE: Vector2 = Vector2(-320.0, -200.0)
const TALK_ZOOM: float = 0.8

var _camera: GameCamera


## Something far off the screen that the camera's ActivityTracker runs, as a dog.
class FarThing:
	extends Node2D

	func _ready() -> void:
		ActivityTracker.join(self)

	func get_activity_rect() -> Rect2:
		return Rect2(global_position - Vector2(50.0, 50.0), Vector2(100.0, 100.0))


class ErrorLog extends Logger:
	var _mutex: Mutex = Mutex.new()
	var _errors: PackedStringArray = []

	func _log_error(_function: String, file: String, line: int, code: String, rationale: String,
			_editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		if error_type == ERROR_TYPE_WARNING:
			return
		_mutex.lock()
		_errors.append("%s:%d %s" % [file, line, rationale if not rationale.is_empty() else code])
		_mutex.unlock()

	func take() -> PackedStringArray:
		_mutex.lock()
		var taken: PackedStringArray = _errors.duplicate()
		_errors.clear()
		_mutex.unlock()
		return taken


func _initialize() -> void:
	# Without a window the root is 64 x 64 px and the Keep Width aspect makes it 1920 x 1920.
	await process_frame
	root.size = Vector2i(int(ProjectSettings.get_setting("display/window/size/viewport_width")),
			int(ProjectSettings.get_setting("display/window/size/viewport_height")))
	await process_frame
	make_platform(-4000.0, 40000.0)
	var results: Array[bool] = []
	var player: Player = await spawn_on_floor(START)
	if player == null:
		results.append(report(false, "The player never landed"))
		finish(results)
		return
	_camera = CAMERA_SCENE.instantiate() as GameCamera
	_camera.player = player
	root.add_child(_camera)
	_camera.make_current()
	await physics_frame
	var stand_in: StandInInput = put_a_stand_in(player)
	results.append(await _walking_in_plays_it_and_the_camera_comes_back(player, stand_in))
	results.append(await _with_its_event_seen_it_never_plays_again(player))
	results.append(await _skip_waits_its_delay_then_ends_it_and_does_not_jump(player, stand_in))
	results.append(await _a_press_while_it_plays_is_not_refused(player, stand_in))
	results.append(await _keep_zoom_streaks_the_move_and_wakes_the_way(player))
	results.append(_with_the_motion_blur_option_off_the_camera_never_streaks())
	results.append(await _with_reduce_motion_it_cuts_to_the_shot_and_back(player))
	results.append(await _it_leans_cuts_and_closes_in_while_the_gate_shakes_the_screen(player))
	results.append(await _with_reduce_motion_the_cut_has_no_lean_and_no_close_in(player))
	results.append(await _after_a_talk_it_leans_from_the_talks_framing(player))
	results.append(await _back_on_the_man_the_camera_is_at_rest(player, stand_in, 0.0))
	results.append(await _back_on_the_man_the_camera_is_at_rest(player, stand_in, SKIP_BEFORE_IT_OPENS))
	results.append(await _back_on_the_man_the_camera_is_at_rest(player, stand_in, SKIP_WHILE_IT_SLIDES))
	results.append(await _back_on_the_man_the_camera_is_at_rest(player, stand_in, 0.0, true))
	results.append(await _reduce_motion_changed_halfway_never_moves_the_zoom(player))
	results.append(await _a_settle_time_past_the_close_in_still_opens_the_gate(player))
	results.append(await _a_gate_freed_halfway_logs_no_error(player))
	results.append(await _an_unlocker_opens_its_gates_when_the_camera_gets_there(player))
	await remove_player(player)
	_camera.queue_free()
	await physics_frame
	results.append(await _level_1_has_its_cutscenes_and_phase_2_locks_gate_b())
	results.append(await _level_1_replays_phase_2_only_switched_on_and_pans_to_gate_b_every_time())
	finish(results)


func _walking_in_plays_it_and_the_camera_comes_back(player: Player, stand_in: StandInInput) -> bool:
	var zone: CameraZone = _make_zone(TRIGGER)
	var cutscene: CameraCutscene = _make_cutscene(player, zone, EVENT)
	var arrivals: Array[int] = [-1, -1, 0]
	var marks: Array[int] = [0]
	cutscene.event_marked.connect(func() -> void: marks[0] += 1)
	for index: int in 2:
		var shot: CameraShot = cutscene.get_child(index) as CameraShot
		shot.arrived.connect(func() -> void:
				arrivals[index] = Engine.get_physics_frames()
				arrivals[2] += 1)
	var end_pose: Array = []
	cutscene.finished.connect(func() -> void: end_pose.append_array([_camera.global_position, _camera.zoom.x,
			_camera.is_directed()]))
	stand_in.run_direction = 1.0
	var started: bool = await wait_until(cutscene.is_playing, MAX_FRAMES)
	var start_frame: int = Engine.get_physics_frames()
	var home: Vector2 = _camera.global_position
	var home_zoom: float = _camera.zoom.x
	var held_at: float = player.position.x
	await wait_frames(HELD_FRAMES)
	var hurtbox: Hurtbox = player.get_node(^"Hurtbox") as Hurtbox
	var crucifix: Crucifix = player.get_node(^"Crucifix") as Crucifix
	var held: bool = (absf(player.position.x - held_at) <= 1.0 and not hurtbox.takes_hits() and crucifix.is_blocked()
			and _camera.is_directed())
	await wait_until(func() -> bool: return arrivals[0] >= 0, MAX_FRAMES)
	var at_a: bool = _shows(VIEW_A)
	var a_frames: int = arrivals[0] - start_frame
	var closest_between: Array[float] = [INF]
	var watch: Callable = func() -> void: closest_between[0] = minf(closest_between[0], _camera.zoom.x)
	physics_frame.connect(watch)
	await wait_until(func() -> bool: return arrivals[1] >= 0, MAX_FRAMES)
	physics_frame.disconnect(watch)
	var at_b: bool = _shows(VIEW_B)
	var pulled_back: bool = closest_between[0] < minf(_zoom_for(VIEW_A), _zoom_for(VIEW_B)) * 0.9
	var finished: bool = await wait_until(func() -> bool: return not cutscene.is_playing(), MAX_FRAMES)
	var back: bool = (end_pose.size() == 3 and (end_pose[0] as Vector2).distance_to(home) <= PLACE_TOLERANCE
			and absf(end_pose[1] - home_zoom) < 0.001 and not end_pose[2])
	var moving_from: float = player.position.x
	await wait_frames(MOVE_FRAMES)
	var free_again: bool = (player.position.x > moving_from + 1.0 and hurtbox.takes_hits() and not crucifix.is_blocked())
	stand_in.run_direction = 0.0
	var expected: int = roundi(TRAVEL * Engine.physics_ticks_per_second)
	var progress: GameProgress = root.get_node(^"GameState") as GameProgress
	return report(started and held and at_a and absi(a_frames - expected) <= FRAME_TOLERANCE and at_b and pulled_back
			and finished and back and free_again and arrivals[2] == 2 and marks[0] == 1 and progress.has_event(EVENT),
			("Walking in: started %s, man held %s, shot A shown %s after %d frames (%d expected), shot B shown %s, "
			+ "pulled back to zoom %.3f between (ends %.3f, %.3f) %s, finished %s, camera back and released %s, "
			+ "man free again %s, %d arrival(s), event marked %d time(s)")
			% [started, held, at_a, a_frames, expected, at_b, closest_between[0], _zoom_for(VIEW_A), _zoom_for(VIEW_B),
			pulled_back, finished, back, free_again, arrivals[2], marks[0]])


## The man is still in the trigger zone: the cutscene does not start again.
func _with_its_event_seen_it_never_plays_again(player: Player) -> bool:
	var first: CameraCutscene = root.get_node(^"Cutscene") as CameraCutscene
	player.global_position = TRIGGER.get_center()
	await wait_frames(MOVE_FRAMES)
	var again: bool = first.is_playing()
	var other: CameraCutscene = _make_cutscene(player, null, EVENT)
	var played: bool = other.play()
	var seen: bool = other.was_seen()
	other.queue_free()
	first.queue_free()
	player.global_position = START
	await wait_frames(MOVE_FRAMES)
	return report(not again and not played and seen,
			"Seen: plays again in its zone %s, another with the same event plays %s, says seen %s" % [again, played, seen])


func _skip_waits_its_delay_then_ends_it_and_does_not_jump(player: Player, stand_in: StandInInput) -> bool:
	var cutscene: CameraCutscene = _make_cutscene(player, null, &"")
	var arrivals: Array[int] = [0]
	for shot: Node in cutscene.get_children():
		(shot as CameraShot).arrived.connect(func() -> void: arrivals[0] += 1)
	var home: Vector2 = _camera.global_position
	var end_pose: Array = []
	cutscene.finished.connect(func() -> void: end_pose.append_array([_camera.global_position, _camera.is_directed()]))
	cutscene.play()
	await wait_frames(PRESS_DELAY_FRAMES)
	await _press_jump(stand_in)
	var early_skip: bool = not cutscene.is_playing()
	await wait_frames(roundi(cutscene.skip_delay * Engine.physics_ticks_per_second))
	var floor_y: float = player.position.y
	var ended: Array[int] = [-1]
	cutscene.finished.connect(func() -> void: ended[0] = Engine.get_physics_frames())
	await _press_jump(stand_in)
	var skipped: bool = not cutscene.is_playing() and ended[0] >= 0
	var highest: float = floor_y
	for _frame: int in MOVE_FRAMES * 3:
		await physics_frame
		highest = minf(highest, player.position.y)
	var jumped: bool = highest < floor_y - 1.0
	var back: bool = (end_pose.size() == 2 and (end_pose[0] as Vector2).distance_to(home) <= PLACE_TOLERANCE
			and not end_pose[1])
	cutscene.queue_free()
	return report(not early_skip and skipped and arrivals[0] == 2 and back and not jumped,
			"Skip: before the delay %s, after it %s, %d shot(s) said arrived, camera back %s, the man jumped %s"
			% [early_skip, skipped, arrivals[0], back, jumped])


## It keeps the crucifix down silently: no press of Crucifix while it plays is refused.
func _a_press_while_it_plays_is_not_refused(player: Player, stand_in: StandInInput) -> bool:
	var cutscene: CameraCutscene = _make_cutscene(player, null, &"")
	var crucifix: Crucifix = player.get_node(^"Crucifix") as Crucifix
	var refusals: Array[int] = [0]
	var count: Callable = func() -> void: refusals[0] += 1
	crucifix.refused.connect(count)
	cutscene.play()
	await wait_frames(MOVE_FRAMES)
	var down: bool = crucifix.is_blocked()
	for _press: int in PRESSES:
		stand_in.crucifix_held = true
		await wait_frames(PRESS_FRAMES)
		stand_in.crucifix_held = false
		await wait_frames(PRESS_FRAMES)
	var in_it: int = refusals[0]
	var finished: bool = await wait_until(func() -> bool: return not cutscene.is_playing(), MAX_FRAMES)
	await wait_frames(MOVE_FRAMES)
	var free: bool = not crucifix.is_blocked()
	crucifix.refused.disconnect(count)
	cutscene.queue_free()
	return report(down and in_it == 0 and finished and free,
			"A press while it plays: the crucifix down %s, %d presses refused %d time(s) (expected 0), over %s, free %s"
			% [down, PRESSES, in_it, finished, free])


## One shot at A with Keep Zoom and Motion Blur, and something by A, far off the screen.
func _keep_zoom_streaks_the_move_and_wakes_the_way(player: Player) -> bool:
	var tracker: ActivityTracker = _camera.get_node(^"%ActivityTracker") as ActivityTracker
	var blur: MotionBlur = _camera.get_node(^"%MotionBlur") as MotionBlur
	var thing: FarThing = FarThing.new()
	thing.position = VIEW_A.get_center()
	root.add_child(thing)
	var slept: bool = await wait_until(tracker.is_asleep.bind(thing), MAX_FRAMES)
	var only_a: Array[Rect2] = [VIEW_A]
	var cutscene: CameraCutscene = _make_cutscene(player, null, &"", only_a)
	cutscene.zoom_out_to_travel = false
	cutscene.motion_blur = BLUR
	cutscene.max_blur = MAX_BLUR
	var shot: CameraShot = cutscene.get_child(0) as CameraShot
	shot.keep_zoom = true
	var home_zoom: float = _camera.zoom.x
	var arrived: Array[bool] = [false]
	shot.arrived.connect(func() -> void: arrived[0] = true)
	cutscene.play()
	await wait_frames(2)
	var woke_early: bool = not tracker.is_asleep(thing) and not arrived[0]
	var widest: Array[float] = [0.0, 0.0]
	var zoom_off: Array[float] = [0.0]
	var watch: Callable = func() -> void:
		zoom_off[0] = maxf(zoom_off[0], absf(_camera.zoom.x - home_zoom))
		if not arrived[0]:
			widest[0] = maxf(widest[0], blur.get_streak().length())
	physics_frame.connect(watch)
	await wait_until(func() -> bool: return arrived[0], MAX_FRAMES)
	var centred: bool = (_camera.global_position.distance_to(_camera.centre_to_show(VIEW_A, home_zoom))
			<= PLACE_TOLERANCE)
	await wait_frames(roundi(HOLD * Engine.physics_ticks_per_second / 2.0))
	widest[1] = blur.get_streak().length()
	await wait_until(func() -> bool: return not cutscene.is_playing(), MAX_FRAMES)
	physics_frame.disconnect(watch)
	var cleared: bool = blur.get_streak() == Vector2.ZERO and tracker.extra_views.is_empty()
	cutscene.queue_free()
	thing.queue_free()
	await wait_frames(MOVE_FRAMES)
	return report(slept and woke_early and zoom_off[0] < 0.001 and centred and widest[0] > 1.0
			and widest[0] <= MAX_BLUR + 0.001 and widest[1] == 0.0 and cleared,
			("Keep Zoom: far thing asleep first %s, awake before the camera got there %s, zoom moved %.4f, centred on "
			+ "A %s, widest streak moving %.1f px (max %.0f), streak holding %.1f, streak and way cleared after %s")
			% [slept, woke_early, zoom_off[0], centred, widest[0], MAX_BLUR, widest[1], cleared])


## With the Motion blur option of the autoload Settings off.
func _with_the_motion_blur_option_off_the_camera_never_streaks() -> bool:
	var settings: GameSettings = root.get_node_or_null(^"Settings") as GameSettings
	if settings == null:
		return report(false, "Motion blur: the autoload Settings is missing")
	var blur: MotionBlur = _camera.get_node(^"%MotionBlur") as MotionBlur
	var streak: Vector2 = Vector2(MAX_BLUR, 0.0)
	settings.set_motion_blur(false)
	_camera.set_motion_blur(streak)
	var off: Vector2 = blur.get_streak()
	settings.set_motion_blur(true)
	_camera.set_motion_blur(streak)
	var on: Vector2 = blur.get_streak()
	_camera.set_motion_blur(Vector2.ZERO)
	settings.set_motion_blur(GameSettings.DEFAULT_MOTION_BLUR)
	return report(off == Vector2.ZERO and on == streak,
			"Motion blur: a streak of %s px asked for shows %s with the option off and %s with it on"
			% [streak, off, on])


## With the Reduce motion option of the autoload Settings on, the cutscene cuts.
func _with_reduce_motion_it_cuts_to_the_shot_and_back(player: Player) -> bool:
	var settings: GameSettings = root.get_node_or_null(^"Settings") as GameSettings
	if settings == null:
		return report(false, "Reduce motion: the autoload Settings is missing")
	var blur: MotionBlur = _camera.get_node(^"%MotionBlur") as MotionBlur
	var only_a: Array[Rect2] = [VIEW_A]
	var cutscene: CameraCutscene = _make_cutscene(player, null, &"", only_a)
	cutscene.motion_blur = BLUR
	cutscene.max_blur = MAX_BLUR
	var frames: Array[int] = [-1, -1]
	var end_centre: Array[Vector2] = [Vector2.INF]
	(cutscene.get_child(0) as CameraShot).arrived.connect(func() -> void:
			frames[0] = Engine.get_physics_frames())
	cutscene.finished.connect(func() -> void:
			frames[1] = Engine.get_physics_frames()
			end_centre[0] = _camera.global_position)
	var widest: Array[float] = [0.0]
	var watch: Callable = func() -> void: widest[0] = maxf(widest[0], blur.get_streak().length())
	settings.set_reduce_motion(true)
	var home: Vector2 = _camera.global_position
	var start_frame: int = Engine.get_physics_frames()
	physics_frame.connect(watch)
	cutscene.play()
	await wait_until(func() -> bool: return frames[0] >= 0, MAX_FRAMES)
	var at_a: bool = _shows(VIEW_A)
	await wait_until(func() -> bool: return frames[1] >= 0, MAX_FRAMES)
	physics_frame.disconnect(watch)
	settings.set_reduce_motion(GameSettings.DEFAULT_REDUCE_MOTION)
	cutscene.queue_free()
	await wait_frames(MOVE_FRAMES)
	var to_a: int = frames[0] - start_frame
	var held: int = frames[1] - frames[0]
	# The hold, and the frame of the cut back to the man.
	var hold: int = roundi(HOLD * Engine.physics_ticks_per_second) + 1
	var back: bool = end_centre[0].distance_to(home) <= PLACE_TOLERANCE
	return report(at_a and to_a <= FRAME_TOLERANCE and absi(held - hold) <= FRAME_TOLERANCE
			and back and widest[0] == 0.0,
			("Reduce motion: shot A shown %s, %d frames after the start (at most %d), held %d "
			+ "frames (%d expected), back on the man %s, widest streak %.1f px (none)")
			% [at_a, to_a, FRAME_TOLERANCE, held, hold, back, widest[0]])


func _it_leans_cuts_and_closes_in_while_the_gate_shakes_the_screen(player: Player) -> bool:
	var tracker: ActivityTracker = _camera.get_node(^"%ActivityTracker") as ActivityTracker
	var shake: CameraShake = _camera.get_node(^"CameraShake") as CameraShake
	var thing: FarThing = FarThing.new()
	thing.position = VIEW_A.get_center()
	root.add_child(thing)
	var gate: Gate = _make_gate(VIEW_A.get_center() + Vector2(0.0, 96.0))
	var slept: bool = await wait_until(tracker.is_asleep.bind(thing), MAX_FRAMES)
	var only_a: Array[Rect2] = [VIEW_A]
	var cutscene: CameraCutscene = _make_cutscene(player, null, &"", only_a)
	cutscene.cuts_to_the_shots = true
	cutscene.lean_time = LEAN_TIME
	cutscene.lean_distance = LEAN_DISTANCE
	var home: Vector2 = _camera.global_position
	var home_zoom: float = _camera.zoom.x
	var first_zoom: float = minf(_zoom_for(VIEW_A), home_zoom * cutscene.cut_zoom)
	var arrived: Array[int] = [-1]
	(cutscene.get_child(0) as CameraShot).arrived.connect(func() -> void:
			arrived[0] = Engine.get_physics_frames()
			gate.unlock(GATE_SLIDE))
	var end_pose: Array = []
	cutscene.finished.connect(func() -> void: end_pose.append_array([_camera.global_position, _camera.zoom.x]))
	var leaned: float = 0.0
	var on_the_way: int = 0
	var zooms: Array[float] = []
	var woke_before_the_cut: bool = false
	var least_shake: float = INF
	var early_shake: float = 0.0
	var last_shake: float = 0.0
	var start_frame: int = Engine.get_physics_frames()
	cutscene.play()
	while cutscene.is_playing() and Engine.get_physics_frames() - start_frame < MAX_FRAMES:
		await physics_frame
		await process_frame
		if not cutscene.is_playing():
			break
		last_shake = shake.get_trauma()
		if arrived[0] < 0:
			early_shake = maxf(early_shake, last_shake)
		var from_home: float = _camera.global_position.distance_to(home)
		if from_home <= cutscene.lean_distance:
			leaned = maxf(leaned, from_home)
			woke_before_the_cut = woke_before_the_cut or not tracker.is_asleep(thing)
			continue
		zooms.append(_camera.zoom.x)
		if _camera.global_position.distance_to(_camera.centre_to_show(VIEW_A, _camera.zoom.x)) > PLACE_TOLERANCE:
			on_the_way += 1
		if arrived[0] >= 0 and gate.is_sliding() and Engine.get_physics_frames() - arrived[0] > FRAME_TOLERANCE:
			least_shake = minf(least_shake, shake.get_trauma())
	var seconds: float = float(Engine.get_physics_frames() - start_frame) / Engine.physics_ticks_per_second
	var to_the_gate: float = float(arrived[0] - start_frame) / Engine.physics_ticks_per_second
	var back: bool = (end_pose.size() == 2 and (end_pose[0] as Vector2).distance_to(home) <= PLACE_TOLERANCE
			and absf(end_pose[1] - home_zoom) < 0.001)
	var closer_each_frame: bool = zooms.size() > 1
	for index: int in range(1, zooms.size()):
		closer_each_frame = closer_each_frame and zooms[index] >= zooms[index - 1] - 0.0001
	var ends: Vector2 = Vector2(zooms[0], zooms[-1]) if not zooms.is_empty() else Vector2.ZERO
	await wait_frames(MOVE_FRAMES * 3)
	var still_after: bool = shake.get_trauma() == 0.0 and tracker.extra_views.is_empty()
	var tolerance: float = float(FRAME_TOLERANCE + 1) / Engine.physics_ticks_per_second
	var passed: bool = report(slept and woke_before_the_cut and leaned > cutscene.lean_distance * 0.8 and on_the_way == 0
			and absf(ends.x - first_zoom) < 0.01 and absf(ends.y - first_zoom * cutscene.close_in) < 0.01
			and closer_each_frame and absf(to_the_gate - cutscene.lean_time - cutscene.settle_time) <= tolerance
			and absf(seconds - cutscene.lean_time - cutscene.close_in_time) <= tolerance
			and is_equal_approx(gate.slide_time, 0.8) and least_shake > 0.0 and least_shake <= 1.0
			and early_shake == 0.0 and last_shake == 0.0 and back and still_after,
			("Cut: far thing asleep first %s, awake before the cut %s, leaned %.0f px of %.0f, %d frames between the man "
			+ "and the shot (0), zoom %.3f to %.3f (expected %.3f to %.3f) and never back %s, shot reached after %.2f s, "
			+ "over after %.2f s, least trauma while the gate slid %.2f, before it %.2f and as the shot ends %.2f (0), "
			+ "back on the man %s, still after %s")
			% [slept, woke_before_the_cut, leaned, cutscene.lean_distance, on_the_way, ends.x, ends.y, first_zoom,
			first_zoom * cutscene.close_in, closer_each_frame, to_the_gate, seconds, least_shake, early_shake, last_shake,
			back, still_after])
	for node: Node in [cutscene, gate, thing]:
		node.queue_free()
	await wait_frames(MOVE_FRAMES)
	return passed


func _with_reduce_motion_the_cut_has_no_lean_and_no_close_in(player: Player) -> bool:
	var settings: GameSettings = root.get_node_or_null(^"Settings") as GameSettings
	if settings == null:
		return report(false, "Reduce motion, cut: the autoload Settings is missing")
	var only_a: Array[Rect2] = [VIEW_A]
	var cutscene: CameraCutscene = _make_cutscene(player, null, &"", only_a)
	cutscene.cuts_to_the_shots = true
	var shake: CameraShake = _camera.get_node(^"CameraShake") as CameraShake
	var gate: Gate = _make_gate(VIEW_A.get_center() + Vector2(0.0, 96.0))
	(cutscene.get_child(0) as CameraShot).arrived.connect(gate.unlock.bind(GATE_SLIDE))
	var most_shake: float = 0.0
	var slid: int = 0
	settings.set_reduce_motion(true)
	var home: Vector2 = _camera.global_position
	var home_zoom: float = _camera.zoom.x
	var first_zoom: float = minf(_zoom_for(VIEW_A), home_zoom * cutscene.cut_zoom)
	var elsewhere: int = 0
	var on_the_shot: int = 0
	cutscene.play()
	for frame: int in MAX_FRAMES:
		await physics_frame
		if not cutscene.is_playing():
			break
		slid += int(gate.is_sliding())
		most_shake = maxf(most_shake, shake.get_trauma())
		if _camera.global_position.distance_to(_camera.centre_to_show(VIEW_A, first_zoom)) <= PLACE_TOLERANCE \
				and absf(_camera.zoom.x - first_zoom) < 0.001:
			on_the_shot += 1
		elif _camera.global_position.distance_to(home) > PLACE_TOLERANCE or absf(_camera.zoom.x - home_zoom) > 0.001:
			elsewhere += 1
	settings.set_reduce_motion(GameSettings.DEFAULT_REDUCE_MOTION)
	var expected: int = roundi(cutscene.close_in_time * Engine.physics_ticks_per_second)
	cutscene.queue_free()
	gate.queue_free()
	await wait_frames(MOVE_FRAMES)
	return report(elsewhere == 0 and absi(on_the_shot - expected) <= FRAME_TOLERANCE and _is_the_shown_slide(slid)
			and most_shake == 0.0,
			("Reduce motion, cut: %d frames still on the shot (%d expected), %d frames moving (0), the gate slid for "
			+ "%d frames, most trauma %.2f (0)") % [on_the_shot, expected, elsewhere, slid, most_shake])


func _after_a_talk_it_leans_from_the_talks_framing(player: Player) -> bool:
	var only_a: Array[Rect2] = [VIEW_A]
	var cutscene: CameraCutscene = _make_cutscene(player, null, &"", only_a)
	cutscene.cuts_to_the_shots = true
	cutscene.lean_time = LEAN_TIME
	cutscene.lean_distance = LEAN_DISTANCE
	var home: Vector2 = _camera.global_position
	var home_zoom: float = _camera.zoom.x
	var talk_centre: Vector2 = home + TALK_ASIDE
	var talk_zoom: float = home_zoom * TALK_ZOOM
	_camera.direct()
	_camera.global_position = talk_centre
	_camera.zoom = Vector2.ONE * talk_zoom
	_camera.let_be_taken()
	var end_pose: Array = []
	cutscene.finished.connect(func() -> void: end_pose.append_array([_camera.global_position, _camera.zoom.x]))
	cutscene.play()
	var lean_frames: float = cutscene.lean_time * Engine.physics_ticks_per_second
	var last: Vector2 = talk_centre
	var biggest_step: float = 0.0
	var kept_zoom: bool = true
	for frame: int in int(lean_frames) - FRAME_TOLERANCE:
		await physics_frame
		biggest_step = maxf(biggest_step, _camera.global_position.distance_to(last))
		last = _camera.global_position
		kept_zoom = kept_zoom and is_equal_approx(_camera.zoom.x, talk_zoom)
	var fastest_lean: float = 2.0 * cutscene.lean_distance / lean_frames
	var leaned: float = last.distance_to(talk_centre)
	await wait_until(func() -> bool: return not end_pose.is_empty(), MAX_FRAMES)
	var back: bool = (end_pose.size() == 2 and (end_pose[0] as Vector2).distance_to(home) <= PLACE_TOLERANCE
			and absf(end_pose[1] - home_zoom) < 0.001)
	var passed: bool = report(biggest_step <= fastest_lean and leaned > cutscene.lean_distance * 0.8 and kept_zoom
			and back,
			("Cut after a talk: biggest step %.1f px a frame (%.1f at most), leaned %.0f px of %.0f from the talk's "
			+ "framing, its zoom kept %s, back on the man %s")
			% [biggest_step, fastest_lean, leaned, cutscene.lean_distance, kept_zoom, back])
	cutscene.queue_free()
	await wait_frames(MOVE_FRAMES)
	return passed


func _back_on_the_man_the_camera_is_at_rest(player: Player, stand_in: StandInInput, skip_after: float,
		jumping: bool = false) -> bool:
	_camera.use_framing(FIXED_NAME, true)
	player.global_position = START
	await wait_frames(REST_FRAMES)
	player.global_position.x += ASIDE
	await wait_frames(REST_FRAMES)
	var gate: Gate = _make_gate(VIEW_A.get_center() + Vector2(0.0, 96.0))
	var only_a: Array[Rect2] = [VIEW_A]
	var cutscene: CameraCutscene = _make_cutscene(player, null, &"", only_a)
	cutscene.cuts_to_the_shots = true
	var reached: Array[int] = [0]
	cutscene.shot_reached.connect(func(_shot: CameraShot) -> void:
		reached[0] += 1
		gate.unlock(GATE_SLIDE))
	var back_at: Array[Vector2] = []
	cutscene.finished.connect(func() -> void: back_at.append_array([_camera.global_position, _camera.zoom]))
	var floor_y: float = player.global_position.y
	if jumping:
		cutscene.pauses_the_level = true
		cutscene.keep_running.append(gate)
		stand_in.hold_jump = true
		stand_in.press_jump()
		await wait_until(func() -> bool: return player.global_position.y < floor_y - JUMPED, MAX_FRAMES)
	var in_the_air: float = floor_y - player.global_position.y
	var home: Vector2 = _camera.global_position
	var start_frame: int = Engine.get_physics_frames()
	var before: float = 0.0
	cutscene.play()
	_camera._peek = ASIDE
	for _frame: int in MAX_FRAMES:
		var moved: float = _camera.global_position.distance_to(home)
		if moved > FAR_AWAY:
			break
		before = maxf(before, moved)
		await physics_frame
	if skip_after > 0.0:
		var skip_frame: int = start_frame + roundi(skip_after * Engine.physics_ticks_per_second)
		await wait_until(func() -> bool: return Engine.get_physics_frames() >= skip_frame, MAX_FRAMES)
		await _press_jump(stand_in)
	var back: bool = await wait_until(func() -> bool: return back_at.size() == 2, MAX_FRAMES)
	var drift: float = 0.0
	var zoomed: float = 0.0
	for _frame: int in AFTER_FRAMES if back else 0:
		await physics_frame
		await process_frame
		drift = maxf(drift, (_camera.global_position + _camera.offset).distance_to(back_at[0]))
		zoomed = maxf(zoomed, absf(_camera.zoom.x - back_at[1].x))
	var man_x: float = player.global_position.x + (player.get_node(^"CollisionShape2D") as Node2D).position.x
	var off_him: float = absf(_camera.global_position.x - man_x)
	await wait_until(func() -> bool: return not gate.is_sliding(), MAX_FRAMES)
	var open: bool = gate.is_unlocked()
	var height_off: float = absf(back_at[0].y - home.y) if back else INF
	stand_in.hold_jump = false
	cutscene.queue_free()
	gate.queue_free()
	_camera.use_framing(GameCamera.OWN_FRAMING_NAME)
	player.global_position = START
	await wait_frames(REST_FRAMES)
	var most_drift: float = LANDING_TOLERANCE if jumping else 0.0
	return report(back and before == 0.0 and drift <= most_drift and zoomed == 0.0 and off_him <= PLACE_TOLERANCE
			and height_off <= PLACE_TOLERANCE and reached[0] == 1 and open,
			("Back on the man, %s, %.0f px off the floor: the camera moved %.2f px before the cut (0) and %.2f px, shake "
			+ "included, with %.4f of zoom in the %d frames after the return (0), %.2f px off him, %.2f px off the height "
			+ "it left, shot reached %d time(s), gate open %s")
			% ["skipped after %.1f s" % skip_after if skip_after > 0.0 else "to the end", in_the_air, before, drift, zoomed,
			AFTER_FRAMES, off_him, height_off, reached[0], open])


func _reduce_motion_changed_halfway_never_moves_the_zoom(player: Player) -> bool:
	var settings: GameSettings = root.get_node_or_null(^"Settings") as GameSettings
	if settings == null:
		return report(false, "Reduce motion changed halfway: the autoload Settings is missing")
	var only_a: Array[Rect2] = [VIEW_A]
	var zoomed: Array[float] = []
	for on_at_the_cut: bool in [true, false]:
		settings.set_reduce_motion(on_at_the_cut)
		var cutscene: CameraCutscene = _make_cutscene(player, null, &"", only_a)
		cutscene.cuts_to_the_shots = true
		cutscene.play()
		await wait_until(_is_on_a, MAX_FRAMES)
		await wait_frames(HALFWAY_FRAMES)
		settings.set_reduce_motion(not on_at_the_cut)
		var at_the_change: float = _camera.zoom.x
		var most: float = 0.0
		for _frame: int in HALFWAY_FRAMES:
			await physics_frame
			most = maxf(most, absf(_camera.zoom.x - at_the_change) if _is_on_a() else INF)
		zoomed.append(most)
		await wait_until(func() -> bool: return not cutscene.is_playing(), MAX_FRAMES)
		cutscene.queue_free()
		await wait_frames(MOVE_FRAMES)
	settings.set_reduce_motion(GameSettings.DEFAULT_REDUCE_MOTION)
	return report(zoomed == [0.0, 0.0],
			"Reduce motion changed halfway: the zoom moved %.4f after it went off and %.4f after it went on (0)" % zoomed)


func _is_on_a() -> bool:
	return _camera.global_position.distance_to(_camera.centre_to_show(VIEW_A, _camera.zoom.x)) <= PLACE_TOLERANCE


func _a_settle_time_past_the_close_in_still_opens_the_gate(player: Player) -> bool:
	var gate: Gate = _make_gate(VIEW_A.get_center() + Vector2(0.0, 96.0))
	var only_a: Array[Rect2] = [VIEW_A]
	var cutscene: CameraCutscene = _make_cutscene(player, null, &"", only_a)
	cutscene.cuts_to_the_shots = true
	cutscene.settle_time = LONG_SETTLE
	cutscene.close_in_time = SHORT_CLOSE_IN
	var reached: Array[int] = [0]
	cutscene.shot_reached.connect(func(_shot: CameraShot) -> void:
		reached[0] += 1
		gate.unlock(GATE_SLIDE))
	cutscene.play()
	var finished: bool = await wait_until(func() -> bool: return not cutscene.is_playing(), MAX_FRAMES)
	var open: bool = gate.is_unlocked()
	cutscene.queue_free()
	gate.queue_free()
	await wait_frames(MOVE_FRAMES)
	return report(finished and reached[0] == 1 and open,
			"Settle Time %.1f s with Close In Time %.1f s: finished %s, shot reached %d time(s), gate open %s"
			% [LONG_SETTLE, SHORT_CLOSE_IN, finished, reached[0], open])


func _a_gate_freed_halfway_logs_no_error(player: Player) -> bool:
	var errors: ErrorLog = ErrorLog.new()
	var gate: Gate = _make_gate(VIEW_A.get_center() + Vector2(0.0, 96.0))
	var only_a: Array[Rect2] = [VIEW_A]
	var cutscene: CameraCutscene = _make_cutscene(player, null, &"", only_a)
	cutscene.cuts_to_the_shots = true
	(cutscene.get_child(0) as CameraShot).arrived.connect(gate.unlock.bind(GATE_SLIDE))
	cutscene.play()
	var slid: bool = await wait_until(gate.is_sliding, MAX_FRAMES)
	await wait_frames(MOVE_FRAMES)
	OS.add_logger(errors)
	gate.free()
	var finished: bool = await wait_until(func() -> bool: return not cutscene.is_playing(), MAX_FRAMES)
	OS.remove_logger(errors)
	var logged: PackedStringArray = errors.take()
	cutscene.queue_free()
	await wait_frames(MOVE_FRAMES)
	return report(slid and finished and logged.is_empty(),
			"A gate freed as it slides: slid first %s, finished %s, %d error(s) logged %s"
			% [slid, finished, logged.size(), logged.slice(0, 1)])


func _an_unlocker_opens_its_gates_when_the_camera_gets_there(player: Player) -> bool:
	var cutscene: CameraCutscene = _make_cutscene(player, null, PAN_EVENT)
	var gate: Gate = _make_gate(Vector2(2000.0, 0.0))
	var unlocker: GateUnlocker = _make_unlocker(Vector2(200.0, 0.0), gate, cutscene)
	var shut_on_start: Array[bool] = [false]
	var open_on_arrival: Array[bool] = [false]
	cutscene.started.connect(func() -> void: shut_on_start[0] = not gate.is_unlocked())
	var first_shot: CameraShot = cutscene.get_child(0) as CameraShot
	first_shot.arrived.connect(func() -> void: open_on_arrival[0] = gate.is_unlocked(), CONNECT_DEFERRED)
	player.global_position = Vector2(200.0, -2.0)
	await wait_frames(MOVE_FRAMES)
	await _press_interact()
	var playing: bool = cutscene.is_playing() and unlocker.is_activated()
	await wait_until(func() -> bool: return not cutscene.is_playing(), MAX_FRAMES)
	var other_gate: Gate = _make_gate(Vector2(2400.0, 0.0))
	var other: GateUnlocker = _make_unlocker(Vector2(200.0, 0.0), other_gate, cutscene)
	await wait_frames(MOVE_FRAMES)
	unlocker.queue_free()
	await _press_interact()
	var at_once: bool = other.is_activated() and other_gate.is_unlocked() and not cutscene.is_playing()
	for node: Node in [cutscene, gate, other_gate, other]:
		node.queue_free()
	player.global_position = START
	await wait_frames(MOVE_FRAMES)
	return report(playing and shut_on_start[0] and open_on_arrival[0] and at_once,
			"Unlocker: Interact plays its cutscene %s, gate shut as it starts %s, opening once the camera is there %s, "
			% [playing, shut_on_start[0], open_on_arrival[0]] + "seen, the next one opens at once %s" % at_once)


func _level_1_has_its_cutscenes_and_phase_2_locks_gate_b() -> bool:
	var level: Node2D = (load(LEVEL1_SCENE) as PackedScene).instantiate() as Node2D
	root.add_child(level)
	await physics_frame
	var overview_gone: bool = level.get_node_or_null(^"Cutscenes/Phase1Overview") == null
	var intro: CameraCutscene = level.get_node(^"Cutscenes/Phase2Intro") as CameraCutscene
	var opening: CameraCutscene = level.get_node(^"Cutscenes/GateBOpening") as CameraCutscene
	var unlocker: GateUnlocker = level.get_node(^"GateUnlockers/UnlockerB") as GateUnlocker
	var gate: Gate = level.get_node(^"Gates/GateB") as Gate
	var player: Player = level.get_node(^"Player") as Player
	var asmodeus: Asmodeus = level.get_node(^"Asmodeus") as Asmodeus
	var camera: GameCamera = level.get_node(^"GameCamera") as GameCamera
	var blur: MotionBlur = camera.get_node(^"%MotionBlur") as MotionBlur
	var wired: bool = (overview_gone and intro.trigger_zone == null and intro.talk_cue == "asmodeus_offer"
			and asmodeus.talk_ended.is_connected(intro.play_after_talk) and not intro.event.is_empty()
			and intro.replay_phase == 0 and intro.replay_event.is_empty()
			and opening.trigger_zone == null and unlocker.cutscene == opening and opening.event.is_empty())
	var quick: bool = _is_one_cut(intro, PHASE_2_TOTAL) and _is_one_cut(opening, PHASE_2_TOTAL)
	# Walking into phase 2's start room no longer starts it, nor does the end of another talk.
	player.global_position = PHASE_2_START
	player.reset_physics_interpolation()
	await wait_frames(MOVE_FRAMES * 3)
	var on_walking_in: bool = intro.is_playing()
	asmodeus.talk_ended.emit("asmodeus_deaths")
	var after_other_talk: bool = intro.is_playing()
	var shut_at: Vector2 = gate.position
	var open_seen: Array[bool] = [false]
	intro.started.connect(func() -> void: open_seen[0] = gate.is_unlocked(), CONNECT_DEFERRED)
	var home_zoom: float = camera.zoom.x
	var closest: Array[float] = [0.0]
	var widest: Array[float] = [0.0]
	var watch: Callable = func() -> void:
		closest[0] = maxf(closest[0], camera.zoom.x)
		widest[0] = maxf(widest[0], blur.get_streak().length())
	physics_frame.connect(watch)
	var sliding: Array[int] = [0]
	var count: Callable = _count_the_slide(gate, sliding)
	asmodeus.talk_ended.emit("asmodeus_offer")
	var started: bool = intro.is_playing()
	var start_frame: int = Engine.get_physics_frames()
	var finished: bool = await wait_until(func() -> bool: return not intro.is_playing(), MAX_FRAMES * 3)
	var seconds: float = float(Engine.get_physics_frames() - start_frame) / Engine.physics_ticks_per_second
	physics_frame.disconnect(watch)
	physics_frame.disconnect(count)
	var zoom_off: float = absf(camera.zoom.x - home_zoom)
	await wait_frames(MOVE_FRAMES)
	var shut: bool = not gate.is_unlocked() and gate.position.is_equal_approx(shut_at)
	var released: bool = not camera.is_directed() and blur.get_streak() == Vector2.ZERO
	level.queue_free()
	await physics_frame
	return report(wired and quick and not on_walking_in and not after_other_talk and started and open_seen[0]
			and finished and absf(seconds - PHASE_2_TOTAL) <= 2.0 / Engine.physics_ticks_per_second
			and zoom_off < 0.001 and closest[0] > home_zoom * 1.1 and widest[0] == 0.0 and shut and released
			and _is_the_shown_slide(sliding[0]),
			("Level 1: no phase 1 cutscene and the others wired %s, phase 2's and gate B's cuts of %.1f s "
			+ "%s, phase 2's starts on walking in %s, after another talk %s, after the offer %s, gate B "
			+ "open as it starts %s, finished %s after %.2f s, zoom back within %.4f after %.3f at the gate, widest streak %.1f px, gate B shut at "
			+ "its place %s, camera released %s, gate B slid shut in %d frames of %.0f")
			% [wired, PHASE_2_TOTAL, quick, on_walking_in, after_other_talk, started, open_seen[0],
			finished, seconds, zoom_off, closest[0], widest[0], shut, released, sliding[0],
			GATE_SLIDE * Engine.physics_ticks_per_second])


## Level 1 started over in phase 2, as after a death there.
func _level_1_replays_phase_2_only_switched_on_and_pans_to_gate_b_every_time() -> bool:
	var progress: GameProgress = root.get_node(^"GameState") as GameProgress
	var stats: GameRunStats = root.get_node(^"RunStats") as GameRunStats
	progress.reset()
	stats.reset()
	for event: StringName in [&"lust_phase_2_reached", &"answered_asmodeus_offer", &"lust_phase_2_intro_seen"]:
		progress.mark_event(event)
	var scene: PackedScene = load(LEVEL1_SCENE) as PackedScene
	var pans: Array[bool] = []

	# No death in phase 2 yet: it does not play again.
	var level: Node2D = _phase_2_copy(scene, true)
	root.add_child(level)
	var intro: CameraCutscene = level.get_node(^"Cutscenes/Phase2Intro") as CameraCutscene
	var replay_frames: int = roundi(intro.replay_delay * Engine.physics_ticks_per_second)
	await wait_frames(replay_frames + MOVE_FRAMES)
	var with_no_death: bool = intro.is_playing()
	var in_phase_2: bool = stats.get_phase() == 2
	pans.append(await _unlocker_b_pans(level))
	level.queue_free()
	await physics_frame

	# His first death in phase 2: level 1 as it ships stays on him; switched on, it plays again once the screen is back.
	stats.record_death(&"test_phase_2_death")
	level = _phase_2_copy(scene, false)
	root.add_child(level)
	intro = level.get_node(^"Cutscenes/Phase2Intro") as CameraCutscene
	var lesson_slide: Array[int] = [0]
	var count: Callable = _count_the_slide(level.get_node(^"Gates/GateB") as Gate, lesson_slide)
	var shipped_replayed: bool = await wait_until(intro.is_playing, replay_frames + MOVE_FRAMES)
	# As it ships, gate B's own lesson that it shut shows instead: unlocker B pans once it is over.
	await wait_until(func() -> bool: return not CameraCutscene.holds_the_game(self), MAX_FRAMES * 3)
	physics_frame.disconnect(count)
	pans.append(await _unlocker_b_pans(level))
	level.queue_free()
	await physics_frame
	level = _phase_2_copy(scene, true)
	intro = level.get_node(^"Cutscenes/Phase2Intro") as CameraCutscene
	var gate: Gate = level.get_node(^"Gates/GateB") as Gate
	var added_at: int = Engine.get_physics_frames()
	var started_at: Array[int] = [-1]
	var open_seen: Array[bool] = [false]
	var on_start: Callable = func() -> void:
		started_at[0] = Engine.get_physics_frames()
		open_seen[0] = gate.is_unlocked()
	intro.started.connect(on_start, CONNECT_DEFERRED)
	root.add_child(level)
	var replayed: bool = await wait_until(intro.is_playing, replay_frames + MOVE_FRAMES)
	var waited: int = started_at[0] - added_at
	var marked: bool = progress.has_event(REPLAY_EVENT)
	var finished: bool = await wait_until(func() -> bool: return not intro.is_playing(), MAX_FRAMES * 3)
	await wait_frames(MOVE_FRAMES)
	var shut: bool = not gate.is_unlocked()
	pans.append(await _unlocker_b_pans(level))
	level.queue_free()
	await physics_frame

	# His second death there: no more.
	stats.record_death(&"test_phase_2_death")
	level = _phase_2_copy(scene, true)
	root.add_child(level)
	intro = level.get_node(^"Cutscenes/Phase2Intro") as CameraCutscene
	await wait_frames(replay_frames + MOVE_FRAMES)
	var after_second: bool = intro.is_playing()
	pans.append(await _unlocker_b_pans(level))
	level.queue_free()
	await physics_frame
	return report(in_phase_2 and not with_no_death and not shipped_replayed and replayed
			and absi(waited - replay_frames) <= FRAME_TOLERANCE and marked and open_seen[0] and finished and shut
			and not after_second and pans.size() == 4 and not pans.has(false) and _is_the_shown_slide(lesson_slide[0]),
			("Level 1 started over in phase 2 %s: plays again with no death %s; after the first, as it ships %s, "
			+ "switched on %s, %d frames after the start (%d expected), marked %s, gate B open as it starts %s, "
			+ "finished %s, gate B shut %s; after the second %s; unlocker B's look in each copy %s; in its lesson, gate B "
			+ "slid shut in %d frames of %.0f")
			% [in_phase_2, with_no_death, shipped_replayed, replayed, waited, replay_frames, marked, open_seen[0],
			finished, shut, after_second, pans, lesson_slide[0], GATE_SLIDE * Engine.physics_ticks_per_second])


func _count_the_slide(gate: Gate, frames: Array[int]) -> Callable:
	var count: Callable = func() -> void: frames[0] += int(gate.is_sliding())
	physics_frame.connect(count)
	return count


func _is_the_shown_slide(frames: int) -> bool:
	return absi(frames - roundi(GATE_SLIDE * Engine.physics_ticks_per_second)) <= FRAME_TOLERANCE


func _phase_2_copy(scene: PackedScene, replay_on: bool) -> Node2D:
	var level: Node2D = scene.instantiate() as Node2D
	if replay_on:
		var intro: CameraCutscene = level.get_node(^"Cutscenes/Phase2Intro") as CameraCutscene
		intro.replay_phase = 2
		intro.replay_event = REPLAY_EVENT
	return level


## Unlocker B used in level: its cutscene plays, the zoom is back and gate B is open by its end.
func _unlocker_b_pans(level: Node2D) -> bool:
	var opening: CameraCutscene = level.get_node(^"Cutscenes/GateBOpening") as CameraCutscene
	var unlocker: GateUnlocker = level.get_node(^"GateUnlockers/UnlockerB") as GateUnlocker
	var gate: Gate = level.get_node(^"Gates/GateB") as Gate
	var camera: GameCamera = level.get_node(^"GameCamera") as GameCamera
	var home_zoom: float = camera.zoom.x
	var sliding: Array[int] = [0]
	var count: Callable = _count_the_slide(gate, sliding)
	unlocker.activate()
	var playing: bool = opening.is_playing()
	var finished: bool = await wait_until(func() -> bool: return not opening.is_playing(), MAX_FRAMES * 3)
	physics_frame.disconnect(count)
	return (playing and finished and absf(camera.zoom.x - home_zoom) < 0.001 and gate.is_unlocked()
			and not camera.is_directed() and _is_the_shown_slide(sliding[0]))


## Whether cutscene cuts to one shot and back, lasting total seconds in all.
func _is_one_cut(cutscene: CameraCutscene, total: float) -> bool:
	var shots: Array[Node] = cutscene.get_children()
	if shots.size() != 1:
		return false
	return (cutscene.cuts_to_the_shots
			and absf(cutscene.lean_time + cutscene.close_in_time - total) <= TOTAL_TOLERANCE)


func _make_zone(rect: Rect2) -> CameraZone:
	var zone: CameraZone = CameraZone.new()
	var shape: RectangleShape2D = RectangleShape2D.new()
	shape.size = rect.size
	var collision: CollisionShape2D = CollisionShape2D.new()
	collision.shape = shape
	collision.position = rect.get_center()
	zone.add_child(collision)
	zone.monitoring = false
	zone.monitorable = false
	root.add_child(zone)
	return zone


## A cutscene with a shot for each of views (two shots, A then B, by default), named Cutscene.
func _make_cutscene(player: Player, zone: CameraZone, event: StringName,
		views: Array[Rect2] = [VIEW_A, VIEW_B]) -> CameraCutscene:
	var cutscene: CameraCutscene = CameraCutscene.new()
	cutscene.name = &"Cutscene"
	cutscene.camera = _camera
	cutscene.player = player
	cutscene.trigger_zone = zone
	cutscene.event = event
	cutscene.return_time = RETURN
	cutscene.cuts_to_the_shots = false
	for view: Rect2 in views:
		var shot: CameraShot = CameraShot.new()
		shot.travel_time = TRAVEL
		shot.hold_time = HOLD
		var frame: ReferenceRect = ReferenceRect.new()
		frame.position = view.position
		frame.size = view.size
		shot.add_child(frame)
		cutscene.add_child(shot)
	root.add_child(cutscene)
	return cutscene


func _make_gate(at: Vector2) -> Gate:
	var gate: Gate = GATE_SCENE.instantiate() as Gate
	gate.position = at
	root.add_child(gate)
	return gate


func _make_unlocker(at: Vector2, gate: Gate, cutscene: CameraCutscene) -> GateUnlocker:
	var unlocker: GateUnlocker = UNLOCKER_SCENE.instantiate() as GateUnlocker
	unlocker.position = at
	unlocker.gates = [gate] as Array[Gate]
	unlocker.cutscene = cutscene
	root.add_child(unlocker)
	return unlocker


## Whether the camera shows view as a shot frames it: as close as the screen allows, in the middle.
func _shows(view: Rect2) -> bool:
	var level: float = _zoom_for(view)
	return (absf(_camera.zoom.x - level) < 0.001
			and _camera.global_position.distance_to(_camera.centre_to_show(view, level)) <= PLACE_TOLERANCE)


func _zoom_for(view: Rect2) -> float:
	return _camera.zoom_to_show(view)


## Jump pressed for the cutscene, which reads the Input Map, and for the man.
func _press_jump(stand_in: StandInInput) -> void:
	Input.action_press(&"jump")
	stand_in.press_jump()
	stand_in.hold_jump = true
	await physics_frame
	Input.action_release(&"jump")
	stand_in.hold_jump = false
	await physics_frame


func _press_interact() -> void:
	Input.action_press(&"interact")
	await wait_frames(PRESS_DELAY_FRAMES)
	Input.action_release(&"interact")
	await physics_frame
