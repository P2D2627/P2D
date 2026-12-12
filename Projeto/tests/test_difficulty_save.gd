extends "res://tests/support/player_test.gd"

const SAVE_PATH: String = "user://test_difficulty_save.cfg"
const PHASE_2_PATH: String = "res://scenes/levels/lust/LustLevel_Phase2.tscn"


func _initialize() -> void:
	await process_frame
	SaveFile.default_path = SAVE_PATH
	var results: Array[bool] = []
	results.append(_the_difficulty_reads_back_from_the_state())
	results.append(_a_save_from_before_the_difficulty_reads_as_normal())
	results.append(_the_spot_by_a_gate_reads_back_from_the_file())
	results.append(_a_new_game_starts_at_normal())
	results.append(_a_fallen_save_stays_fallen_and_keeps_its_numbers())
	results.append(_continue_passes_over_a_fallen_slot())
	results.append(_a_slot_with_no_file_can_not_fall())
	_delete_slots()
	_progress().reset()
	SaveFile.default_path = ""
	finish(results)


func _progress() -> GameProgress:
	return root.get_node(^"GameState") as GameProgress


func _delete_slots() -> void:
	for slot: int in range(1, SaveSlots.COUNT + 1):
		var file: SaveFile = SaveSlots.file_of(slot)
		for path: String in [file.path, file.get_run_path()]:
			DirAccess.remove_absolute(path)
			DirAccess.remove_absolute(path + SaveFile.COPY_SUFFIX)


func _write_slot(slot: int, mode: GameProgress.Difficulty, seconds: float) -> SaveFile:
	_progress().reset()
	_progress().difficulty = mode
	var file: SaveFile = SaveSlots.file_of(slot)
	file.clock = func() -> float: return seconds
	file.write(PHASE_2_PATH, _progress().to_save(), 2)
	_progress().reset()
	return file


func _the_difficulty_reads_back_from_the_state() -> bool:
	var read_back: Array[GameProgress.Difficulty] = []
	for mode: GameProgress.Difficulty in [GameProgress.Difficulty.EASY,
			GameProgress.Difficulty.NORMAL, GameProgress.Difficulty.HARDCORE]:
		_progress().reset()
		_progress().difficulty = mode
		var state: Dictionary = _progress().to_save()
		_progress().reset()
		_progress().from_save(state)
		read_back.append(_progress().difficulty)
	var keys: bool = (_progress().to_save()["difficulty"] == "hardcore"
			and GameProgress.difficulty_key(GameProgress.Difficulty.EASY) == "easy")
	var each: bool = read_back == [GameProgress.Difficulty.EASY, GameProgress.Difficulty.NORMAL,
			GameProgress.Difficulty.HARDCORE]
	return report(each and keys,
			"Difficulty: each mode reads back %s %s, written by name %s" % [each, read_back, keys])


func _a_save_from_before_the_difficulty_reads_as_normal() -> bool:
	_progress().difficulty = GameProgress.Difficulty.HARDCORE
	_progress().from_save({"player_name": "Anyone"})
	var none: bool = _progress().difficulty == GameProgress.Difficulty.NORMAL
	_progress().from_save({"difficulty": "nightmare"})
	var unknown: bool = _progress().difficulty == GameProgress.Difficulty.NORMAL
	_progress().from_save({"difficulty": 2})
	var not_a_name: bool = _progress().difficulty == GameProgress.Difficulty.NORMAL
	return report(none and unknown and not_a_name,
			"Old saves: none is Normal %s, an unknown name %s, a number %s"
			% [none, unknown, not_a_name])


func _the_spot_by_a_gate_reads_back_from_the_file() -> bool:
	var spot: Vector2 = Vector2(16032.5, 7823.0)
	_progress().reset()
	_progress().arrival_point = &"gate:level1_lit/Gates/GateB"
	_progress().arrival_spot = spot
	SaveSlots.file_of(1).write(PHASE_2_PATH, _progress().to_save(), 2)
	_progress().reset()
	_progress().from_save(SaveSlots.file_of(1).read().get("state", {}) as Dictionary)
	var read_back: bool = (_progress().arrival_point == &"gate:level1_lit/Gates/GateB"
			and _progress().arrival_spot == spot)
	_progress().from_save({"arrival_spot": "16032,7823"})
	var not_a_spot: bool = _progress().arrival_spot == Vector2.ZERO
	_progress().reset()
	var cleared: bool = _progress().arrival_spot == Vector2.ZERO
	_delete_slots()
	return report(read_back and not_a_spot and cleared,
			"Gate spot: reads back from the file %s, a spot that is not a Vector2 is none %s, reset clears it %s"
			% [read_back, not_a_spot, cleared])


func _a_new_game_starts_at_normal() -> bool:
	_progress().difficulty = GameProgress.Difficulty.EASY
	_progress().reset()
	return report(_progress().difficulty == GameProgress.Difficulty.NORMAL,
			"Reset: back to Normal %s" % (_progress().difficulty == GameProgress.Difficulty.NORMAL))


func _a_fallen_save_stays_fallen_and_keeps_its_numbers() -> bool:
	_delete_slots()
	var file: SaveFile = _write_slot(2, GameProgress.Difficulty.HARDCORE, 500.0)
	var record: RunRecord = RunRecord.new()
	record.record_death(&"level1", 2, &"pit")
	record.add_time(&"level1", 2, 90.0)
	file.write_run(record.to_save())
	var before: SaveSlots.Summary = SaveSlots.summary_of(2)
	var ready_before: bool = (before.state == SaveSlots.State.READY and not file.is_fallen()
			and before.difficulty == GameProgress.Difficulty.HARDCORE)
	var saved_before: Dictionary = file.read()
	var marked: bool = file.mark_fallen()
	var after: SaveSlots.Summary = SaveSlots.summary_of(2)
	var fallen: bool = (file.is_fallen() and SaveSlots.file_of(2).is_fallen()
			and after.state == SaveSlots.State.FALLEN)
	var kept: bool = (after.difficulty == GameProgress.Difficulty.HARDCORE and after.phase == 2
			and after.scene == PHASE_2_PATH and after.deaths == 1
			and is_equal_approx(after.seconds, 90.0) and file.read() == saved_before)
	var others: bool = (SaveSlots.summary_of(1).state == SaveSlots.State.EMPTY
			and not SaveSlots.file_of(1).is_fallen())
	_delete_slots()
	return report(ready_before and marked and fallen and kept and others,
			("Fallen: Ready before %s, marked %s, Fallen after %s, difficulty, phase, deaths, time "
			+ "and save kept %s, other slots untouched %s")
			% [ready_before, marked, fallen, kept, others])


func _continue_passes_over_a_fallen_slot() -> bool:
	_delete_slots()
	_write_slot(1, GameProgress.Difficulty.NORMAL, 100.0)
	_write_slot(3, GameProgress.Difficulty.HARDCORE, 900.0).mark_fallen()
	var latest: int = SaveSlots.latest_of(SaveSlots.summaries())
	var not_empty: bool = SaveSlots.first_empty() == 2 and SaveSlots.has_any()
	_delete_slots()
	return report(latest == 1 and not_empty,
			"Continue: takes slot 1, not the fallen slot 3 played later, %s (got %d); a fallen slot "
			% [latest == 1, latest] + "is not empty %s" % not_empty)


func _a_slot_with_no_file_can_not_fall() -> bool:
	_delete_slots()
	var file: SaveFile = SaveSlots.file_of(1)
	var refused: bool = not file.mark_fallen() and not FileAccess.file_exists(file.path)
	var nowhere: SaveFile = SaveFile.new()
	nowhere.path = ""
	var no_path: bool = not nowhere.mark_fallen() and not nowhere.is_fallen()
	return report(refused and no_path,
			"No file: nothing marked or written %s, no path %s" % [refused, no_path])
