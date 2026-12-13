extends "res://tests/support/menu_test.gd"

const CREDITS_TABS: Array[NodePath] = [^"%TeamTab", ^"%ThirdPartyTab", ^"%LicensesTab"]
const SELECTED_TAB: StringName = &"OptionsTabSelected"
const PREVIOUS_TAB_ACTION: StringName = &"menu_previous_tab"


func _initialize() -> void:
	var results: Array[bool] = []
	var main: Node = await new_main()
	results.append(await _q_and_e_step_through_the_settings_tabs(main))
	results.append(await _q_and_e_step_through_the_credits_tabs(main))
	results.append(await _e_and_q_from_a_slider_step_the_settings_tabs(main))
	results.append(await _the_tab_keys_follow_the_key_position_not_its_letter(main))
	results.append(await _q_after_alt_tab_with_q_held_steps_again(main))
	results.append(await _q_while_a_cell_waits_becomes_its_key(main))
	await remove_main(main)
	finish(results)


func _q_and_e_step_through_the_settings_tabs(main: Node) -> bool:
	await press_on(main.get_node_or_null(^"%MainMenu"), ^"%OptionsButton", KEY_ENTER)
	var options: Node = main_menu_node(main, ^"%OptionsMenu")
	var tabs: Container = options.get_node(^"%Tabs") as Container
	var count: int = tabs.get_child_count()
	var expected: Array[String] = [String(tabs.get_child(0).name), String(tabs.get_child(1).name),
			String(tabs.get_child(0).name), String(tabs.get_child(count - 1).name)]
	var visited: Array[String] = [_focused()]
	for key: Key in [KEY_E, KEY_Q, KEY_Q]:
		await tap(key)
		visited.append(_focused())
	await tap(KEY_ESCAPE)
	return report(visited == expected, "settings, on open, E, Q, Q: %s (expected %s)"
			% [visited, expected])


func _q_and_e_step_through_the_credits_tabs(main: Node) -> bool:
	await press_on(main.get_node_or_null(^"%MainMenu"), ^"%CreditsButton", KEY_ENTER)
	var screen: Node = main_menu_node(main, ^"%CreditsScreen")
	var visited: Array[int] = [_credits_tab(screen)]
	for key: Key in [KEY_E, KEY_Q, KEY_Q]:
		await tap(key)
		visited.append(_credits_tab(screen))
	await tap(KEY_ESCAPE)
	var expected: Array[int] = [0, 1, 0, CREDITS_TABS.size() - 1]
	return report(visited == expected, "credits, on open, E, Q, Q: tabs %s (expected %s)"
			% [visited, expected])


func _q_while_a_cell_waits_becomes_its_key(main: Node) -> bool:
	settings.set_input_profile(InputProfiles.DEFAULT_PROFILE)
	settings.reset_custom_bindings()
	await process_frame
	await press_on(main.get_node_or_null(^"%MainMenu"), ^"%OptionsButton", KEY_ENTER)
	var options: Node = main_menu_node(main, ^"%OptionsMenu")
	await press_on(options, ^"%ControlsTab", KEY_DOWN)
	var controls: ControlsMenu = options.get_node(^"%ControlsMenu") as ControlsMenu
	var cell: Button = controls.cell(&"crucifix", InputProfiles.Column.KEYBOARD, 0)
	cell.grab_focus()
	await tap(KEY_ENTER)
	var waiting: bool = controls.is_waiting_for_a_key()
	await tap(KEY_Q)
	var keys: PackedStringArray = InputProfiles.in_column(settings.get_bindings(&"crucifix"),
			InputProfiles.Column.KEYBOARD)
	var stayed: bool = has_focus(cell) and controls.is_visible_in_tree()
	settings.set_input_profile(InputProfiles.DEFAULT_PROFILE)
	settings.reset_custom_bindings()
	await process_frame
	return report(waiting and keys == PackedStringArray([InputProfiles.key(KEY_Q)]) and stayed,
			"Q while Crucifix waits: waiting %s, Crucifix keys %s, focus stays on the cell %s"
			% [waiting, keys, stayed])


func _e_and_q_from_a_slider_step_the_settings_tabs(main: Node) -> bool:
	await press_on(main.get_node_or_null(^"%MainMenu"), ^"%OptionsButton", KEY_ENTER)
	var options: Node = main_menu_node(main, ^"%OptionsMenu")
	var tabs: Container = options.get_node(^"%Tabs") as Container
	var slider: HSlider = null
	for node: Node in options.find_children("*", "HSlider", true, false):
		if (node as HSlider).is_visible_in_tree():
			slider = node as HSlider
			break
	if slider == null:
		await tap(KEY_ESCAPE)
		return report(false, "settings: no slider shows on the first tab")
	slider.grab_focus()
	await process_frame
	var value_before: float = slider.value
	await tap(KEY_E)
	var after_e: String = _focused()
	await tap(KEY_Q)
	slider.grab_focus()
	await process_frame
	var on_slider_again: bool = has_focus(slider)
	await tap(KEY_Q)
	var after_q: String = _focused()
	await tap(KEY_ESCAPE)
	var expected: Array[String] = [String(tabs.get_child(1).name),
			String(tabs.get_child(tabs.get_child_count() - 1).name)]
	return report(after_e == expected[0] and on_slider_again and after_q == expected[1]
			and is_equal_approx(slider.value, value_before),
			"settings, from the %s slider: E goes to %s, Q goes to %s, and the slider keeps %.2f (expected %s, %.2f)"
			% [slider.name, after_e, after_q, slider.value, expected, value_before])


func _the_tab_keys_follow_the_key_position_not_its_letter(main: Node) -> bool:
	await press_on(main.get_node_or_null(^"%MainMenu"), ^"%CreditsButton", KEY_ENTER)
	var screen: Node = main_menu_node(main, ^"%CreditsScreen")
	var start: int = _credits_tab(screen)
	await _tap_on_a_layout(KEY_Q, KEY_A)
	var after_q_place: int = _credits_tab(screen)
	await _tap_on_a_layout(KEY_A, KEY_Q)
	var after_q_letter: int = _credits_tab(screen)
	await tap(KEY_ESCAPE)
	var last: int = CREDITS_TABS.size() - 1
	return report(start == 0 and after_q_place == last and after_q_letter == last,
			("credits, AZERTY: the key in Q's place, labelled A, goes from tab %d to %d (expected 0 to %d); "
			+ "the key labelled Q, in A's place, leaves it on %d (expected %d)")
			% [start, after_q_place, last, after_q_letter, last])


func _q_after_alt_tab_with_q_held_steps_again(main: Node) -> bool:
	await press_on(main.get_node_or_null(^"%MainMenu"), ^"%CreditsButton", KEY_ENTER)
	var screen: Node = main_menu_node(main, ^"%CreditsScreen")
	await press_key(KEY_Q, true)
	var held: int = _credits_tab(screen)
	root.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	Input.action_release(PREVIOUS_TAB_ACTION)
	await process_frame
	root.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	await process_frame
	await press_key(KEY_Q, true)
	var after: int = _credits_tab(screen)
	await press_key(KEY_Q, false)
	await tap(KEY_ESCAPE)
	var last: int = CREDITS_TABS.size() - 1
	return report(held == last and after == last - 1,
			("credits, Q held, let go while the window has no focus (Alt+Tab), then Q again: tab %d, then %d "
			+ "(expected %d, then %d)") % [held, after, last, last - 1])


func _tap_on_a_layout(place: Key, label: Key) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.physical_keycode = place
		event.keycode = label
		event.pressed = pressed
		Input.parse_input_event(event)
		for _frame: int in TAP_FRAMES:
			await process_frame


func _focused() -> String:
	var owner: Control = root.gui_get_focus_owner()
	return String(owner.name) if owner != null else "none"


func _credits_tab(screen: Node) -> int:
	for index: int in CREDITS_TABS.size():
		if (screen.get_node(CREDITS_TABS[index]) as Button).theme_type_variation == SELECTED_TAB:
			return index
	return -1
