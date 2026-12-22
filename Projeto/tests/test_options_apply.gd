extends "res://tests/support/menu_test.gd"

const SAVED_MUSIC: float = 0.3
const DRAFT_MUSIC: float = 0.8
const APPLY_TEXT: String = "APPLY"
const DISCARD_TEXT: String = "DISCARD"
const KEY_NAME: String = "F"
const SHOWN: String = "shown"
const UNSEEN: String = "unseen"
const OFF_GRID_MUSIC: Array[float] = [0.35, 0.7]


func _initialize() -> void:
	var results: Array[bool] = []
	results.append(await _apply_keeps_its_place_unseen_until_something_changes())
	results.append(await _f_x_and_the_button_apply_and_the_prompt_goes_again())
	results.append(await _leaving_with_changes_asks_with_apply_selected_and_esc_or_b_stay())
	results.append(await _the_two_answers_sit_centred())
	results.append(await _apply_on_the_question_saves_and_leaves())
	results.append(await _discard_puts_back_what_was_saved_and_leaves())
	results.append(await _leaving_with_no_changes_closes_at_once())
	results.append(await _a_reset_waits_for_apply())
	results.append(await _start_in_the_pause_asks_only_with_changes())
	results.append(await _hidden_any_other_way_the_screen_drops_its_draft())
	results.append(await _a_saved_volume_the_slider_steps_away_from_and_back_is_no_change())
	results.append(await _either_answer_to_start_s_question_resumes_the_game())
	results.append(await _either_answer_to_esc_s_question_goes_back_to_the_pause())
	results.append(await _start_on_the_main_menu_s_options_asks_nothing())
	results.append(await _leaving_the_tree_with_changes_keeps_what_was_saved())
	finish(results)


func _apply_keeps_its_place_unseen_until_something_changes() -> bool:
	var main: Node = await new_main()
	var options: Control = await _open_with_saved_music(main)
	var back: Control = options.get_node_or_null(^"%BackButton") as Control
	var back_x: float = back.global_position.x if back != null else -1.0
	var before: String = _apply_state(options)
	var links_before: String = _links(options)
	await tap(KEY_ENTER)
	await tap(KEY_LEFT)
	var after: String = _apply_state(options)
	var links_after: String = _links(options)
	var still: bool = back != null and is_equal_approx(back.global_position.x, back_x)
	var unsaved: bool = not _file_has(GameSettings.SECTION_AUDIO, "Master")
	await remove_main(main)
	var passed: bool = (before == UNSEEN and links_before == "Reset>Back, Back<Reset"
			and after == SHOWN and links_after == "Reset>Apply, Apply<Reset, Apply>Back, Back<Apply"
			and still and unsaved)
	return report(passed, "Apply waits unseen (%s, %s), shows after a change (%s, %s), Back stays put %s, nothing saved %s"
			% [before, links_before, after, links_after, still, unsaved])


func _f_x_and_the_button_apply_and_the_prompt_goes_again() -> bool:
	var main: Node = await new_main()
	var options: Control = await _open_with_saved_music(main)
	var glyph: PromptGlyph = options.find_child("ApplyGlyph", true, false) as PromptGlyph
	var named: String = glyph.get_text() if glyph != null else "no ApplyGlyph"
	var steps: Array[String] = []
	settings.set_volume(&"Music", DRAFT_MUSIC)
	await tap(KEY_F)
	steps.append("F: %s" % _after_apply(options, DRAFT_MUSIC))
	settings.set_volume(&"Music", SAVED_MUSIC)
	await tap_joypad(JOY_BUTTON_X)
	steps.append("X: %s" % _after_apply(options, SAVED_MUSIC))
	settings.set_volume(&"Music", DRAFT_MUSIC)
	await press_on(options, ^"%ApplyButton", KEY_ENTER)
	var on_back: bool = has_focus(options.get_node_or_null(^"%BackButton"))
	steps.append("Button: %s, focus on Back %s" % [_after_apply(options, DRAFT_MUSIC), on_back])
	await remove_main(main)
	var expected: Array[String] = ["F: saved true, unseen", "X: saved true, unseen",
			"Button: saved true, unseen, focus on Back true"]
	return report(named == KEY_NAME and steps == expected, "The key says \"%s\"; %s (%s)"
			% [named, steps, expected])


func _leaving_with_changes_asks_with_apply_selected_and_esc_or_b_stay() -> bool:
	var main: Node = await new_main()
	var options: Control = await _open_with_saved_music(main)
	var dialog: ConfirmationDialog = options.get_node_or_null(^"%LeaveDialog") as ConfirmationDialog
	if dialog == null:
		await remove_main(main)
		return report(false, "Leaving with changes asks first (no LeaveDialog)")
	settings.set_volume(&"Music", DRAFT_MUSIC)
	var answers: String = "%s, %s, cancel shown %s" % [dialog.get_ok_button().text,
			_discard_button(dialog) != null, dialog.get_cancel_button().visible]
	var steps: Array[String] = []
	for way: Array in [["Back", "Esc"], ["Esc", "B"], ["B", "Esc"]]:
		var asked_from: Control = await _leave_by(options, way[0] as String)
		var asked: bool = (dialog.visible and dialog.gui_get_focus_owner() == dialog.get_ok_button()
				and options.is_visible_in_tree())
		if way[1] == "Esc":
			await tap(KEY_ESCAPE)
		else:
			await tap_joypad(JOY_BUTTON_B)
		await wait_frames(2)
		var stayed: bool = (not dialog.visible and options.is_visible_in_tree()
				and is_equal_approx(settings.get_volume(&"Music"), DRAFT_MUSIC)
				and is_equal_approx(_saved_music(), SAVED_MUSIC) and has_focus(asked_from))
		steps.append("%s then %s: asked %s, stayed %s" % [way[0], way[1], asked, stayed])
	await remove_main(main)
	var expected: Array[String] = ["Back then Esc: asked true, stayed true",
			"Esc then B: asked true, stayed true", "B then Esc: asked true, stayed true"]
	var expected_answers: String = "%s, true, cancel shown false" % APPLY_TEXT
	return report(answers == expected_answers and steps == expected,
			"The question answers %s (%s); %s (%s)" % [answers, expected_answers, steps, expected])


func _the_two_answers_sit_centred() -> bool:
	var main: Node = await new_main()
	var options: Control = await _open_with_saved_music(main)
	var dialog: ConfirmationDialog = options.get_node_or_null(^"%LeaveDialog") as ConfirmationDialog
	settings.set_volume(&"Music", DRAFT_MUSIC)
	await _leave_by(options, "Esc")
	var answers: Array[Rect2] = _shown_answers(dialog)
	var gaps: Array[float] = _gaps(answers)
	var sides: Vector2 = Vector2(-1.0, -1.0)
	if answers.size() == 2:
		sides = Vector2(answers[0].position.x, dialog.size.x - answers[1].end.x)
	await tap(KEY_ESCAPE)
	await remove_main(main)
	var centred: bool = sides.x >= 0.0 and absf(sides.x - sides.y) <= 2.0
	return report(centred and gaps.size() == 1, "The two answers, and only they, sit centred (sides %s, gap %s)"
			% [sides, gaps])


func _apply_on_the_question_saves_and_leaves() -> bool:
	var main: Node = await new_main()
	var options: Control = await _open_with_saved_music(main)
	settings.set_volume(&"Music", DRAFT_MUSIC)
	await _leave_by(options, "Esc")
	await tap(KEY_ENTER)
	await wait_frames(2)
	var closed: bool = not options.is_visible_in_tree()
	var saved: bool = is_equal_approx(_saved_music(), DRAFT_MUSIC)
	var kept: bool = is_equal_approx(settings.get_volume(&"Music"), DRAFT_MUSIC)
	var free: bool = not settings.is_drafting()
	var on_options: bool = has_focus(main_menu_node(main, ^"%OptionsButton"))
	await remove_main(main)
	return report(closed and saved and kept and free and on_options,
			"APPLY on the question: closed %s, saved %s, kept %s, no draft %s, focus on Options %s"
			% [closed, saved, kept, free, on_options])


func _discard_puts_back_what_was_saved_and_leaves() -> bool:
	var main: Node = await new_main()
	var options: Control = await _open_with_saved_music(main)
	var dialog: ConfirmationDialog = options.get_node_or_null(^"%LeaveDialog") as ConfirmationDialog
	settings.set_volume(&"Music", DRAFT_MUSIC)
	await _leave_by(options, "Esc")
	var discard: Button = _discard_button(dialog) if dialog != null else null
	if discard != null:
		discard.grab_focus()
		await tap(KEY_ENTER)
		await wait_frames(2)
	var closed: bool = discard != null and not options.is_visible_in_tree() and not dialog.visible
	var back: bool = is_equal_approx(settings.get_volume(&"Music"), SAVED_MUSIC)
	var file_kept: bool = is_equal_approx(_saved_music(), SAVED_MUSIC)
	var free: bool = not settings.is_drafting()
	await remove_main(main)
	return report(closed and back and file_kept and free,
			"DISCARD: closed %s, Music back to %.2f %s, file kept %s, no draft %s"
			% [closed, SAVED_MUSIC, back, file_kept, free])


func _leaving_with_no_changes_closes_at_once() -> bool:
	var main: Node = await new_main()
	var steps: Array[String] = []
	for way: String in ["Esc", "Back", "Set back"]:
		var options: Control = await _open_with_saved_music(main)
		var dialog: ConfirmationDialog = options.get_node_or_null(^"%LeaveDialog") as ConfirmationDialog
		if way == "Set back":
			settings.set_volume(&"Music", DRAFT_MUSIC)
			settings.set_volume(&"Music", SAVED_MUSIC)
		await _leave_by(options, "Esc" if way == "Esc" else "Back")
		await wait_frames(2)
		var asked: bool = dialog != null and dialog.visible
		steps.append("%s: closed %s, asked %s" % [way, not options.is_visible_in_tree(), asked])
		if asked:
			await tap(KEY_ESCAPE)
			await _leave_by(options, "Back")
			await tap(KEY_ENTER)
	await remove_main(main)
	var expected: Array[String] = ["Esc: closed true, asked false", "Back: closed true, asked false",
			"Set back: closed true, asked false"]
	return report(steps == expected, "With no changes the screen closes at once: %s (%s)" % [steps, expected])


func _a_reset_waits_for_apply() -> bool:
	var main: Node = await new_main()
	var options: Control = await _open_with_saved_music(main)
	var reset_dialog: ConfirmationDialog = options.get_node_or_null(^"%ResetDialog") as ConfirmationDialog
	await tap(KEY_R)
	if reset_dialog != null and reset_dialog.visible:
		reset_dialog.get_ok_button().grab_focus()
		await tap(KEY_ENTER)
		await wait_frames(2)
	var shown_reset: bool = is_equal_approx(settings.get_volume(&"Music"), GameSettings.DEFAULT_VOLUME)
	var file_kept: bool = is_equal_approx(_saved_music(), SAVED_MUSIC)
	var state: String = _apply_state(options)
	await remove_main(main)
	return report(shown_reset and file_kept and state == SHOWN,
			"A reset shows at once %s, keeps the file %s and waits for Apply (%s)"
			% [shown_reset, file_kept, state])


func _start_in_the_pause_asks_only_with_changes() -> bool:
	await main_scene()
	settings.reset_to_defaults()
	settings.set_volume(&"Music", SAVED_MUSIC)
	var main: Node = await new_main_in_a_level()
	await tap(KEY_ESCAPE)
	await press_on(main.get_node_or_null(^"%PauseMenu"), ^"%OptionsButton", KEY_ENTER)
	var options: Control = pause_node(main, ^"%OptionsMenu") as Control
	var dialog: ConfirmationDialog = options.get_node_or_null(^"%LeaveDialog") as ConfirmationDialog
	settings.set_volume(&"Music", DRAFT_MUSIC)
	await tap_joypad(JOY_BUTTON_START)
	var asked: bool = dialog != null and dialog.visible and paused and options.is_visible_in_tree()
	await tap(KEY_ESCAPE)
	await wait_frames(2)
	settings.set_volume(&"Music", SAVED_MUSIC)
	await tap_joypad(JOY_BUTTON_START)
	await wait_frames(2)
	var resumed: bool = not paused and not settings.is_drafting()
	await remove_main(main)
	return report(asked and resumed, "Start with changes asks, still paused %s; with none it resumes and drops the draft %s"
			% [asked, resumed])


func _hidden_any_other_way_the_screen_drops_its_draft() -> bool:
	var main: Node = await new_main()
	var options: Control = await _open_with_saved_music(main)
	settings.set_volume(&"Music", DRAFT_MUSIC)
	options.hide()
	await wait_frames(2)
	var free: bool = not settings.is_drafting()
	var back: bool = is_equal_approx(settings.get_volume(&"Music"), SAVED_MUSIC)
	var file_kept: bool = is_equal_approx(_saved_music(), SAVED_MUSIC)
	await remove_main(main)
	return report(free and back and file_kept, "Hidden without Back, the draft goes %s, Music back %s, file kept %s"
			% [free, back, file_kept])


func _a_saved_volume_the_slider_steps_away_from_and_back_is_no_change() -> bool:
	var steps: Array[String] = []
	for saved: float in OFF_GRID_MUSIC:
		var main: Node = await new_main()
		var options: Control = await _open_with_saved_music(main, saved)
		var slider: HSlider = _volume_slider(options, &"Music")
		if slider == null:
			await remove_main(main)
			return report(false, "A volume stepped away and back is no change (no Music slider)")
		slider.grab_focus()
		await process_frame
		await tap(KEY_RIGHT)
		await tap(KEY_LEFT)
		var state: String = _apply_state(options)
		await tap(KEY_ESCAPE)
		await wait_frames(2)
		var dialog: ConfirmationDialog = options.get_node_or_null(^"%LeaveDialog") as ConfirmationDialog
		var asked: bool = dialog != null and dialog.visible
		steps.append("%.2f: %s, asked %s, closed %s" % [saved, state, asked, not options.is_visible_in_tree()])
		await remove_main(main)
	var expected: Array[String] = []
	for saved: float in OFF_GRID_MUSIC:
		expected.append("%.2f: %s, asked false, closed true" % [saved, UNSEEN])
	return report(steps == expected, "A saved volume the slider steps away from and back is no change: %s (%s)"
			% [steps, expected])


func _either_answer_to_start_s_question_resumes_the_game() -> bool:
	var steps: Array[String] = []
	for answer: String in [APPLY_TEXT, DISCARD_TEXT]:
		await main_scene()
		settings.reset_to_defaults()
		settings.set_volume(&"Music", SAVED_MUSIC)
		var main: Node = await new_main_in_a_level()
		await tap(KEY_ESCAPE)
		await press_on(main.get_node_or_null(^"%PauseMenu"), ^"%OptionsButton", KEY_ENTER)
		var options: Control = pause_node(main, ^"%OptionsMenu") as Control
		var dialog: ConfirmationDialog = options.get_node_or_null(^"%LeaveDialog") as ConfirmationDialog
		settings.set_volume(&"Music", DRAFT_MUSIC)
		await tap_joypad(JOY_BUTTON_START)
		var asked: bool = dialog != null and dialog.visible
		if asked:
			var picked: Button = dialog.get_ok_button() if answer == APPLY_TEXT else _discard_button(dialog)
			picked.grab_focus()
			await tap(KEY_ENTER)
			await wait_frames(2)
		var kept: float = DRAFT_MUSIC if answer == APPLY_TEXT else SAVED_MUSIC
		steps.append("%s: asked %s, resumed %s, no draft %s, Music %s" % [answer, asked, not paused,
				not settings.is_drafting(), is_equal_approx(settings.get_volume(&"Music"), kept)
				and is_equal_approx(_saved_music(), kept)])
		await remove_main(main)
	var expected: Array[String] = []
	for answer: String in [APPLY_TEXT, DISCARD_TEXT]:
		expected.append("%s: asked true, resumed true, no draft true, Music true" % answer)
	return report(steps == expected, "Start's question in the pause, then the game goes on: %s (%s)"
			% [steps, expected])


func _either_answer_to_esc_s_question_goes_back_to_the_pause() -> bool:
	var steps: Array[String] = []
	for answer: String in [APPLY_TEXT, DISCARD_TEXT]:
		await main_scene()
		settings.reset_to_defaults()
		settings.set_volume(&"Music", SAVED_MUSIC)
		var main: Node = await new_main_in_a_level()
		await tap(KEY_ESCAPE)
		var pause: Node = main.get_node_or_null(^"%PauseMenu")
		await press_on(pause, ^"%OptionsButton", KEY_ENTER)
		var options: Control = pause_node(main, ^"%OptionsMenu") as Control
		var dialog: ConfirmationDialog = options.get_node_or_null(^"%LeaveDialog") as ConfirmationDialog
		settings.set_volume(&"Music", DRAFT_MUSIC)
		await tap(KEY_ESCAPE)
		var asked: bool = dialog != null and dialog.visible
		if asked:
			var picked: Button = dialog.get_ok_button() if answer == APPLY_TEXT else _discard_button(dialog)
			picked.grab_focus()
			await tap(KEY_ENTER)
			await wait_frames(2)
		var on_the_pause: bool = (paused and not options.is_visible_in_tree()
				and (pause_node(main, ^"%Panel") as Control).is_visible_in_tree())
		steps.append("%s: asked %s, on the pause %s, no draft %s" % [answer, asked, on_the_pause,
				not settings.is_drafting()])
		await remove_main(main)
	var expected: Array[String] = []
	for answer: String in [APPLY_TEXT, DISCARD_TEXT]:
		expected.append("%s: asked true, on the pause true, no draft true" % answer)
	return report(steps == expected, "Esc's question in the pause, then back on the pause: %s (%s)"
			% [steps, expected])


func _start_on_the_main_menu_s_options_asks_nothing() -> bool:
	var main: Node = await new_main()
	var options: Control = await _open_with_saved_music(main)
	var dialog: ConfirmationDialog = options.get_node_or_null(^"%LeaveDialog") as ConfirmationDialog
	settings.set_volume(&"Music", DRAFT_MUSIC)
	await tap_joypad(JOY_BUTTON_START)
	await wait_frames(2)
	var asked: bool = dialog != null and dialog.visible
	var stayed: bool = options.is_visible_in_tree() and settings.has_draft_changes()
	await remove_main(main)
	return report(not asked and stayed, "Start on the main menu's options asks nothing %s and the changes wait %s"
			% [not asked, stayed])


func _leaving_the_tree_with_changes_keeps_what_was_saved() -> bool:
	var main: Node = await new_main()
	await _open_with_saved_music(main)
	settings.set_volume(&"Music", DRAFT_MUSIC)
	await remove_main(main)
	var free: bool = not settings.is_drafting()
	var back: bool = is_equal_approx(settings.get_volume(&"Music"), SAVED_MUSIC)
	var file_kept: bool = is_equal_approx(_saved_music(), SAVED_MUSIC)
	return report(free and back and file_kept, "Out of the tree with changes, the draft goes %s, Music back %s, file kept %s"
			% [free, back, file_kept])


func _open_with_saved_music(main: Node, music: float = SAVED_MUSIC) -> Control:
	settings.reset_to_defaults()
	settings.set_volume(&"Music", music)
	await press_on(main.get_node_or_null(^"%MainMenu"), ^"%OptionsButton", KEY_ENTER)
	return main_menu_node(main, ^"%OptionsMenu") as Control


func _volume_slider(options: Control, bus: StringName) -> HSlider:
	var volumes: Node = options.get_node_or_null(^"%Volumes") if options != null else null
	var index: int = GameSettings.BUSES.find(bus)
	if volumes == null or index < 0:
		return null
	var sliders: Array[Node] = volumes.find_children("*", "HSlider", false, false)
	return sliders[index] as HSlider if index < sliders.size() else null


func _leave_by(options: Control, way: String) -> Control:
	var focused: Control = root.gui_get_focus_owner()
	match way:
		"Back":
			focused = options.get_node_or_null(^"%BackButton") as Control
			await press_on(options, ^"%BackButton", KEY_ENTER)
		"Esc":
			await tap(KEY_ESCAPE)
		"B":
			await tap_joypad(JOY_BUTTON_B)
	return focused


func _apply_state(options: Control) -> String:
	var row: Control = options.find_child("ApplyRow", true, false) as Control
	var button: Button = options.get_node_or_null(^"%ApplyButton") as Button
	if row == null or button == null:
		return "no Apply"
	var in_place: bool = row.visible and row.size.x > 0.0
	if in_place and is_equal_approx(row.modulate.a, 1.0) and not button.disabled \
			and button.focus_mode != Control.FOCUS_NONE:
		return SHOWN
	if in_place and is_zero_approx(row.modulate.a) and button.disabled \
			and button.focus_mode == Control.FOCUS_NONE:
		return UNSEEN
	return "half (alpha %.2f, disabled %s, focus mode %d, in place %s)" % [row.modulate.a,
			button.disabled, button.focus_mode, in_place]


func _links(options: Control) -> String:
	var reset: Button = options.get_node_or_null(^"%ResetButton") as Button
	var apply: Button = options.get_node_or_null(^"%ApplyButton") as Button
	var back: Button = options.get_node_or_null(^"%BackButton") as Button
	if reset == null or apply == null or back == null:
		return "no prompts"
	var parts: Array[String] = ["Reset>%s" % _short(reset, reset.focus_neighbor_right)]
	if apply.focus_mode != Control.FOCUS_NONE:
		parts.append("Apply<%s" % _short(apply, apply.focus_neighbor_left))
		parts.append("Apply>%s" % _short(apply, apply.focus_neighbor_right))
	parts.append("Back<%s" % _short(back, back.focus_neighbor_left))
	return ", ".join(parts)


func _short(from: Control, path: NodePath) -> String:
	var target: Node = from.get_node_or_null(path) if not path.is_empty() else null
	return String(target.name).trim_suffix("Button") if target != null else "none"


func _after_apply(options: Control, music: float) -> String:
	return "saved %s, %s" % [is_equal_approx(_saved_music(), music), _apply_state(options)]


func _discard_button(dialog: ConfirmationDialog) -> Button:
	for node: Node in dialog.find_children("*", "Button", true, false):
		if (node as Button).text == DISCARD_TEXT:
			return node as Button
	return null


func _shown_answers(dialog: ConfirmationDialog) -> Array[Rect2]:
	var rects: Array[Rect2] = []
	if dialog == null or not dialog.visible:
		return rects
	for node: Node in dialog.find_children("*", "Button", true, false):
		var button: Button = node as Button
		if button.is_visible_in_tree():
			rects.append(button.get_global_rect())
	rects.sort_custom(func(a: Rect2, b: Rect2) -> bool: return a.position.x < b.position.x)
	return rects


func _gaps(rects: Array[Rect2]) -> Array[float]:
	var gaps: Array[float] = []
	for index: int in range(1, rects.size()):
		gaps.append(rects[index].position.x - rects[index - 1].end.x)
	return gaps


func _saved_music() -> float:
	var file: ConfigFile = ConfigFile.new()
	if file.load(SETTINGS_TEST_PATH) != OK:
		return -1.0
	return float(file.get_value(GameSettings.SECTION_AUDIO, "Music", GameSettings.DEFAULT_VOLUME))


func _file_has(section: String, key: String) -> bool:
	var file: ConfigFile = ConfigFile.new()
	return file.load(SETTINGS_TEST_PATH) == OK and file.has_section_key(section, key)
