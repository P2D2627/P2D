extends "res://tests/support/menu_test.gd"

const SAVE_PATH: String = "user://test_menu_transitions.cfg"
const ROOM_PATH: String = "res://scenes/levels/test_room/test_room.tscn"
const FADE_TIME: float = 0.5
const HOLD_TIME: float = 0.4
const FRAME_SLACK: int = 4


func _initialize() -> void:
	await process_frame
	var results: Array[bool] = []
	results.append(await _a_new_game_fades_out_holds_the_level_in_black_and_fades_in())
	results.append(await _keys_during_the_way_in_reach_neither_the_menu_nor_the_game())
	results.append(await _continue_goes_through_the_black_too())
	results.append(await _main_menu_in_the_pause_asks_first_with_keep_playing_selected())
	results.append(await _esc_or_b_on_the_question_keeps_the_pause())
	results.append(await _leaving_fades_slowly_over_the_pause_to_the_main_menu())
	results.append(await _keys_while_a_level_s_end_fades_back_to_the_menu_reach_nothing())
	results.append(await _focus_lost_as_the_menu_fades_pauses_once_the_level_is_in())
	finish(results)


func _focus_lost_as_the_menu_fades_pauses_once_the_level_is_in() -> bool:
	var main: Node = await _new_main_with_test_times()
	await tap(KEY_ENTER)
	var before_the_level: bool = levels_in(main) == 0 and main.call(&"is_changing")
	root.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	var ended: bool = await wait_for_the_change(main)
	var in_the_level: bool = levels_in(main) == 1
	var was_paused: bool = paused
	await remove_main(main)
	return report(before_the_level and ended and in_the_level and was_paused,
			("Focus lost as the menu fades: before the level %s, change over %s, level in %s, "
			+ "paused %s (expected true)") % [before_the_level, ended, in_the_level, was_paused])


func _a_new_game_fades_out_holds_the_level_in_black_and_fades_in() -> bool:
	var main: Node = await _new_main_with_test_times()
	var menu: CanvasLayer = main.get_node(^"%MainMenu") as CanvasLayer
	var slot: Node = main.get_node(^"%LevelSlot")
	var start: int = Engine.get_physics_frames()
	await tap(KEY_ENTER)
	var menu_first: bool = menu.visible and levels_in(main) == 0 and _fade_alpha(main) > 0.0
	var to_black: int = await _frames_until(func() -> bool: return levels_in(main) == 1,
			_fade_frames() * 3, start)
	var black_from: int = Engine.get_physics_frames()
	var black: bool = _fade_alpha(main) >= 1.0
	var player: Player = _player_in(main)
	var man_in: bool = player != null
	var frozen_at: Vector2 = player.global_position if man_in else Vector2.INF
	var menu_hidden: bool = not menu.visible
	var frozen: bool = slot.process_mode == Node.PROCESS_MODE_DISABLED
	var held: int = await _frames_until(func() -> bool: return _fade_alpha(main) < 1.0,
			_hold_frames() * 3, black_from)
	var stood_still: bool = man_in and player.global_position == frozen_at
	var to_clear: int = await _frames_until(func() -> bool: return _fade_alpha(main) <= 0.0,
			_fade_frames() * 3, Engine.get_physics_frames())
	var running: bool = slot.process_mode == Node.PROCESS_MODE_PAUSABLE
	await remove_main(main)
	return report(menu_first and _near(to_black, _fade_frames() + TAP_FRAMES) and black
			and menu_hidden and man_in and frozen and _near(held, _hold_frames()) and stood_still
			and _near(to_clear, _fade_frames()) and running,
			("New game: the menu first, going dark %s; the level in after %d frames (expected ~%d), "
			+ "the screen black %s, menu hidden %s, man in %s, level frozen %s, for %d frames "
			+ "(expected ~%d), the man still %s; clear in %d frames (expected ~%d), level running %s")
			% [menu_first, to_black, _fade_frames() + TAP_FRAMES, black, menu_hidden, man_in,
			frozen, held, _hold_frames(), stood_still, to_clear, _fade_frames(), running])


func _keys_during_the_way_in_reach_neither_the_menu_nor_the_game() -> bool:
	var main: Node = await _new_main_with_test_times()
	var play_button: Control = main_menu_node(main, ^"%PlayButton") as Control
	play_button.grab_focus()
	await tap(KEY_ENTER)
	await tap(KEY_DOWN)
	await tap(KEY_ESCAPE)
	var focus_kept: bool = has_focus(play_button)
	var not_paused_on_the_way: bool = not paused
	var arrived: bool = await _wait_until_in_the_room(main)
	var not_paused: bool = not paused
	await remove_main(main)
	return report(focus_kept and not_paused_on_the_way and arrived and not_paused,
			("Down and Esc while the menu goes dark: New Game still selected %s, not paused %s; in "
			+ "the room %s and still not paused %s")
			% [focus_kept, not_paused_on_the_way, arrived, not_paused])


func _continue_goes_through_the_black_too() -> bool:
	SaveFile.default_path = SAVE_PATH
	_write_save()
	var main: Node = await _new_main_with_test_times()
	var menu: CanvasLayer = main.get_node(^"%MainMenu") as CanvasLayer
	var on_continue: bool = has_focus(main_menu_node(main, ^"%ContinueButton"))
	var start: int = Engine.get_physics_frames()
	await tap(KEY_ENTER)
	var menu_first: bool = menu.visible and levels_in(main) == 0
	var to_black: int = await _frames_until(func() -> bool: return levels_in(main) == 1,
			_fade_frames() * 3, start)
	var black: bool = _fade_alpha(main) >= 1.0
	var level: Node = level_in(main)
	var room_in: bool = level != null and level.scene_file_path == ROOM_PATH
	var menu_hidden: bool = not menu.visible
	var arrived: bool = await _wait_until_in_the_room(main)
	await remove_main(main)
	_delete_save()
	SaveFile.default_path = ""
	(root.get_node(^"GameState") as GameProgress).reset()
	return report(on_continue and menu_first and _near(to_black, _fade_frames() + TAP_FRAMES)
			and black and room_in and menu_hidden and arrived,
			("Continue: selected %s; the menu first %s; the level in after %d frames (expected ~%d), "
			+ "the screen black %s, the saved room %s, menu hidden %s; arrived %s")
			% [on_continue, menu_first, to_black, _fade_frames() + TAP_FRAMES, black, room_in,
			menu_hidden, arrived])


func _main_menu_in_the_pause_asks_first_with_keep_playing_selected() -> bool:
	var main: Node = await _new_main_in_the_room()
	await tap(KEY_ESCAPE)
	await press_on(main.get_node(^"%PauseMenu"), ^"%MainMenuButton", KEY_ENTER)
	var dialog: ConfirmationDialog = pause_node(main, ^"%MainMenuDialog") as ConfirmationDialog
	var asks: bool = dialog != null and dialog.visible
	var keep_selected: bool = (dialog != null
			and dialog.gui_get_focus_owner() == dialog.get_cancel_button())
	var blur: CanvasItem = pause_node(main, ^"Blur") as CanvasItem
	var blurred: bool = blur != null and blur.visible
	var crosses: CanvasItem = pause_node(main, ^"Crosses") as CanvasItem
	var crosses_hidden: bool = crosses != null and not crosses.visible
	var still_in_the_game: bool = (paused and levels_in(main) == 1
			and not (main.get_node(^"%MainMenu") as CanvasLayer).visible)
	await remove_main(main)
	return report(asks and keep_selected and blurred and crosses_hidden and still_in_the_game,
			("Main Menu in the pause: asks %s with Keep playing selected %s, the screen blurred %s, "
			+ "the pause's crosses hidden %s; still paused in the level %s")
			% [asks, keep_selected, blurred, crosses_hidden, still_in_the_game])


func _esc_or_b_on_the_question_keeps_the_pause() -> bool:
	var main: Node = await _new_main_in_the_room()
	var pause: CanvasLayer = main.get_node(^"%PauseMenu") as CanvasLayer
	var dialog: ConfirmationDialog = pause_node(main, ^"%MainMenuDialog") as ConfirmationDialog
	await tap(KEY_ESCAPE)
	await press_on(pause, ^"%MainMenuButton", KEY_ENTER)
	await tap(KEY_ESCAPE)
	var by_esc: bool = _kept_in_the_pause(main, dialog)
	await press_on(pause, ^"%MainMenuButton", KEY_ENTER)
	await tap_joypad(JOY_BUTTON_B)
	var by_b: bool = _kept_in_the_pause(main, dialog)
	await remove_main(main)
	return report(by_esc and by_b,
			"The question shut, the game still paused on Main Menu, in the level: by Esc %s, by B %s"
			% [by_esc, by_b])


func _leaving_fades_slowly_over_the_pause_to_the_main_menu() -> bool:
	var main: Node = await _new_main_in_the_room()
	var menu: CanvasLayer = main.get_node(^"%MainMenu") as CanvasLayer
	var pause: CanvasLayer = main.get_node(^"%PauseMenu") as CanvasLayer
	var dialog: ConfirmationDialog = pause_node(main, ^"%MainMenuDialog") as ConfirmationDialog
	await tap(KEY_ESCAPE)
	await press_on(pause, ^"%MainMenuButton", KEY_ENTER)
	var start: int = Engine.get_physics_frames()
	if dialog != null:
		dialog.get_ok_button().pressed.emit()
	await process_frame
	var pause_first: bool = pause.visible and paused and levels_in(main) == 1
	await tap(KEY_ESCAPE)
	var esc_ignored: bool = paused and pause.visible
	var to_black: int = await _frames_until(func() -> bool: return menu.visible,
			_fade_frames() * 3, start)
	var black: bool = _fade_alpha(main) >= 1.0
	var pause_hidden: bool = not pause.visible
	var levels_at_black: int = levels_in(main)
	var to_clear: int = await _frames_until(func() -> bool: return _fade_alpha(main) <= 0.0,
			_fade_frames() * 3, Engine.get_physics_frames())
	var on_the_menu: bool = (not paused and menu.visible
			and has_focus(main_menu_node(main, ^"%PlayButton")))
	await remove_main(main)
	return report(pause_first and esc_ignored and _near(to_black, _fade_frames()) and black
			and pause_hidden and levels_at_black == 0 and _near(to_clear, _fade_frames())
			and on_the_menu,
			("Leave: the pause first, paused in the level %s; Esc on the way ignored %s; the main "
			+ "menu after %d frames (expected ~%d), the screen black %s, the pause hidden %s, "
			+ "levels %d; clear in %d frames (expected ~%d), unpaused on New Game %s")
			% [pause_first, esc_ignored, to_black, _fade_frames(), black, pause_hidden,
			levels_at_black, to_clear, _fade_frames(), on_the_menu])


func _keys_while_a_level_s_end_fades_back_to_the_menu_reach_nothing() -> bool:
	var main: Node = await _new_main_in_the_room()
	var menu: CanvasLayer = main.get_node(^"%MainMenu") as CanvasLayer
	main.call(&"_finish_level")
	await wait_until(func() -> bool: return menu.visible, _fade_frames() * 3)
	var first: Control = root.gui_get_focus_owner()
	var fading_in: bool = _fade_alpha(main) > 0.0
	await tap(KEY_DOWN)
	var kept: bool = first != null and root.gui_get_focus_owner() == first
	await wait_until(func() -> bool: return _fade_alpha(main) <= 0.0, _fade_frames() * 3)
	await tap(KEY_DOWN)
	var moves_after: bool = root.gui_get_focus_owner() != first
	await remove_main(main)
	return report(fading_in and kept and moves_after,
			("A level's end back to the menu: Down while it fades in (%s) leaves the selection %s; "
			+ "once in, Down moves it %s") % [fading_in, kept, moves_after])


func _new_main_with_test_times() -> Node:
	var room: LevelEntry = LevelEntry.new()
	room.title = "Test room"
	room.scene = load(ROOM_PATH) as PackedScene
	var levels: Array[LevelEntry] = [room]
	var main: Node = await new_main(levels)
	main.set(&"menu_fade_time", FADE_TIME)
	main.set(&"menu_hold_time", HOLD_TIME)
	return main


func _new_main_in_the_room() -> Node:
	var main: Node = await _new_main_with_test_times()
	await tap(KEY_ENTER)
	await _wait_until_in_the_room(main)
	return main


func _wait_until_in_the_room(main: Node) -> bool:
	return await wait_until(func() -> bool:
			return levels_in(main) == 1 and _fade_alpha(main) <= 0.0,
			_fade_frames() * 3 + _hold_frames() * 2)


func _kept_in_the_pause(main: Node, dialog: ConfirmationDialog) -> bool:
	return (dialog != null and not dialog.visible and paused
			and (main.get_node(^"%PauseMenu") as CanvasLayer).visible and levels_in(main) == 1
			and has_focus(pause_node(main, ^"%MainMenuButton")))


func _player_in(main: Node) -> Player:
	var level: Node = level_in(main)
	return level.get_node_or_null(^"Player") as Player if level != null else null


func _fade_alpha(main: Node) -> float:
	return (main.get_node(^"%Fade") as ColorRect).color.a


func _frames_until(condition: Callable, most: int, start: int) -> int:
	for _frame: int in most:
		await physics_frame
		if condition.call():
			return Engine.get_physics_frames() - start
	return -1


func _near(frames: int, expected: int) -> bool:
	return frames >= 0 and absi(frames - expected) <= FRAME_SLACK


func _fade_frames() -> int:
	return ceili(FADE_TIME * Engine.physics_ticks_per_second)


func _hold_frames() -> int:
	return ceili(HOLD_TIME * Engine.physics_ticks_per_second)


func _write_save() -> void:
	var progress: GameProgress = root.get_node(^"GameState") as GameProgress
	progress.reset()
	SaveSlots.file_of(1).write(ROOM_PATH, progress.to_save(), 0)


func _delete_save() -> void:
	var file: SaveFile = SaveSlots.file_of(1)
	for path: String in [file.path, file.get_run_path()]:
		if not path.is_empty():
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path + SaveFile.COPY_SUFFIX))
