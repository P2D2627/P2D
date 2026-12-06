# Checks the controls screen, through the main scene.
extends "res://tests/support/menu_test.gd"

## Physics frames the level is watched for.
const WATCH_FRAMES: int = 30
## Repeats the keyboard sends while a modifier is held long, in the case that holds Shift.
const KEY_REPEATS: int = 3


func _initialize() -> void:
	var results: Array[bool] = []
	results.append(await _the_controls_tab_shows_the_controls_and_esc_closes_the_options())
	results.append(await _each_action_shows_two_keys_and_two_controller_parts())
	results.append(await _every_default_key_and_every_controller_part_fits_its_cell_uncut())
	results.append(await _a_cell_on_a_fixed_profile_starts_custom_as_a_copy_of_it())
	results.append(await _a_cell_on_a_fixed_profile_asks_before_it_replaces_an_own_custom())
	results.append(await _in_custom_a_key_or_mouse_button_remaps_an_action())
	results.append(await _while_waiting_r_remaps_and_asks_nothing())
	results.append(await _a_key_another_action_had_swaps_over_on_the_screen())
	results.append(await _reset_brings_the_custom_profile_back_to_the_default())
	results.append(await _while_waiting_a_reserved_key_is_refused_and_b_stops())
	results.append(await _a_refused_key_is_named_and_the_wait_goes_on())
	results.append(await _a_second_refused_key_takes_the_first_one_s_place())
	results.append(await _a_key_with_no_name_is_refused_as_that_key())
	results.append(await _a_key_cell_refuses_the_controller_a_push_at_a_time())
	results.append(await _the_controller_column_takes_a_button_and_b_is_one())
	results.append(await _a_push_of_a_stick_or_trigger_binds_and_swaps_in_the_controller_column())
	results.append(await _start_and_esc_stop_the_controller_wait_and_guide_keys_and_mouse_are_refused())
	results.append(await _what_another_action_has_alone_is_refused_for_an_empty_cell())
	results.append(await _what_the_row_already_has_is_refused_for_its_empty_cell())
	results.append(await _the_description_says_what_to_press_while_a_cell_waits())
	results.append(await _a_stick_let_go_between_two_waits_is_refused_again_in_the_next())
	results.append(await _an_axis_is_refused_once_a_push_noise_direction_and_gamepad_included())
	results.append(await _alt_tab_while_waiting_remaps_nothing_and_the_wait_goes_on())
	results.append(await _a_modifier_remaps_as_it_is_let_go_with_nothing_pressed_meanwhile())
	results.append(await _each_modifier_alone_remaps_as_it_is_let_go())
	results.append(await _the_windows_key_is_refused_as_it_goes_down())
	results.append(await _esc_while_waiting_changes_nothing_and_stays())
	results.append(await _esc_after_a_refused_key_stops_the_wait_and_the_next_starts_afresh())
	results.append(await _in_the_pause_esc_while_waiting_keeps_the_game_paused())
	results.append(await _with_arrows_and_qweasd_q_raises_the_crucifix_and_ctrl_interacts())
	finish(results)


func _the_controls_tab_shows_the_controls_and_esc_closes_the_options() -> bool:
	var main: Node = await _new_main_with_default_controls()
	var options: Control = await _open_controls_in_the_main_menu(main) as Control
	var controls: Control = _controls(options)
	var shown: bool = controls != null and controls.is_visible_in_tree()
	# The options grid opens with the PLAYING heading; the crucifix's row comes next: its title, its switch and its value.
	var grid: Node = controls.get_node_or_null(^"%ControlOptions") if controls != null else null
	var crucifix_selected: bool = (grid != null and grid.get_child_count() > 4
			and has_focus(grid.get_child(4)))
	await tap(KEY_ESCAPE)
	var closed: bool = options != null and not options.is_visible_in_tree()
	var on_settings: bool = has_focus(main_menu_node(main, ^"%OptionsButton"))
	await remove_main(main)
	return report(shown and crucifix_selected and closed and on_settings,
			"Controls: shown %s, Crucifix selected %s; Esc closes the options %s, onto Settings %s"
			% [shown, crucifix_selected, closed, on_settings])


func _each_action_shows_two_keys_and_two_controller_parts() -> bool:
	var main: Node = await _new_main_with_default_controls()
	var controls: Control = _controls(await _open_controls_in_the_main_menu(main))
	var texts: Array[String] = []
	for action: StringName in [&"move_left", &"jump"]:
		for column: int in [InputProfiles.Column.KEYBOARD, InputProfiles.Column.PAD]:
			for slot: int in InputProfiles.SLOTS:
				var cell: Button = _cell(controls, action, column, slot)
				texts.append(cell.text if cell != null else "<none>")
	var titles: Array[String] = []
	for title_name: String in ["KeyboardTitle", "ControllerTitle"]:
		var title: Label = controls.get_node_or_null(NodePath("%%Bindings/%s" % title_name)) as Label
		titles.append(title.text if title != null else "<none>")
	await remove_main(main)
	var expected: Array[String] = ["A", "Left", "LS ←", "D-pad ←",
			"Space", ControlsMenu.EMPTY_TEXT, "A", ControlsMenu.EMPTY_TEXT]
	return report(texts == expected and titles == ["Keyboard", "Controller"],
			"Cells of Move left and Jump: %s (expected %s); column titles %s"
			% [texts, expected, titles])


func _every_default_key_and_every_controller_part_fits_its_cell_uncut() -> bool:
	var main: Node = await _new_main_with_default_controls()
	var controls: Control = _controls(await _open_controls_in_the_main_menu(main))
	var cell: Button = _cell(controls, &"jump", InputProfiles.Column.KEYBOARD, 0)
	var found: bool = cell != null
	var room: float = 0.0
	var cut: Array[String] = []
	var widths: Dictionary[String, int] = {}
	if found:
		var font: Font = cell.get_theme_font(&"font")
		var font_size: int = cell.get_theme_font_size(&"font_size")
		room = cell.size.x - cell.get_theme_stylebox(&"normal").get_minimum_size().x
		for name: String in _cell_names():
			var width: float = font.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
			widths[name] = ceili(width)
			if width > room:
				cut.append(name)
	await remove_main(main)
	var widest: int = widths.values().max() if not widths.is_empty() else 0
	return report(found and cut.is_empty(),
			"Names wider than a cell's %.0f px: %s; the widest is %d px, of %d names"
			% [room, cut, widest, widths.size()])


func _cell_names() -> Array[String]:
	var names: Array[String] = [ControlsMenu.PRESS_TEXT, ControlsMenu.EMPTY_TEXT]
	for profile: StringName in [InputProfiles.WASD, InputProfiles.ARROWS_AND_QWEASD]:
		var preset: Dictionary[StringName, PackedStringArray] = InputProfiles.preset(profile)
		for action: StringName in preset:
			for binding: String in InputProfiles.in_column(preset[action], InputProfiles.Column.KEYBOARD):
				names.append(InputProfiles.binding_title(binding))
	var parts: Array[String] = []
	parts.append_array(InputProfiles.PAD_BUTTONS.values())
	for ways: Array in InputProfiles.PAD_AXES.values():
		parts.append_array(ways)
	for family: int in PromptGlyph.FAMILY_PARTS:
		for part: String in parts:
			names.append(PromptGlyph.part_text(part, family as GameLastDevice.PadFamily))
	return names


func _a_cell_on_a_fixed_profile_starts_custom_as_a_copy_of_it() -> bool:
	var main: Node = await _new_main_with_default_controls()
	var controls: Control = _controls(await _open_controls_in_the_main_menu(main))
	var menu: ControlsMenu = controls as ControlsMenu
	var texts: Array[String] = [_binding_button(controls, &"jump").text,
			_binding_button(controls, &"crucifix").text]
	await _pick_profile(controls, InputProfiles.ARROWS_AND_QWEASD)
	var preset: Dictionary[StringName, PackedStringArray] = InputProfiles.preset(
			InputProfiles.ARROWS_AND_QWEASD)
	_binding_button(controls, &"crucifix").grab_focus()
	await tap(KEY_ENTER)
	var profile: StringName = settings.get_input_profile()
	var waiting: bool = menu.is_waiting_for_a_key()
	await tap(KEY_ESCAPE)
	var copied: bool = true
	for action: StringName in InputProfiles.ACTIONS:
		copied = copied and settings.get_bindings(action) == preset[action]
	await _back_to_default_controls()
	await remove_main(main)
	return report(texts == ["Space", "Shift"] and profile == InputProfiles.CUSTOM and waiting
			and copied,
			("WASD shows Jump and Crucifix as %s; Enter on a cell of Arrows and QWEASD: profile %s, "
			+ "waiting %s; after Esc, Custom is a copy of Arrows and QWEASD %s")
			% [texts, profile, waiting, copied])


func _a_cell_on_a_fixed_profile_asks_before_it_replaces_an_own_custom() -> bool:
	var main: Node = await _new_main_with_default_controls()
	var options: Node = await _open_controls_in_the_main_menu(main)
	var controls: Control = _controls(options)
	var menu: ControlsMenu = controls as ControlsMenu
	await _pick_profile(controls, InputProfiles.CUSTOM)
	await _remap(controls, &"jump", KEY_J)
	await _pick_profile(controls, InputProfiles.DEFAULT_PROFILE)
	var crucifix: Button = _binding_button(controls, &"crucifix")
	crucifix.grab_focus()
	await tap(KEY_ENTER)
	var dialog: ConfirmationDialog = options.get_node_or_null(^"%ReplaceCustomDialog") as ConfirmationDialog
	var asked: bool = dialog != null and dialog.visible
	var while_asked: Array = [settings.get_input_profile(), menu.is_waiting_for_a_key()]
	if asked:
		await tap_joypad(JOY_BUTTON_B)
	var after_cancel: Array = [settings.get_input_profile(), menu.is_waiting_for_a_key(),
			has_focus(crucifix)]
	await _pick_profile(controls, InputProfiles.CUSTOM)
	var own_kept: bool = _keys(&"jump") == PackedStringArray([InputProfiles.key(KEY_J)])
	await _pick_profile(controls, InputProfiles.DEFAULT_PROFILE)
	crucifix.grab_focus()
	await tap(KEY_ENTER)
	var asked_again: bool = dialog != null and dialog.visible
	if asked_again:
		dialog.get_ok_button().grab_focus()
		await tap(KEY_ENTER)
	var after_ok: Array = [settings.get_input_profile(), menu.is_waiting_for_a_key(),
			has_focus(crucifix), crucifix.text, _keys(&"jump")]
	await tap(KEY_K)
	var crucifix_keys: PackedStringArray = _keys(&"crucifix")
	await _back_to_default_controls()
	await remove_main(main)
	var unchanged: Array = [InputProfiles.DEFAULT_PROFILE, false]
	return report(asked and while_asked == unchanged and after_cancel == unchanged + [true]
			and own_kept and asked_again
			and after_ok == [InputProfiles.CUSTOM, true, true, ControlsMenu.PRESS_TEXT,
				PackedStringArray([InputProfiles.key(KEY_SPACE)])]
			and crucifix_keys == PackedStringArray([InputProfiles.key(KEY_K)]),
			("Own Custom, then a cell on WASD: asked %s, profile and waiting %s; B gives %s and "
			+ "the cell's focus, the Custom kept %s; asked again %s, Enter on REPLACE gives profile, "
			+ "waiting, focus, the cell's text and Jump's keys %s; then K gives Crucifix %s")
			% [asked, while_asked, after_cancel, own_kept, asked_again, after_ok, crucifix_keys])


## Custom is picked from the list with the arrows and Enter.
func _in_custom_a_key_or_mouse_button_remaps_an_action() -> bool:
	var main: Node = await _new_main_with_default_controls()
	var controls: Control = _controls(await _open_controls_in_the_main_menu(main))
	await _pick_profile(controls, InputProfiles.CUSTOM)
	var custom: bool = settings.get_input_profile() == InputProfiles.CUSTOM
	var jump: Button = _binding_button(controls, &"jump")
	var enabled: bool = not jump.disabled
	jump.grab_focus()
	await tap(KEY_ENTER)
	var waiting: bool = (controls as ControlsMenu).is_waiting_for_a_key()
	await tap(KEY_J)
	var jump_text: String = jump.text
	var crucifix: Button = _binding_button(controls, &"crucifix")
	crucifix.grab_focus()
	await tap(KEY_ENTER)
	await click(MOUSE_BUTTON_RIGHT)
	var crucifix_text: String = crucifix.text
	var bindings: Array = [_keys(&"jump"), _keys(&"crucifix")]
	var still_open: bool = controls.is_visible_in_tree()
	await _back_to_default_controls()
	await remove_main(main)
	var expected: Array = [PackedStringArray([InputProfiles.key(KEY_J)]),
			PackedStringArray([InputProfiles.mouse(MOUSE_BUTTON_RIGHT)])]
	return report(custom and enabled and waiting and jump_text == "J"
			and crucifix_text == "Right mouse button" and bindings == expected and still_open,
			"Custom: picked %s, buttons enabled %s, Enter waits %s; Jump shows '%s', Crucifix shows '%s', Settings %s, screen open %s"
			% [custom, enabled, waiting, jump_text, crucifix_text, bindings, still_open])


## R asks the options screen to reset the tab, but while an action waits for a key R is that key.
func _while_waiting_r_remaps_and_asks_nothing() -> bool:
	var main: Node = await _new_main_with_default_controls()
	var options: Node = await _open_controls_in_the_main_menu(main)
	var controls: Control = _controls(options)
	await _pick_profile(controls, InputProfiles.CUSTOM)
	var jump: Button = _binding_button(controls, &"jump")
	jump.grab_focus()
	await tap(KEY_ENTER)
	await tap(KEY_R)
	var jump_text: String = jump.text
	var dialog: Window = options.get_node_or_null(^"%ResetDialog") as Window
	var asked: bool = dialog == null or dialog.visible
	await _back_to_default_controls()
	await remove_main(main)
	return report(jump_text == "R" and not asked,
			"R while waiting: Jump shows '%s', the reset's question asked %s" % [jump_text, asked])


## In Custom, Jump goes to E, Interact's key: the screen then shows E on Jump and Space.
func _a_key_another_action_had_swaps_over_on_the_screen() -> bool:
	var main: Node = await _new_main_with_default_controls()
	var controls: Control = _controls(await _open_controls_in_the_main_menu(main))
	await _pick_profile(controls, InputProfiles.CUSTOM)
	await _remap(controls, &"jump", KEY_E)
	var texts: Array[String] = [_binding_button(controls, &"jump").text,
			_binding_button(controls, &"interact").text]
	await _back_to_default_controls()
	await remove_main(main)
	return report(texts == ["E", "Space"],
			"A swap on the screen: Jump and Interact show %s" % [texts])


## In Custom, Jump goes to J; the screen's Reset under the page.
func _reset_brings_the_custom_profile_back_to_the_default() -> bool:
	var main: Node = await _new_main_with_default_controls()
	var options: Control = await _open_controls_in_the_main_menu(main)
	var controls: Control = _controls(options)
	await _pick_profile(controls, InputProfiles.CUSTOM)
	await _remap(controls, &"jump", KEY_J)
	var remapped: bool = _binding_button(controls, &"jump").text == "J"
	var own_reset: bool = controls.get_node_or_null(^"%ControlsResetButton") != null
	await press_on(options, ^"%ResetButton", KEY_ENTER)
	var dialog: ConfirmationDialog = options.get_node_or_null(^"%ResetDialog") as ConfirmationDialog
	var asked: bool = dialog != null and dialog.visible
	if asked:
		dialog.get_ok_button().pressed.emit()
		await process_frame
	var text: String = _binding_button(controls, &"jump").text
	var in_settings: bool = _keys(&"jump") == PackedStringArray([InputProfiles.key(KEY_SPACE)])
	var profile: StringName = settings.get_input_profile()
	await _back_to_default_controls()
	await remove_main(main)
	return report(remapped and not own_reset and asked and text == "Space" and in_settings
			and profile == InputProfiles.DEFAULT_PROFILE,
			("Reset: Jump remapped to J first %s; the tab's own Reset gone %s; asked %s; after "
			+ "Reset it shows '%s', Space in Settings %s, profile %s")
			% [remapped, not own_reset, asked, text, in_settings, profile])


## While Jump waits for a key, F3, reserved for the debug overlay, is refused.
func _a_refused_key_is_named_and_the_wait_goes_on() -> bool:
	var main: Node = await _new_main_with_default_controls()
	var controls: Control = _controls(await _open_controls_in_the_main_menu(main))
	await _pick_profile(controls, InputProfiles.CUSTOM)
	var menu: ControlsMenu = controls as ControlsMenu
	var button: Button = _binding_button(controls, &"jump")
	button.grab_focus()
	await tap(KEY_ENTER)
	await tap(KEY_F3)
	var names_f3: bool = menu.status_text() == ControlsMenu.REFUSED_TEXT % "F3"
	var still_waiting: bool = menu.is_waiting_for_a_key() and button.text == ControlsMenu.PRESS_TEXT
	await tap(KEY_K)
	var remapped: bool = _keys(&"jump").has(InputProfiles.key(KEY_K))
	var shows_keys: bool = not menu.is_waiting_for_a_key() and button.text == "K"
	var text: String = button.text
	await _back_to_default_controls()
	await remove_main(main)
	return report(names_f3 and still_waiting and remapped and shows_keys,
			("F3 while Jump waits: the screen names F3 as refused %s, still waiting %s; then K: "
			+ "remapped %s, the cell shows it %s (%s)")
			% [names_f3, still_waiting, remapped, shows_keys, text])


## While Jump waits, F3 and then F4, both reserved, are refused: the screen names F4, the last one.
func _a_second_refused_key_takes_the_first_one_s_place() -> bool:
	var main: Node = await _new_main_with_default_controls()
	var controls: Control = _controls(await _open_controls_in_the_main_menu(main))
	await _pick_profile(controls, InputProfiles.CUSTOM)
	var button: Button = _binding_button(controls, &"jump")
	button.grab_focus()
	await tap(KEY_ENTER)
	await tap(KEY_F3)
	await tap(KEY_F4)
	var text: String = (controls as ControlsMenu).status_text()
	var still_waiting: bool = (controls as ControlsMenu).is_waiting_for_a_key()
	var unchanged: bool = _keys(&"jump") == PackedStringArray([InputProfiles.key(KEY_SPACE)])
	await _back_to_default_controls()
	await remove_main(main)
	return report(text == ControlsMenu.REFUSED_TEXT % "F4" and still_waiting and unchanged,
			"F3, then F4, while Jump waits: the screen says '%s', still waiting %s, Jump unchanged %s"
			% [text, still_waiting, unchanged])


## While Jump waits, a key that arrives with no code, so with no name, is refused as "That key".
func _a_key_with_no_name_is_refused_as_that_key() -> bool:
	var main: Node = await _new_main_with_default_controls()
	var controls: Control = _controls(await _open_controls_in_the_main_menu(main))
	await _pick_profile(controls, InputProfiles.CUSTOM)
	var button: Button = _binding_button(controls, &"jump")
	button.grab_focus()
	await tap(KEY_ENTER)
	await tap(KEY_NONE)
	var text: String = (controls as ControlsMenu).status_text()
	var still_waiting: bool = (controls as ControlsMenu).is_waiting_for_a_key()
	var unchanged: bool = _keys(&"jump") == PackedStringArray([InputProfiles.key(KEY_SPACE)])
	await _back_to_default_controls()
	await remove_main(main)
	return report(text == ControlsMenu.REFUSED_TEXT % ControlsMenu.UNNAMED_KEY and still_waiting
			and unchanged,
			"A key with no name while Jump waits: the screen says '%s', still waiting %s, Jump unchanged %s"
			% [text, still_waiting, unchanged])


## On the gamepad, A on Jump's first key starts the wait.
func _a_key_cell_refuses_the_controller_a_push_at_a_time() -> bool:
	var main: Node = await _new_main_with_default_controls()
	var controls: Control = _controls(await _open_controls_in_the_main_menu(main))
	await _pick_profile(controls, InputProfiles.CUSTOM)
	var menu: ControlsMenu = controls as ControlsMenu
	var button: Button = _binding_button(controls, &"jump")
	var refusals: Array[int] = []
	menu.input_refused.connect(func() -> void: refusals.append(1))
	button.grab_focus()
	await tap_joypad(JOY_BUTTON_A)
	var started: String = menu.status_text()
	var counts: Array[int] = []
	await push_axis(JOY_AXIS_LEFT_Y)
	counts.append(refusals.size())
	await push_axis(JOY_AXIS_TRIGGER_RIGHT)
	counts.append(refusals.size())
	await tap_joypad(JOY_BUTTON_A)
	counts.append(refusals.size())
	var refused: String = menu.status_text()
	var width: float = button.get_combined_minimum_size().x
	var still_waiting: bool = menu.is_waiting_for_a_key() and button.text == ControlsMenu.PRESS_TEXT
	var unchanged: bool = (_keys(&"jump") == PackedStringArray([InputProfiles.key(KEY_SPACE)])
			and _pads(&"jump") == PackedStringArray([InputProfiles.pad("a")]))
	var still_open: bool = controls.is_visible_in_tree()
	await tap_joypad(JOY_BUTTON_B)
	await _back_to_default_controls()
	await remove_main(main)
	return report(started == ControlsMenu.WAITING_KEY_TEXT and counts == [1, 2, 3]
			and refused == ControlsMenu.PAD_IN_KEYS_TEXT
			and width <= ControlsMenu.CELL_WIDTH and still_waiting and unchanged and still_open,
			("The gamepad while Jump's key waits: A starts it with '%s'; refusals after the stick, "
			+ "the right trigger and A %s ([1, 2, 3]); the screen says '%s'; the cell %.0f px wide "
			+ "(at most %.0f), still waiting %s, Jump unchanged %s, screen open %s") % [started,
			counts, refused, width, ControlsMenu.CELL_WIDTH, still_waiting, unchanged, still_open])


func _the_controller_column_takes_a_button_and_b_is_one() -> bool:
	var main: Node = await _new_main_with_default_controls()
	var controls: Control = _controls(await _open_controls_in_the_main_menu(main))
	await _pick_profile(controls, InputProfiles.CUSTOM)
	var menu: ControlsMenu = controls as ControlsMenu
	var cell: Button = _cell(controls, &"jump", InputProfiles.Column.PAD, 0)
	cell.grab_focus()
	await tap_joypad(JOY_BUTTON_A)
	var status: String = menu.status_text()
	var shown: String = cell.text
	await tap_joypad(JOY_BUTTON_B)
	var waiting: bool = menu.is_waiting_for_a_key()
	var pads: PackedStringArray = _pads(&"jump")
	var keys: PackedStringArray = _keys(&"jump")
	var text: String = cell.text
	var still_open: bool = controls.is_visible_in_tree()
	await _back_to_default_controls()
	await remove_main(main)
	return report(status == ControlsMenu.WAITING_PAD_TEXT and shown == ControlsMenu.PRESS_TEXT
			and not waiting and pads == PackedStringArray([InputProfiles.pad("b")])
			and keys == PackedStringArray([InputProfiles.key(KEY_SPACE)]) and text == "B" and still_open,
			("A on Jump's first button: the screen says '%s', the cell '%s'; B: still waiting %s, Jump's "
			+ "buttons %s, keys %s, the cell shows '%s', screen open %s")
			% [status, shown, waiting, pads, keys, text, still_open])


func _a_push_of_a_stick_or_trigger_binds_and_swaps_in_the_controller_column() -> bool:
	var main: Node = await _new_main_with_default_controls()
	var controls: Control = _controls(await _open_controls_in_the_main_menu(main))
	await _pick_profile(controls, InputProfiles.CUSTOM)
	_cell(controls, &"interact", InputProfiles.Column.PAD, 1).grab_focus()
	await tap(KEY_ENTER)
	await move_axis(JOY_AXIS_RIGHT_Y, -1.0)
	await move_axis(JOY_AXIS_RIGHT_Y, 0.0)
	var added: PackedStringArray = _pads(&"interact")
	var second_text: String = _cell(controls, &"interact", InputProfiles.Column.PAD, 1).text
	_cell(controls, &"interact", InputProfiles.Column.PAD, 0).grab_focus()
	await tap(KEY_ENTER)
	await move_axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	await move_axis(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	var swapped: Array[PackedStringArray] = [_pads(&"interact"), _pads(&"crucifix")]
	var waiting: bool = (controls as ControlsMenu).is_waiting_for_a_key()
	await _back_to_default_controls()
	await remove_main(main)
	var expected_added: PackedStringArray = [InputProfiles.pad("x"), InputProfiles.pad("rs_up")]
	var expected_swapped: Array[PackedStringArray] = [
			PackedStringArray([InputProfiles.pad("rt"), InputProfiles.pad("rs_up")]),
			PackedStringArray([InputProfiles.pad("x")])]
	return report(added == expected_added and second_text == "RS ↑" and swapped == expected_swapped
			and not waiting,
			("The right stick up on Interact's empty second button: %s, shown '%s'; RT on its first, "
			+ "Crucifix's: Interact and Crucifix %s (expected %s), still waiting %s")
			% [added, second_text, swapped, expected_swapped, waiting])


func _start_and_esc_stop_the_controller_wait_and_guide_keys_and_mouse_are_refused() -> bool:
	var main: Node = await _new_main_with_default_controls()
	var controls: Control = _controls(await _open_controls_in_the_main_menu(main))
	await _pick_profile(controls, InputProfiles.CUSTOM)
	var menu: ControlsMenu = controls as ControlsMenu
	var cell: Button = _cell(controls, &"jump", InputProfiles.Column.PAD, 0)
	var outcomes: Array[String] = []
	cell.grab_focus()
	await tap(KEY_ENTER)
	await tap_joypad(JOY_BUTTON_GUIDE)
	outcomes.append("%s, %s" % [menu.is_waiting_for_a_key(), menu.status_text()])
	await tap(KEY_K)
	outcomes.append("%s, %s" % [menu.is_waiting_for_a_key(), menu.status_text()])
	await tap(KEY_ESCAPE)
	outcomes.append(str(menu.is_waiting_for_a_key()))
	cell.grab_focus()
	await tap(KEY_ENTER)
	await click(MOUSE_BUTTON_LEFT, cell.get_global_rect().get_center())
	outcomes.append("%s, %s" % [menu.is_waiting_for_a_key(), menu.status_text()])
	await tap_joypad(JOY_BUTTON_START)
	outcomes.append(str(menu.is_waiting_for_a_key()))
	var unchanged: bool = (_pads(&"jump") == PackedStringArray([InputProfiles.pad("a")])
			and _keys(&"jump") == PackedStringArray([InputProfiles.key(KEY_SPACE)]))
	var still_open: bool = controls.is_visible_in_tree()
	await _back_to_default_controls()
	await remove_main(main)
	var expected: Array[String] = ["true, %s" % (ControlsMenu.PAD_REFUSED_TEXT % "Guide"),
			"true, %s" % ControlsMenu.KEYS_IN_PAD_TEXT, "false",
			"true, %s" % ControlsMenu.KEYS_IN_PAD_TEXT, "false"]
	return report(outcomes == expected and unchanged and still_open,
			("Jump's first button waits (waiting, the screen): Guide, K, Esc, then in a new wait a "
			+ "click and Start: %s (expected %s); Jump unchanged %s, screen open %s")
			% [outcomes, expected, unchanged, still_open])


func _what_another_action_has_alone_is_refused_for_an_empty_cell() -> bool:
	var main: Node = await _new_main_with_default_controls()
	var controls: Control = _controls(await _open_controls_in_the_main_menu(main))
	await _pick_profile(controls, InputProfiles.CUSTOM)
	var menu: ControlsMenu = controls as ControlsMenu
	var interact: String = InputProfiles.ACTIONS[&"interact"]
	var outcomes: Array[String] = []
	for column: int in [InputProfiles.Column.PAD, InputProfiles.Column.KEYBOARD]:
		_cell(controls, &"jump", column, 1).grab_focus()
		await tap(KEY_ENTER)
		if column == InputProfiles.Column.PAD:
			await tap_joypad(JOY_BUTTON_X)
		else:
			await tap(KEY_E)
		outcomes.append("%s, %s" % [menu.is_waiting_for_a_key(), menu.status_text()])
		await tap(KEY_ESCAPE)
	var unchanged: bool = (settings.get_bindings(&"jump") == PackedStringArray(
			[InputProfiles.key(KEY_SPACE), InputProfiles.pad("a")])
			and settings.get_bindings(&"interact") == PackedStringArray(
			[InputProfiles.key(KEY_E), InputProfiles.pad("x")]))
	await _back_to_default_controls()
	await remove_main(main)
	var expected: Array[String] = ["true, %s" % (ControlsMenu.ONLY_ONE_TEXT % ["X", interact]),
			"true, %s" % (ControlsMenu.ONLY_ONE_TEXT % ["E", interact])]
	return report(outcomes == expected and unchanged,
			("X, then E, on Jump's empty second cells, Interact's only ones (waiting, the screen): %s "
			+ "(expected %s); Jump and Interact unchanged %s") % [outcomes, expected, unchanged])


func _what_the_row_already_has_is_refused_for_its_empty_cell() -> bool:
	var main: Node = await _new_main_with_default_controls()
	var controls: Control = _controls(await _open_controls_in_the_main_menu(main))
	await _pick_profile(controls, InputProfiles.CUSTOM)
	var menu: ControlsMenu = controls as ControlsMenu
	var jump: String = InputProfiles.ACTIONS[&"jump"]
	var rebound: Array[StringName] = []
	menu.rebound.connect(func(action: StringName) -> void: rebound.append(action))
	var outcomes: Array[String] = []
	for column: int in [InputProfiles.Column.PAD, InputProfiles.Column.KEYBOARD]:
		_cell(controls, &"jump", column, 1).grab_focus()
		await tap(KEY_ENTER)
		if column == InputProfiles.Column.PAD:
			await tap_joypad(JOY_BUTTON_A)
		else:
			await tap(KEY_SPACE)
		outcomes.append("%s, %s" % [menu.is_waiting_for_a_key(), menu.status_text()])
		await tap(KEY_ESCAPE)
	var unchanged: bool = settings.get_bindings(&"jump") == PackedStringArray(
			[InputProfiles.key(KEY_SPACE), InputProfiles.pad("a")])
	await _back_to_default_controls()
	await remove_main(main)
	var expected: Array[String] = ["true, %s" % (ControlsMenu.ALREADY_TEXT % ["A", jump]),
			"true, %s" % (ControlsMenu.ALREADY_TEXT % ["Space", jump])]
	return report(outcomes == expected and unchanged and rebound.is_empty(),
			("A, then Space, on Jump's empty second cells, which Jump has already (waiting, the "
			+ "screen): %s (expected %s); Jump unchanged %s; rebound %s")
			% [outcomes, expected, unchanged, rebound])


func _the_description_says_what_to_press_while_a_cell_waits() -> bool:
	var main: Node = await _new_main_with_default_controls()
	var options: Node = await _open_controls_in_the_main_menu(main)
	var controls: Control = _controls(options)
	var description: Label = options.get_node_or_null(^"%Description") as Label
	var cell: Button = _cell(controls, &"jump", InputProfiles.Column.PAD, 0)
	cell.grab_focus()
	await process_frame
	var texts: Array[String] = [description.text]
	await tap(KEY_ENTER)
	texts.append(description.text)
	await tap(KEY_K)
	texts.append(description.text)
	await tap(KEY_ESCAPE)
	texts.append(description.text)
	await _back_to_default_controls()
	await remove_main(main)
	var expected: Array[String] = [ControlsMenu.CELL_DESCRIPTIONS[1], ControlsMenu.WAITING_PAD_TEXT,
			ControlsMenu.KEYS_IN_PAD_TEXT, ControlsMenu.CELL_DESCRIPTIONS[1]]
	return report(texts == expected,
			"The description on Jump's first button, waiting, after K, after Esc: %s (expected %s)"
			% [texts, expected])


## The stick, pushed while Jump waits, is refused; B stops the wait with the stick held.
func _a_stick_let_go_between_two_waits_is_refused_again_in_the_next() -> bool:
	var main: Node = await _new_main_with_default_controls()
	var controls: Control = _controls(await _open_controls_in_the_main_menu(main))
	await _pick_profile(controls, InputProfiles.CUSTOM)
	var menu: ControlsMenu = controls as ControlsMenu
	var refusals: Array[int] = []
	menu.input_refused.connect(func() -> void: refusals.append(1))
	_binding_button(controls, &"jump").grab_focus()
	await tap_joypad(JOY_BUTTON_A)
	await move_axis(JOY_AXIS_LEFT_Y, 1.0)
	await tap_joypad(JOY_BUTTON_B)
	await move_axis(JOY_AXIS_LEFT_Y, 0.0)
	var in_the_first: int = refusals.size()
	await tap_joypad(JOY_BUTTON_A)
	var waiting_again: bool = menu.is_waiting_for_a_key()
	await move_axis(JOY_AXIS_LEFT_Y, 1.0)
	await move_axis(JOY_AXIS_LEFT_Y, 0.0)
	var in_the_second: int = refusals.size() - in_the_first
	await tap_joypad(JOY_BUTTON_B)
	await _back_to_default_controls()
	await remove_main(main)
	return report(in_the_first == 1 and waiting_again and in_the_second == 1,
			("The stick held as B stops the wait, let go after: refusals in the first wait %d, waiting "
			+ "again %s, refusals of a flick in the second %d") % [in_the_first, waiting_again,
			in_the_second])


## While Jump waits, the stick is refused once a push.
func _an_axis_is_refused_once_a_push_noise_direction_and_gamepad_included() -> bool:
	var main: Node = await _new_main_with_default_controls()
	var controls: Control = _controls(await _open_controls_in_the_main_menu(main))
	await _pick_profile(controls, InputProfiles.CUSTOM)
	var menu: ControlsMenu = controls as ControlsMenu
	var refusals: Array[int] = []
	menu.input_refused.connect(func() -> void: refusals.append(1))
	_binding_button(controls, &"jump").grab_focus()
	await tap(KEY_ENTER)
	var counts: Array[int] = []
	for value: float in [0.49, 0.51, 0.49, 0.51, 1.0, 0.0]:
		await move_axis(JOY_AXIS_LEFT_Y, value)
	counts.append(refusals.size())
	for value: float in [-0.6, -1.0, 0.0]:
		await move_axis(JOY_AXIS_LEFT_Y, value)
	counts.append(refusals.size())
	await move_axis(JOY_AXIS_LEFT_Y, 1.0, 0)
	await move_axis(JOY_AXIS_LEFT_Y, 1.0, 1)
	counts.append(refusals.size())
	await move_axis(JOY_AXIS_LEFT_Y, 0.0, 0)
	await move_axis(JOY_AXIS_LEFT_Y, 0.0, 1)
	await tap(KEY_ESCAPE)
	await _back_to_default_controls()
	await remove_main(main)
	return report(counts == [1, 2, 4],
			("Refusals while Jump waits, after a noisy push about the half, a push the other way and "
			+ "the same axis on two gamepads: %s ([1, 2, 4])") % [counts])


## While Jump waits, Alt+Tab to another window: Alt goes down and the game loses the focus.
func _alt_tab_while_waiting_remaps_nothing_and_the_wait_goes_on() -> bool:
	var main: Node = await _new_main_with_default_controls()
	var controls: Control = _controls(await _open_controls_in_the_main_menu(main))
	await _pick_profile(controls, InputProfiles.CUSTOM)
	var jump: Button = _binding_button(controls, &"jump")
	var outcomes: Array[String] = []
	for alt_first: bool in [true, false]:
		jump.grab_focus()
		await tap(KEY_ENTER)
		if alt_first:
			await press_key(KEY_ALT, true)
		root.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
		await process_frame
		if not alt_first:
			await press_key(KEY_ALT, true)
		root.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
		await press_key(KEY_ALT, false)
		var waiting: bool = (controls as ControlsMenu).is_waiting_for_a_key()
		outcomes.append("%s, %s, %s" % [waiting, ", ".join(_keys(&"jump")), jump.text])
		if waiting:
			await tap(KEY_ESCAPE)
		settings.reset_custom_bindings()
	await _back_to_default_controls()
	await remove_main(main)
	var expected: String = "true, %s, %s" % [InputProfiles.key(KEY_SPACE), ControlsMenu.PRESS_TEXT]
	return report(outcomes == [expected, expected],
			"Alt+Tab while Jump waits (waiting, Jump, button): Alt first %s; focus lost first %s"
			% [outcomes[0], outcomes[1]])


## While Jump waits, a modifier binds as it is let go, with nothing pressed meanwhile.
func _a_modifier_remaps_as_it_is_let_go_with_nothing_pressed_meanwhile() -> bool:
	var main: Node = await _new_main_with_default_controls()
	var controls: Control = _controls(await _open_controls_in_the_main_menu(main))
	await _pick_profile(controls, InputProfiles.CUSTOM)
	var menu: ControlsMenu = controls as ControlsMenu
	var jump: Button = _binding_button(controls, &"jump")
	var meanwhile: Dictionary[String, Callable] = {
		"alone": func() -> void: await process_frame,
		"held long": func() -> void: await _repeat(KEY_SHIFT, KEY_REPEATS),
		"with K": func() -> void: await tap(KEY_K),
		"with F3": func() -> void: await tap(KEY_F3),
		"with the stick": func() -> void: await push_axis(),
	}
	var outcomes: Dictionary[String, String] = {}
	for what: String in meanwhile:
		jump.grab_focus()
		await tap(KEY_ENTER)
		await press_key(KEY_SHIFT, true)
		var held: String = "%s, %s" % [menu.is_waiting_for_a_key(), menu.status_text()]
		await meanwhile[what].call()
		await press_key(KEY_SHIFT, false)
		outcomes[what] = "%s; %s, %s" % [held, menu.is_waiting_for_a_key(),
				", ".join(_keys(&"jump"))]
		if menu.is_waiting_for_a_key():
			await tap(KEY_ESCAPE)
		settings.reset_custom_bindings()
	await _back_to_default_controls()
	await remove_main(main)
	var held: String = "true, %s" % (ControlsMenu.HELD_TEXT % "Shift")
	var expected: Dictionary[String, String] = {
		"alone": "%s; false, %s" % [held, InputProfiles.key(KEY_SHIFT)],
		"held long": "%s; false, %s" % [held, InputProfiles.key(KEY_SHIFT)],
		"with K": "%s; false, %s" % [held, InputProfiles.key(KEY_K)],
		"with F3": "%s; true, %s" % [held, InputProfiles.key(KEY_SPACE)],
		"with the stick": "%s; true, %s" % [held, InputProfiles.key(KEY_SPACE)],
	}
	return report(outcomes == expected,
			("Shift while Jump waits (waiting with it down, the screen; waiting after, Jump): %s "
			+ "(expected %s)") % [outcomes, expected])


## While Jump waits, each modifier alone, Ctrl and Alt (Shift has the case above).
func _each_modifier_alone_remaps_as_it_is_let_go() -> bool:
	var main: Node = await _new_main_with_default_controls()
	var controls: Control = _controls(await _open_controls_in_the_main_menu(main))
	await _pick_profile(controls, InputProfiles.CUSTOM)
	var jump: Button = _binding_button(controls, &"jump")
	var bound: Array[String] = []
	var expected: Array[String] = []
	for modifier: Key in [KEY_CTRL, KEY_ALT]:
		jump.grab_focus()
		await tap(KEY_ENTER)
		await tap(modifier)
		bound.append(", ".join(_keys(&"jump")))
		expected.append(InputProfiles.key(modifier))
		if (controls as ControlsMenu).is_waiting_for_a_key():
			await tap(KEY_ESCAPE)
		settings.reset_custom_bindings()
	await _back_to_default_controls()
	await remove_main(main)
	return report(bound == expected,
			"Ctrl and Alt alone, each let go while Jump waits: Jump %s (expected %s)"
			% [bound, expected])


## While Jump waits, the Windows key (Meta), reserved as letting it go opens the Start menu.
func _the_windows_key_is_refused_as_it_goes_down() -> bool:
	var main: Node = await _new_main_with_default_controls()
	var controls: Control = _controls(await _open_controls_in_the_main_menu(main))
	await _pick_profile(controls, InputProfiles.CUSTOM)
	var jump: Button = _binding_button(controls, &"jump")
	jump.grab_focus()
	await tap(KEY_ENTER)
	await press_key(KEY_META, true)
	var down: String = (controls as ControlsMenu).status_text()
	await press_key(KEY_META, false)
	var still_waiting: bool = (controls as ControlsMenu).is_waiting_for_a_key()
	var bindings: PackedStringArray = _keys(&"jump")
	await tap(KEY_ESCAPE)
	await _back_to_default_controls()
	await remove_main(main)
	return report(down == ControlsMenu.REFUSED_TEXT % OS.get_keycode_string(KEY_META)
			and still_waiting and bindings == PackedStringArray([InputProfiles.key(KEY_SPACE)]),
			"The Windows key while Jump waits: down, the screen says '%s'; let go, still waiting %s, Jump %s"
			% [down, still_waiting, bindings])


## A key held down long, as the keyboard repeats it: times presses marked as echoes.
func _repeat(key: Key, times: int) -> void:
	for _time: int in times:
		var event: InputEventKey = InputEventKey.new()
		event.keycode = key
		event.physical_keycode = key
		event.pressed = true
		event.echo = true
		Input.parse_input_event(event)
		await process_frame


## While Jump waits for a key, F3 is refused.
func _while_waiting_a_reserved_key_is_refused_and_b_stops() -> bool:
	var main: Node = await _new_main_with_default_controls()
	var controls: Control = _controls(await _open_controls_in_the_main_menu(main))
	await _pick_profile(controls, InputProfiles.CUSTOM)
	var menu: ControlsMenu = controls as ControlsMenu
	_binding_button(controls, &"jump").grab_focus()
	await tap(KEY_ENTER)
	await tap(KEY_F3)
	var waiting_after_f3: bool = menu.is_waiting_for_a_key()
	await tap_joypad(JOY_BUTTON_B)
	var waiting_after_b: bool = menu.is_waiting_for_a_key()
	var unchanged: bool = _keys(&"jump") == PackedStringArray([InputProfiles.key(KEY_SPACE)])
	var still_open: bool = controls.is_visible_in_tree()
	await _back_to_default_controls()
	await remove_main(main)
	return report(waiting_after_f3 and not waiting_after_b and unchanged and still_open,
			"While waiting: still waiting after F3 %s, after B %s; Jump unchanged %s, screen open %s"
			% [waiting_after_f3, waiting_after_b, unchanged, still_open])


func _esc_while_waiting_changes_nothing_and_stays() -> bool:
	var main: Node = await _new_main_with_default_controls()
	var controls: Control = _controls(await _open_controls_in_the_main_menu(main))
	await _pick_profile(controls, InputProfiles.CUSTOM)
	var jump: Button = _binding_button(controls, &"jump")
	jump.grab_focus()
	await tap(KEY_ENTER)
	await tap(KEY_ESCAPE)
	var waiting: bool = (controls as ControlsMenu).is_waiting_for_a_key()
	var unchanged: bool = _keys(&"jump") == PackedStringArray([InputProfiles.key(KEY_SPACE)])
	var text: String = jump.text
	var still_open: bool = controls.is_visible_in_tree()
	await _back_to_default_controls()
	await remove_main(main)
	return report(not waiting and unchanged and text == "Space" and still_open,
			"Esc while waiting: still waiting %s, Jump unchanged %s, shows '%s', screen open %s"
			% [waiting, unchanged, text, still_open])


## While Jump waits, F3 is refused, and Esc then stops the wait: Jump unchanged.
func _esc_after_a_refused_key_stops_the_wait_and_the_next_starts_afresh() -> bool:
	var main: Node = await _new_main_with_default_controls()
	var controls: Control = _controls(await _open_controls_in_the_main_menu(main))
	await _pick_profile(controls, InputProfiles.CUSTOM)
	var menu: ControlsMenu = controls as ControlsMenu
	var jump: Button = _binding_button(controls, &"jump")
	jump.grab_focus()
	await tap(KEY_ENTER)
	await tap(KEY_F3)
	await tap(KEY_ESCAPE)
	var waiting: bool = menu.is_waiting_for_a_key()
	var unchanged: bool = _keys(&"jump") == PackedStringArray([InputProfiles.key(KEY_SPACE)])
	var text: String = jump.text
	var still_open: bool = controls.is_visible_in_tree()
	jump.grab_focus()
	await tap(KEY_ENTER)
	var next_text: String = menu.status_text()
	await tap(KEY_ESCAPE)
	await _back_to_default_controls()
	await remove_main(main)
	return report(not waiting and unchanged and text == "Space" and still_open
			and next_text == ControlsMenu.WAITING_KEY_TEXT,
			("F3, then Esc, while Jump waits: still waiting %s, Jump unchanged %s, shows '%s', screen "
			+ "open %s; the next wait shows '%s'")
			% [waiting, unchanged, text, still_open, next_text])


func _in_the_pause_esc_while_waiting_keeps_the_game_paused() -> bool:
	var main: Node = await _new_main_with_default_controls(true)
	await tap(KEY_ESCAPE)
	var controls: Control = _controls(await _open_controls_in_the_pause(main))
	await _pick_profile(controls, InputProfiles.CUSTOM)
	_binding_button(controls, &"jump").grab_focus()
	await tap(KEY_ENTER)
	await tap(KEY_ESCAPE)
	var still_paused: bool = paused
	var still_open: bool = controls != null and controls.is_visible_in_tree()
	await _back_to_default_controls()
	await remove_main(main)
	return report(still_paused and still_open,
			"Esc while waiting in the pause: still paused %s, controls open %s"
			% [still_paused, still_open])


## Arrows and QWEASD picked on the controls screen in the pause; back in the game, Shift.
func _with_arrows_and_qweasd_q_raises_the_crucifix_and_ctrl_interacts() -> bool:
	var main: Node = await _new_main_with_default_controls(true)
	var crucifix: Crucifix = await crucifix_on_the_floor(main)
	var found: bool = crucifix != null
	await tap(KEY_ESCAPE)
	await _pick_profile(_controls(await _open_controls_in_the_pause(main)),
			InputProfiles.ARROWS_AND_QWEASD)
	await tap(KEY_ESCAPE)
	await tap(KEY_ENTER)
	await tap(KEY_ESCAPE)
	var resumed: bool = not paused
	await press_key(KEY_SHIFT, true)
	var up_by_shift: bool = await crucifix_goes_up_within(crucifix, WATCH_FRAMES)
	await press_key(KEY_SHIFT, false)
	await press_key(KEY_Q, true)
	var up_by_q: bool = await crucifix_goes_up_within(crucifix, WATCH_FRAMES)
	await press_key(KEY_Q, false)
	await press_key(KEY_CTRL, true)
	var interact: bool = Input.is_action_pressed(&"interact")
	await press_key(KEY_CTRL, false)
	await _back_to_default_controls()
	await remove_main(main)
	return report(found and resumed and not up_by_shift and up_by_q and interact,
			"Arrows and QWEASD in a level: resumed %s, up by Shift %s, up by Q %s, Ctrl is Interact %s"
			% [resumed, up_by_shift, up_by_q, interact])


## A main scene on the default controls; with in_a_level, with the first level started.
func _new_main_with_default_controls(in_a_level: bool = false) -> Node:
	await main_scene()
	if settings != null and not settings.is_node_ready():
		await settings.ready
	await _back_to_default_controls()
	return await new_main_in_a_level() if in_a_level else await new_main()


func _back_to_default_controls() -> void:
	if settings != null:
		settings.set_input_profile(InputProfiles.DEFAULT_PROFILE)
		settings.reset_custom_bindings()
	await process_frame


## Opens the options from the main menu, then, as the player does.
func _open_controls_in_the_main_menu(main: Node) -> Node:
	await press_on(main.get_node_or_null(^"%MainMenu"), ^"%OptionsButton", KEY_ENTER)
	var options: Node = main_menu_node(main, ^"%OptionsMenu")
	await press_on(options, ^"%ControlsTab", KEY_DOWN)
	return options


## The same from the pause, already open.
func _open_controls_in_the_pause(main: Node) -> Node:
	await press_on(main.get_node_or_null(^"%PauseMenu"), ^"%OptionsButton", KEY_ENTER)
	var options: Node = pause_node(main, ^"%OptionsMenu")
	await press_on(options, ^"%ControlsTab", KEY_DOWN)
	return options


## Picks profile from the list as the player does: Enter opens it.
func _pick_profile(controls: Control, profile: StringName) -> void:
	var list: OptionButton = controls.get_node_or_null(^"%ProfileOption") as OptionButton \
			if controls != null else null
	if list == null:
		return
	list.grab_focus()
	await tap(KEY_ENTER)
	var steps: int = InputProfiles.PROFILES.keys().find(profile) - list.selected
	for _step: int in absi(steps):
		await tap(KEY_DOWN if steps > 0 else KEY_UP)
	await tap(KEY_ENTER)


## Enter on the action's first key, then the key, as the player remaps it.
func _remap(controls: Control, action: StringName, key: Key) -> void:
	_binding_button(controls, action).grab_focus()
	await tap(KEY_ENTER)
	await tap(key)


func _controls(options: Node) -> Control:
	return options.get_node_or_null(^"%ControlsMenu") as Control if options != null else null


func _binding_button(controls: Control, action: StringName) -> Button:
	return _cell(controls, action, InputProfiles.Column.KEYBOARD, 0)


func _cell(controls: Control, action: StringName, column: int, slot: int) -> Button:
	var pascal: String = String(action).to_pascal_case()
	var kind: String = "Key" if column == InputProfiles.Column.KEYBOARD else "Pad"
	var path: NodePath = NodePath("%%Bindings/%s%ss/%s%s%d" % [pascal, kind, pascal, kind, slot + 1])
	return controls.get_node_or_null(path) as Button if controls != null else null


func _keys(action: StringName) -> PackedStringArray:
	return InputProfiles.in_column(settings.get_bindings(action), InputProfiles.Column.KEYBOARD)


func _pads(action: StringName) -> PackedStringArray:
	return InputProfiles.in_column(settings.get_bindings(action), InputProfiles.Column.PAD)
