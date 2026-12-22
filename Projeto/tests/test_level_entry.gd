extends "res://tests/support/menu_test.gd"

const SAVE_PATH: String = "user://test_level_entry.cfg"
const ROOM_PATH: String = "res://scenes/levels/test_room/test_room.tscn"
const LEVEL_1_PATH: String = "res://scenes/levels/lust/level1_lit.tscn"
const NOT_A_SCENE_PATH: String = "res://scenes/others/shader_warmup/effects.tres"
const SLOW_FADE: float = 1.0


class FrameLog extends Node:
	var slot: Node
	var fade: ColorRect
	var levels: Array[int] = []
	var runs: Array[bool] = []
	var alphas: Array[float] = []

	func _init(main: Node) -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS
		slot = main.get_node(^"%LevelSlot")
		fade = main.get_node(^"%Fade") as ColorRect

	func _process(_delta: float) -> void:
		var level: Node = slot.get_child(0) if slot.get_child_count() > 0 else null
		levels.append(level.get_instance_id() if level != null else 0)
		runs.append(level != null and level.can_process())
		alphas.append(fade.color.a)

	func entered_at() -> int:
		for frame: int in levels.size():
			if levels[frame] != 0 and levels[frame] != levels[0]:
				return frame
		return -1

	func entered_behind_black() -> bool:
		var entered: int = entered_at()
		return entered != -1 and alphas[entered] >= 1.0

	func first_run_drawn_black() -> bool:
		var entered: int = entered_at()
		if entered == -1:
			return false
		var first_run: int = runs.find(true, entered)
		return first_run != -1 and first_run + 1 < alphas.size() and alphas[first_run + 1] >= 1.0


func _initialize() -> void:
	await process_frame
	SaveFile.default_path = SAVE_PATH
	var results: Array[bool] = []
	results.append_array(await _headless_main_starts_the_level_at_once())
	results.append_array(await _a_level_from_the_menu_starts_behind_a_drawn_black_frame())
	results.append_array(await _the_menu_takes_nothing_while_the_screen_goes_black())
	results.append_array(await _continue_and_load_come_in_behind_a_drawn_black_frame())
	results.append(await _a_save_whose_scene_is_not_a_scene_never_goes_black())
	results.append_array(await _a_phase_change_runs_the_level_behind_black_first())
	results.append_array(await _continue_while_the_menu_comes_back_waits_for_the_menu())
	results.append_array(await _focus_lost_while_a_level_comes_in_pauses_it_once_in())
	results.append_array(await _a_level_enters_stopped_and_runs_once_woken())
	results.append_array(await _esc_while_a_level_comes_in_from_the_menu_does_not_pause())
	results.append_array(await _closing_while_a_new_game_goes_black_keeps_the_slot())
	_delete_slots()
	(root.get_node(^"GameState") as GameProgress).reset()
	(root.get_node(^"RunStats") as GameRunStats).reset()
	SaveFile.default_path = ""
	finish(results)


func _new_main_drawn(starts_game: bool, fade_time: float = -1.0) -> Node:
	var entry: LevelEntry = LevelEntry.new()
	entry.title = "Test room"
	entry.scene = load(ROOM_PATH) as PackedScene
	entry.starts_game = starts_game
	var entries: Array[LevelEntry] = [entry]
	var main: Node = (await main_scene()).instantiate()
	main.set(&"levels", entries)
	main.set(&"warm_shaders", false)
	main.set(&"drawn_frame", process_frame)
	if fade_time >= 0.0:
		main.set(&"fade_time", fade_time)
	root.add_child(main)
	await process_frame
	_count_quit_instead(main)
	return main


func _log_of(main: Node) -> FrameLog:
	var frame_log: FrameLog = FrameLog.new(main)
	root.add_child(frame_log)
	return frame_log


func _remove(main: Node, frame_log: FrameLog = null) -> void:
	if frame_log != null:
		frame_log.queue_free()
	await remove_main(main)


func _settled(main: Node) -> bool:
	return await wait_until(_is_settled.bind(main))


func _is_settled(main: Node) -> bool:
	return level_in(main) != null and not main.get(&"_changing_phase")


func _delete_slots() -> void:
	for slot: int in range(1, SaveSlots.COUNT + 1):
		var file: SaveFile = SaveSlots.file_of(slot)
		for path: String in [file.path, file.get_run_path()]:
			DirAccess.remove_absolute(path)
			DirAccess.remove_absolute(path + SaveFile.COPY_SUFFIX)


func _write_slot(slot: int, scene_path: String = ROOM_PATH) -> void:
	var progress: GameProgress = root.get_node(^"GameState") as GameProgress
	progress.reset()
	SaveSlots.file_of(slot).write(scene_path, progress.to_save(), 1)


func _slot_button(main: Node, slot: int) -> Button:
	return main_menu_node(main, ^"%SlotButtons").get_child(slot - 1) as Button


func _slots_shown(main: Node) -> bool:
	return ((main_menu_node(main, ^"%SlotPanel") as Control).is_visible_in_tree()
			and not (main_menu_node(main, ^"%MainPanel") as Control).is_visible_in_tree())


func _focus_name() -> String:
	var owner: Control = root.gui_get_focus_owner()
	return String(owner.get_path()) if owner != null else "none"


func _on_screen(control: Control) -> Vector2:
	return root.get_final_transform() * (control.get_global_transform_with_canvas() * (control.size / 2.0))


func _headless_main_starts_the_level_at_once() -> Array[bool]:
	var main: Node = (await main_scene()).instantiate()
	root.add_child(main)
	await process_frame
	var fade: ColorRect = main.get_node(^"%Fade") as ColorRect
	var alpha: float = fade.color.a
	main.call(&"_enter_level", load(LEVEL_1_PATH) as PackedScene)
	var results: Array[bool] = [
		report(levels_in(main) == 1, "headless: the level is in the slot on the same frame"),
		report(fade.color.a == alpha and not main.get(&"_changing_phase"),
				"headless: nor the black nor the phase change start (alpha %.2f)" % fade.color.a),
	]
	await _remove(main)
	return results


func _a_level_from_the_menu_starts_behind_a_drawn_black_frame() -> Array[bool]:
	var main: Node = await _new_main_drawn(false)
	var frame_log: FrameLog = _log_of(main)
	var menu: MainMenu = main.get_node(^"%MainMenu") as MainMenu
	var fade: ColorRect = main.get_node(^"%Fade") as ColorRect
	menu.level_chosen.emit(0)
	var empty_at_the_pick: bool = level_in(main) == null
	menu.level_chosen.emit(0)
	var settled: bool = await _settled(main)
	var results: Array[bool] = [
		report(empty_at_the_pick, "a pick from the menu leaves the slot empty on that frame"),
		report(frame_log.entered_behind_black(), "the level enters only after a frame drawn black"),
		report(frame_log.first_run_drawn_black(), "the frame the level first runs in is drawn black"),
		report(not menu.visible, "the menu is gone once the level is in"),
		report(settled and fade.color.a == 0.0, "the screen fades back in (alpha %.2f)" % fade.color.a),
		report(levels_in(main) == 1, "a second pick while the screen goes black is ignored (%d levels)"
				% levels_in(main)),
	]
	await _remove(main, frame_log)
	return results


func _the_menu_takes_nothing_while_the_screen_goes_black() -> Array[bool]:
	_delete_slots()
	_write_slot(1)
	var main: Node = await _new_main_drawn(true, SLOW_FADE)
	var menu: MainMenu = main.get_node(^"%MainMenu") as MainMenu
	var fade: ColorRect = main.get_node(^"%Fade") as ColorRect
	var dialog: ConfirmationDialog = main_menu_node(main, ^"%ReplaceSaveDialog") as ConfirmationDialog
	menu.choose_new_game_slot(0)
	await process_frame
	_slot_button(main, 1).grab_focus()
	await tap(KEY_ENTER)
	var asked_first: bool = dialog.visible
	dialog.get_ok_button().pressed.emit()
	await process_frame
	var nothing_before_the_difficulty: bool = (not main.get(&"_changing_phase")
			and (main_menu_node(main, ^"%DifficultyDialog") as Window).visible)
	await tap(KEY_ENTER)
	var picked: Control = root.gui_get_focus_owner()
	var focus_seen: PackedStringArray = [_focus_name()]
	await click(MOUSE_BUTTON_LEFT, _on_screen(_slot_button(main, 2)))
	var click_reached_nothing: bool = not dialog.visible and root.gui_get_focus_owner() == picked
	focus_seen.append(_focus_name())
	await tap(KEY_DOWN)
	await tap(KEY_ENTER)
	var keys_moved_nothing: bool = not dialog.visible and root.gui_get_focus_owner() == picked
	focus_seen.append(_focus_name())
	await tap(KEY_ESCAPE)
	var slots_kept: bool = _slots_shown(main) and root.gui_get_focus_owner() == picked
	focus_seen.append(_focus_name())
	menu.level_chosen.emit(0)
	menu.new_game_slot_chosen.emit(0, 1)
	menu.continue_requested.emit()
	menu.load_slot_chosen.emit(1)
	var asked_on_signals: bool = dialog.visible
	var still_going_black: bool = fade.color.a > 0.0 and fade.color.a < 1.0 and level_in(main) == null
	var settled: bool = await _settled(main)
	var results: Array[bool] = [
		report(asked_first, "a slot with a file asks before the new game"),
		report(nothing_before_the_difficulty, "after that, nothing starts before the difficulty"),
		report(still_going_black, "the presses below land while the screen goes black (alpha %.2f)"
				% fade.color.a),
		report(click_reached_nothing,
				"a click on another slot stops at the black: selection kept, no question"),
		report(keys_moved_nothing, "Down and Enter move or press nothing"),
		report(slots_kept, "Esc leaves the slots and the selection as they were (focus: %s)"
				% " > ".join(focus_seen)),
		report(not asked_on_signals, "the menu's picks are ignored"),
		report(settled and levels_in(main) == 1, "one level comes in (%d)" % levels_in(main)),
		report(fade.mouse_filter == Control.MOUSE_FILTER_IGNORE
				and menu.is_processing_unhandled_input(), "once in, the black lets clicks through again"),
	]
	await _remove(main)
	return results


func _continue_and_load_come_in_behind_a_drawn_black_frame() -> Array[bool]:
	var results: Array[bool] = []
	for way: String in ["Continue", "Load"]:
		_delete_slots()
		_write_slot(1)
		var main: Node = await _new_main_drawn(true)
		var frame_log: FrameLog = _log_of(main)
		var menu: MainMenu = main.get_node(^"%MainMenu") as MainMenu
		var fade: ColorRect = main.get_node(^"%Fade") as ColorRect
		if way == "Continue":
			menu.continue_requested.emit()
		else:
			menu.load_slot_chosen.emit(1)
		var empty_at_the_pick: bool = level_in(main) == null
		var settled: bool = await _settled(main)
		results.append(report(empty_at_the_pick and settled and frame_log.entered_behind_black()
				and frame_log.first_run_drawn_black() and fade.color.a == 0.0,
				"%s: the level enters behind a drawn black frame, first runs behind black, fades in"
				% way))
		await _remove(main, frame_log)
	return results


func _a_save_whose_scene_is_not_a_scene_never_goes_black() -> bool:
	_delete_slots()
	_write_slot(1, NOT_A_SCENE_PATH)
	var main: Node = await _new_main_drawn(true)
	var menu: MainMenu = main.get_node(^"%MainMenu") as MainMenu
	var fade: ColorRect = main.get_node(^"%Fade") as ColorRect
	menu.continue_requested.emit()
	await wait_frames(30)
	var result: bool = report(level_in(main) == null and fade.color.a == 0.0
			and not main.get(&"_changing_phase") and menu.visible,
			"Continue to a file that is not a scene leaves the menu as it was (alpha %.2f)" % fade.color.a)
	await _remove(main)
	return result


func _a_phase_change_runs_the_level_behind_black_first() -> Array[bool]:
	_delete_slots()
	var main: Node = await _new_main_drawn(false)
	(main.get_node(^"%MainMenu") as MainMenu).level_chosen.emit(0)
	await _settled(main)
	var frame_log: FrameLog = _log_of(main)
	await process_frame
	main.call(&"_change_phase", ROOM_PATH, &"")
	var settled: bool = await wait_until(func() -> bool: return not main.get(&"_changing_phase"))
	var fade: ColorRect = main.get_node(^"%Fade") as ColorRect
	var results: Array[bool] = [
		report(settled and frame_log.entered_behind_black(), "a phase change puts the next phase in behind black"),
		report(frame_log.first_run_drawn_black(), "the frame the next phase first runs in is drawn black"),
		report(fade.color.a == 0.0 and levels_in(main) == 1, "and fades in on one level"),
	]
	await _remove(main, frame_log)
	return results


func _continue_while_the_menu_comes_back_waits_for_the_menu() -> Array[bool]:
	_delete_slots()
	var main: Node = await _new_main_drawn(true)
	var menu: MainMenu = main.get_node(^"%MainMenu") as MainMenu
	var fade: ColorRect = main.get_node(^"%Fade") as ColorRect
	menu.new_game_confirmed.emit(0, 1)
	await _settled(main)
	main.call(&"_finish_level")
	await wait_until(func() -> bool: return menu.visible and fade.color.a < 1.0)
	var mid_fade_alpha: float = fade.color.a
	menu.continue_requested.emit()
	var menu_back: bool = await wait_until(func() -> bool: return not main.get(&"_changing_phase"))
	var ignored: bool = menu_back and level_in(main) == null and menu.visible and fade.color.a == 0.0
	var frame_log: FrameLog = _log_of(main)
	menu.continue_requested.emit()
	var settled: bool = await _settled(main)
	var results: Array[bool] = [
		report(mid_fade_alpha > 0.0 and mid_fade_alpha < 1.0,
				"Continue is pressed while the menu fades back in (alpha %.2f)" % mid_fade_alpha),
		report(ignored, "it is ignored, and the menu comes all the way back"),
		report(settled and frame_log.entered_behind_black(),
				"Continue once the menu is in enters the level behind black"),
		report(fade.color.a == 0.0 and not menu.visible, "and the level fades in (alpha %.2f)"
				% fade.color.a),
	]
	await _remove(main, frame_log)
	return results


func _focus_lost_while_a_level_comes_in_pauses_it_once_in() -> Array[bool]:
	var results: Array[bool] = []
	for focus_back: bool in [false, true]:
		var main: Node = await _new_main_drawn(false)
		(main.get_node(^"%MainMenu") as MainMenu).level_chosen.emit(0)
		await process_frame
		root.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
		if focus_back:
			await process_frame
			root.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
		await _settled(main)
		await process_frame
		var pauses: bool = not focus_back
		var pause_shown: bool = (main.get_node(^"%PauseMenu") as PauseMenu).visible
		results.append(report(paused == pauses and pause_shown == pauses,
				"from the menu, focus lost%s: paused once in %s"
				% [" and back" if focus_back else "", paused]))
		root.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
		await _remove(main)
	var main: Node = await _new_main_drawn(false)
	(main.get_node(^"%MainMenu") as MainMenu).level_chosen.emit(0)
	await _settled(main)
	main.call(&"_change_phase", ROOM_PATH, &"")
	await process_frame
	root.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	await wait_until(func() -> bool: return not main.get(&"_changing_phase"))
	await process_frame
	results.append(report(paused, "in a phase change, focus lost: paused once in %s" % paused))
	root.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	await _remove(main)
	return results


func _a_level_enters_stopped_and_runs_once_woken() -> Array[bool]:
	var main: Node = await _new_main_drawn(false)
	await main.call(&"_enter_level", load(ROOM_PATH) as PackedScene)
	var level: Node = level_in(main)
	var stopped: bool = level != null and not level.can_process()
	await wait_frames(3)
	var still_stopped: bool = is_instance_valid(level) and not level.can_process()
	await main.call(&"_wake_the_level")
	var runs: bool = is_instance_valid(level) and level.can_process()
	await main.call(&"_come_in")
	var results: Array[bool] = [
		report(stopped, "a level enters stopped"),
		report(still_stopped, "and stays stopped over the frames before it is woken"),
		report(runs, "waking it lets it run"),
	]
	await _remove(main)
	return results


func _esc_while_a_level_comes_in_from_the_menu_does_not_pause() -> Array[bool]:
	var main: Node = await _new_main_drawn(false, SLOW_FADE)
	var fade: ColorRect = main.get_node(^"%Fade") as ColorRect
	var pause_menu: PauseMenu = main.get_node(^"%PauseMenu") as PauseMenu
	(main.get_node(^"%MainMenu") as MainMenu).level_chosen.emit(0)
	await wait_until(func() -> bool: return level_in(main) != null)
	await tap(KEY_ESCAPE)
	var alpha: float = fade.color.a
	var ignored: bool = alpha > 0.0 and not paused and not pause_menu.visible
	await _settled(main)
	await tap(KEY_ESCAPE)
	var results: Array[bool] = [
		report(ignored, "Esc while the level fades in from the menu does not pause (alpha %.2f)" % alpha),
		report(paused and pause_menu.visible, "once in, Esc pauses"),
	]
	await _remove(main)
	return results


func _closing_while_a_new_game_goes_black_keeps_the_slot() -> Array[bool]:
	_delete_slots()
	_write_slot(1)
	var file: SaveFile = SaveSlots.file_of(1)
	file.write_run({"deaths": 5})
	var save_before: PackedByteArray = FileAccess.get_file_as_bytes(file.path)
	var run_before: Dictionary = file.read_run()
	var main: Node = await _new_main_drawn(true, SLOW_FADE)
	var fade: ColorRect = main.get_node(^"%Fade") as ColorRect
	(main.get_node(^"%MainMenu") as MainMenu).new_game_confirmed.emit(0, 1)
	await process_frame
	var alpha: float = fade.color.a
	main.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	var results: Array[bool] = [
		report(alpha > 0.0 and alpha < 1.0, "the window closes while a new game goes black (alpha %.2f)"
				% alpha),
		report(file.read_run() == run_before, "the replaced slot keeps its numbers (%s)" % file.read_run()),
		report(FileAccess.get_file_as_bytes(file.path) == save_before, "and its save"),
	]
	await _settled(main)
	results.append(report(file.read_run() != run_before, "once in, the new game's numbers replace them"))
	await _remove(main)
	return results
