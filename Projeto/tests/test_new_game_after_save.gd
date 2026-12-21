# Checks that a new game in an empty slot, played to the end of level 1, starts level 2 at its
# beginning, though another slot is saved in phase 3 of level 2.
extends "res://tests/support/menu_test.gd"

const SAVE_PATH: String = "user://test_new_game_after_save.cfg"
const LEVEL1: String = "res://scenes/levels/lust/level1_lit.tscn"
const LEVEL2: String = "res://scenes/levels/gluttony/level2_lit.tscn"
const PHASE_3: StringName = &"gluttony_phase_3_reached"
const CHANGE_FRAMES: int = 300
## The man's place in level2.tscn, before he falls to the floor.
const LEVEL2_START: Vector2 = Vector2(3384.0, 14400.0)


func _initialize() -> void:
	await process_frame
	SaveFile.default_path = SAVE_PATH
	var results: Array[bool] = []
	results.append(await _level_2_starts_at_its_beginning())
	_delete_slots()
	_progress().reset()
	SaveFile.default_path = ""
	finish(results)


func _level_2_starts_at_its_beginning() -> bool:
	_delete_slots()
	_progress().reset()
	for event: StringName in [&"gluttony_phase_1_reached", &"gluttony_phase_2_reached", PHASE_3]:
		_progress().mark_event(event)
	SaveSlots.file_of(1).write(LEVEL2, _progress().to_save(), 3)
	_progress().reset()
	var main: Node = await new_main()
	main.call(&"_continue_slot", 1)
	await wait_until(func() -> bool: return level_in(main) != null and not main.call(&"is_changing"), CHANGE_FRAMES)
	await wait_frames(30)
	await tap(KEY_ESCAPE)
	await press_on(main.get_node(^"%PauseMenu"), ^"%MainMenuButton", KEY_ENTER)
	await agree_to_leave_the_pause(main)
	await wait_frames(30)
	main.set(&"_new_game_difficulty", GameProgress.Difficulty.EASY)
	main.call(&"_play_level", 0, 2)
	await wait_for_the_change(main)
	var in_one: bool = level_in(main) != null and level_in(main).scene_file_path == LEVEL1
	main.call(&"_finish_level")
	var in_two: bool = await wait_until(func() -> bool:
		return (level_in(main) != null and level_in(main).scene_file_path == LEVEL2
				and not bool(main.get(&"_changing_phase"))), CHANGE_FRAMES)
	await wait_frames(30)
	var level: Level = level_in(main) as Level
	var reached: bool = _progress().has_event(PHASE_3)
	var phase: int = (root.get_node(^"RunStats") as GameRunStats).get_phase()
	var spot: Vector2 = level.player.global_position if level != null else Vector2.ZERO
	var near: bool = spot.distance_to(LEVEL2_START) < 300.0
	await remove_main(main)
	_progress().reset()
	return report(in_one and in_two and not reached and phase == 1 and near,
			"New game in slot 2 after slot 1 saved in phase 3: level 1 %s, level 2 %s, phase 3 reached %s (false), phase %d (1), near the start %s (spot %s)"
			% [in_one, in_two, reached, phase, near, spot])


func _delete_slots() -> void:
	for slot: int in range(1, SaveSlots.COUNT + 1):
		var file: SaveFile = SaveSlots.file_of(slot)
		for path: String in [file.path, file.get_run_path()]:
			DirAccess.remove_absolute(path)
			DirAccess.remove_absolute(path + SaveFile.COPY_SUFFIX)


func _progress() -> GameProgress:
	return root.get_node(^"GameState") as GameProgress
