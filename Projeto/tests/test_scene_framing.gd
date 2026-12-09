extends "res://tests/support/menu_test.gd"

const Lesson = preload("res://scenes/levels/crucifix_lesson/crucifix_lesson.gd")
const LEVEL1_PATH: String = "res://scenes/levels/lust/level1.tscn"
const BALLOON_PATH: String = "res://scenes/screens/dialogue_balloon.tscn"
const STAGE_PATH: NodePath = ^"Balloon/Stage"
const BOX_PATH: NodePath = ^"Balloon/Stage/Box"
const LESSON_PATH: NodePath = ^"Tutorial/CrucifixLesson"
const DOG_PATH: NodePath = ^"Tutorial/BlockerDemon"
const BEFORE_CORRIDOR: Vector2 = Vector2(2976.0, 960.0)
const SAVE_PATH: String = "user://test_scene_framing_save.cfg"
const SCREEN_SIZE: Vector2i = Vector2i(1920, 1080)
const SCREEN_HEIGHTS: Array[float] = [1080.0, 1200.0, 1440.0]
const SPEEDS: Array[float] = [0.0, 1.0, 3.0, 10.0]
const SAMPLES: int = 100
const SLOPE_STEP: float = 0.0001
const SLOPE_TOLERANCE: float = 0.01
const EPSILON: float = 0.000001
const POINT_TOLERANCE: float = 0.001
const ZOOM_TOLERANCE: float = 0.01
const PIXEL_TOLERANCE: float = 1.0
const STILL_PIXELS: float = 0.5
const STILL_ZOOM: float = 0.0001
const FRAME_MARGIN: int = 2
const SETTLE_FRAMES: int = 10
const HALF_TAP_FRAMES: int = 2
const MOST_TAPS: int = 40
const WALK_IN_FRAMES: int = 300
const WALK_FRAMES: int = 30
const LEAST_WALK: float = 20.0
const SWITCH_WINDOW_BEFORE: int = 8
const SWITCH_WINDOW_AFTER: int = 4
const STEP_RATIO_LOW: float = 0.5
const STEP_RATIO_HIGH: float = 2.0

var _settings: GameSettings


func _initialize() -> void:
	await process_frame
	root.size = SCREEN_SIZE
	await process_frame
	SaveFile.default_path = SAVE_PATH
	_settings = root.get_node(^"Settings") as GameSettings
	var settings_path: String = _settings.path
	var reduced_before: bool = _settings.is_reduce_motion_on()
	_settings.path = ""
	_settings.set_reduce_motion(false)
	var results: Array[bool] = []
	results.append(_the_anchor_glides_evenly_across_the_screen())
	results.append(_a_move_starts_at_its_speed_and_rests_at_its_end())
	results.append(_the_room_keeps_under_the_lines_box())
	results.append(await _a_new_game_cuts_close_to_him_and_pulls_back_to_the_camera_s_own())
	results.append(await _his_last_line_brings_the_camera_back_in_end_time_and_then_frees_him())
	results.append(await _the_lesson_frames_him_and_the_dog_until_his_last_line())
	results.append(await _with_reduce_motion_neither_scene_moves_the_camera())
	_settings.set_reduce_motion(reduced_before)
	_settings.path = settings_path
	_progress().reset()
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	SaveFile.default_path = ""
	finish(results)


func _the_anchor_glides_evenly_across_the_screen() -> bool:
	var anchor: Vector2 = Vector2(300.0, 200.0)
	var from: Vector2 = Vector2(280.0, 150.0)
	var to: Vector2 = Vector2(900.0, -100.0)
	var from_zoom: float = 3.0
	var to_zoom: float = 0.8
	var starts: Vector2 = Framing.centre_along(anchor, from, from_zoom, to, to_zoom, 0.0, from_zoom)
	var ends: Vector2 = Framing.centre_along(anchor, from, from_zoom, to, to_zoom, 1.0, to_zoom)
	var half_zoom: float = TalkShot.zoom_along(from_zoom, to_zoom, 0.5)
	var half: Vector2 = Framing.centre_along(anchor, from, from_zoom, to, to_zoom, 0.5, half_zoom)
	var on_screen: Vector2 = (anchor - half) * half_zoom
	var expected: Vector2 = ((anchor - from) * from_zoom + (anchor - to) * to_zoom) / 2.0
	return report(starts.distance_to(from) < POINT_TOLERANCE and ends.distance_to(to) < POINT_TOLERANCE
			and on_screen.distance_to(expected) < POINT_TOLERANCE,
			("Anchored path: starts at %s (%s expected), ends at %s (%s expected); half way the anchor is %s"
			+ " from the screen's middle (%s expected)") % [starts, from, ends, to, on_screen, expected])


func _a_move_starts_at_its_speed_and_rests_at_its_end() -> bool:
	var wrong: Array[String] = []
	for speed: float in SPEEDS:
		var most: float = minf(speed, Framing.MOST_START_SPEED)
		var first: float = Framing.ease_from(SLOPE_STEP, speed) / SLOPE_STEP
		var last: float = (1.0 - Framing.ease_from(1.0 - SLOPE_STEP, speed)) / SLOPE_STEP
		var goes_back: bool = false
		var past_end: bool = false
		var previous: float = 0.0
		for sample: int in range(1, SAMPLES + 1):
			var along: float = Framing.ease_from(float(sample) / SAMPLES, speed)
			goes_back = goes_back or along < previous - EPSILON
			past_end = past_end or along > 1.0 + EPSILON
			previous = along
		var at_start: float = Framing.ease_from(0.0, speed)
		var at_end: float = Framing.ease_from(1.0, speed)
		if (absf(at_start) > EPSILON or absf(at_end - 1.0) > EPSILON or absf(first - most) > SLOPE_TOLERANCE
				or last > SLOPE_TOLERANCE or goes_back or past_end):
			wrong.append("speed %.1f: from %.4f to %.4f, starting at %.3f (%.1f expected), ending at %.4f,"
					% [speed, at_start, at_end, first, most, last]
					+ " going back %s, past its end %s" % [goes_back, past_end])
	return report(wrong.is_empty(), "A move from a speed, for speeds %s: %s" % [SPEEDS,
			"from 0 to 1, at that speed up to %.1f, to rest" % Framing.MOST_START_SPEED if wrong.is_empty()
			else "; ".join(wrong)])


func _the_room_keeps_under_the_lines_box() -> bool:
	var balloon: Node = (load(BALLOON_PATH) as PackedScene).instantiate()
	var stage: Control = balloon.get_node(STAGE_PATH) as Control
	var box: Control = balloon.get_node(BOX_PATH) as Control
	var framing: Framing = Framing.new()
	var seen: Array[String] = []
	var passed: bool = true
	for height: float in SCREEN_HEIGHTS:
		var box_bottom: float = height / 2.0 + stage.offset_top + box.offset_bottom
		var room_top: float = height * framing.box_share + framing.head_gap
		passed = passed and room_top >= box_bottom
		seen.append("%.0f px high, the room from %.1f, the box to %.1f" % [height, room_top, box_bottom])
	framing.queue_free()
	balloon.queue_free()
	return report(passed, "The room under the lines' box: %s" % "; ".join(seen))


func _a_new_game_cuts_close_to_him_and_pulls_back_to_the_camera_s_own() -> bool:
	var asked_frame: int = Engine.get_physics_frames()
	var level: Level = await _start_level(true)
	var camera: GameCamera = _camera_of(level)
	var framing: Framing = _framing_of(level)
	var opening: Opening = opening_in(level)
	var released_frame: Array[int] = [-1]
	framing.released.connect(func(_source: StringName) -> void:
			released_frame[0] = Engine.get_physics_frames())
	await wait_until(camera.is_directed, SETTLE_FRAMES)
	await physics_frame
	var zoom_at_cut: float = camera.zoom.x
	var close_zoom: float = framing.close_zoom
	var man: Rect2 = _on_screen(camera, framing.figure_rect(level.player))
	var room: Rect2 = framing.get_room()
	var pull_frames: int = roundi(framing.pull_back_time * Engine.physics_ticks_per_second)
	var zoomed_in: bool = false
	var last_zoom: float = camera.zoom.x
	var frames: int = 0
	while camera.is_directed() and frames < pull_frames + SETTLE_FRAMES:
		await physics_frame
		frames += 1
		zoomed_in = zoomed_in or camera.zoom.x > last_zoom + STILL_ZOOM
		last_zoom = camera.zoom.x
	var took: int = released_frame[0] - asked_frame
	var talking: bool = _balloon_of(opening) != null and opening.is_playing()
	var released_at: Vector2 = camera.global_position
	var released_zoom: float = camera.zoom.x
	await wait_frames(SETTLE_FRAMES * 3)
	var drift: float = camera.global_position.distance_to(released_at)
	var zoom_drift: float = absf(camera.zoom.x - released_zoom)
	await _drop(level)
	return report(absf(zoom_at_cut - close_zoom) < ZOOM_TOLERANCE
			and room.grow(PIXEL_TOLERANCE).encloses(man) and not zoomed_in
			and absi(took - pull_frames) <= FRAME_MARGIN and talking and drift < PIXEL_TOLERANCE
			and zoom_drift < ZOOM_TOLERANCE,
			("Pull back: the cut at zoom %.3f (%.2f expected), the man %s in the room %s; zooming in on the way"
			+ " %s; back on its own after %d frames (%d expected), still in his lines %s; then it moves %.2f px"
			+ " and %.4f in zoom") % [zoom_at_cut, close_zoom, man, room, zoomed_in, took,
			pull_frames, talking, drift, zoom_drift])


func _his_last_line_brings_the_camera_back_in_end_time_and_then_frees_him() -> bool:
	var level: Level = await _start_level(true)
	var camera: GameCamera = _camera_of(level)
	var framing: Framing = _framing_of(level)
	var opening: Opening = opening_in(level)
	var stand_in: StandInInput = put_a_stand_in(level.player)
	stand_in.run_direction = 1.0
	var start_x: float = level.player.global_position.x
	var fade_frames: int = roundi(opening.fade_time * Engine.physics_ticks_per_second)
	await wait_until(func() -> bool: return _balloon_of(opening) != null, fade_frames + SETTLE_FRAMES * 3)
	var frames: Array[int] = _frames_from_close_to_release(_balloon_of(opening), framing)
	var zooms: Array[float] = []
	var watch: Callable = func() -> void: zooms.append(log(camera.zoom.x))
	physics_frame.connect(watch)
	var first_zoom_frame: int = Engine.get_physics_frames()
	await _talk_through(opening)
	var end_frames: int = roundi(framing.end_time * Engine.physics_ticks_per_second)
	await wait_until(func() -> bool: return not camera.is_directed(), end_frames + SETTLE_FRAMES)
	physics_frame.disconnect(watch)
	var released: bool = not camera.is_directed()
	var moved_held: float = absf(level.player.global_position.x - start_x)
	var released_zoom: float = camera.zoom.x
	await wait_frames(WALK_FRAMES)
	var walked: float = level.player.global_position.x - start_x
	var zoom_drift: float = absf(camera.zoom.x - released_zoom)
	var switch_at: int = frames[0] - first_zoom_frame
	var ratios: Vector2 = _step_ratios(zooms, switch_at - SWITCH_WINDOW_BEFORE, switch_at + SWITCH_WINDOW_AFTER)
	var took: int = frames[1] - frames[0]
	await _drop(level)
	return report(released and absi(took - end_frames) <= FRAME_MARGIN and moved_held < 1.0
			and walked >= LEAST_WALK and ratios.x < INF and ratios.x >= STEP_RATIO_LOW
			and ratios.y <= STEP_RATIO_HIGH and zoom_drift < ZOOM_TOLERANCE,
			("Early end: back on its own %s %d frames after his balloon closed (%d expected); he moved %.1f px"
			+ " held, then walks %.0f px; zoom steps at the switch from %.2f to %.2f of the one before (%.1f"
			+ " to %.1f); then %.4f in zoom") % [released, took, end_frames, moved_held, walked, ratios.x,
			ratios.y, STEP_RATIO_LOW, STEP_RATIO_HIGH, zoom_drift])


func _the_lesson_frames_him_and_the_dog_until_his_last_line() -> bool:
	var level: Level = await _start_level(false)
	var camera: GameCamera = _camera_of(level)
	var framing: Framing = _framing_of(level)
	var lesson: Lesson = level.get_node(LESSON_PATH) as Lesson
	var dog: Demon = level.get_node(DOG_PATH) as Demon
	var stand_in: StandInInput = await _put_at(level, BEFORE_CORRIDOR)
	stand_in.run_direction = 1.0
	await wait_until(func() -> bool: return _balloon_of(lesson) != null, WALK_IN_FRAMES)
	var own_zoom: float = camera.zoom.x
	var enter_frames: int = roundi(framing.enter_time * Engine.physics_ticks_per_second)
	await wait_frames(enter_frames + FRAME_MARGIN)
	var directed: bool = camera.is_directed()
	var room: Rect2 = framing.get_room()
	var man: Rect2 = _on_screen(camera, framing.figure_rect(level.player))
	var dog_rect: Rect2 = _on_screen(camera, framing.figure_rect(dog))
	var shot_zoom: float = camera.zoom.x
	await _talk_through(lesson)
	await wait_until(func() -> bool: return lesson.get_stage() == Lesson.Stage.WAITING, SETTLE_FRAMES * 3)
	var shot_at: Vector2 = camera.global_position
	stand_in.crucifix_held = true
	var delay_frames: int = roundi(lesson.cleared_delay * Engine.physics_ticks_per_second)
	await wait_until(func() -> bool: return _balloon_of(lesson) != null, delay_frames + SETTLE_FRAMES * 3)
	stand_in.crucifix_held = false
	var kept: bool = (camera.global_position.distance_to(shot_at) < STILL_PIXELS
			and absf(camera.zoom.x - shot_zoom) < STILL_ZOOM)
	var stood_x: float = level.player.global_position.x
	var frames: Array[int] = _frames_from_close_to_release(_balloon_of(lesson), framing)
	await _talk_through(lesson)
	var end_frames: int = roundi(framing.end_time * Engine.physics_ticks_per_second)
	await wait_until(func() -> bool: return not camera.is_directed(), end_frames + SETTLE_FRAMES)
	var took: int = frames[1] - frames[0]
	var released: bool = not camera.is_directed()
	var moved_held: float = absf(level.player.global_position.x - stood_x)
	await wait_frames(WALK_FRAMES)
	var walked: float = level.player.global_position.x - stood_x
	var done: bool = lesson.get_stage() == Lesson.Stage.DONE
	await _drop(level)
	var inside: Rect2 = room.grow(PIXEL_TOLERANCE)
	return report(directed and shot_zoom > own_zoom + ZOOM_TOLERANCE and inside.encloses(man)
			and inside.encloses(dog_rect) and kept and released and absi(took - end_frames) <= FRAME_MARGIN
			and moved_held < 1.0 and walked >= LEAST_WALK and done,
			("Two shot: directed %s at zoom %.3f (its own %.3f); the man %s and the dog %s in the room %s;"
			+ " kept through the throw %s; back on its own %s %d frames after his last balloon closed (%d"
			+ " expected); he moved %.1f px held, then walks %.0f px; done %s") % [directed, shot_zoom,
			own_zoom, man, dog_rect, room, kept, released, took, end_frames, moved_held, walked, done])


func _with_reduce_motion_neither_scene_moves_the_camera() -> bool:
	_settings.set_reduce_motion(true)
	var level: Level = await _start_level(true)
	var opening: Opening = opening_in(level)
	var cameras: Array[GameCamera] = [_camera_of(level)]
	var directed: Array[bool] = [false]
	var watch: Callable = func() -> void: directed[0] = directed[0] or cameras[0].is_directed()
	physics_frame.connect(watch)
	var fade_frames: int = roundi(opening.fade_time * Engine.physics_ticks_per_second)
	await wait_until(func() -> bool: return _balloon_of(opening) != null, fade_frames + SETTLE_FRAMES * 3)
	var stand_in: StandInInput = put_a_stand_in(level.player)
	stand_in.run_direction = 1.0
	var start_x: float = level.player.global_position.x
	await _talk_through(opening)
	await wait_frames(SETTLE_FRAMES + WALK_FRAMES)
	var walked: float = level.player.global_position.x - start_x
	physics_frame.disconnect(watch)
	var opening_directed: bool = directed[0]
	await _drop(level)
	level = await _start_level(false)
	cameras[0] = _camera_of(level)
	directed[0] = false
	physics_frame.connect(watch)
	var through: bool = await _through_the_lesson(level)
	physics_frame.disconnect(watch)
	var lesson_directed: bool = directed[0]
	await _drop(level)
	_settings.set_reduce_motion(false)
	return report(not opening_directed and walked >= LEAST_WALK and through and not lesson_directed,
			("Reduce motion: the opening takes the camera %s, and he walks %.0f px within %d frames of his"
			+ " last line; the lesson played through %s and took the camera %s") % [opening_directed, walked,
			SETTLE_FRAMES + WALK_FRAMES, through, lesson_directed])


func _frames_from_close_to_release(balloon: DialogueBalloon, framing: Framing) -> Array[int]:
	var frames: Array[int] = [-1, -1]
	balloon.tree_exited.connect(func() -> void: frames[0] = Engine.get_physics_frames())
	framing.released.connect(func(_source: StringName) -> void: frames[1] = Engine.get_physics_frames())
	return frames


func _step_ratios(zooms: Array[float], from: int, to: int) -> Vector2:
	var lowest: float = INF
	var highest: float = 0.0
	for index: int in range(maxi(from, 2), mini(to, zooms.size())):
		var before: float = absf(zooms[index - 1] - zooms[index - 2])
		var step: float = absf(zooms[index] - zooms[index - 1])
		if before < EPSILON:
			continue
		lowest = minf(lowest, step / before)
		highest = maxf(highest, step / before)
	return Vector2(lowest, highest)


func _through_the_lesson(level: Level) -> bool:
	var lesson: Lesson = level.get_node(LESSON_PATH) as Lesson
	var stand_in: StandInInput = await _put_at(level, BEFORE_CORRIDOR)
	stand_in.run_direction = 1.0
	if not await wait_until(func() -> bool: return _balloon_of(lesson) != null, WALK_IN_FRAMES):
		return false
	await _talk_through(lesson)
	await wait_until(func() -> bool: return lesson.get_stage() == Lesson.Stage.WAITING, SETTLE_FRAMES * 3)
	stand_in.crucifix_held = true
	var delay_frames: int = roundi(lesson.cleared_delay * Engine.physics_ticks_per_second)
	await wait_until(func() -> bool: return _balloon_of(lesson) != null, delay_frames + SETTLE_FRAMES * 3)
	stand_in.crucifix_held = false
	await _talk_through(lesson)
	return await wait_until(func() -> bool: return lesson.get_stage() == Lesson.Stage.DONE, SETTLE_FRAMES * 3)


func _start_level(opening_due: bool) -> Level:
	_progress().reset()
	_progress().opening_due = opening_due
	_progress().has_crucifix = true
	var level: Level = (load(LEVEL1_PATH) as PackedScene).instantiate() as Level
	root.add_child(level)
	await process_frame
	return level


func _drop(level: Node) -> void:
	Input.action_release(&"jump")
	level.queue_free()
	await process_frame
	_progress().reset()


func _put_at(level: Level, spot: Vector2) -> StandInInput:
	var stand_in: StandInInput = put_a_stand_in(level.player)
	level.player.global_position = (level.get_node(^"Tutorial") as Node2D).to_global(spot)
	await wait_until(level.player.is_on_floor, SETTLE_FRAMES * 3)
	return stand_in


func _on_screen(camera: GameCamera, rect: Rect2) -> Rect2:
	var screen: Vector2 = camera.get_viewport_rect().size
	return Rect2((rect.position - camera.global_position) * camera.zoom.x + screen / 2.0,
			rect.size * camera.zoom.x)


func _camera_of(level: Node) -> GameCamera:
	return level.get_node(^"GameCamera") as GameCamera


func _framing_of(level: Node) -> Framing:
	return level.get_node(FRAMING_PATH) as Framing


func _progress() -> GameProgress:
	return root.get_node(^"GameState") as GameProgress


func _balloon_of(talker: Node) -> DialogueBalloon:
	for child: Node in talker.get_children():
		if child is DialogueBalloon and not child.is_queued_for_deletion():
			return child as DialogueBalloon
	return null


func _talk_through(talker: Node) -> void:
	for _tap: int in MOST_TAPS:
		if _balloon_of(talker) == null:
			return
		await _press_jump(true)
		await _press_jump(false)


func _press_jump(pressed: bool) -> void:
	var event: InputEventAction = InputEventAction.new()
	event.action = &"jump"
	event.pressed = pressed
	Input.parse_input_event(event)
	await wait_frames(HALF_TAP_FRAMES)
