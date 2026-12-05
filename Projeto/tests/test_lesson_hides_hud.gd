extends "res://tests/test_crucifix_lesson.gd"


func _initialize() -> void:
	await process_frame
	root.size = SCREEN_SIZE
	await process_frame
	SaveFile.default_path = SAVE_PATH
	var results: Array[bool] = []
	results.append(await _the_bar_stays_hidden_through_the_lesson_and_comes_back_with_the_cross())
	_progress().reset()
	_delete_save()
	SaveFile.default_path = ""
	finish(results)


func _the_bar_stays_hidden_through_the_lesson_and_comes_back_with_the_cross() -> bool:
	var level: Level = await _start_level()
	var lesson: Lesson = _lesson_of(level)
	var hud: SoulHud = level.get_node_or_null(^"SoulHud") as SoulHud
	if lesson == null or hud == null:
		await _drop(level)
		return report(false, "Lesson and soul bar: level 1 has no lesson or no SoulHud")
	var cross: TextureRect = hud.get_node(^"%Cross") as TextureRect
	var dog: Demon = level.get_node(DOG_PATH) as Demon
	var throws: Array[int] = _throws_of(dog)
	var cross_before: bool = cross.visible
	var most_in_lesson: Array[float] = [0.0]
	var watch: Callable = func() -> void:
		if lesson.get_stage() != Lesson.Stage.READY and lesson.get_stage() != Lesson.Stage.DONE:
			most_in_lesson[0] = maxf(most_in_lesson[0], hud.get_opacity())
	process_frame.connect(watch)
	var stand_in: StandInInput = await _put_at(level, BEFORE_CORRIDOR)
	stand_in.run_direction = 1.0
	await wait_until(func() -> bool: return _line_of(lesson) != null, WALK_IN_FRAMES)
	await _talk_through(lesson)
	await wait_until(func() -> bool: return lesson.get_stage() == Lesson.Stage.WAITING, SETTLE_FRAMES * 3)
	stand_in.crucifix_held = true
	var thrown: bool = await wait_until(func() -> bool: return throws[0] > 0, SETTLE_FRAMES * 3)
	stand_in.crucifix_held = false
	var marked: bool = _progress().has_event(GameProgress.CRUCIFIX_RAISED)
	await wait_until(func() -> bool: return _line_of(lesson) != null,
			roundi(lesson.cleared_delay * Engine.physics_ticks_per_second) + SETTLE_FRAMES * 3)
	await _talk_through(lesson)
	var done: bool = await wait_until(func() -> bool: return lesson.get_stage() == Lesson.Stage.DONE,
			LONG_WAIT_FRAMES)
	process_frame.disconnect(watch)
	var shown: bool = await wait_until(func() -> bool: return hud.get_opacity() >= 0.99,
			roundi(hud.fade_in_time * Engine.physics_ticks_per_second) + SETTLE_FRAMES * 3)
	var cross_after: bool = await wait_until(
			func() -> bool: return cross.visible and cross.scale == hud.get_cross_rest_scale(),
			roundi(hud.reveal_time * Engine.physics_ticks_per_second) + SETTLE_FRAMES * 3)
	await _drop(level)
	return report(not cross_before and thrown and marked and done and most_in_lesson[0] == 0.0 and shown
			and cross_after,
			("Lesson and soul bar: the cross before %s; the dog thrown %s, the raise kept %s; done %s, the bar"
			+ " at most %.2f in the lesson, shown after %s, with the cross %s") % [cross_before, thrown, marked,
			done, most_in_lesson[0], shown, cross_after])
