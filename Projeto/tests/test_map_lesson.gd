extends "res://tests/support/map_test.gd"

const BigMap := preload("res://scenes/screens/level_map/big_map.gd")
const CompiledDialogue := preload("res://tests/support/compiled_dialogue.gd")
const Lesson := preload("res://scenes/levels/crucifix_lesson/crucifix_lesson.gd")
const LUST_PATH: String = "res://dialogue/lust.dialogue"
const SAVE_PATH: String = "user://test_map_lesson_save.cfg"
const LESSON_PATH: NodePath = ^"Tutorial/CrucifixLesson"
const MAP_LESSON_PATH: NodePath = ^"MapLesson"
const DOG_PATH: NodePath = ^"Tutorial/BlockerDemon"
const BEFORE_THE_DOG: Vector2 = Vector2(2976.0, 960.0)
const PAST_THE_DIP: Vector2 = Vector2(3980.0, 960.0)
const PAST_THE_PLACE: Vector2 = Vector2(4650.0, 960.0)
const GOING_FOR_HIM: Array[Demon.State] = [
	Demon.State.ALERT, Demon.State.CHASE, Demon.State.WARNING, Demon.State.LUNGE,
]
const LINES: int = 2
const MOST_TAPS: int = 40
const WALK_FRAMES: int = 300
const HELD_FRAMES: int = 30
const LONG_WAIT_FRAMES: int = 600
const SETTLE_FRAMES: int = 30
const LEAST_WALK: float = 20.0
const STILL: float = 1.0
const NEAR: float = 80.0
const BIGGEST_STEP: float = 0.1
const ARRIVAL_FRAMES: int = 20
const JUMPS_FROM: float = 4500.0


func _initialize() -> void:
	await process_frame
	SaveFile.default_path = SAVE_PATH
	var results: Array[bool] = []
	var main: Node = await main_in_the_level([], false)
	main.set(&"_in_the_run", true)
	_read_the_lines_as_written(main)
	results.append(await _there_is_no_map_yet(main))
	results.append(await _it_waits_for_the_crucifix_lesson(main))
	results.append(await _it_plays_a_walk_after_the_crucifix_lesson(main))
	results.append(await _he_waits_until_the_map_is_opened(main))
	results.append(await _closing_the_map_sends_him_on_and_is_saved(main))
	results.append(await _a_death_does_not_play_it_again(main))
	await remove_main(main)
	main = await _main_past_the_crucifix_lesson()
	results.append(await _there_is_no_map_yet(main))
	results.append(await _the_map_comes_with_its_key(main))
	results.append(await _the_pause_works_while_he_waits(main))
	results.append(await _leaving_while_he_waits_leaves_nothing_behind(main))
	await remove_main(main)
	main = await _main_past_the_crucifix_lesson()
	results.append(await _leaving_while_he_talks_leaves_nothing_behind(main))
	await remove_main(main)
	main = await _main_past_the_crucifix_lesson()
	results.append(await _with_no_key_for_the_map_it_never_plays(main))
	await remove_main(main)
	main = await _main_past_the_crucifix_lesson()
	results.append(await _losing_the_key_while_he_waits_sends_him_on(main))
	await remove_main(main)
	main = await _main_past_the_crucifix_lesson()
	results.append(await _reaching_the_tutorial_save_first_gives_it_up(main))
	await remove_main(main)
	main = await _main_past_the_crucifix_lesson()
	results.append(await _a_jump_over_the_place_plays_it_where_he_lands(main))
	await remove_main(main)
	main = await _main_past_the_crucifix_lesson()
	results.append(await _a_death_before_it_still_has_no_map(main))
	results.append(await _leaving_before_it_does_not_hide_the_map_elsewhere(main))
	await remove_main(main)
	_progress().reset()
	main = await main_in_the_level([Lesson.EVENT, Lesson.PASSED_EVENT], false)
	await wait_until(func() -> bool: return _hud_opacity_in(main) >= 1.0)
	results.append(await _past_the_tutorial_it_never_plays(main))
	await remove_main(main)
	_progress().reset()
	_delete_the_save()
	SaveFile.default_path = ""
	finish(results)


func _there_is_no_map_yet(main: Node) -> bool:
	await wait_until(func() -> bool: return _hud_opacity_in(main) >= 1.0)
	await wait_frames(LONG_WAIT_FRAMES)
	var hidden: bool = minimap_of(main).get_opacity() == 0.0 and not minimap_of(main).is_shown()
	await tap(KEY_M)
	await wait_frames(2)
	var shut: bool = not _big_map_in(main).is_open() and not paused
	return report(hidden and shut and _hud_opacity_in(main) >= 1.0,
			"with the lesson still to play the bar is up, there is no small map %s and M opens nothing %s" % [hidden, shut])


func _the_map_comes_with_its_key(main: Node) -> bool:
	var talks: bool = await _walk_into_it(main)
	var map_lesson: MapLesson = _map_lesson_in(main)
	var minimap: Minimap = minimap_of(main)
	var hidden: bool = minimap.get_opacity() == 0.0
	await _talk_through(map_lesson)
	await wait_until(func() -> bool: return map_lesson.get_stage() == MapLesson.Stage.WAITING)
	var last: float = minimap.get_opacity()
	var biggest: float = last
	var goes_back: bool = false
	var frames: int = 0
	while last < 1.0 and frames < MAX_FRAMES:
		await process_frame
		biggest = maxf(biggest, minimap.get_opacity() - last)
		goes_back = goes_back or minimap.get_opacity() < last
		last = minimap.get_opacity()
		frames += 1
	var known: float = map_of(main).shown_at(map_of(main).man_place())
	return report(talks and hidden and last >= 1.0 and frames > ARRIVAL_FRAMES and biggest < BIGGEST_STEP
			and not goes_back and map_lesson.get_band().is_showing() and known >= 1.0,
			("none in his lines %s; with the key's hint it comes in %d frames, by %.3f at most in one, never back %s, with the"
			+ " way he came already drawn (%.2f)") % [hidden, frames, biggest, not goes_back, known])


func _it_waits_for_the_crucifix_lesson(main: Node) -> bool:
	var stand_in: StandInInput = await _put_him_at(main, PAST_THE_PLACE)
	stand_in.run_direction = -1.0
	await wait_frames(HELD_FRAMES)
	var map_lesson: MapLesson = _map_lesson_in(main)
	var walked: bool = _man_in(main).velocity.x < 0.0
	return report(walked and map_lesson.get_stage() == MapLesson.Stage.READY and _calm_dogs_in(main) <= 1,
			"with the crucifix's lesson still to play, he walks past the place %s and nothing plays (stage %d, %d calm dogs)"
			% [walked, map_lesson.get_stage(), _calm_dogs_in(main)])


func _it_plays_a_walk_after_the_crucifix_lesson(main: Node) -> bool:
	var lesson: Lesson = level_in(main).get_node(LESSON_PATH) as Lesson
	var map_lesson: MapLesson = _map_lesson_in(main)
	var stand_in: StandInInput = await _put_him_at(main, BEFORE_THE_DOG)
	stand_in.run_direction = 1.0
	await wait_until(func() -> bool: return _balloon_of(lesson) != null, WALK_FRAMES)
	await _talk_through(lesson)
	await wait_until(func() -> bool: return lesson.get_stage() == Lesson.Stage.WAITING)
	stand_in.crucifix_held = true
	await wait_until(func() -> bool: return _balloon_of(lesson) != null, WALK_FRAMES)
	stand_in.crucifix_held = false
	var dog_states: Array[Demon.State] = []
	(level_in(main).get_node(DOG_PATH) as Demon).state_changed.connect(
			func(_before: Demon.State, now: Demon.State) -> void: dog_states.append(now))
	await _talk_through(lesson)
	var over: bool = await wait_until(func() -> bool: return lesson.get_stage() == Lesson.Stage.DONE, WALK_FRAMES)
	var calm: bool = _calm_dogs_in(main) == _dogs_in(main).size()
	stand_in.hold_jump = true
	var talks: bool = await wait_until(func() -> bool:
		if _man_in(main).is_on_wall() and _man_in(main).is_on_floor():
			stand_in.press_jump()
		return _balloon_of(map_lesson) != null, WALK_FRAMES)
	stand_in.hold_jump = false
	var place: float = lesson.global_position.x + map_lesson.walk_first
	var past: float = _man_in(main).global_position.x - place
	var hunted: bool = dog_states.any(func(state: Demon.State) -> bool: return state in GOING_FOR_HIM)
	return report(over and calm and talks and past >= 0.0 and past < NEAR and not hunted,
			"the crucifix's lesson over %s and every dog calm %s, he talks %s %.0f px past the place, no dog after him %s"
			% [over, calm, talks, past, not hunted])


func _he_waits_until_the_map_is_opened(main: Node) -> bool:
	var map_lesson: MapLesson = _map_lesson_in(main)
	var man: Player = _man_in(main)
	var band: PromptBand = map_lesson.get_band()
	var framing: TalkFraming = level_in(main).find_children("*", "TalkFraming", true, false)[0] as TalkFraming
	await wait_frames(HELD_FRAMES)
	var x: float = man.global_position.x
	await tap(KEY_M)
	var shut_in_the_talk: bool = not _big_map_in(main).is_open()
	var bars: bool = framing.get_bar_height() > 0.0
	var band_in_the_talk: bool = band.is_showing()
	var lines: int = await _talk_through(map_lesson)
	var waits: bool = await wait_until(func() -> bool: return map_lesson.get_stage() == MapLesson.Stage.WAITING)
	await wait_frames(LONG_WAIT_FRAMES)
	var only_the_map: bool = band.is_showing() and band.get_actions() == [&"map"]
	var still: bool = absf(man.global_position.x - x) < STILL
	var still_waits: bool = map_lesson.get_stage() == MapLesson.Stage.WAITING
	var seen: bool = minimap_of(main).get_opacity() >= 1.0 and framing.get_bar_height() == 0.0
	return report(shut_in_the_talk and bars and not band_in_the_talk and lines == LINES and waits and only_the_map
			and still and still_waits and seen,
			("in his lines the map stays shut %s, the bars in %s, the band up %s; after %d lines (%d expected) he waits %s,"
			+ " %d frames later still %s with only the map's key %s, not a step %s, the small map in sight and no bars %s")
			% [shut_in_the_talk, bars, band_in_the_talk, lines, LINES, waits, LONG_WAIT_FRAMES, still_waits, only_the_map,
			still, seen])


func _closing_the_map_sends_him_on_and_is_saved(main: Node) -> bool:
	var map_lesson: MapLesson = _map_lesson_in(main)
	var man: Player = _man_in(main)
	var band: PromptBand = map_lesson.get_band()
	await tap(KEY_M)
	var opened: bool = _big_map_in(main).is_open() and map_lesson.get_stage() == MapLesson.Stage.LOOKING
	var band_gone: bool = await wait_until(func() -> bool: return band.get_drawn_alpha() == 0.0, SETTLE_FRAMES)
	var kept_early: bool = _progress().has_event(MapLesson.EVENT)
	await tap(KEY_M)
	var done: bool = await wait_until(func() -> bool: return map_lesson.get_stage() == MapLesson.Stage.DONE)
	var x: float = man.global_position.x
	await wait_frames(HELD_FRAMES)
	var walked: float = man.global_position.x - x
	var saved: bool = _saved_events().has(String(MapLesson.EVENT))
	var crucifix: Crucifix = man.get_node(^"Crucifix") as Crucifix
	return report(opened and band_gone and not kept_early and done and walked > LEAST_WALK and saved
			and _calm_dogs_in(main) == 0 and not crucifix.is_blocked(),
			("the map opens %s and the band goes %s with nothing kept yet %s; closed, it is over %s, he walks %.0f px, it is"
			+ " on disk %s, %d dogs still calm, the crucifix free %s")
			% [opened, band_gone, not kept_early, done, walked, saved, _calm_dogs_in(main), not crucifix.is_blocked()])


func _a_death_does_not_play_it_again(main: Node) -> bool:
	var before: int = level_in(main).get_instance_id()
	(_man_in(main).get_node(^"GrabEscape") as GrabEscape).died.emit()
	var new_copy: bool = await wait_until(func() -> bool:
		return level_in(main) != null and level_in(main).get_instance_id() != before)
	var map_lesson: MapLesson = _map_lesson_in(main)
	var mapped: bool = await _has_the_small_map(main)
	return report(new_copy and map_lesson.get_stage() == MapLesson.Stage.DONE and _calm_dogs_in(main) == 0 and mapped,
			"after a death the new copy %s has it over (stage %d), %d calm dogs and the small map %s"
			% [new_copy, map_lesson.get_stage(), _calm_dogs_in(main), mapped])


func _the_pause_works_while_he_waits(main: Node) -> bool:
	var map_lesson: MapLesson = _map_lesson_in(main)
	await _talk_through(map_lesson)
	await wait_until(func() -> bool: return map_lesson.get_band().is_showing())
	await tap(KEY_ESCAPE)
	var paused_there: bool = paused and (main.get_node(^"%PauseMenu") as CanvasLayer).visible
	await tap(KEY_ESCAPE)
	await wait_frames(SETTLE_FRAMES)
	return report(paused_there and not paused and map_lesson.get_stage() == MapLesson.Stage.WAITING
			and map_lesson.get_band().is_showing(),
			"while he waits Esc pauses %s, and back in the game %s he still waits (stage %d) with the key up %s"
			% [paused_there, not paused, map_lesson.get_stage(), map_lesson.get_band().is_showing()])


func _leaving_while_he_waits_leaves_nothing_behind(main: Node) -> bool:
	return await _leave(main, "while he waits")


func _leaving_while_he_talks_leaves_nothing_behind(main: Node) -> bool:
	var talks: bool = await _walk_into_it(main)
	return await _leave(main, "in his lines") and talks


func _with_no_key_for_the_map_it_never_plays(main: Node) -> bool:
	var events: Array[InputEvent] = InputMap.action_get_events(&"map")
	InputMap.action_erase_events(&"map")
	var talks: bool = await _walk_into_it(main)
	for event: InputEvent in events:
		InputMap.action_add_event(&"map", event)
	var map_lesson: MapLesson = _map_lesson_in(main)
	var speed: float = _man_in(main).velocity.x
	var mapped: bool = await _has_the_small_map(main)
	return report(not talks and map_lesson.get_stage() == MapLesson.Stage.DONE and _calm_dogs_in(main) == 0
			and not _progress().has_event(MapLesson.EVENT) and speed > 0.0 and mapped,
			("with no key for the map he talks %s and walks on at %.0f px/s, the lesson over (stage %d) and not kept %s,"
			+ " %d calm dogs and the small map there %s")
			% [talks, speed, map_lesson.get_stage(), not _progress().has_event(MapLesson.EVENT), _calm_dogs_in(main), mapped])


func _losing_the_key_while_he_waits_sends_him_on(main: Node) -> bool:
	var talks: bool = await _walk_into_it(main)
	var map_lesson: MapLesson = _map_lesson_in(main)
	await _talk_through(map_lesson)
	var waits: bool = await wait_until(func() -> bool: return map_lesson.get_stage() == MapLesson.Stage.WAITING)
	await wait_frames(HELD_FRAMES)
	var calm_before: int = _calm_dogs_in(main)
	var x: float = _man_in(main).global_position.x
	var events: Array[InputEvent] = InputMap.action_get_events(&"map")
	InputMap.action_erase_events(&"map")
	var over: bool = await wait_until(func() -> bool: return map_lesson.get_stage() == MapLesson.Stage.DONE)
	await wait_frames(HELD_FRAMES)
	for event: InputEvent in events:
		InputMap.action_add_event(&"map", event)
	var walked: float = _man_in(main).global_position.x - x
	return report(talks and waits and calm_before > 0 and over and walked > LEAST_WALK and _calm_dogs_in(main) == 0
			and not map_lesson.get_band().is_showing() and not _progress().has_event(MapLesson.EVENT),
			("he talks %s and waits %s with %d calm dogs; the map's key lost, it is over %s, he walks %.0f px, %d dogs still"
			+ " calm, the band gone %s and nothing kept %s") % [talks, waits, calm_before, over, walked, _calm_dogs_in(main),
			not map_lesson.get_band().is_showing(), not _progress().has_event(MapLesson.EVENT)])


func _a_jump_over_the_place_plays_it_where_he_lands(main: Node) -> bool:
	var stand_in: StandInInput = await _put_him_at(main, PAST_THE_DIP)
	var man: Player = _man_in(main)
	var map_lesson: MapLesson = _map_lesson_in(main)
	stand_in.run_direction = 1.0
	await wait_until(func() -> bool: return man.global_position.x >= JUMPS_FROM, WALK_FRAMES)
	stand_in.hold_jump = true
	stand_in.press_jump()
	var saved_in_the_air: bool = await wait_until(func() -> bool:
		return _progress().has_event(Lesson.PASSED_EVENT) and not man.is_on_floor(), WALK_FRAMES)
	stand_in.hold_jump = false
	var talks: bool = await wait_until(func() -> bool: return _balloon_of(map_lesson) != null, WALK_FRAMES)
	return report(saved_in_the_air and talks and man.is_on_floor(),
			"he jumps over the place and reaches the tutorial's save in the air %s, and talks where he lands %s"
			% [saved_in_the_air, talks])


func _a_death_before_it_still_has_no_map(main: Node) -> bool:
	var before: int = level_in(main).get_instance_id()
	(_man_in(main).get_node(^"GrabEscape") as GrabEscape).died.emit()
	var new_copy: bool = await wait_until(func() -> bool:
		return level_in(main) != null and level_in(main).get_instance_id() != before)
	await wait_for_the_change(main)
	var ready: bool = _map_lesson_in(main).get_stage() == MapLesson.Stage.READY
	var hidden: bool = await _there_is_no_map_yet(main)
	return report(new_copy and ready and hidden, "after a death before it, it is still to play %s with no map %s" % [ready, hidden])


func _leaving_before_it_does_not_hide_the_map_elsewhere(main: Node) -> bool:
	main.call(&"_on_main_menu_requested")
	await wait_for_the_change(main)
	_progress().mark_event(MapLesson.EVENT)
	main.call(&"_play_level", 0, 1)
	await wait_for_the_change(main)
	var mapped: bool = await _has_the_small_map(main)
	return report(mapped, "left for the menu before it, a save that has it shows the small map %s" % mapped)


func _reaching_the_tutorial_save_first_gives_it_up(main: Node) -> bool:
	var map_lesson: MapLesson = _map_lesson_in(main)
	var ready: bool = map_lesson.get_stage() == MapLesson.Stage.READY and _calm_dogs_in(main) > 0
	_progress().mark_event(Lesson.PASSED_EVENT)
	await wait_frames(2)
	var over: bool = map_lesson.get_stage() == MapLesson.Stage.DONE and _calm_dogs_in(main) == 0
	var mapped: bool = await _has_the_small_map(main)
	var talks: bool = await _walk_into_it(main)
	return report(ready and over and mapped and not talks,
			"still to play %s, the tutorial's save ends it and frees the dogs %s, the small map comes %s and he talks %s past the place"
			% [ready, over, mapped, talks])


func _has_the_small_map(main: Node) -> bool:
	return await wait_until(func() -> bool: return minimap_of(main).get_opacity() >= 1.0)


func _past_the_tutorial_it_never_plays(main: Node) -> bool:
	var stage: MapLesson.Stage = _map_lesson_in(main).get_stage()
	var mapped: bool = minimap_of(main).get_opacity() >= 1.0
	return report(stage == MapLesson.Stage.DONE and _calm_dogs_in(main) == 0 and mapped,
			"in a save from past the tutorial it is over (stage %d), with %d calm dogs and the small map there at once %s"
			% [stage, _calm_dogs_in(main), mapped])


func _main_past_the_crucifix_lesson() -> Node:
	_progress().reset()
	var main: Node = await main_in_the_level([Lesson.EVENT], false)
	_read_the_lines_as_written(main)
	return main


func _read_the_lines_as_written(main: Node) -> void:
	(level_in(main).get_node(LESSON_PATH) as Lesson).dialogue_resource = CompiledDialogue.compile(LUST_PATH)


func _leave(main: Node, when: String) -> bool:
	main.call(&"_on_main_menu_requested")
	var left: bool = await wait_for_the_change(main)
	await wait_frames(SETTLE_FRAMES)
	return report(left and level_in(main) == null and not _progress().has_event(MapLesson.EVENT),
			"leaving for the menu %s works %s, with no level left %s and the lesson still to play %s"
			% [when, left, level_in(main) == null, not _progress().has_event(MapLesson.EVENT)])


func _walk_into_it(main: Node) -> bool:
	var stand_in: StandInInput = await _put_him_at(main, PAST_THE_DIP)
	stand_in.run_direction = 1.0
	var map_lesson: MapLesson = _map_lesson_in(main)
	await wait_until(func() -> bool: return map_lesson.get_stage() != MapLesson.Stage.READY, WALK_FRAMES)
	await wait_frames(SETTLE_FRAMES)
	return _balloon_of(map_lesson) != null


func _put_him_at(main: Node, spot: Vector2) -> StandInInput:
	var man: Player = _man_in(main)
	var stand_in: StandInInput = man.input as StandInInput
	if stand_in == null:
		stand_in = put_a_stand_in(man)
	stand_in.run_direction = 0.0
	await bring_him_to(main, (level_in(main).get_node(^"Tutorial") as Node2D).to_global(spot))
	return stand_in


func _talk_through(talker: Node) -> int:
	var lines: Array[DialogueLine] = []
	for _tap: int in MOST_TAPS:
		var balloon: DialogueBalloon = _balloon_of(talker)
		if balloon == null:
			break
		if balloon.dialogue_line != null and not lines.has(balloon.dialogue_line):
			lines.append(balloon.dialogue_line)
		await press_action(&"jump", true)
		await press_action(&"jump", false)
	return lines.size()


func _balloon_of(talker: Node) -> DialogueBalloon:
	for child: Node in talker.get_children():
		if child is DialogueBalloon and not child.is_queued_for_deletion():
			return child as DialogueBalloon
	return null


func _dogs_in(main: Node) -> Array[Node]:
	return level_in(main).find_children("*", "CharacterBody2D", true, false).filter(
			func(node: Node) -> bool: return node is Demon)


func _calm_dogs_in(main: Node) -> int:
	return _dogs_in(main).filter(func(dog: Node) -> bool: return (dog as Demon).is_kept_from_noticing()).size()


func _man_in(main: Node) -> Player:
	return (level_in(main) as Level).player


func _map_lesson_in(main: Node) -> MapLesson:
	return level_in(main).get_node(MAP_LESSON_PATH) as MapLesson


func _hud_opacity_in(main: Node) -> float:
	for node: Node in get_nodes_in_group(Minimap.HUD_GROUP):
		if node is SoulHud and level_in(main).is_ancestor_of(node):
			return (node as SoulHud).get_opacity()
	return 0.0


func _big_map_in(main: Node) -> BigMap:
	return main.get_node(^"%BigMap") as BigMap


func _progress() -> GameProgress:
	return root.get_node(^"GameState") as GameProgress


func _saved_events() -> PackedStringArray:
	var events: PackedStringArray = []
	var state: Dictionary = SaveSlots.file_of(1).read().get("state", {}) as Dictionary
	for event: Variant in state.get("events", []) as Array:
		events.append(str(event))
	return events


func _delete_the_save() -> void:
	for slot: int in range(1, SaveSlots.COUNT + 1):
		var file: SaveFile = SaveSlots.file_of(slot)
		for path: String in [file.path, file.get_run_path()]:
			DirAccess.remove_absolute(path)
			DirAccess.remove_absolute(path + SaveFile.COPY_SUFFIX)
