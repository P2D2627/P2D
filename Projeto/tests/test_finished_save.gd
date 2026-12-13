extends "res://tests/support/menu_test.gd"

const SAVE_PATH: String = "user://test_finished_save.cfg"
const LEVEL_PATHS: PackedStringArray = [
	"res://tests/support/chain/level_a.tscn",
	"res://tests/support/chain/level_b.tscn",
	"res://tests/support/chain/level_c.tscn",
]
const A_TITLE: String = "ChainLevelA"
const B_NAME: StringName = &"ChainLevelB"
const A_DONE: StringName = &"a_done"
const COMPLETE_MARK: String = " · " + MainMenu.FINISHED_SLOT_TEXT
const SAVED_PHASE: int = 3
const OLDER_SECONDS: float = 100.0
const NEWER_SECONDS: float = 200.0
const CHANGE_FRAMES: int = 300
const IDLE_FRAMES: int = 20


func _initialize() -> void:
	await process_frame
	SaveFile.default_path = SAVE_PATH
	var results: Array[bool] = []
	results.append(await _the_end_of_the_demo_leaves_nothing_to_continue())
	results.append(await _the_demo_opens_on_new_game_with_only_a_finished_save())
	results.append(await _continue_skips_a_finished_slot_for_one_still_played())
	results.append(await _a_full_build_still_continues_a_finished_level())
	_delete_slots()
	_progress().reset()
	_run_stats().reset()
	SaveFile.default_path = ""
	finish(results)


func _the_end_of_the_demo_leaves_nothing_to_continue() -> bool:
	_delete_slots()
	var main: Node = await _demo_main()
	await tap(KEY_ENTER)
	await tap(KEY_ENTER)
	await wait_for_the_change(main)
	var started: bool = level_in(main) != null
	_progress().mark_event(A_DONE)
	if started:
		(level_in(main).get_node(^"PhaseExit") as PhaseExit).lead_on()
	var to_the_menu: bool = await wait_until(func() -> bool:
		return level_in(main) == null and _menu(main).visible, CHANGE_FRAMES)
	await wait_for_the_change(main)
	var hidden: bool = (not _button(main, ^"%ContinueButton").visible
			and not _button(main, ^"%LoadButton").visible)
	var on_new_game: bool = has_focus(_button(main, ^"%PlayButton"))
	var marked: bool = _first_line(main, 1).ends_with(COMPLETE_MARK)
	_menu(main).continue_requested.emit()
	var continue_stays: bool = await _stays_in_the_menu(main)
	var load_stays: bool = false
	if continue_stays:
		_menu(main).load_slot_chosen.emit(1)
		load_stays = await _stays_in_the_menu(main)
	await remove_main(main)
	_progress().reset()
	return report(started and to_the_menu and hidden and on_new_game and marked
			and continue_stays and load_stays,
			("Demo's end: started %s, to the menu %s; Continue and Load hidden %s, New Game "
			+ "selected %s, slot 1 marked Complete %s; Continue stays in the menu %s, then Load "
			+ "of slot 1 stays %s") % [started, to_the_menu, hidden, on_new_game, marked,
			continue_stays, load_stays])


func _the_demo_opens_on_new_game_with_only_a_finished_save() -> bool:
	_delete_slots()
	_write_slot(1, [A_DONE], NEWER_SECONDS)
	var main: Node = await _demo_main()
	var hidden: bool = (not _button(main, ^"%ContinueButton").visible
			and not _button(main, ^"%LoadButton").visible)
	var on_new_game: bool = has_focus(_button(main, ^"%PlayButton"))
	var marked: bool = _first_line(main, 1).ends_with(COMPLETE_MARK)
	var as_played: String = MainMenu.slot_text(SaveSlots.summary_of(1), A_TITLE).get_slice("\n",
			1)
	var shown: String = _slot_button(main, 1).text.get_slice("\n", 1)
	var second_line_kept: bool = not shown.is_empty() and shown == as_played
	await remove_main(main)
	_progress().reset()
	return report(hidden and on_new_game and marked and second_line_kept,
			("Demo opened with only a finished save: Continue and Load hidden %s, New Game "
			+ "selected %s, slot 1 marked Complete %s, its time, deaths and date kept %s")
			% [hidden, on_new_game, marked, second_line_kept])


func _continue_skips_a_finished_slot_for_one_still_played() -> bool:
	_delete_slots()
	_write_slot(2, [], OLDER_SECONDS)
	_write_slot(1, [A_DONE], NEWER_SECONDS)
	var main: Node = await _demo_main()
	var shown: bool = (_button(main, ^"%ContinueButton").visible
			and _button(main, ^"%LoadButton").visible)
	_button(main, ^"%LoadButton").pressed.emit()
	var finished_off: bool = _slot_button(main, 1).disabled
	var played_on: bool = not _slot_button(main, 2).disabled
	var on_slot_2: bool = has_focus(_slot_button(main, 2))
	_menu(main).continue_requested.emit()
	await wait_for_the_change(main)
	var came_in: bool = await wait_until(func() -> bool: return level_in(main) != null,
			CHANGE_FRAMES)
	var in_slot_2: bool = (main.get(&"_save_file") as SaveFile).path == SaveSlots.path_of(2)
	await remove_main(main)
	_progress().reset()
	return report(shown and finished_off and played_on and on_slot_2 and came_in and in_slot_2,
			("Finished slot 1, newer, and slot 2 still played: Continue and Load shown %s; in "
			+ "Load, slot 1 off %s, slot 2 on %s and selected %s; Continue comes in %s, to slot "
			+ "2 %s") % [shown, finished_off, played_on, on_slot_2, came_in, in_slot_2])


func _a_full_build_still_continues_a_finished_level() -> bool:
	_delete_slots()
	_write_slot(1, [A_DONE], NEWER_SECONDS)
	var main: Node = await new_main(_entries())
	var shown: bool = _button(main, ^"%ContinueButton").visible
	var not_marked: bool = not _first_line(main, 1).ends_with(COMPLETE_MARK)
	_menu(main).continue_requested.emit()
	await wait_for_the_change(main)
	var into_b: bool = await wait_until(func() -> bool:
		return level_in(main) != null and level_in(main).name == B_NAME, CHANGE_FRAMES)
	await remove_main(main)
	_progress().reset()
	return report(shown and not_marked and into_b,
			("Full build, slot 1 with A done: Continue shown %s, slot 1 not marked Complete %s, "
			+ "Continue goes on to B %s") % [shown, not_marked, into_b])


func _demo_main() -> Node:
	var main: Node = (await main_scene()).instantiate()
	main.set(&"levels", _entries())
	main.set(&"first_level_only", true)
	root.add_child(main)
	await process_frame
	_count_quit_instead(main)
	return main


func _stays_in_the_menu(main: Node) -> bool:
	await wait_frames(IDLE_FRAMES)
	var stays: bool = level_in(main) == null and not main.call(&"is_changing")
	if main.call(&"is_changing"):
		await wait_for_the_change(main)
	return stays


func _entries() -> Array[LevelEntry]:
	var entries: Array[LevelEntry] = []
	for index: int in LEVEL_PATHS.size():
		var entry: LevelEntry = LevelEntry.new()
		entry.scene = load(LEVEL_PATHS[index]) as PackedScene
		if index == 0:
			entry.title = A_TITLE
			entry.starts_game = true
			entry.done_event = A_DONE
		else:
			entry.in_menu = false
			entry.continues_run = true
		entries.append(entry)
	return entries


func _write_slot(slot: int, events: Array[StringName], seconds: float) -> void:
	_progress().reset()
	for event: StringName in events:
		_progress().mark_event(event)
	var file: SaveFile = SaveSlots.file_of(slot)
	file.clock = func() -> float: return seconds
	file.write(LEVEL_PATHS[0], _progress().to_save(), SAVED_PHASE)
	_progress().reset()


func _delete_slots() -> void:
	for slot: int in range(1, SaveSlots.COUNT + 1):
		var file: SaveFile = SaveSlots.file_of(slot)
		for path: String in [file.path, file.get_run_path()]:
			DirAccess.remove_absolute(path)
			DirAccess.remove_absolute(path + SaveFile.COPY_SUFFIX)


func _menu(main: Node) -> MainMenu:
	return main.get_node(^"%MainMenu") as MainMenu


func _button(main: Node, path: NodePath) -> Button:
	return main_menu_node(main, path) as Button


func _slot_button(main: Node, slot: int) -> Button:
	return main_menu_node(main, ^"%SlotButtons").get_child(slot - 1) as Button


func _first_line(main: Node, slot: int) -> String:
	return _slot_button(main, slot).text.get_slice("\n", 0)


func _progress() -> GameProgress:
	return root.get_node(^"GameState") as GameProgress


func _run_stats() -> GameRunStats:
	return root.get_node(^"RunStats") as GameRunStats
