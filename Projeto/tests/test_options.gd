# Checks the options screen, through the main scene. With no save, the main menu shows Settings
# (OptionsButton) between New Game (PlayButton) and Quit, and it opens the screen on the Audio tab,
# selected, with Audio's page, and Enter goes onto the first volume, writing nothing. Left and right
# on the tabs go round them, the D-pad too, each showing its page and only it, with the screen
# standing still; down goes into the page and up from its first row back to the tab. A band marks
# the selection, a tab, a row or a button, jumping to it at once, with two crosses of the screen's
# own, one on each side of its row, or of the row of tabs, inside the screen, Cross Height tall, the
# right one mirrored; the crosses, the screen's and the main menu's, read their picture from
# its mipmaps, made on import, and every px of it, at every level, stays white. The selected
# tab stands apart by its white text alone, and no white line shows: the band's line, with Band
# Line Shown on, shows under a row or a button but not under a tab, and the tab's underline, with
# Tab Underline Shown on, thickens with the focus. The main menu's crosses stay away, and they,
# which always jump, still do with Reduce motion on. The mouse over a tab leaves the page alone;
# a click selects the tab and keeps the focus on it, and Enter then goes into the page. The mouse
# over any part of a row, or the gap to the next, selects it, with the band on it; off the rows,
# or out of the window, the band goes, and the first key after only brings it back; a nudge of the
# mouse leaves the band with the keys; a slider dragged keeps it, an action waiting for a key keeps
# the focus, and each slider is as tall as its row. A click on a switch's name or word switches it,
# once. The line under the pages says what the selected option does. The screen shows what Settings
# holds. Each control changes Settings: the arrows move a volume, the display mode list tries a
# mode, Enter turns V-Sync on and off, and the frame rate list picks a cap. Display offers the
# three modes, the window sizes that fit the screen, disabled in full screen, and the display's
# rate among the caps. A new mode or size asks whether to keep it, with Go back selected: Enter
# there, Esc or B go back to the mode kept before, and Keep keeps it; with no key for 10 s it goes
# back too, and each key starts the 10 s again; the focus then returns to the row. The Controls
# tab opens on its options (#340): Crucifix, which says Hold or Toggle, Hold To Escape, Vibration
# and Constant vibration, and down from the last goes on to the profile list; with them the screen
# still fits the viewport.
# Accessibility opens on Show Hidden, its only row, and the D-pad goes on from it to Reset. Enter,
# the controller's A, the arrows and the mouse switch them. Under the pages, a bar of prompts: on
# the left, R's key and Reset, which says RESET and the tab's name; on the right, Esc's key and
# Back, which stays put. Reset, R or the controller's Y, from anywhere on the screen, asks first,
# with CANCEL selected and no time limit, and offers the tab's RESET and RESET ALL, in that order
# away from CANCEL: CANCEL, Esc and B change nothing, and the focus goes back where it was. The
# tab's reset brings back the rows the tab shows and no others; one that changes the window's mode
# asks next whether to keep it. RESET ALL brings back every default, the controls too, on the
# screen and in Settings. Back,
# and Esc and B from a tab or a page, close the screen onto the Options button,
# and that Esc goes no further. In the pause, the same screen opens; Esc and B go back to the pause,
# still paused, and Esc there resumes. A pause left from the options opens again on its own panel.
# Esc with a list open closes only the list, and the next Esc the screen. The tabs keep their places
# as the selected one changes. Each description fits its lines, and two lines of it leave the screen
# where one does.
# All the text takes its size from the UI theme (its own, or a variation the theme sizes), with none
# set on a node. The autoload Settings saves to a test file (see
# tests/support/menu_test.gd), so the player's file is never touched.
# The cases give a button the focus straight away, unless the arrows are what they check: from the
# Options button, the down arrow and Enter would press Quit.
# Run from the repository root; the exit code is 0 on pass and 1 on fail:
# godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_options.gd
extends "res://tests/support/menu_test.gd"

## Each tab, by its name, and its page, in the tabs' order.
const PAGES: Dictionary[String, NodePath] = {
	"Audio": ^"%AudioPage",
	"Display": ^"%DisplayPage",
	"Effects": ^"%EffectsPage",
	"Controls": ^"%ControlsMenu",
	"Accessibility": ^"%AccessibilityPage",
}
## The Controls tab's grid of options, over the profile and the bindings.
const CONTROL_OPTIONS: NodePath = ^"%ControlsMenu/%ControlOptions"
## How long the main menu's crosses and the layout get to settle after a move: 0.75 s. The band
## itself jumps at once, so a band still moving after it would be a fault.
const SETTLE_FRAMES: int = 45
## Frames a second, as the tests run (--fixed-fps 60): the question's 10 s are 600 frames.
const FRAMES_A_SECOND: int = 60
## How long the question waits for a key before it goes back on its own, in seconds.
const KEEP_SECONDS: int = 10
## The display mode list's items, in their order, and the modes they stand for.
const MODE_TITLES: Array[String] = ["Fullscreen", "Borderless", "Windowed"]

## Where the test's mouse was last moved to, so each move carries its travel, as a real one does.
var _mouse_at: Vector2 = Vector2.ZERO


func _initialize() -> void:
	var results: Array[bool] = []
	results.append(await _the_main_menu_has_options_between_play_and_quit())
	results.append(await _options_opens_on_the_audio_tab_and_enter_goes_to_the_first_volume())
	results.append(await _the_tabs_go_round_each_showing_its_page_with_the_screen_still())
	results.append(await _a_band_marks_the_selection_and_the_crosses_stay_away())
	results.append(await _the_mouse_over_a_tab_leaves_the_page_alone_and_a_click_selects_it())
	results.append(await _the_mouse_anywhere_on_a_row_selects_it_and_off_the_rows_the_band_goes())
	results.append(await _after_the_mouse_left_the_rows_a_first_key_only_shows_the_focus())
	results.append(await _a_slider_dragged_off_its_row_keeps_the_band())
	results.append(await _while_an_action_waits_for_a_key_the_mouse_moves_no_focus())
	results.append(await _each_slider_is_as_tall_as_its_row())
	results.append(await _a_click_on_a_switch_s_name_or_word_switches_it_once())
	results.append(await _the_line_says_what_the_selected_option_does())
	results.append(await _the_screen_shows_what_settings_holds())
	results.append(await _each_control_changes_settings())
	results.append(await _display_offers_the_three_modes_the_sizes_that_fit_and_the_display_rate())
	results.append(await _a_new_mode_asks_to_keep_it_with_go_back_selected())
	results.append(await _esc_and_b_go_back_and_keep_keeps())
	results.append(await _a_new_window_size_asks_to_keep_it_too())
	results.append(await _with_no_key_the_question_goes_back_after_10_s_and_a_key_restarts_them())
	results.append(await _the_crucifix_row_switches_between_hold_and_toggle())
	results.append(await _hold_to_escape_switches_with_keys_controller_and_mouse())
	results.append(await _the_down_arrow_and_the_d_pad_go_down_the_controls_options_into_the_profile())
	results.append(await _the_screen_fits_the_viewport_with_its_tallest_page())
	results.append(await _show_hidden_switches_with_keys_controller_and_mouse())
	results.append(await _the_accessibility_tab_opens_on_show_hidden_and_the_d_pad_goes_on_to_reset())
	results.append(await _the_prompt_bar_has_reset_naming_the_tab_left_and_back_right())
	results.append(await _a_reset_asks_first_with_cancel_selected_and_cancel_changes_nothing())
	results.append(await _r_or_y_asks_to_reset_from_anywhere_and_the_focus_comes_back())
	results.append(await _the_question_s_crosses_never_cover_another_answer())
	results.append(await _each_tab_s_reset_brings_back_only_the_rows_it_shows())
	results.append(await _a_reset_that_changes_the_window_asks_to_keep_it())
	results.append(await _a_reset_the_screen_does_not_show_asks_nothing())
	results.append(await _reset_all_brings_back_every_default_the_controls_too())
	results.append(await _the_new_rows_sit_in_their_tabs_and_each_changes_settings())
	results.append(await _each_tab_s_reset_brings_back_its_new_options())
	results.append(await _the_band_jumps_and_with_reduce_motion_so_do_the_crosses())
	results.append(await _a_tab_with_the_focus_thickens_its_underline())
	results.append(await _crosses_mark_the_selection_and_no_white_line_shows())
	results.append(await _the_crosses_read_their_picture_from_its_mipmaps())
	results.append(_the_cross_stays_white_in_every_mipmap())
	results.append(await _the_selected_tab_stands_apart_by_its_text())
	results.append(await _back_esc_and_b_close_the_screen_onto_options())
	results.append(await _in_the_pause_esc_and_b_go_back_to_the_pause())
	results.append(await _a_pause_left_from_the_options_opens_on_its_own_panel())
	results.append(await _the_options_text_takes_its_size_from_the_ui_theme())
	results.append(await _esc_with_a_list_open_closes_the_list_and_then_the_screen())
	results.append(await _the_tabs_keep_their_places_as_the_selection_moves())
	results.append(await _each_description_fits_and_two_lines_leave_the_screen_still())
	results.append(await _every_description_the_screen_holds_fits())
	results.append(_reduce_motion_s_description_names_what_it_stills())
	finish(results)


func _the_main_menu_has_options_between_play_and_quit() -> bool:
	var main: Node = await _new_main_with_defaults()
	var order: PackedStringArray = []
	var panel: Node = main_menu_node(main, ^"%MainPanel")
	if panel != null:
		for child: Node in panel.get_children():
			if child is Button and (child as Button).visible:
				order.append((child as Button).text)
	await tap(KEY_DOWN)
	var selected: bool = has_focus(main_menu_node(main, ^"%OptionsButton"))
	await remove_main(main)
	return report(order == PackedStringArray(["NEW GAME", "SETTINGS", "QUIT"]) and selected,
			"The main menu's buttons %s, Options selected one below Play %s" % [order, selected])


## From Play, as the player does: the down arrow and Enter. Enter is only pressed on Options: on
## any other button it could be Quit. The screen opens on the Audio tab, selected, with Audio's page,
## and Enter there goes onto its first volume. Opening the screen changes nothing, so it writes no
## file: the file is deleted first, and must still be missing.
func _options_opens_on_the_audio_tab_and_enter_goes_to_the_first_volume() -> bool:
	var main: Node = await _new_main_with_defaults()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SETTINGS_TEST_PATH))
	await tap(KEY_DOWN)
	if has_focus(main_menu_node(main, ^"%OptionsButton")):
		await tap(KEY_ENTER)
	var options: Control = _options_in_the_main_menu(main)
	var shown: bool = _shows(options)
	var panel_hidden: bool = not _shows(main_menu_node(main, ^"%MainPanel") as Control)
	var on_audio: bool = options != null and _tab_and_page_shown(options) == "Audio"
	if on_audio:
		await tap(KEY_ENTER)
	var sliders: Array[HSlider] = _sliders(options)
	var first_selected: bool = not sliders.is_empty() and has_focus(sliders[0])
	var nothing_written: bool = not FileAccess.file_exists(SETTINGS_TEST_PATH)
	await remove_main(main)
	return report(shown and panel_hidden and on_audio and sliders.size() == GameSettings.BUSES.size()
			and first_selected and nothing_written,
			("Options: the screen shown %s, the main panel hidden %s, Audio selected %s; Enter: %d "
			+ "volume sliders, the first selected %s; no file written %s")
			% [shown, panel_hidden, on_audio, sliders.size(), first_selected, nothing_written])


## From the Audio tab: right four times and once more goes round to Audio, left from it to
## Accessibility, and the D-pad's right on to Audio again. Each step shows the focused tab's page and
## only it, with that tab alone in the selected look, and the line under the pages stays where it
## was. Down goes into a page, onto its first row, and up from there comes back to the tab: on Audio,
## and on Controls, whose page is the controls screen.
func _the_tabs_go_round_each_showing_its_page_with_the_screen_still() -> bool:
	var main: Node = await _new_main_with_defaults()
	await _open_options_in_the_main_menu(main)
	var options: Control = _options_in_the_main_menu(main)
	var line: Control = options.get_node_or_null(^"%Description") as Control if options else null
	var line_y: float = line.global_position.y if line != null else NAN
	var still: bool = line != null
	var steps: Array[String] = []
	var expected: Array[String] = []
	for move: Array in [["right", "Display"], ["right", "Effects"], ["right", "Controls"],
			["right", "Accessibility"], ["right", "Audio"], ["left", "Accessibility"],
			["D-pad right", "Audio"]]:
		match move[0]:
			"right":
				await tap(KEY_RIGHT)
			"left":
				await tap(KEY_LEFT)
			"D-pad right":
				await tap_joypad(JOY_BUTTON_DPAD_RIGHT)
		steps.append(_tab_and_page_shown(options))
		expected.append(move[1])
		still = still and is_equal_approx(line.global_position.y, line_y)
	var in_and_out: Array[bool] = []
	if options != null:
		for tab: String in ["Audio", "Controls"]:
			await press_on(options, NodePath("%" + tab + "Tab"), KEY_DOWN)
			in_and_out.append(has_focus(_first_row_control(options, tab)))
			await tap(KEY_UP)
			in_and_out.append(has_focus(options.get_node_or_null(NodePath("%" + tab + "Tab"))))
	await remove_main(main)
	return report(steps == expected and still and in_and_out == [true, true, true, true],
			("The tabs go round: %s (%s); the line stays put %s; down into Audio and Controls and up "
			+ "back to the tab %s") % [steps, expected, still, in_and_out])


## The band appears in place, on the Audio tab, as the screen opens, and covers the selection and
## no more: the Audio tab, not the next tab; the first volume's whole row, its title and value too,
## after Down, not the next row; Reset after going down past the Audio grid's last row, a switch's
## under the volumes; and Back, right of it. With Band Line Shown on (off by default, see
## _crosses_mark_the_selection_and_no_white_line_shows), its line shows under each of them but the
## tab. The main menu's crosses, which show on the main menu, never show on the screen, not even on
## the buttons.
func _a_band_marks_the_selection_and_the_crosses_stay_away() -> bool:
	var main: Node = await _new_main_with_defaults()
	await _settle()
	var crosses_on_the_menu: bool = _crosses_show(main)
	await _open_options_in_the_main_menu(main)
	var band: OptionsMenu = _options_in_the_main_menu(main) as OptionsMenu
	var options: Control = band
	var volumes: Node = options.get_node_or_null(^"%Volumes") if options else null
	var covers: Array[bool] = []
	var lines: Array[bool] = []
	var crosses_on_the_screen: bool = false
	if band != null and volumes != null:
		band.band_line_shown = true
		covers.append(_band_covers(band, [options.get_node(^"%AudioTab")]))
		await _settle()
		covers.append(_band_covers(band, [options.get_node(^"%AudioTab")])
				and not _band_covers(band, [options.get_node(^"%DisplayTab")]))
		lines.append(_band_line_shows(band))
		await tap(KEY_DOWN)
		await _settle()
		covers.append(_band_covers(band, [volumes.get_child(0), volumes.get_child(1),
				volumes.get_child(2)]) and not _band_covers(band, [volumes.get_child(4)]))
		lines.append(_band_line_shows(band))
		# One Down per row of the Audio grid: the menu counts its rows the same way.
		var volumes_grid: GridContainer = volumes as GridContainer
		for _row: int in range(0, volumes_grid.get_child_count(), volumes_grid.columns):
			await tap(KEY_DOWN)
		await _settle()
		covers.append(has_focus(options.get_node(^"%ResetButton"))
				and _band_covers(band, [options.get_node(^"%ResetButton")]))
		lines.append(_band_line_shows(band))
		crosses_on_the_screen = _crosses_show(main)
		await tap(KEY_RIGHT)
		await _settle()
		covers.append(has_focus(options.get_node_or_null(^"%BackButton"))
				and _band_covers(band, [options.get_node_or_null(^"%BackButton")]))
		lines.append(_band_line_shows(band))
		crosses_on_the_screen = crosses_on_the_screen or _crosses_show(main)
	await remove_main(main)
	return report(crosses_on_the_menu and covers == [true, true, true, true, true]
			and lines == [false, true, true, true] and not crosses_on_the_screen,
			("The band on the Audio tab at once, then settled on it, the first volume's row, Reset "
			+ "and Back: %s; its line on the tab, the row, Reset and Back %s; the crosses on the "
			+ "main menu %s, on the screen %s")
			% [covers, lines, crosses_on_the_menu, crosses_on_the_screen])


## The mouse over a tab leaves the page and the selection alone: the pointer crosses the tabs on its
## way to a page. Over Back it selects Back, so the mouse's moves do reach the screen; a click on a
## tab then shows its page and keeps the focus on the tab, as the arrows do, and Enter goes on into
## the page.
func _the_mouse_over_a_tab_leaves_the_page_alone_and_a_click_selects_it() -> bool:
	var main: Node = await _new_main_with_defaults()
	await _open_options_in_the_main_menu(main)
	var options: Control = _options_in_the_main_menu(main)
	var steps: Array[String] = []
	if options != null:
		await _point_at(options.get_node(^"%DisplayTab") as Control)
		steps.append(_tab_and_page_shown(options))
		await _point_at(options.get_node(^"%BackButton") as Control)
		steps.append("Back" if has_focus(options.get_node(^"%BackButton")) else "(not Back)")
		var tab: Control = options.get_node(^"%AccessibilityTab") as Control
		await _click_on(tab)
		var page: Control = options.get_node(^"%AccessibilityPage") as Control
		steps.append("Accessibility" if page.is_visible_in_tree() else "(not Accessibility)")
		steps.append("on the tab" if has_focus(tab) else "(not on the tab)")
		await tap(KEY_ENTER)
		var show_hidden: Control = _accessibility_switch_titled(options, OptionsMenu.SHOW_HIDDEN_TITLE)
		steps.append("Show hidden" if has_focus(show_hidden) else "(not Show hidden)")
	await remove_main(main)
	var expected: Array[String] = ["Audio", "Back", "Accessibility", "on the tab", "Show hidden"]
	return report(steps == expected,
			"Pointed at Display, at Back, a click on Accessibility, then Enter: %s (%s)"
			% [steps, expected])


## A nudge of the mouse shorter than Pointer Wake leaves the band with the keys. The mouse over any
## part of an option's row, its title, its control or its value, selects the option and puts the
## band on its row, on every tab, and so does the middle of the widest gap between two rows, the
## Controls tab's 20 px between its options and the profile; the control takes the focus without
## its own focus look, as the band is the mark, and the line under the pages says what it does. A
## tab with the focus holds the band only over itself, not over the next tab's edge. Off every row,
## over the heading or out of the window, the band and the line go, and the focus stays on the last
## row, for the keys to go on from.
func _the_mouse_anywhere_on_a_row_selects_it_and_off_the_rows_the_band_goes() -> bool:
	var main: Node = await _new_main_with_defaults()
	await _open_options_in_the_main_menu(main)
	var band: OptionsMenu = _options_in_the_main_menu(main) as OptionsMenu
	var misses: Array[String] = []
	var rows: int = 0
	var steps: Array[String] = []
	var gap: float = 0.0
	if band != null:
		var audio_tab: Control = band.get_node(^"%AudioTab") as Control
		_mouse_at = (band.get_node(^"Heading") as Control).get_global_rect().get_center()
		await _move_mouse_to(_mouse_at + Vector2(band.pointer_wake / 2.0, 0.0))
		steps.append("nudge: kept" if _band_covers(band, [audio_tab]) else "nudge: taken")
		for tab_name: String in PAGES:
			await _click_on(band.get_node(NodePath("%" + tab_name + "Tab")) as Control)
			for control: Control in _focusable_in(band.get_node(PAGES[tab_name]) as Control):
				rows += 1
				for part: Control in _row_parts(control):
					await _point_at(part)
					if not (has_focus(control) and _band_covers(band, [control])
							and not control.has_focus(true)):
						misses.append("%s by %s" % [control.name, part.name])
		await _click_on(band.get_node(^"%ControlsTab") as Control)
		var options_grid: GridContainer = band.get_node(CONTROL_OPTIONS) as GridContainer
		var last_option: Control = options_grid.get_child(
				options_grid.get_child_count() - 2) as Control
		var profile: Control = band.get_node(^"%ControlsMenu/%ProfileOption") as Control
		var gap_top: float = options_grid.get_global_rect().end.y
		var gap_bottom: float = (profile.get_parent() as Control).get_global_rect().position.y
		gap = gap_bottom - gap_top
		await _move_mouse_to(Vector2(options_grid.get_global_rect().get_center().x,
				(gap_top + gap_bottom) / 2.0))
		steps.append("gap: band" if _band_covers(band, [last_option])
				or _band_covers(band, [profile]) else "gap: no band")
		await _click_on(audio_tab)
		var display_tab: Rect2 = (band.get_node(^"%DisplayTab") as Control).get_global_rect()
		await _move_mouse_to(Vector2(display_tab.position.x + 2.0, display_tab.get_center().y))
		steps.append("next tab: band" if band.highlight_rect().has_area() else "next tab: no band")
		var volumes: GridContainer = band.get_node(^"%Volumes") as GridContainer
		var second: Control = volumes.get_child(volumes.columns + 1) as Control
		var line: Label = band.get_node(^"%Description") as Label
		await _point_at(second)
		steps.append("row: line" if not line.text.is_empty() else "row: no line")
		await _point_at(band.get_node(^"Heading") as Control)
		steps.append("heading: band" if band.highlight_rect().has_area() else "heading: no band")
		steps.append("heading: line" if not line.text.is_empty() else "heading: no line")
		steps.append("focus kept" if has_focus(second) else "focus lost")
		await _point_at(second)
		root.mouse_exited.emit()
		await process_frame
		steps.append("out: band" if band.highlight_rect().has_area() else "out: no band")
	await remove_main(main)
	var expected: Array[String] = ["nudge: kept", "gap: band", "next tab: no band", "row: line",
			"heading: no band", "heading: no line", "focus kept", "out: no band"]
	return report(rows > 0 and misses.is_empty() and steps == expected,
			("Rows the pointer missed, by the part pointed at, of %d: %s; then %s (%s); "
			+ "the gap %.0f px") % [rows, misses, steps, expected, gap])


## Once the mouse has left the rows, the band shows nowhere, so no key acts on a row the player
## cannot see: the first Enter, arrow or D-pad press only brings the band back onto the row the
## focus is on, with the control's focus look, and the next one acts or moves on, as always.
func _after_the_mouse_left_the_rows_a_first_key_only_shows_the_focus() -> bool:
	var main: Node = await _new_main_with_defaults()
	await _open_options_in_the_main_menu(main)
	var band: OptionsMenu = _options_in_the_main_menu(main) as OptionsMenu
	var steps: Array[String] = []
	if band != null:
		await _click_on(band.get_node(^"%EffectsTab") as Control)
		var heading: Control = band.get_node(^"Heading") as Control
		var blur: Control = _control_titled(band, ^"%Effects", OptionsMenu.MOTION_BLUR_TITLE)
		var reduce: Control = _control_titled(band, ^"%Effects", OptionsMenu.REDUCE_MOTION_TITLE)
		var blur_on: bool = settings.is_motion_blur_on()
		await _point_at(blur)
		await _point_at(heading)
		await tap(KEY_ENTER)
		steps.append(_shown_and_kept(band, blur, settings.is_motion_blur_on() == blur_on))
		await tap(KEY_ENTER)
		steps.append("Enter switched" if settings.is_motion_blur_on() != blur_on
				else "Enter did not switch")
		await _point_at(blur)
		await _point_at(heading)
		await tap(KEY_DOWN)
		steps.append(_shown_and_kept(band, blur, true))
		await tap(KEY_DOWN)
		steps.append("Down moved" if has_focus(reduce) else "Down did not move")
		await _point_at(blur)
		await _point_at(heading)
		await tap_joypad(JOY_BUTTON_DPAD_DOWN)
		steps.append(_shown_and_kept(band, blur, true))
		await tap_joypad(JOY_BUTTON_DPAD_DOWN)
		steps.append("D-pad moved" if has_focus(reduce) else "D-pad did not move")
		await _point_at(blur)
		await _point_at(heading)
		await tap(KEY_ESCAPE)
		steps.append("Esc closed" if not band.is_visible_in_tree() else "Esc left it open")
		await _open_options_in_the_main_menu(main)
		steps.append("reopened on Audio" if _band_covers(band, [band.get_node(^"%AudioTab")])
				else "reopened without the band")
	await remove_main(main)
	var expected: Array[String] = ["shown, kept", "Enter switched", "shown, kept", "Down moved",
			"shown, kept", "D-pad moved", "Esc closed", "reopened on Audio"]
	return report(steps == expected,
			("Pointed at Motion blur, then off the rows, then Enter twice, Down twice, "
			+ "D-pad twice, Esc, and the screen opened again by keys: %s (%s)")
			% [steps, expected])


## While an action of the Controls tab waits for a key, the mouse moves the focus nowhere: the
## pointer over another row leaves the focus on the action's button.
func _while_an_action_waits_for_a_key_the_mouse_moves_no_focus() -> bool:
	var main: Node = await _new_main_with_defaults()
	settings.set_input_profile(InputProfiles.CUSTOM)
	await _open_options_in_the_main_menu(main)
	var band: OptionsMenu = _options_in_the_main_menu(main) as OptionsMenu
	var waiting: bool = false
	var kept: bool = false
	if band != null:
		# By the keys, so the band follows the focus: Enter on the action starts the wait.
		(band.get_node(^"%ControlsTab") as Control).grab_focus()
		var jump: Control = band.get_node(^"%ControlsMenu").find_child("JumpButton", true, false)
		jump.grab_focus()
		await tap(KEY_ENTER)
		var controls: ControlsMenu = band.get_node(^"%ControlsMenu") as ControlsMenu
		waiting = controls.is_waiting_for_a_key()
		await _point_at(band.get_node(^"%ControlsMenu/%ProfileOption") as Control)
		kept = has_focus(jump)
		await tap(KEY_ESCAPE)
	settings.set_input_profile(InputProfiles.DEFAULT_PROFILE)
	await remove_main(main)
	return report(waiting and kept,
			("Waiting for a key %s; the focus kept on the action's button with the mouse on the "
			+ "profile %s") % [waiting, kept])


## A slider dragged with the mouse keeps the band on its row while the button is down, wherever the
## pointer goes; let go off the rows, the band goes.
func _a_slider_dragged_off_its_row_keeps_the_band() -> bool:
	var main: Node = await _new_main_with_defaults()
	await _open_options_in_the_main_menu(main)
	var band: OptionsMenu = _options_in_the_main_menu(main) as OptionsMenu
	var steps: Array[String] = []
	if band != null:
		var slider: HSlider = _sliders(band)[0]
		var away: Vector2 = (band.get_node(^"Heading") as Control).get_global_rect().get_center()
		await _point_at(slider)
		root.push_input(mouse_event(MOUSE_BUTTON_LEFT, true, slider.get_global_rect().get_center()),
				true)
		await process_frame
		await _move_mouse_to(away, MOUSE_BUTTON_MASK_LEFT)
		steps.append("held: band" if _band_covers(band, [slider]) else "held: no band")
		root.push_input(mouse_event(MOUSE_BUTTON_LEFT, false, away), true)
		await _move_mouse_to(away)
		steps.append("let go: band" if band.highlight_rect().has_area() else "let go: no band")
	await remove_main(main)
	var expected: Array[String] = ["held: band", "let go: no band"]
	return report(steps == expected,
			"A volume dragged up to the heading, then let go there: %s (%s)" % [steps, expected])


## Each slider is as tall as its row, so a click anywhere up the row, not only on its thin track,
## takes it.
func _each_slider_is_as_tall_as_its_row() -> bool:
	var main: Node = await _new_main_with_defaults()
	await _open_options_in_the_main_menu(main)
	var band: OptionsMenu = _options_in_the_main_menu(main) as OptionsMenu
	var short: Array[String] = []
	var sliders: int = 0
	if band != null:
		for tab_name: String in PAGES:
			await _click_on(band.get_node(NodePath("%" + tab_name + "Tab")) as Control)
			for control: Control in _focusable_in(band.get_node(PAGES[tab_name]) as Control):
				if not control is HSlider:
					continue
				sliders += 1
				var row_height: float = 0.0
				for part: Control in _row_parts(control):
					row_height = maxf(row_height, part.size.y)
				if control.size.y < row_height - 0.5:
					short.append("%s: %.0f of %.0f px" % [control.name, control.size.y, row_height])
	await remove_main(main)
	return report(sliders > 0 and short.is_empty(),
			"Sliders shorter than their rows, of %d: %s" % [sliders, short])


## A click on a switch's name or on its word (‹ On ›) switches it, as a click on the switch does:
## once each, and pressed as by a click, so it sounds as a switch (MenuFeedback listens to pressed).
## A click that goes down on the name and comes up off it, or the other way round, or comes up on
## the next switch's name, switches neither; nor does one between two rows. A switch the scene
## makes, V-Sync's, switches by its name too, as the switches the screen adds.
func _a_click_on_a_switch_s_name_or_word_switches_it_once() -> bool:
	var main: Node = await _new_main_with_defaults()
	await _open_options_in_the_main_menu(main)
	var options: Control = _options_in_the_main_menu(main)
	var mono: CheckButton = _control_titled(options, ^"%Volumes",
			OptionsMenu.MONO_TITLE) as CheckButton
	var steps: Array[String] = []
	var presses: Array[int] = [0]
	var count: Callable = func() -> void: presses[0] += 1
	if mono != null:
		var grid: GridContainer = mono.get_parent() as GridContainer
		var title_rect: Rect2 = _cell_rect(grid, mono.get_index() - 1)
		var title: Vector2 = title_rect.get_center()
		var word: Vector2 = _cell_rect(grid, mono.get_index() + 1).get_center()
		var next_title: Rect2 = _cell_rect(grid, mono.get_index() + 2)
		var next_switch: CheckButton = grid.get_child(mono.get_index() + 3) as CheckButton
		var next_was: String = _on_or_off(next_switch)
		mono.pressed.connect(count)
		next_switch.pressed.connect(count)
		var heading_rect: Rect2 = (options.get_node(^"Heading") as Control).get_global_rect()
		var heading: Vector2 = heading_rect.get_center()
		await _move_mouse_to(heading)
		await _move_mouse_to(title)
		for part: Array in [["name", title], ["word", word],
				["switch", mono.get_global_rect().get_center()]]:
			await _click_at(part[1])
			steps.append("%s: %s, %d pressed" % [part[0], _on_or_off(mono), presses[0]])
		for drag: Array in [["let go off it", title, heading], ["let go on it", heading, title],
				["let go on the next", title, next_title.get_center()]]:
			await _press_at(drag[1], true)
			await _move_mouse_to(drag[2], MOUSE_BUTTON_MASK_LEFT)
			await _press_at(drag[2], false)
			steps.append("%s: %s, the next %s, %d pressed" % [drag[0], _on_or_off(mono),
					"as it was" if _on_or_off(next_switch) == next_was else "switched", presses[0]])
		await _click_at(Vector2(title.x, (title_rect.end.y + next_title.position.y) / 2.0))
		steps.append("between rows: %s, %d pressed" % [_on_or_off(mono), presses[0]])
		var vsync: CheckButton = options.get_node(^"%VSyncCheck") as CheckButton
		var vsync_was: String = _on_or_off(vsync)
		vsync.pressed.connect(count)
		await press_on(options, ^"%DisplayTab", KEY_ENTER)
		var vsync_title: Vector2 = _cell_rect(vsync.get_parent(),
				vsync.get_index() - 1).get_center()
		await _move_mouse_to(vsync_title)
		await _click_at(vsync_title)
		steps.append("V-Sync's name: %s, %d pressed"
				% ["switched" if _on_or_off(vsync) != vsync_was else "as it was", presses[0]])
	var held: bool = settings.is_mono_on()
	await remove_main(main)
	var expected: Array[String] = ["name: On, 1 pressed", "word: Off, 2 pressed",
			"switch: On, 3 pressed", "let go off it: On, the next as it was, 3 pressed",
			"let go on it: On, the next as it was, 3 pressed",
			"let go on the next: On, the next as it was, 3 pressed", "between rows: On, 3 pressed",
			"V-Sync's name: switched, 4 pressed"]
	return report(steps == expected and held,
			"Clicks on Mono's row: %s (expected %s); Settings holds Mono on %s"
			% [steps, expected, held])


## The rect of the cell at index of grid, in global coordinates.
func _cell_rect(grid: Node, index: int) -> Rect2:
	return (grid.get_child(index) as Control).get_global_rect()


## On or Off, as switch is.
func _on_or_off(switch: CheckButton) -> String:
	return "On" if switch.button_pressed else "Off"


## The line under the pages says what the selected option does, changes with the selection, and
## says nothing on a tab.
func _the_line_says_what_the_selected_option_does() -> bool:
	var main: Node = await _new_main_with_defaults()
	await _open_options_in_the_main_menu(main)
	var options: Control = _options_in_the_main_menu(main)
	var said: Array[String] = []
	if options != null:
		said.append(_description(options))
		await press_on(options, ^"%DisplayTab", KEY_ENTER)
		said.append(_description(options))
		await tap(KEY_DOWN)
		said.append(_description(options))
		await press_on(options, ^"%EffectsTab", KEY_ENTER)
		said.append(_description(options))
		await press_on(options, ^"%AccessibilityTab", KEY_ENTER)
		said.append(_description(options))
	await remove_main(main)
	# In full screen, the default, the window's size is disabled, and its line says why.
	var expected: Array[String] = ["", OptionsMenu.WINDOW_MODE_DESCRIPTION,
			OptionsMenu.WINDOW_SIZE_IN_FULLSCREEN_DESCRIPTION, OptionsMenu.SCREEN_SHAKE_DESCRIPTION,
			OptionsMenu.SHOW_HIDDEN_DESCRIPTION]
	return report(said == expected,
			"Descriptions on the Audio tab, on Display, after Down, on Effects, on Accessibility: %s (%s)"
			% [said, expected])


## With values away from the defaults, the controls change as the screen opens, and they must not
## hand those values back to Settings as changes: the file, deleted after the values were set, must
## still be missing.
func _the_screen_shows_what_settings_holds() -> bool:
	var main: Node = await _new_main_with_defaults()
	settings.set_volume(&"Music", 0.3)
	settings.preview_window_mode(GameSettings.WINDOW_WINDOWED)
	settings.keep_window()
	settings.set_vsync(false)
	settings.set_fps_cap(&"120")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SETTINGS_TEST_PATH))
	await _open_options_in_the_main_menu(main)
	var options: Control = _options_in_the_main_menu(main)
	var music: HSlider = _slider(options, &"Music")
	var slider_right: bool = music != null and is_equal_approx(music.value, 0.3)
	var shown: Array = [_value_label(music), _mode_shown(options), _size_enabled(options),
			_is_pressed(options, ^"%VSyncCheck"), _fps_cap_shown(options)]
	var nothing_written: bool = not FileAccess.file_exists(SETTINGS_TEST_PATH)
	await remove_main(main)
	var expected: Array = ["30%", GameSettings.WINDOW_WINDOWED, true, false, &"120"]
	return report(slider_right and shown == expected and nothing_written,
			("The screen shows Music's slider at 0.3 %s; its label, the mode, the size enabled, "
			+ "V-Sync and the cap %s (%s); no file written %s")
			% [slider_right, shown, expected, nothing_written])


## Each control gets the focus, as the arrows would give it, and then the keys a player presses, on
## its tab's page. The lists open on Enter, and the down arrow and Enter pick the next item; the
## mode, kept from its question, is saved.
func _each_control_changes_settings() -> bool:
	var main: Node = await _new_main_with_defaults()
	await _open_options_in_the_main_menu(main)
	var options: Control = _options_in_the_main_menu(main)
	var master: HSlider = _slider(options, &"Master")
	await press_on(options, ^"%AudioTab", KEY_ENTER)
	await tap(KEY_LEFT)
	var volume_changed: bool = (is_equal_approx(settings.get_volume(&"Master"), 0.95)
			and _value_label(master) == "95%")
	await press_on(options, ^"%DisplayTab", KEY_ENTER)
	await _pick_next_in_list(options, ^"%WindowModeOption")
	var dialog: ConfirmationDialog = _keep_dialog(options)
	if dialog != null and dialog.visible:
		dialog.get_ok_button().grab_focus()
		await tap(KEY_ENTER)
	var mode_changed: bool = (settings.get_window_mode() == GameSettings.WINDOW_BORDERLESS
			and not settings.is_window_pending())
	await press_on(options, ^"%VSyncCheck", KEY_ENTER)
	var vsync_changed: bool = not settings.is_vsync_on()
	await _pick_next_in_list(options, ^"%FpsCapOption")
	var cap_changed: bool = settings.get_fps_cap() == GameSettings.FPS_CAPS[1]
	await remove_main(main)
	return report(volume_changed and mode_changed and vsync_changed and cap_changed,
			("Each control changes Settings: Left on Master %s, the next mode from the list, kept "
			+ "%s, Enter on V-Sync %s, the second cap from the list %s")
			% [volume_changed, mode_changed, vsync_changed, cap_changed])


## The mode list holds Fullscreen, Borderless and Windowed, in that order, on the mode Settings holds.
## The size list holds the sizes Settings offers for this screen, as "1600 × 900", and is disabled in
## full screen and enabled in a window. The cap list's second item is the display's rate, with its
## frames a second.
func _display_offers_the_three_modes_the_sizes_that_fit_and_the_display_rate() -> bool:
	var main: Node = await _new_main_with_defaults()
	await _open_options_in_the_main_menu(main)
	var options: Control = _options_in_the_main_menu(main)
	var modes: Array[String] = _items(options, ^"%WindowModeOption")
	var mode_shown: Variant = _mode_shown(options)
	var sizes: Array[String] = _items(options, ^"%WindowSizeOption")
	var offered: Array[String] = []
	for offered_size: Vector2i in settings.get_window_sizes_on_offer():
		offered.append("%d × %d" % [offered_size.x, offered_size.y])
	var disabled_in_fullscreen: bool = _size_enabled(options) == false
	settings.preview_window_mode(GameSettings.WINDOW_WINDOWED)
	settings.keep_window()
	if options != null:
		(options as OptionsMenu).open()
		await process_frame
	var enabled_in_a_window: bool = _size_enabled(options) == true
	var caps: Array[String] = _items(options, ^"%FpsCapOption")
	var rate_text: String = "Display rate (%d FPS)" % settings.get_display_rate()
	var rate_second: bool = caps.size() > 1 and caps[1] == rate_text
	await remove_main(main)
	return report(modes == MODE_TITLES and mode_shown == GameSettings.DEFAULT_WINDOW_MODE
			and sizes == offered and not sizes.is_empty() and disabled_in_fullscreen
			and enabled_in_a_window and rate_second,
			("Modes %s on %s; sizes %s (offered %s), disabled in full screen %s and enabled in a "
			+ "window %s; caps %s, the second \"%s\" %s")
			% [modes, mode_shown, sizes, offered, disabled_in_fullscreen, enabled_in_a_window, caps,
			rate_text, rate_second])


## Windowed picked from the list shows at once, and the question asks with Go back selected and
## the seconds left; the file does not hold the mode. Enter on Go back brings back the mode kept
## before, shuts the question, puts the focus back on the mode's row and shows the mode there.
func _a_new_mode_asks_to_keep_it_with_go_back_selected() -> bool:
	var main: Node = await _new_main_with_defaults()
	await _open_options_in_the_main_menu(main)
	var options: Control = _options_in_the_main_menu(main)
	var steps: Array[String] = []
	var dialog: ConfirmationDialog = _keep_dialog(options)
	if dialog != null:
		await _choose_mode(options, GameSettings.WINDOW_WINDOWED)
		# The question is a window of its own: its buttons' focus is in it, not in the root.
		var on_go_back: bool = dialog.gui_get_focus_owner() == dialog.get_cancel_button()
		var asked: bool = (dialog.visible and on_go_back
				and settings.get_window_mode() == GameSettings.WINDOW_WINDOWED
				and settings.is_window_pending() and not _file_holds(&"window_mode"))
		steps.append("asked" if asked else "(not asked: shows %s, Go back selected %s, mode %s)"
				% [dialog.visible, on_go_back, settings.get_window_mode()])
		steps.append("says %d s" % KEEP_SECONDS if ("%d s" % KEEP_SECONDS) in dialog.dialog_text
				else "(says \"%s\")" % dialog.dialog_text)
		await tap(KEY_ENTER)
		var went_back: bool = (not dialog.visible
				and settings.get_window_mode() == GameSettings.DEFAULT_WINDOW_MODE
				and not settings.is_window_pending()
				and has_focus(options.get_node_or_null(^"%WindowModeOption"))
				and _mode_shown(options) == GameSettings.DEFAULT_WINDOW_MODE)
		steps.append("went back" if went_back else "(shows %s, mode %s, focus %s, shown %s)"
				% [dialog.visible, settings.get_window_mode(), root.gui_get_focus_owner(),
				_mode_shown(options)])
	await remove_main(main)
	var expected: Array[String] = ["asked", "says %d s" % KEEP_SECONDS, "went back"]
	return report(steps == expected, "A new mode: %s (%s)" % [steps, expected])


## Esc on the question goes back, and the controller's B too. Keep, reached with one press of the
## arrow towards it, keeps the mode: Settings holds it, the file has it, and the focus is back on
## the mode's row.
func _esc_and_b_go_back_and_keep_keeps() -> bool:
	var main: Node = await _new_main_with_defaults()
	await _open_options_in_the_main_menu(main)
	var options: Control = _options_in_the_main_menu(main)
	var steps: Array[String] = []
	var dialog: ConfirmationDialog = _keep_dialog(options)
	if dialog != null:
		await _choose_mode(options, GameSettings.WINDOW_BORDERLESS)
		await tap(KEY_ESCAPE)
		steps.append(_went_back_or_not(dialog, options, "Esc"))
		await _choose_mode(options, GameSettings.WINDOW_BORDERLESS)
		await tap_joypad(JOY_BUTTON_B)
		steps.append(_went_back_or_not(dialog, options, "B"))
		await _choose_mode(options, GameSettings.WINDOW_BORDERLESS)
		var ok: Button = dialog.get_ok_button()
		var cancel: Button = dialog.get_cancel_button()
		await tap(KEY_LEFT if ok.global_position.x < cancel.global_position.x else KEY_RIGHT)
		var on_keep: bool = dialog.gui_get_focus_owner() == ok
		await tap(KEY_ENTER)
		var kept: bool = (on_keep and not dialog.visible
				and settings.get_window_mode() == GameSettings.WINDOW_BORDERLESS
				and not settings.is_window_pending() and _file_holds(&"window_mode")
				and has_focus(options.get_node_or_null(^"%WindowModeOption")))
		steps.append("Keep kept" if kept else "(Keep reached %s; shows %s, mode %s, pending %s)"
				% [on_keep, dialog.visible, settings.get_window_mode(), settings.is_window_pending()])
	await remove_main(main)
	var expected: Array[String] = ["Esc went back", "B went back", "Keep kept"]
	return report(steps == expected, "On the question: %s (%s)" % [steps, expected])


## In a window, a size picked from the size list asks too, and Go back brings back the size kept
## before. The list may hold one size only on this screen, so the pick is handed to the list as the
## player's pick is.
func _a_new_window_size_asks_to_keep_it_too() -> bool:
	var main: Node = await _new_main_with_defaults()
	settings.preview_window_mode(GameSettings.WINDOW_WINDOWED)
	settings.keep_window()
	await _open_options_in_the_main_menu(main)
	var options: Control = _options_in_the_main_menu(main)
	var dialog: ConfirmationDialog = _keep_dialog(options)
	var list: OptionButton = options.get_node_or_null(^"%WindowSizeOption") as OptionButton \
			if options != null else null
	var asked: bool = false
	var went_back: bool = false
	var picked: Vector2i = Vector2i.ZERO
	if dialog != null and list != null and list.item_count > 0:
		await press_on(options, ^"%DisplayTab", KEY_ENTER)
		list.grab_focus()
		picked = settings.get_window_sizes_on_offer()[0]
		list.select(0)
		list.item_selected.emit(0)
		await wait_frames(2)
		asked = (dialog.visible and settings.get_window_size() == picked
				and settings.is_window_pending() and not _file_holds(&"window_size"))
		await tap(KEY_ENTER)
		went_back = (not dialog.visible
				and settings.get_window_size() == GameSettings.DEFAULT_WINDOW_SIZE
				and not settings.is_window_pending() and has_focus(list))
	await remove_main(main)
	return report(asked and went_back,
			"A new window size (%s) asks %s, and Go back brings back the size kept before %s"
			% [picked, asked, went_back])


## With no key, the question waits 10 s and goes back: a second before, it still asks; after them,
## the mode kept before is back. A key pressed meanwhile starts the 10 s again: 9 s after it, it
## still asks.
func _with_no_key_the_question_goes_back_after_10_s_and_a_key_restarts_them() -> bool:
	var main: Node = await _new_main_with_defaults()
	await _open_options_in_the_main_menu(main)
	var options: Control = _options_in_the_main_menu(main)
	var steps: Array[String] = []
	var dialog: ConfirmationDialog = _keep_dialog(options)
	if dialog != null:
		await _choose_mode(options, GameSettings.WINDOW_WINDOWED)
		await wait_frames((KEEP_SECONDS - 1) * FRAMES_A_SECOND)
		steps.append("asks at 9 s" if dialog.visible and settings.is_window_pending()
				else "(gone at 9 s)")
		await tap(KEY_LEFT)
		await wait_frames((KEEP_SECONDS - 1) * FRAMES_A_SECOND)
		steps.append("asks 9 s after a key" if dialog.visible and settings.is_window_pending()
				else "(gone 9 s after a key)")
		await wait_frames(2 * FRAMES_A_SECOND)
		steps.append(_went_back_or_not(dialog, options, "10 s"))
	await remove_main(main)
	var expected: Array[String] = ["asks at 9 s", "asks 9 s after a key", "10 s went back"]
	return report(steps == expected, "The question's time: %s (%s)" % [steps, expected])


## Crucifix's row is the first of the Controls tab's options (#340), and its switch says Hold, as
## Settings holds it. With the focus on it, Enter switches it to Toggle, the right arrow back to Hold
## and a click of the mouse to Toggle again; each time the row says what Settings holds. Controls'
## Reset, under the page, said yes to, brings Hold back.
func _the_crucifix_row_switches_between_hold_and_toggle() -> bool:
	var main: Node = await _new_main_with_defaults()
	var options: Control = await _open_controls_in_the_main_menu(main)
	var switch: CheckButton = _control_titled(options, CONTROL_OPTIONS,
			OptionsMenu.CRUCIFIX_TITLE) as CheckButton
	# Noted now: once the main scene is freed, the switch compares equal to null.
	var found: bool = switch != null
	var first_row: bool = false
	var steps: Array = []
	if found:
		first_row = switch.get_index() == 1
		steps.append(_crucifix_shown_and_held(switch))
		switch.grab_focus()
		await tap(KEY_ENTER)
		steps.append(_crucifix_shown_and_held(switch))
		await tap(KEY_RIGHT)
		steps.append(_crucifix_shown_and_held(switch))
		await _click_on(switch)
		steps.append(_crucifix_shown_and_held(switch))
		await _reset_through_the_question(options, ^"%ResetButton")
		steps.append(_crucifix_shown_and_held(switch))
	settings.set_input_profile(InputProfiles.DEFAULT_PROFILE)
	await remove_main(main)
	var hold: String = OptionsMenu.SWITCH_TEXT % OptionsMenu.HOLD_TEXT
	var toggle: String = OptionsMenu.SWITCH_TEXT % OptionsMenu.TOGGLE_TEXT
	var expected: Array = [[hold, false], [toggle, true], [hold, false], [toggle, true],
			[hold, false]]
	return report(found and first_row and steps == expected,
			("Crucifix: a switch titled %s %s, in the first row %s; shown and in Settings at the "
			+ "start, after Enter, right, a click and Reset: %s (%s)")
			% [OptionsMenu.CRUCIFIX_TITLE, found, first_row, steps, expected])


## Hold To Escape's switch is in the Controls tab (#340), in the row under Crucifix's, and shows the
## option off, as Settings holds it. With the focus on it, Enter turns the option on, the
## controller's A off again and a click of the mouse on again; each time the switch shows what
## Settings holds. Controls' Reset, under the page, with the option on, turns both off.
func _hold_to_escape_switches_with_keys_controller_and_mouse() -> bool:
	var main: Node = await _new_main_with_defaults()
	var options: Control = await _open_controls_in_the_main_menu(main)
	var switch: CheckButton = _control_titled(options, CONTROL_OPTIONS,
			OptionsMenu.HOLD_TO_ESCAPE_TITLE) as CheckButton
	# Noted now: once the main scene is freed, the switch compares equal to null.
	var found: bool = switch != null
	var second_row: bool = false
	var steps: Array = []
	if found:
		# Three cells a row: the second row's switch is the fifth cell.
		second_row = switch.get_index() == 4
		steps.append(_hold_to_escape_shown_and_held(switch))
		switch.grab_focus()
		await tap(KEY_ENTER)
		steps.append(_hold_to_escape_shown_and_held(switch))
		await tap_joypad(JOY_BUTTON_A)
		steps.append(_hold_to_escape_shown_and_held(switch))
		await _click_on(switch)
		steps.append(_hold_to_escape_shown_and_held(switch))
		await _reset_through_the_question(options, ^"%ResetButton")
		steps.append(_hold_to_escape_shown_and_held(switch))
	settings.set_input_profile(InputProfiles.DEFAULT_PROFILE)
	await remove_main(main)
	var expected: Array = [[false, false], [true, true], [false, false], [true, true], [false, false]]
	return report(found and second_row and steps == expected,
			("Hold To Escape: a switch titled %s %s, in the second row %s; shown and in "
			+ "Settings at the start, after Enter, A, a click and Reset: %s (%s)")
			% [OptionsMenu.HOLD_TO_ESCAPE_TITLE, found, second_row, steps, expected])


## Without the mouse, down the Controls tab's options (#340): Enter on the tab selects Crucifix's
## switch, the down arrow Hold To Escape's, the controller's D-pad down the vibration's slider, and
## the down arrow from Constant Vibration's switch, the last of them, goes on to the profile list.
func _the_down_arrow_and_the_d_pad_go_down_the_controls_options_into_the_profile() -> bool:
	var main: Node = await _new_main_with_defaults()
	var options: Control = await _open_controls_in_the_main_menu(main)
	var crucifix: Control = _control_titled(options, CONTROL_OPTIONS, OptionsMenu.CRUCIFIX_TITLE)
	var hold: Control = _control_titled(options, CONTROL_OPTIONS, OptionsMenu.HOLD_TO_ESCAPE_TITLE)
	var vibration: Control = _control_titled(options, CONTROL_OPTIONS, OptionsMenu.VIBRATION_TITLE)
	var constant: Control = _control_titled(options, CONTROL_OPTIONS,
			OptionsMenu.CONSTANT_VIBRATION_TITLE)
	var controls: Node = options.get_node_or_null(^"%ControlsMenu") if options != null else null
	var profile: Control = (controls.get_node_or_null(^"%ProfileOption") as Control
			if controls != null else null)
	var found: bool = (crucifix != null and hold != null and vibration != null and constant != null
			and profile != null)
	var steps: Array[bool] = []
	if found:
		steps.append(has_focus(crucifix))
		await tap(KEY_DOWN)
		steps.append(has_focus(hold))
		await tap_joypad(JOY_BUTTON_DPAD_DOWN)
		steps.append(has_focus(vibration))
		constant.grab_focus()
		await tap(KEY_DOWN)
		steps.append(has_focus(profile))
	await remove_main(main)
	return report(found and steps == [true, true, true, true],
			("Without the mouse: the four rows and the profile list found %s; Crucifix selected on "
			+ "entering, then Hold to escape, Vibration, and the profile list after Constant "
			+ "vibration: %s") % [found, steps])


## The screen fits the viewport with its tallest page, Controls since it took the controls' options
## (#340): from the heading to the prompts, it is inside the viewport's 1920 × 1080 px.
func _the_screen_fits_the_viewport_with_its_tallest_page() -> bool:
	var size_before: Vector2i = root.size
	var main: Node = await _new_main_with_defaults()
	var options: Control = await _open_controls_in_the_main_menu(main)
	var viewport_size: Vector2i = Vector2i(
			ProjectSettings.get_setting("display/window/size/viewport_width"),
			ProjectSettings.get_setting("display/window/size/viewport_height"))
	# Without a window the root is a square: it takes the viewport's size, and the layout follows.
	root.size = viewport_size
	await _settle()
	var rect: Rect2 = options.get_global_rect() if options != null else Rect2()
	var fits: bool = options != null and Rect2(Vector2.ZERO, viewport_size).encloses(rect)
	root.size = size_before
	await remove_main(main)
	return report(fits, "The screen on Controls, from %s to %s, inside %s: %s"
			% [rect.position, rect.end, viewport_size, fits])


## Show Hidden's switch is the accessibility grid's last row, after its title, and shows the option
## off, as Settings holds it. With the focus on it, Enter turns the option on, the controller's A
## off again and a click of the mouse on again; each time the switch shows what Settings holds.
## Reset, under the page, said yes to, with the option on, turns both off.
func _show_hidden_switches_with_keys_controller_and_mouse() -> bool:
	var main: Node = await _new_main_with_defaults()
	var options: Control = await _open_accessibility_in_the_main_menu(main)
	var switch: CheckButton = _accessibility_switch_titled(options, OptionsMenu.SHOW_HIDDEN_TITLE)
	# Noted now: once the main scene is freed, the switch compares equal to null.
	var found: bool = switch != null
	var last_row: bool = false
	var steps: Array = []
	if found:
		last_row = switch.get_index() == switch.get_parent().get_child_count() - 2
		steps.append(_show_hidden_shown_and_held(switch))
		switch.grab_focus()
		await tap(KEY_ENTER)
		steps.append(_show_hidden_shown_and_held(switch))
		await tap_joypad(JOY_BUTTON_A)
		steps.append(_show_hidden_shown_and_held(switch))
		await _click_on(switch)
		steps.append(_show_hidden_shown_and_held(switch))
		await _reset_through_the_question(options, ^"%ResetButton")
		steps.append(_show_hidden_shown_and_held(switch))
	await remove_main(main)
	var expected: Array = [[false, false], [true, true], [false, false], [true, true], [false, false]]
	return report(found and last_row and steps == expected,
			("Show Hidden: a switch titled %s %s, in the last row %s; shown and in Settings at the "
			+ "start, after Enter, A, a click and Reset: %s (%s)") % [OptionsMenu.SHOW_HIDDEN_TITLE,
			found, last_row, steps, expected])


## Without the mouse: Enter on the Accessibility tab selects Show Hidden's switch, its page's only
## row since the controls' options went to Controls (#340), and the controller's D-pad down goes on
## to Reset, under the page.
func _the_accessibility_tab_opens_on_show_hidden_and_the_d_pad_goes_on_to_reset() -> bool:
	var main: Node = await _new_main_with_defaults()
	var options: Control = await _open_accessibility_in_the_main_menu(main)
	var switch: CheckButton = _accessibility_switch_titled(options, OptionsMenu.SHOW_HIDDEN_TITLE)
	var only_row: bool = switch != null and switch.get_parent().get_child_count() == 3
	var selected: bool = false
	var went_on: bool = false
	if switch != null:
		selected = has_focus(switch)
		await tap_joypad(JOY_BUTTON_DPAD_DOWN)
		went_on = has_focus(options.get_node_or_null(^"%ResetButton"))
	await remove_main(main)
	return report(only_row and selected and went_on,
			("Without the mouse: Show hidden dangers the only row %s, selected on entering %s; the "
			+ "D-pad down from it selects Reset %s") % [only_row, selected, went_on])


## Under the pages, a bar of prompts: Reset on the left, after R's key, says RESET and the tab's name
## on each tab; Back on the right, after Esc's key, stays put as the tabs change. RESET ALL is not in
## the bar: the reset's question offers it.
func _the_prompt_bar_has_reset_naming_the_tab_left_and_back_right() -> bool:
	var main: Node = await _new_main_with_defaults()
	await _open_options_in_the_main_menu(main)
	var options: Control = _options_in_the_main_menu(main)
	var reset: Button = options.get_node_or_null(^"%ResetButton") as Button if options else null
	var back: Button = options.get_node_or_null(^"%BackButton") as Button if options else null
	var keys: Array[String] = []
	var texts: Array[String] = []
	var expected: Array[String] = []
	var back_at: Array[float] = []
	var sides: bool = false
	if reset != null and back != null:
		var middle: float = options.get_global_rect().get_center().x
		sides = (reset.get_global_rect().end.x < middle and back.global_position.x > middle
				and options.get_node_or_null(^"%ResetAllButton") == null)
		for prompt: Button in [reset, back]:
			var glyph: PromptGlyph = prompt.get_parent().get_child(0) as PromptGlyph
			keys.append(glyph.get_text() if glyph != null else "(no key)")
		for tab_name: String in PAGES:
			var tab: Button = options.get_node(NodePath("%" + tab_name + "Tab")) as Button
			tab.grab_focus()
			await wait_frames(2)
			texts.append(reset.text)
			expected.append("RESET " + tab.text)
			back_at.append(back.global_position.x)
	await remove_main(main)
	var still: bool = not back_at.is_empty() and back_at.all(
			func(x: float) -> bool: return is_equal_approx(x, back_at[0]))
	return report(sides and keys == ["R", "Escape"] and texts == expected and still,
			("Reset on the left and Back on the right, no RESET ALL %s; their keys %s; the Reset's "
			+ "texts %s (%s); Back stays put %s") % [sides, keys, texts, expected, still])


## Reset asks first, with CANCEL selected, so a press too many never resets: the question shows,
## and Music, at 30%, is still at 30%. Enter there (on CANCEL), Esc and B each shut it, leave Music
## as it was and put the focus back on Reset. The question has no time limit: 11 s on, it still asks.
func _a_reset_asks_first_with_cancel_selected_and_cancel_changes_nothing() -> bool:
	var main: Node = await _new_main_with_defaults()
	settings.set_volume(&"Music", 0.3)
	await _open_options_in_the_main_menu(main)
	var options: Control = _options_in_the_main_menu(main)
	var dialog: ConfirmationDialog = _reset_dialog(options)
	var reset: Control = options.get_node_or_null(^"%ResetButton") as Control if options else null
	var steps: Array[String] = []
	if dialog != null and reset != null:
		for how: String in ["Enter", "Esc", "B"]:
			await press_on(options, ^"%ResetButton", KEY_ENTER)
			var asked: bool = (dialog.visible
					and dialog.gui_get_focus_owner() == dialog.get_cancel_button()
					and is_equal_approx(settings.get_volume(&"Music"), 0.3))
			match how:
				"Enter":
					await tap(KEY_ENTER)
				"Esc":
					await tap(KEY_ESCAPE)
				"B":
					await tap_joypad(JOY_BUTTON_B)
			await wait_frames(2)
			var unchanged: bool = (not dialog.visible and has_focus(reset)
					and is_equal_approx(settings.get_volume(&"Music"), 0.3))
			steps.append("%s: asked %s, nothing changed %s" % [how, asked, unchanged])
		await press_on(options, ^"%ResetButton", KEY_ENTER)
		await wait_frames((KEEP_SECONDS + 1) * FRAMES_A_SECOND)
		steps.append("still asks after %d s %s" % [KEEP_SECONDS + 1, dialog.visible])
		await tap(KEY_ESCAPE)
	await remove_main(main)
	var expected: Array[String] = ["Enter: asked true, nothing changed true",
			"Esc: asked true, nothing changed true", "B: asked true, nothing changed true",
			"still asks after %d s true" % (KEEP_SECONDS + 1)]
	return report(steps == expected, "Reset's question: %s (%s)" % [steps, expected])


## R, or the controller's Y, asks to reset the tab from anywhere on the screen, as Reset does: from
## the first volume's row, the question offers RESET AUDIO, R again while it asks changes nothing,
## and Esc puts the focus back on the row;
## from the Display tab, Y has it offer RESET DISPLAY, and B puts the focus back on the tab.
func _r_or_y_asks_to_reset_from_anywhere_and_the_focus_comes_back() -> bool:
	var main: Node = await _new_main_with_defaults()
	await _open_options_in_the_main_menu(main)
	var options: Control = _options_in_the_main_menu(main)
	var dialog: ConfirmationDialog = _reset_dialog(options)
	var steps: Array[String] = []
	if dialog != null:
		await tap(KEY_DOWN)
		var row: Control = _slider(options, GameSettings.BUSES[0])
		await tap(KEY_R)
		steps.append("R: %s" % _asked_about(dialog))
		await tap(KEY_R)
		steps.append("R again: %s" % _asked_about(dialog))
		await tap(KEY_ESCAPE)
		await wait_frames(2)
		steps.append("Esc: back on the row %s" % has_focus(row))
		var tab: Control = options.get_node(^"%DisplayTab") as Control
		tab.grab_focus()
		await wait_frames(2)
		await tap_joypad(JOY_BUTTON_Y)
		steps.append("Y: %s" % _asked_about(dialog))
		await tap_joypad(JOY_BUTTON_B)
		await wait_frames(2)
		steps.append("B: back on the tab %s" % has_focus(tab))
	await remove_main(main)
	var expected: Array[String] = ["R: RESET AUDIO, CANCEL selected",
			"R again: RESET AUDIO, CANCEL selected", "Esc: back on the row true",
			"Y: RESET DISPLAY, CANCEL selected", "B: back on the tab true"]
	return report(steps == expected, "R and Y: %s (%s)" % [steps, expected])


## The reset's question leaves room for the crosses beside each answer: with the longest tab's name,
## Accessibility's, the two crosses beside each answer, selected in turn, cover no other answer.
func _the_question_s_crosses_never_cover_another_answer() -> bool:
	var main: Node = await _new_main_with_defaults()
	var options: Control = await _open_accessibility_in_the_main_menu(main)
	var dialog: ConfirmationDialog = _reset_dialog(options)
	var clear: Array[String] = []
	if dialog != null:
		await press_on(options, ^"%ResetButton", KEY_ENTER)
		var answers: Array[Button] = []
		for child: Node in dialog.get_ok_button().get_parent().get_children():
			if child is Button:
				answers.append(child as Button)
		for answer: Button in answers:
			answer.grab_focus()
			await wait_frames(2)
			var crosses: Array[Rect2] = []
			for cross: Node in dialog.get_node(^"Crosses").get_children():
				if cross is Control and (cross as Control).visible:
					crosses.append((cross as Control).get_global_rect())
			var covered: Array[String] = []
			for other: Button in answers:
				for cross: Rect2 in crosses:
					if other != answer and cross.intersects(other.get_global_rect()):
						covered.append(other.text)
			clear.append("%s: %d crosses, covering %s" % [answer.text, crosses.size(), covered])
		await tap(KEY_ESCAPE)
	await remove_main(main)
	var expected: Array[String] = []
	for answer: String in clear:
		expected.append(answer.get_slice(":", 0) + ": 2 crosses, covering []")
	return report(clear.size() == 3 and clear == expected,
			"The question's answers, each selected: %s (%s)" % [clear, expected])


## Each tab's Reset, said yes to, brings back the rows the tab shows and no others, and the focus
## stays on Reset. Every row starts away from its default; then, tab by tab, the rows back at their
## defaults are those of the tabs reset so far, row by row. Controls' Reset brings back its options
## with the profile, the gamepad's buttons and the custom bindings; Accessibility's, only Show hidden
## dangers.
func _each_tab_s_reset_brings_back_only_the_rows_it_shows() -> bool:
	var main: Node = await _new_main_with_defaults()
	_move_every_row_off_its_default()
	await _open_options_in_the_main_menu(main)
	var options: Control = _options_in_the_main_menu(main)
	var reset: Control = options.get_node_or_null(^"%ResetButton") as Control if options else null
	var steps: Array = []
	var expected: Array = []
	var done: Array[String] = []
	if reset != null:
		for tab_name: String in PAGES:
			await press_on(options, NodePath("%" + tab_name + "Tab"), KEY_ENTER)
			var asked: bool = await _reset_through_the_question(options, ^"%ResetButton")
			done.append_array(_rows_of(tab_name))
			steps.append([tab_name, asked, has_focus(reset), _rows_at_default()])
			expected.append([tab_name, true, true, done.duplicate()])
		_move_every_row_off_its_default()
		await press_on(options, ^"%AccessibilityTab", KEY_ENTER)
		await _reset_through_the_question(options, ^"%ResetButton")
		steps.append(["Accessibility again", _rows_at_default()])
		expected.append(["Accessibility again", _rows_of("Accessibility")])
	settings.reset_custom_bindings()
	settings.set_input_profile(InputProfiles.DEFAULT_PROFILE)
	await remove_main(main)
	return report(steps == expected, "Tab by tab, [tab, asked, focus on Reset, rows at their "
			+ "defaults]: %s (%s)" % [steps, expected])


## A reset that changes the window's mode asks next whether to keep it, as a mode picked from the
## list does: with Windowed kept, Display's Reset shows the default mode, with the question and Go
## back selected; Go back brings Windowed back, and the focus is on Reset. Reset again and Keep keep
## the default mode, saved, with the focus on Reset.
func _a_reset_that_changes_the_window_asks_to_keep_it() -> bool:
	var main: Node = await _new_main_with_defaults()
	settings.preview_window_mode(GameSettings.WINDOW_WINDOWED)
	settings.keep_window()
	await _open_options_in_the_main_menu(main)
	var options: Control = _options_in_the_main_menu(main)
	var keep: ConfirmationDialog = _keep_dialog(options)
	var reset: Control = options.get_node_or_null(^"%ResetButton") as Control if options else null
	var steps: Array[String] = []
	if keep != null and reset != null:
		await press_on(options, ^"%DisplayTab", KEY_ENTER)
		await _reset_through_the_question(options, ^"%ResetButton")
		var asked: bool = (keep.visible and keep.gui_get_focus_owner() == keep.get_cancel_button()
				and settings.get_window_mode() == GameSettings.DEFAULT_WINDOW_MODE
				and settings.is_window_pending())
		steps.append("asked to keep %s" % asked)
		await tap(KEY_ENTER)
		steps.append("Go back: windowed again %s, focus on Reset %s" % [
				settings.get_window_mode() == GameSettings.WINDOW_WINDOWED
				and not settings.is_window_pending() and not keep.visible, has_focus(reset)])
		await _reset_through_the_question(options, ^"%ResetButton")
		var ok: Button = keep.get_ok_button()
		var cancel: Button = keep.get_cancel_button()
		await tap(KEY_LEFT if ok.global_position.x < cancel.global_position.x else KEY_RIGHT)
		await tap(KEY_ENTER)
		steps.append("Keep: the default kept %s, focus on Reset %s" % [
				settings.get_window_mode() == GameSettings.DEFAULT_WINDOW_MODE
				and not settings.is_window_pending() and not _file_holds(&"window_mode")
				and not keep.visible, has_focus(reset)])
	await remove_main(main)
	var expected: Array[String] = ["asked to keep true",
			"Go back: windowed again true, focus on Reset true",
			"Keep: the default kept true, focus on Reset true"]
	return report(steps == expected, "A reset that changes the mode: %s (%s)" % [steps, expected])


## A reset that changes only what the screen does not show, the window's size in full screen, asks
## nothing and keeps the default size at once: with 1280 × 720 kept in full screen, Display's Reset
## leaves no question, nothing being tried, the file without the size and the focus on Reset.
func _a_reset_the_screen_does_not_show_asks_nothing() -> bool:
	var main: Node = await _new_main_with_defaults()
	settings.preview_window_size(Vector2i(1280, 720))
	settings.keep_window()
	await _open_options_in_the_main_menu(main)
	var options: Control = _options_in_the_main_menu(main)
	var keep: ConfirmationDialog = _keep_dialog(options)
	var reset: Control = options.get_node_or_null(^"%ResetButton") as Control if options else null
	var asked: bool = false
	var outcome: String = ""
	if keep != null and reset != null:
		await press_on(options, ^"%DisplayTab", KEY_ENTER)
		asked = await _reset_through_the_question(options, ^"%ResetButton")
		outcome = "Keep? %s, tried %s, size saved %s, focus on Reset %s" % [keep.visible,
				settings.is_window_pending(), _file_holds(&"window_size"), has_focus(reset)]
		if keep.visible:
			await tap(KEY_ENTER)
	await remove_main(main)
	var expected: String = "Keep? false, tried false, size saved false, focus on Reset true"
	return report(asked and outcome == expected,
			"A reset of the size in full screen: asked first %s; %s (%s)" % [asked, outcome, expected])


## RESET ALL, in the question Reset asks, said yes to, brings back every default, the controls too,
## in Settings and on the screen: the profile, the gamepad's buttons and the custom bindings. The
## question offers, away from CANCEL, the tab's RESET and then RESET ALL. The mode it changes is
## asked about next, and Keep keeps it; the focus is then back on Reset.
func _reset_all_brings_back_every_default_the_controls_too() -> bool:
	var main: Node = await _new_main_with_defaults()
	_move_every_row_off_its_default()
	settings.preview_window_mode(GameSettings.WINDOW_WINDOWED)
	settings.keep_window()
	await _open_options_in_the_main_menu(main)
	var options: Control = _options_in_the_main_menu(main)
	var keep: ConfirmationDialog = _keep_dialog(options)
	var asked: bool = await _reset_all_through_the_question(options)
	var keep_asked: bool = keep != null and keep.visible
	if keep_asked:
		var ok: Button = keep.get_ok_button()
		var cancel: Button = keep.get_cancel_button()
		await tap(KEY_LEFT if ok.global_position.x < cancel.global_position.x else KEY_RIGHT)
		await tap(KEY_ENTER)
	var in_settings: bool = (_tabs_at_default().size() == PAGES.size()
			and settings.get_window_mode() == GameSettings.DEFAULT_WINDOW_MODE
			and not settings.is_window_pending())
	var music: HSlider = _slider(options, &"Music")
	var profiles: OptionButton = options.get_node_or_null(^"%ControlsMenu/%ProfileOption") \
			as OptionButton if options != null else null
	var on_screen: bool = (music != null and _value_label(music) == "100%"
			and _mode_shown(options) == GameSettings.DEFAULT_WINDOW_MODE
			and _size_enabled(options) == false
			and _fps_cap_shown(options) == GameSettings.DEFAULT_FPS_CAP
			and profiles != null and profiles.selected
					== InputProfiles.PROFILES.keys().find(InputProfiles.DEFAULT_PROFILE))
	var focus_back: bool = has_focus(options.get_node_or_null(^"%ResetButton"))
	settings.reset_custom_bindings()
	settings.set_input_profile(InputProfiles.DEFAULT_PROFILE)
	await remove_main(main)
	return report(asked and keep_asked and in_settings and on_screen and focus_back,
			("RESET ALL: asked with CANCEL selected and the answers in order %s, then to keep the "
			+ "mode %s; the defaults in Settings %s, on the screen %s; the focus on Reset %s")
			% [asked, keep_asked, in_settings, on_screen, focus_back])


## Back is pressed with the focus on it; Esc and B on the tab the screen opens on, and on a page,
## on Display's first row. The counter gets Esc only if nothing in the main scene handled it.
func _back_esc_and_b_close_the_screen_onto_options() -> bool:
	var back_counter: BackCounter = BackCounter.new()
	root.add_child(back_counter)
	var main: Node = await _new_main_with_defaults()
	var outcomes: PackedStringArray = []
	var all_right: bool = true
	for way: String in ["Back", "Esc", "B", "Esc on a page", "B on a page"]:
		await _open_options_in_the_main_menu(main)
		var options: Control = _options_in_the_main_menu(main)
		if way.ends_with("on a page"):
			await press_on(options, ^"%DisplayTab", KEY_ENTER)
		match way:
			"Back":
				await press_on(options, ^"%BackButton", KEY_ENTER)
			"Esc", "Esc on a page":
				await tap(KEY_ESCAPE)
			"B", "B on a page":
				await tap_joypad(JOY_BUTTON_B)
		var closed: bool = (not _shows(options)
				and _shows(main_menu_node(main, ^"%MainPanel") as Control)
				and has_focus(main_menu_node(main, ^"%OptionsButton")))
		all_right = all_right and closed
		outcomes.append("%s %s" % [way, closed])
	var stopped: bool = back_counter.presses == 0
	await remove_main(main)
	back_counter.queue_free()
	return report(all_right and stopped,
			"Closed onto the Options button: %s; Esc and B stopped at the screen %s"
			% [", ".join(outcomes), stopped])


## Options is the button below Resume, and the up arrow goes back to Resume. Esc and B on the
## screen go back to the pause, which stays; then Esc on the pause resumes.
func _in_the_pause_esc_and_b_go_back_to_the_pause() -> bool:
	var main: Node = await _new_main_with_defaults()
	await tap(KEY_ENTER)
	await tap(KEY_ENTER)
	await tap(KEY_ESCAPE)
	var outcomes: PackedStringArray = []
	var all_right: bool = paused
	for way: String in ["Esc", "B"]:
		await tap(KEY_DOWN)
		if not has_focus(pause_node(main, ^"%OptionsButton")):
			all_right = false
			outcomes.append("%s: Options not below Resume" % way)
			break
		await tap(KEY_ENTER)
		var options: Control = _options_in_the_pause(main)
		var opened: bool = _shows(options)
		if way == "Esc":
			await tap(KEY_ESCAPE)
		else:
			await tap_joypad(JOY_BUTTON_B)
		var back: bool = (opened and paused and not _shows(options)
				and has_focus(pause_node(main, ^"%OptionsButton")))
		all_right = all_right and back
		outcomes.append("%s %s" % [way, back])
		await tap(KEY_UP)
	await tap(KEY_ESCAPE)
	var resumed: bool = not paused
	await remove_main(main)
	return report(all_right and resumed,
			("In the pause, the screen opens and goes back to the pause, still paused: %s; Esc "
			+ "resumes %s") % [", ".join(outcomes), resumed])


## Start resumes the game from the screen; the next pause opens on Resume, not on the screen.
func _a_pause_left_from_the_options_opens_on_its_own_panel() -> bool:
	var main: Node = await _new_main_with_defaults()
	await tap(KEY_ENTER)
	await tap(KEY_ENTER)
	await tap(KEY_ESCAPE)
	await press_on(main.get_node_or_null(^"%PauseMenu"), ^"%OptionsButton", KEY_ENTER)
	var opened: bool = _shows(_options_in_the_pause(main))
	await tap_joypad(JOY_BUTTON_START)
	var resumed: bool = opened and not paused
	await tap(KEY_ESCAPE)
	var own_panel: bool = (paused and not _shows(_options_in_the_pause(main))
			and has_focus(pause_node(main, ^"%ResumeButton")))
	await remove_main(main)
	return report(resumed and own_panel,
			"Start from the screen resumes %s; the next pause opens on Resume %s"
			% [resumed, own_panel])


func _the_options_text_takes_its_size_from_the_ui_theme() -> bool:
	var main: Node = await _new_main_with_defaults()
	var expected: int = theme_font_size()
	var texts: Array[Control] = texts_in(_options_in_the_main_menu(main))
	var other_sizes: Array[String] = off_size(texts, expected)
	await remove_main(main)
	return report(expected > 0 and texts.size() > 0 and other_sizes.is_empty(),
			"Options text size: theme %d px; %d labels and buttons, off the theme: %s"
			% [expected, texts.size(), other_sizes])


## On Display's page, Enter on the frame rate list opens it; Esc closes the list, with the screen
## still open and the list still selected; the next Esc closes the screen.
func _esc_with_a_list_open_closes_the_list_and_then_the_screen() -> bool:
	var main: Node = await _new_main_with_defaults()
	await _open_options_in_the_main_menu(main)
	var options: Control = _options_in_the_main_menu(main)
	var steps: Array[String] = []
	var list: OptionButton = options.get_node_or_null(^"%FpsCapOption") as OptionButton \
			if options != null else null
	if list != null:
		await press_on(options, ^"%DisplayTab", KEY_ENTER)
		await press_on(options, ^"%FpsCapOption", KEY_ENTER)
		steps.append("list open" if list.get_popup().visible else "(list shut)")
		await tap(KEY_ESCAPE)
		steps.append("list shut" if not list.get_popup().visible else "(list open)")
		steps.append("screen open, list selected" if _shows(options) and has_focus(list)
				else "(screen open %s, list selected %s)" % [_shows(options), has_focus(list)])
		await tap(KEY_ESCAPE)
		steps.append("screen shut" if not _shows(options) else "(screen open)")
	await remove_main(main)
	var expected: Array[String] = ["list open", "list shut", "screen open, list selected",
			"screen shut"]
	return report(steps == expected, "Esc with the frame rate list open: %s (%s)" % [steps, expected])


## Each tab's place and size, as each tab in turn is selected with the arrows, stay what they were
## with Audio selected: the selected look changes the colour and adds a line under it, never the
## width.
func _the_tabs_keep_their_places_as_the_selection_moves() -> bool:
	var main: Node = await _new_main_with_defaults()
	await _open_options_in_the_main_menu(main)
	var options: Control = _options_in_the_main_menu(main)
	var tabs: Node = options.get_node_or_null(^"%Tabs") if options != null else null
	var found: bool = tabs != null
	var moved: Array[String] = []
	if found:
		var first: Array[Rect2] = _tab_rects(tabs)
		for _tab: int in tabs.get_child_count():
			await tap(KEY_RIGHT)
			if _tab_rects(tabs) != first:
				moved.append("%s selected: %s, was %s" % [root.gui_get_focus_owner().name,
						_tab_rects(tabs), first])
	await remove_main(main)
	return report(found and moved.is_empty(), "The tabs moved as the selection did: %s" % [moved])


## Each description, on the line under the pages, takes no more lines than the screen keeps room for;
## and a description that wraps onto all those lines leaves Reset where it is with none.
func _each_description_fits_and_two_lines_leave_the_screen_still() -> bool:
	var main: Node = await _new_main_with_defaults()
	await _open_options_in_the_main_menu(main)
	var options: Control = _options_in_the_main_menu(main)
	var line: Label = options.get_node_or_null(^"%Description") as Label if options != null else null
	var reset: Control = options.get_node_or_null(^"%ResetButton") as Control if options != null else null
	var too_long: Array[String] = []
	var reset_moved: float = NAN
	if line != null and reset != null:
		var descriptions: Array[String] = [OptionsMenu.WINDOW_MODE_DESCRIPTION,
				OptionsMenu.WINDOW_SIZE_DESCRIPTION, OptionsMenu.WINDOW_SIZE_IN_FULLSCREEN_DESCRIPTION,
				OptionsMenu.VSYNC_DESCRIPTION, OptionsMenu.FPS_CAP_DESCRIPTION,
				OptionsMenu.SCREEN_SHAKE_DESCRIPTION, OptionsMenu.VIBRATION_DESCRIPTION,
				OptionsMenu.CONSTANT_VIBRATION_DESCRIPTION, OptionsMenu.HOLD_TO_ESCAPE_DESCRIPTION,
				OptionsMenu.SHOW_HIDDEN_DESCRIPTION]
		descriptions.append_array(OptionsMenu.BUS_DESCRIPTIONS.values())
		for description: String in descriptions:
			line.text = description
			if line.get_line_count() > OptionsMenu.DESCRIPTION_LINES:
				too_long.append("%s (%d lines)" % [description, line.get_line_count()])
		line.text = ""
		await process_frame
		var reset_y: float = reset.global_position.y
		line.text = _wrapped_text(line, OptionsMenu.DESCRIPTION_LINES)
		await process_frame
		reset_moved = reset.global_position.y - reset_y
		if line.get_line_count() != OptionsMenu.DESCRIPTION_LINES:
			too_long.append("(the test's text took %d lines)" % line.get_line_count())
	await remove_main(main)
	return report(too_long.is_empty() and is_zero_approx(reset_moved),
			"Descriptions longer than the room: %s; Reset moved %.1f px with two lines"
			% [too_long, reset_moved])


## Every description the screen keeps for its rows, the switches' included, which the case above
## does not list, takes no more lines than the screen keeps room for.
func _every_description_the_screen_holds_fits() -> bool:
	var main: Node = await _new_main_with_defaults()
	await _open_options_in_the_main_menu(main)
	var options: Control = _options_in_the_main_menu(main)
	var line: Label = options.get_node_or_null(^"%Description") as Label if options != null else null
	var held: Dictionary = options.get(&"_descriptions") if options != null else {}
	var too_long: Array[String] = []
	var measured: bool = line != null and held.size() > 0
	if measured:
		for description: String in held.values():
			line.text = description
			if line.get_line_count() > OptionsMenu.DESCRIPTION_LINES:
				too_long.append("%s (%d lines)" % [description, line.get_line_count()])
		line.text = ""
	await remove_main(main)
	return report(measured and too_long.is_empty(),
			"Of the %d descriptions the screen holds, longer than the room: %s" % [held.size(), too_long])


## Reduce motion's description names each thing the option stills: the camera, in the cutscenes and
## in conversations, and the smoke behind the answer pointed at on the wheel.
func _reduce_motion_s_description_names_what_it_stills() -> bool:
	var text: String = OptionsMenu.REDUCE_MOTION_DESCRIPTION
	var names: bool = text.contains("camera") and text.contains("smoke behind the answers")
	return report(names, "Reduce motion's description names the camera and the answers' smoke: \"%s\""
			% text)


## One paragraph that wraps onto lines lines of label, at its width, as a long description does: words
## are added until one more would start another line. At most MAX_WORDS words.
func _wrapped_text(label: Label, lines: int) -> String:
	const MAX_WORDS: int = 1000
	var text: String = "word"
	for _word: int in MAX_WORDS:
		label.text = text + " word"
		if label.get_line_count() > lines:
			break
		text = label.text
	return text


## Each tab's global rect, in the tabs' order.
func _tab_rects(tabs: Node) -> Array[Rect2]:
	var rects: Array[Rect2] = []
	for tab: Node in tabs.get_children():
		rects.append((tab as Control).get_global_rect())
	return rects


## A main scene, with Settings back to the defaults, in the test file. The screen reads Settings when
## it opens, so the reset can come after the scene is made.
func _new_main_with_defaults() -> Node:
	var main: Node = await new_main()
	if settings != null:
		settings.reset_to_defaults()
	return main


func _open_options_in_the_main_menu(main: Node) -> void:
	await press_on(main.get_node_or_null(^"%MainMenu"), ^"%OptionsButton", KEY_ENTER)


func _options_in_the_main_menu(main: Node) -> Control:
	return main_menu_node(main, ^"%OptionsMenu") as Control


## Opens the options from the main menu and, as the player does, goes into Accessibility's page with
## Enter on its tab; hands back the options screen.
func _open_accessibility_in_the_main_menu(main: Node) -> Control:
	await _open_options_in_the_main_menu(main)
	var options: Control = _options_in_the_main_menu(main)
	await press_on(options, ^"%AccessibilityTab", KEY_ENTER)
	return options


## Opens the options from the main menu and goes into Controls' page with Enter on its tab, as the
## player does; hands back the options screen.
func _open_controls_in_the_main_menu(main: Node) -> Control:
	await _open_options_in_the_main_menu(main)
	var options: Control = _options_in_the_main_menu(main)
	await press_on(options, ^"%ControlsTab", KEY_ENTER)
	return options


## The text on the line under the pages.
func _description(options: Node) -> String:
	var line: Label = options.get_node_or_null(^"%Description") as Label
	return line.text if line != null else "(no description line)"


## The name of the focused tab, as "Display", if its page shows and no other does, and it alone has
## the selected look; otherwise what is off.
func _tab_and_page_shown(options: Node) -> String:
	var focused: Control = root.gui_get_focus_owner()
	var focused_tab: String = "(none)"
	var shown: Array[String] = []
	var selected: Array[String] = []
	for tab_name: String in PAGES:
		var tab: Button = options.get_node_or_null(NodePath("%" + tab_name + "Tab")) as Button
		var page: Control = options.get_node_or_null(PAGES[tab_name]) as Control
		if tab == null or page == null:
			return "(no %s tab or page)" % tab_name
		if tab == focused:
			focused_tab = tab_name
		if page.is_visible_in_tree():
			shown.append(tab_name)
		if tab.theme_type_variation == OptionsMenu.SELECTED_TAB:
			selected.append(tab_name)
	if shown == [focused_tab] and selected == [focused_tab]:
		return focused_tab
	return "(focus on %s, pages shown %s, tabs selected %s)" % [focused_tab, shown, selected]


## The first control of the page of the tab named tab_name, where Down from the tab goes.
func _first_row_control(options: Node, tab_name: String) -> Control:
	if tab_name == "Controls":
		return _control_titled(options as Control, CONTROL_OPTIONS, OptionsMenu.CRUCIFIX_TITLE)
	return _slider(options, GameSettings.BUSES[0])


## Waits SETTLE_FRAMES frames, for the main menu's crosses and the layout to settle.
func _settle() -> void:
	for _frame: int in SETTLE_FRAMES:
		await process_frame


## Whether the band of options shows and covers the middle of each of controls.
func _band_covers(options: OptionsMenu, controls: Array) -> bool:
	var area: Rect2 = options.highlight_rect()
	if not area.has_area():
		return false
	for control: Control in controls:
		if control == null or not area.has_point(control.get_global_rect().get_center()):
			return false
	return true


## Whether the main menu's crosses show, either of them.
func _crosses_show(main: Node) -> bool:
	var crosses: Node = main_menu_node(main, ^"Crosses")
	if crosses == null:
		return false
	for cross: Node in crosses.get_children():
		if cross is CanvasItem and (cross as CanvasItem).visible:
			return true
	return false


func _options_in_the_pause(main: Node) -> Control:
	return pause_node(main, ^"%OptionsMenu") as Control


func _shows(control: Control) -> bool:
	return control != null and control.is_visible_in_tree()


## Whether the check button at path is on; null if there is no such button.
func _is_pressed(options: Control, path: NodePath) -> Variant:
	var check: CheckButton = options.get_node_or_null(path) as CheckButton if options else null
	return check.button_pressed if check != null else null


## The volume sliders, in the order of GameSettings.BUSES.
func _sliders(options: Control) -> Array[HSlider]:
	var sliders: Array[HSlider] = []
	var volumes: Node = options.get_node_or_null(^"%Volumes") if options != null else null
	if volumes != null:
		for child: Node in volumes.get_children():
			if child is HSlider:
				sliders.append(child as HSlider)
	return sliders


func _slider(options: Control, bus: StringName) -> HSlider:
	var sliders: Array[HSlider] = _sliders(options)
	var index: int = GameSettings.BUSES.find(bus)
	return sliders[index] if index >= 0 and index < sliders.size() else null


## The text of the label after the slider, which shows its volume.
func _value_label(slider: HSlider) -> String:
	if slider == null or slider.get_index() + 1 >= slider.get_parent().get_child_count():
		return ""
	var after: Node = slider.get_parent().get_child(slider.get_index() + 1)
	return (after as Label).text if after is Label else ""


## The switch after the label titled title in the accessibility grid; null if there is none.
func _accessibility_switch_titled(options: Control, title: String) -> CheckButton:
	var grid: Node = options.get_node_or_null(^"%Accessibility") if options != null else null
	if grid == null:
		return null
	for child: Node in grid.get_children():
		var titled: bool = child is Label and (child as Label).text == title
		if titled and child.get_index() + 1 < grid.get_child_count():
			return grid.get_child(child.get_index() + 1) as CheckButton
	return null


## Whether the switch shows the option on, and whether Settings holds it on. Untyped, as the case's
## expected steps are.
func _hold_to_escape_shown_and_held(switch: CheckButton) -> Array:
	return [switch.button_pressed, settings.is_hold_to_escape_on()]


## The word the crucifix's row shows, and whether Settings holds the toggle on. Untyped, as the
## case's expected steps are.
func _crucifix_shown_and_held(switch: CheckButton) -> Array:
	return [_word_after(switch), settings.is_crucifix_toggle_on()]


## Whether the switch shows Show Hidden on, and whether Settings holds it on, as above.
func _show_hidden_shown_and_held(switch: CheckButton) -> Array:
	return [switch.button_pressed, settings.is_show_hidden_on()]


## The mouse moves onto the middle of control, with no button down.
func _point_at(control: Control) -> void:
	await _move_mouse_to(control.get_global_rect().get_center())


## The mouse moves to at, on the screen, with the buttons in button_mask held down.
func _move_mouse_to(at: Vector2, button_mask: int = 0) -> void:
	var motion: InputEventMouseMotion = InputEventMouseMotion.new()
	motion.position = at
	motion.global_position = at
	motion.relative = at - _mouse_at
	motion.button_mask = button_mask
	_mouse_at = at
	root.push_input(motion, true)
	await process_frame
	await process_frame


## The controls under page that can take the focus, in the tree's order: its options.
func _focusable_in(page: Control) -> Array[Control]:
	var controls: Array[Control] = []
	for node: Node in page.find_children("*", "Control", true, false):
		var control: Control = node as Control
		if control.focus_mode != Control.FOCUS_NONE and control.is_visible_in_tree():
			controls.append(control)
	return controls


## The cells of control's row: its grid row's, its box's, or control alone.
func _row_parts(control: Control) -> Array[Control]:
	var parts: Array[Control] = []
	var grid: GridContainer = control.get_parent() as GridContainer
	if grid != null:
		var first: int = control.get_index() - control.get_index() % grid.columns
		for index: int in range(first, mini(first + grid.columns, grid.get_child_count())):
			parts.append(grid.get_child(index) as Control)
	elif control.get_parent() is HBoxContainer:
		for child: Node in control.get_parent().get_children():
			parts.append(child as Control)
	else:
		parts.append(control)
	return parts


## Whether the band shows on control's row, control holds the focus with its focus look, and kept.
func _shown_and_kept(band: OptionsMenu, control: Control, kept: bool) -> String:
	if not (has_focus(control) and _band_covers(band, [control]) and control.has_focus(true)):
		return "not shown on %s" % control.name
	return "shown, kept" if kept else "shown, but acted"


## A click of the left mouse button in the middle of control, handed to the screen where the control
## is drawn, as a real click lands.
func _click_on(control: Control) -> void:
	await _click_at(control.get_global_rect().get_center())


## A click of the left mouse button at at, on the screen.
func _click_at(at: Vector2) -> void:
	for pressed: bool in [true, false]:
		await _press_at(at, pressed)


## The left mouse button goes down, or comes up, at at, on the screen.
func _press_at(at: Vector2, pressed: bool) -> void:
	root.push_input(mouse_event(MOUSE_BUTTON_LEFT, pressed, at), true)
	await process_frame


## The cap the frame rate list shows; empty if none.
func _fps_cap_shown(options: Control) -> StringName:
	var list: OptionButton = null
	if options != null:
		list = options.get_node_or_null(^"%FpsCapOption") as OptionButton
	if list == null or list.selected < 0:
		return &""
	return GameSettings.FPS_CAPS[list.selected]


## The mode the display mode list shows, by the order of GameSettings.WINDOW_MODES; null if none.
func _mode_shown(options: Control) -> Variant:
	var list: OptionButton = options.get_node_or_null(^"%WindowModeOption") as OptionButton \
			if options != null else null
	if list == null or list.selected < 0:
		return null
	return GameSettings.WINDOW_MODES.keys()[list.selected]


## Whether the window size list can be used; null if there is no such list.
func _size_enabled(options: Control) -> Variant:
	var list: OptionButton = options.get_node_or_null(^"%WindowSizeOption") as OptionButton \
			if options != null else null
	return not list.disabled if list != null else null


## The texts of the list at path, in order; empty if there is no such list.
func _items(options: Control, path: NodePath) -> Array[String]:
	var texts: Array[String] = []
	var list: OptionButton = options.get_node_or_null(path) as OptionButton if options != null else null
	if list != null:
		for index: int in list.item_count:
			texts.append(list.get_item_text(index))
	return texts


## The question that asks whether to keep a new mode or size; null if there is none.
func _keep_dialog(options: Control) -> ConfirmationDialog:
	return options.get_node_or_null(^"%KeepDisplayDialog") as ConfirmationDialog \
			if options != null else null


## The question a reset asks first; null if there is none.
func _reset_dialog(options: Control) -> ConfirmationDialog:
	return options.get_node_or_null(^"%ResetDialog") as ConfirmationDialog \
			if options != null else null


## As the player does: Enter on the reset button at path, then the arrow to RESET and Enter, which
## says yes to the question. Hands back whether the question showed with CANCEL selected.
func _reset_through_the_question(options: Control, path: NodePath) -> bool:
	await press_on(options, path, KEY_ENTER)
	var dialog: ConfirmationDialog = _reset_dialog(options)
	if dialog == null or not dialog.visible:
		return false
	var on_cancel: bool = dialog.gui_get_focus_owner() == dialog.get_cancel_button()
	var ok: Button = dialog.get_ok_button()
	var cancel: Button = dialog.get_cancel_button()
	await tap(KEY_LEFT if ok.global_position.x < cancel.global_position.x else KEY_RIGHT)
	await tap(KEY_ENTER)
	await wait_frames(2)
	return on_cancel


## As the player does: Enter on Reset, then the arrow twice, past the tab's RESET, to RESET ALL and
## Enter. Hands back whether the question showed with CANCEL selected, its three answers in order
## away from it (CANCEL, the tab's RESET, RESET ALL) and RESET ALL selected before Enter.
func _reset_all_through_the_question(options: Control) -> bool:
	await press_on(options, ^"%ResetButton", KEY_ENTER)
	var dialog: ConfirmationDialog = _reset_dialog(options)
	if dialog == null or not dialog.visible:
		return false
	var on_cancel: bool = dialog.gui_get_focus_owner() == dialog.get_cancel_button()
	var reset_all: Button = _dialog_button(dialog, OptionsMenu.RESET_ALL_TEXT)
	if reset_all == null:
		return false
	var cancel_x: float = dialog.get_cancel_button().global_position.x
	var tab_x: float = dialog.get_ok_button().global_position.x
	var all_x: float = reset_all.global_position.x
	var in_order: bool = (cancel_x < tab_x and tab_x < all_x) or (cancel_x > tab_x and tab_x > all_x)
	var away: Key = KEY_LEFT if all_x < cancel_x else KEY_RIGHT
	await tap(away)
	await tap(away)
	var on_all: bool = dialog.gui_get_focus_owner() == reset_all
	await tap(KEY_ENTER)
	await wait_frames(2)
	return on_cancel and in_order and on_all


## The question's button that says text; null if it has none.
func _dialog_button(dialog: ConfirmationDialog, text: String) -> Button:
	for child: Node in dialog.get_ok_button().get_parent().get_children():
		if child is Button and (child as Button).text == text:
			return child as Button
	return null


## What the reset's question offers and whether CANCEL is selected, as "RESET AUDIO, CANCEL
## selected"; "(no question)" while it does not show.
func _asked_about(dialog: ConfirmationDialog) -> String:
	if not dialog.visible:
		return "(no question)"
	var on_cancel: bool = dialog.gui_get_focus_owner() == dialog.get_cancel_button()
	return "%s, CANCEL %s" % [dialog.get_ok_button().text, "selected" if on_cancel else "not selected"]


## Whether the band's shader draws its line under the selection now.
func _band_line_shows(options: OptionsMenu) -> bool:
	var shadow: ShaderMaterial = options.material as ShaderMaterial
	return shadow != null and shadow.get_shader_parameter(&"line_shown") == true


## Moves a row of each tab off its default, the window aside: Music at 30%, V-Sync off, a 120 FPS
## cap, the screen shake at 40%, the custom profile with Jump on J and the Xbox buttons, the
## vibration at 50%, Constant vibration off, Hold to escape on, the crucifix on Toggle and Show
## hidden dangers on.
func _move_every_row_off_its_default() -> void:
	settings.set_crucifix_toggle(true)
	settings.set_volume(&"Music", 0.3)
	settings.set_vsync(false)
	settings.set_fps_cap(&"120")
	settings.set_screen_shake(0.4)
	settings.set_input_profile(InputProfiles.CUSTOM)
	settings.set_custom_binding(&"jump", InputProfiles.key(KEY_J))
	settings.set_pad_buttons(GameSettings.PAD_BUTTONS_XBOX)
	settings.set_vibration(0.5)
	settings.set_constant_vibration(false)
	settings.set_hold_to_escape(true)
	settings.set_show_hidden(true)


## The rows _move_every_row_off_its_default moves that Settings holds at their defaults, in the
## tabs' order. The custom bindings count as a row of Controls, at their default when the file
## holds none: it holds them only when they differ from the default profile's.
func _rows_at_default() -> Array[String]:
	var file: ConfigFile = ConfigFile.new()
	var bindings_held: bool = (file.load(SETTINGS_TEST_PATH) == OK
			and file.has_section(GameSettings.SECTION_BINDINGS))
	var rows: Dictionary[String, bool] = {
		"Music": settings.get_volume(&"Music") == GameSettings.DEFAULT_VOLUME,
		"V-Sync": settings.is_vsync_on() == GameSettings.DEFAULT_VSYNC,
		"Frame rate limit": settings.get_fps_cap() == GameSettings.DEFAULT_FPS_CAP,
		"Screen shake": settings.get_screen_shake() == GameSettings.DEFAULT_SCREEN_SHAKE,
		"Profile": settings.get_input_profile() == InputProfiles.DEFAULT_PROFILE,
		"Gamepad buttons": settings.get_pad_buttons() == GameSettings.DEFAULT_PAD_BUTTONS,
		"Custom bindings": not bindings_held,
		"Vibration": settings.get_vibration() == GameSettings.DEFAULT_VIBRATION,
		"Constant vibration": (settings.is_constant_vibration_on()
				== GameSettings.DEFAULT_CONSTANT_VIBRATION),
		"Hold to escape": settings.is_hold_to_escape_on() == GameSettings.DEFAULT_HOLD_TO_ESCAPE,
		"Crucifix": settings.is_crucifix_toggle_on() == GameSettings.DEFAULT_CRUCIFIX_TOGGLE,
		"Show hidden": settings.is_show_hidden_on() == GameSettings.DEFAULT_SHOW_HIDDEN,
	}
	var at_default: Array[String] = []
	for row: String in rows:
		if rows[row]:
			at_default.append(row)
	return at_default


## The rows of _rows_at_default that tab_name shows, in their order there.
func _rows_of(tab_name: String) -> Array[String]:
	match tab_name:
		"Audio":
			return ["Music"]
		"Display":
			return ["V-Sync", "Frame rate limit"]
		"Effects":
			return ["Screen shake"]
		"Controls":
			return ["Profile", "Gamepad buttons", "Custom bindings", "Vibration",
					"Constant vibration", "Hold to escape", "Crucifix"]
		"Accessibility":
			return ["Show hidden"]
	return []


## The tabs whose moved rows Settings all holds at their defaults, in the tabs' order.
func _tabs_at_default() -> Array[String]:
	var rows: Array[String] = _rows_at_default()
	var at_default: Array[String] = []
	for tab_name: String in PAGES:
		if _rows_of(tab_name).all(func(row: String) -> bool: return row in rows):
			at_default.append(tab_name)
	return at_default


## Effects holds its seven rows in order; Audio ends with Mono and Sound in background, and Display
## with Pause when unfocused. Left on Flashes takes it to 90%, and Enter on each new switch turns
## its option over in Settings and in the row's word.
func _the_new_rows_sit_in_their_tabs_and_each_changes_settings() -> bool:
	var main: Node = await _new_main_with_defaults()
	await _open_options_in_the_main_menu(main)
	var options: Control = _options_in_the_main_menu(main)
	var titles: Array = [_row_titles(options, ^"%Effects"),
			_row_titles(options, ^"%Volumes").slice(-2), _row_titles(options, ^"%Display").slice(-1)]
	var expected_titles: Array = [[OptionsMenu.SCREEN_SHAKE_TITLE, OptionsMenu.FLASHES_TITLE,
			OptionsMenu.MOTION_BLUR_TITLE, OptionsMenu.REDUCE_MOTION_TITLE,
			OptionsMenu.CINEMATIC_BARS_TITLE, OptionsMenu.BACKGROUND_MOTION_TITLE,
			OptionsMenu.FEWER_PARTICLES_TITLE],
			[OptionsMenu.MONO_TITLE, OptionsMenu.BACKGROUND_SOUND_TITLE],
			[OptionsMenu.PAUSE_UNFOCUSED_TITLE]]
	await press_on(options, ^"%EffectsTab", KEY_ENTER)
	var flashes: Control = _control_titled(options, ^"%Effects", OptionsMenu.FLASHES_TITLE)
	var flashes_lowered: bool = false
	if flashes is HSlider:
		flashes.grab_focus()
		await tap(KEY_LEFT)
		flashes_lowered = (is_equal_approx(settings.get_flashes(), 0.9)
				and _value_label(flashes as HSlider) == "90%")
	var switched: Array = []
	var expected_switched: Array = []
	for row: Array in _new_switch_rows():
		await press_on(options, NodePath("%" + row[0] + "Tab"), KEY_ENTER)
		var switch: CheckButton = _control_titled(options, row[1], row[2]) as CheckButton
		var before: bool = (row[3] as Callable).call()
		if switch != null:
			switch.grab_focus()
			await tap(KEY_ENTER)
		var word: String = _word_after(switch)
		switched.append([row[2], (row[3] as Callable).call(), word])
		expected_switched.append([row[2], not before, "‹ %s ›" % ("Off" if before else "On")])
	settings.reset_to_defaults()
	await remove_main(main)
	return report(titles == expected_titles and flashes_lowered and switched == expected_switched,
			("The rows: %s (expected %s); Left on Flashes to 90%% %s; Enter on each new switch, "
			+ "[title, in Settings, shown]: %s (expected %s)")
			% [titles, expected_titles, flashes_lowered, switched, expected_switched])


## With every new option off its default, each tab's Reset brings back those it shows: Effects the
## flashes and its five switches, Audio mono and the sound in the background, Display the pause when
## unfocused, and none of another tab's.
func _each_tab_s_reset_brings_back_its_new_options() -> bool:
	var main: Node = await _new_main_with_defaults()
	settings.set_flashes(0.3)
	settings.set_motion_blur(false)
	settings.set_reduce_motion(true)
	settings.set_cinematic_bars(false)
	settings.set_background_motion(false)
	settings.set_reduced_particles(true)
	settings.set_mono(true)
	settings.set_background_sound(false)
	settings.set_pause_on_focus_loss(false)
	await _open_options_in_the_main_menu(main)
	var options: Control = _options_in_the_main_menu(main)
	var steps: Array = []
	for tab_name: String in ["Effects", "Audio", "Display"]:
		await press_on(options, NodePath("%" + tab_name + "Tab"), KEY_ENTER)
		await _reset_through_the_question(options, ^"%ResetButton")
		steps.append([tab_name, _new_options_at_default()])
	settings.reset_to_defaults()
	await remove_main(main)
	var expected: Array = [
		["Effects", [true, true, true, true, true, true, false, false, false]],
		["Audio", [true, true, true, true, true, true, true, true, false]],
		["Display", [true, true, true, true, true, true, true, true, true]],
	]
	return report(steps == expected, ("Tab by tab, [tab, flashes, motion blur, reduce motion, bars, "
			+ "background motion, particles, mono, background sound, pause unfocused at their "
			+ "defaults]: %s (expected %s)") % [steps, expected])


## With Tab Underline Shown on (off by default, see
## _crosses_mark_the_selection_and_no_white_line_shows), the selected tab keeps its underline while
## the focus is in its page; with the focus on it, the underline thickens, in the same colour, so
## the focus on a tab shows apart from the selection.
func _a_tab_with_the_focus_thickens_its_underline() -> bool:
	var main: Node = await _new_main_with_defaults()
	await _open_options_in_the_main_menu(main)
	var options: Control = _options_in_the_main_menu(main)
	(options as OptionsMenu).tab_underline_shown = true
	var tab: Button = options.get_node(^"%AudioTab") as Button
	var focused: bool = has_focus(tab)
	var selected: StyleBoxFlat = tab.get_theme_stylebox(&"normal") as StyleBoxFlat
	var focus: StyleBoxFlat = tab.get_theme_stylebox(&"focus") as StyleBoxFlat
	var thicker: bool = (selected != null and focus != null
			and focus.border_width_bottom > selected.border_width_bottom
			and focus.border_color == selected.border_color and not focus.draw_center)
	await remove_main(main)
	return report(focused and thicker,
			"The focused tab: focus on Audio %s; underline %s px with the focus, %s px without"
			% [focused, focus.border_width_bottom if focus != null else -1,
			selected.border_width_bottom if selected != null else -1])


## With keys or a controller, two crosses of the screen's own mark the selection, one on each side
## of its row, outside it, level with its middle: on a tab, on each side of the row of tabs, as the
## white tab is the selected one and so the one with the focus; on a row of a page, Reset or Back,
## on each side of it. They jump with the band, at once, and on every row of every page they stay
## inside the screen. No white line shows: neither the band's line nor the tab's underline
## (Band Line Shown and Tab Underline Shown, off). With the mouse, they mark the row under
## the pointer, and off the rows they go with the band.
func _crosses_mark_the_selection_and_no_white_line_shows() -> bool:
	var main: Node = await _new_main_with_defaults()
	await _open_options_in_the_main_menu(main)
	var band: OptionsMenu = _options_in_the_main_menu(main) as OptionsMenu
	var steps: Array[String] = []
	var misplaced: Array[String] = []
	var rows: int = 0
	if band != null:
		var tabs: Control = band.get_node(^"%Tabs") as Control
		var audio_tab: Button = band.get_node(^"%AudioTab") as Button
		await wait_frames(2)
		# The tabs themselves, from the first to the last, not their box, which may be wider.
		steps.append(_crosses_flank(band, _merged_rect(tabs), "tabs"))
		var tab_lined: bool = _band_line_shows(band) or _underline_shows(audio_tab)
		steps.append("tab: line" if tab_lined else "tab: no line")
		await _settle()
		await tap_in_one_frame(KEY_DOWN)
		steps.append(_crosses_flank(band, _band_row(band), "row at once"))
		steps.append("row: line" if _band_line_shows(band) else "row: no line")
		for tab_name: String in PAGES:
			(band.get_node(NodePath("%" + tab_name + "Tab")) as Control).grab_focus()
			await wait_frames(2)
			var controls: Array = _focusable_in(band.get_node(PAGES[tab_name]) as Control)
			controls.append_array([band.get_node(^"%ResetButton"), band.get_node(^"%BackButton")])
			for control: Control in controls:
				control.grab_focus()
				await wait_frames(2)
				rows += 1
				# Reset and Back: their whole prompt, so no cross covers the key before the word.
				var row: Rect2 = _band_row(band)
				if control.name in [&"ResetButton", &"BackButton"]:
					row = _merged_rect(control.get_parent())
				var crossed: String = _crosses_flank(band, row, String(control.name))
				if not crossed.ends_with(": crosses"):
					misplaced.append(crossed)
		var heading: Control = band.get_node(^"Heading") as Control
		audio_tab.grab_focus()
		await wait_frames(2)
		await _point_at(heading)
		await _point_at(_slider(band, GameSettings.BUSES[0]))
		steps.append(_crosses_flank(band, _band_row(band), "pointed"))
		await _point_at(heading)
		steps.append("heading: crosses" if not band.cross_rects().is_empty()
				else "heading: no crosses")
	await remove_main(main)
	var expected: Array[String] = ["tabs: crosses", "tab: no line", "row at once: crosses",
			"row: no line", "pointed: crosses", "heading: no crosses"]
	return report(steps == expected and rows > 0 and misplaced.is_empty(),
			"The crosses and the lines: %s (expected %s); of %d rows, misplaced %s"
			% [steps, expected, rows, misplaced])


## The menus draw their crosses many times smaller than the picture, so each cross on screen, the
## options screen's own pair and the main menu's, reads it from its mipmaps, filtering between
## them, and the picture's import makes them.
func _the_crosses_read_their_picture_from_its_mipmaps() -> bool:
	var main: Node = await _new_main_with_defaults()
	await _open_options_in_the_main_menu(main)
	var options: Control = _options_in_the_main_menu(main)
	var crosses: int = 0
	var own: int = 0
	var unfiltered: int = 0
	for node: Node in main.find_children("*", "TextureRect", true, false):
		var cross: TextureRect = node as TextureRect
		if cross.texture != MenuCrosses.CROSS:
			continue
		crosses += 1
		if options.is_ancestor_of(cross):
			own += 1
		if cross.texture_filter != CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS:
			unfiltered += 1
	await remove_main(main)
	var import_file: ConfigFile = ConfigFile.new()
	var loaded: Error = import_file.load(MenuCrosses.CROSS.resource_path + ".import")
	var made: Variant = import_file.get_value("params", "mipmaps/generate", false)
	return report(own >= 2 and crosses > own and unfiltered == 0 and loaded == OK and made == true,
			("The crosses on screen: %d, %d of them the options screen's, %d not filtering with "
			+ "mipmaps; their picture's import (%s) makes them %s")
			% [crosses, own, unfiltered, error_string(loaded), made])


## The cross is white, its shape in its alpha alone, and stays white in every mipmap the menus read
## it from: a px of a mipmap is the mean of the px under it, so the clear px around the stroke, were
## they black, would grey it, and the filter, which mixes each px with its neighbours, would grey
## its edge. Every px, at every level, shown or clear, is white, as imported.
func _the_cross_stays_white_in_every_mipmap() -> bool:
	var image: Image = MenuCrosses.CROSS.get_image()
	if image == null or image.get_format() != Image.FORMAT_RGBA8:
		return report(false, "The cross's picture as imported: %s, not RGBA8 to read"
				% [str(image.get_format()) if image != null else "none"])
	var data: PackedByteArray = image.get_data()
	var levels: int = image.get_mipmap_count()
	var grey: Array[int] = []
	var darkest: int = 255
	for level: int in range(levels + 1):
		var end: int = data.size() if level == levels else image.get_mipmap_offset(level + 1)
		var count: int = 0
		for at: int in range(image.get_mipmap_offset(level), end, 4):
			var lowest: int = mini(data[at], mini(data[at + 1], data[at + 2]))
			if lowest < 255:
				count += 1
				darkest = mini(darkest, lowest)
		grey.append(count)
	return report(levels > 0 and grey.max() == 0,
			"The cross's %d mipmaps: px not white, by level from the picture, %s;"
			% [levels, grey] + " the darkest channel %d of 255" % darkest)


## With no underline, the selected tab stands apart from the others by its text alone: white
## against their grey at 3:1 or more, by the WCAG's relative luminance. The mouse over another tab
## lightens it, but it stays well apart from the selected tab's white, at 1.5:1 or more.
func _the_selected_tab_stands_apart_by_its_text() -> bool:
	var main: Node = await _new_main_with_defaults()
	await _open_options_in_the_main_menu(main)
	var options: Control = _options_in_the_main_menu(main)
	var selected: Color = (options.get_node(^"%AudioTab") as Button).get_theme_color(&"font_color")
	var other: Button = options.get_node(^"%DisplayTab") as Button
	var unselected: Color = other.get_theme_color(&"font_color")
	var hovered: Color = other.get_theme_color(&"font_hover_color")
	await remove_main(main)
	var ratio: float = _contrast(selected, unselected)
	return report(ratio >= 3.0 and _contrast(selected, hovered) >= 1.5 and hovered != unselected,
			("The selected tab's text %s against the others' %s: %.2f:1; "
			+ "another tab under the mouse %s") % [selected, unselected, ratio, hovered])


## "<what>: crosses" if the screen's two crosses show, the first left of row and the second right
## of it, each Cross Gap off it, both level with its middle, Cross Height tall and inside the
## screen, and only the right one mirrored; otherwise where they are. A px either way counts as on
## the mark.
func _crosses_flank(band: OptionsMenu, row: Rect2, what: String) -> String:
	var crosses: Array[Rect2] = band.cross_rects()
	var mirrored: Array[bool] = []
	for child: Node in band.get_children(true):
		if child is TextureRect and (child as TextureRect).texture == MenuCrosses.CROSS:
			mirrored.append((child as TextureRect).flip_h)
	var screen: Rect2 = root.get_visible_rect()
	if (crosses.size() == 2
			and absf(row.position.x - crosses[0].end.x - band.cross_gap) < 1.0
			and absf(crosses[1].position.x - row.end.x - band.cross_gap) < 1.0
			and absf(crosses[0].get_center().y - row.get_center().y) < 1.0
			and absf(crosses[1].get_center().y - row.get_center().y) < 1.0
			and absf(crosses[0].size.y - band.cross_height) < 1.0
			and absf(crosses[1].size.y - band.cross_height) < 1.0
			and mirrored == [false, true]
			and screen.encloses(crosses[0]) and screen.encloses(crosses[1])):
		return "%s: crosses" % what
	return "%s: crosses %s, mirrored %s, by the row %s, in the screen %s" % [what, crosses,
			mirrored, row, screen]


## The rect around every control under node that shows, in global coordinates.
func _merged_rect(node: Node) -> Rect2:
	var merged: Rect2 = Rect2()
	for child: Node in node.get_children():
		if child is Control and (child as Control).visible:
			var rect: Rect2 = (child as Control).get_global_rect()
			merged = rect if not merged.has_area() else merged.merge(rect)
	return merged


## The row the band covers now, without the band's own margin.
func _band_row(band: OptionsMenu) -> Rect2:
	var margin: Vector2 = band.highlight_margin
	return band.highlight_rect().grow_individual(-margin.x, -margin.y, -margin.x, -margin.y)


## Whether tab draws a line under itself in any of its five looks: as it is, under the mouse,
## pressed, pressed under the mouse or with the focus. Listed here, not taken from the screen's own
## list, so a look the screen leaves out is still checked.
func _underline_shows(tab: Button) -> bool:
	for style: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed", &"focus"]:
		var box: StyleBoxFlat = tab.get_theme_stylebox(style) as StyleBoxFlat
		if box != null and box.border_width_bottom > 0:
			return true
	return false


## The WCAG's contrast ratio of two colours, the lighter's relative luminance over the darker's.
func _contrast(a: Color, b: Color) -> float:
	var lighter: float = maxf(_luminance(a), _luminance(b))
	var darker: float = minf(_luminance(a), _luminance(b))
	return (lighter + 0.05) / (darker + 0.05)


## The WCAG's relative luminance of an sRGB colour.
func _luminance(color: Color) -> float:
	var linear: Color = color.srgb_to_linear()
	return 0.2126 * linear.r + 0.7152 * linear.g + 0.0722 * linear.b


## The band jumps to a new selection at once: on the frames of a quick Down, it gets to the first
## volume's row, where it stays once settled, with Reduce motion off, the default. With Reduce
## motion on, the main menu's crosses get to Settings on the frames of a quick Down too; they jump to
## a new option either way (menu_crosses.gd), so that half only guards it. The option goes back to
## its default before the screen opens.
func _the_band_jumps_and_with_reduce_motion_so_do_the_crosses() -> bool:
	var main: Node = await _new_main_with_defaults()
	settings.set_reduce_motion(true)
	await _settle()
	var crosses: Node = main_menu_node(main, ^"Crosses")
	await tap_in_one_frame(KEY_DOWN)
	var crosses_at_once: Array[Vector2] = _cross_places(crosses)
	await _settle()
	var crosses_settled: Array[Vector2] = _cross_places(crosses)
	var crosses_jumped: bool = (has_focus(main_menu_node(main, ^"%OptionsButton"))
			and crosses_at_once.size() == 2 and _same_places(crosses_at_once, crosses_settled))
	settings.set_reduce_motion(GameSettings.DEFAULT_REDUCE_MOTION)
	await _open_options_in_the_main_menu(main)
	var band: OptionsMenu = _options_in_the_main_menu(main) as OptionsMenu
	var band_jumped: bool = false
	var band_at_once: Rect2 = Rect2()
	var band_settled: Rect2 = Rect2()
	if band != null:
		await _settle()
		await tap_in_one_frame(KEY_DOWN)
		band_at_once = band.highlight_rect()
		await _settle()
		band_settled = band.highlight_rect()
		band_jumped = (has_focus(_slider(band, GameSettings.BUSES[0])) and band_at_once.has_area()
				and band_at_once.is_equal_approx(band_settled))
	await remove_main(main)
	return report(crosses_jumped and band_jumped,
			("With Reduce motion, the crosses right after Down %s, settled %s, jumped %s; without, "
			+ "the band right after Down %s, settled %s, jumped %s")
			% [crosses_at_once, crosses_settled, crosses_jumped, band_at_once, band_settled,
			band_jumped])


## Where the crosses under crosses that show are, in global coordinates.
func _cross_places(crosses: Node) -> Array[Vector2]:
	var places: Array[Vector2] = []
	if crosses != null:
		for cross: Node in crosses.get_children():
			if cross is Control and (cross as Control).visible:
				places.append((cross as Control).global_position)
	return places


func _same_places(these: Array[Vector2], those: Array[Vector2]) -> bool:
	if these.size() != those.size():
		return false
	for index: int in these.size():
		if not these[index].is_equal_approx(those[index]):
			return false
	return true


## The new switches, as [tab, grid, title, Settings' getter], in the tabs' order.
func _new_switch_rows() -> Array:
	return [
		["Effects", ^"%Effects", OptionsMenu.MOTION_BLUR_TITLE, settings.is_motion_blur_on],
		["Effects", ^"%Effects", OptionsMenu.REDUCE_MOTION_TITLE, settings.is_reduce_motion_on],
		["Effects", ^"%Effects", OptionsMenu.CINEMATIC_BARS_TITLE, settings.is_cinematic_bars_on],
		["Effects", ^"%Effects", OptionsMenu.BACKGROUND_MOTION_TITLE,
				settings.is_background_motion_on],
		["Effects", ^"%Effects", OptionsMenu.FEWER_PARTICLES_TITLE,
				settings.is_reduced_particles_on],
		["Audio", ^"%Volumes", OptionsMenu.MONO_TITLE, settings.is_mono_on],
		["Audio", ^"%Volumes", OptionsMenu.BACKGROUND_SOUND_TITLE, settings.is_background_sound_on],
		["Display", ^"%Display", OptionsMenu.PAUSE_UNFOCUSED_TITLE,
				settings.is_pause_on_focus_loss_on],
	]


func _new_options_at_default() -> Array[bool]:
	return [settings.get_flashes() == GameSettings.DEFAULT_FLASHES,
			settings.is_motion_blur_on() == GameSettings.DEFAULT_MOTION_BLUR,
			settings.is_reduce_motion_on() == GameSettings.DEFAULT_REDUCE_MOTION,
			settings.is_cinematic_bars_on() == GameSettings.DEFAULT_CINEMATIC_BARS,
			settings.is_background_motion_on() == GameSettings.DEFAULT_BACKGROUND_MOTION,
			settings.is_reduced_particles_on() == GameSettings.DEFAULT_REDUCED_PARTICLES,
			settings.is_mono_on() == GameSettings.DEFAULT_MONO,
			settings.is_background_sound_on() == GameSettings.DEFAULT_BACKGROUND_SOUND,
			settings.is_pause_on_focus_loss_on() == GameSettings.DEFAULT_PAUSE_ON_FOCUS_LOSS]


## The titles of grid's rows, in order: each row's first cell.
func _row_titles(options: Control, grid_path: NodePath) -> Array[String]:
	var titles: Array[String] = []
	var grid: GridContainer = options.get_node_or_null(grid_path) as GridContainer if options else null
	if grid == null:
		return titles
	for index: int in range(0, grid.get_child_count(), grid.columns):
		var title: Label = grid.get_child(index) as Label
		titles.append(title.text if title != null else "")
	return titles


## The text of the label after control in its row: a switch's On or Off.
func _word_after(control: Control) -> String:
	if control == null or control.get_index() + 1 >= control.get_parent().get_child_count():
		return ""
	var after: Node = control.get_parent().get_child(control.get_index() + 1)
	return (after as Label).text if after is Label else ""


## The control in the row of grid titled title, or null.
func _control_titled(options: Control, grid_path: NodePath, title: String) -> Control:
	var grid: Node = options.get_node_or_null(grid_path) if options != null else null
	if grid == null:
		return null
	for child: Node in grid.get_children():
		var titled: bool = child is Label and (child as Label).text == title
		if titled and child.get_index() + 1 < grid.get_child_count():
			return grid.get_child(child.get_index() + 1) as Control
	return null


## As the player does: Display's tab, Enter on the mode list, the arrows to mode and Enter.
func _choose_mode(options: Control, mode: StringName) -> void:
	await press_on(options, ^"%DisplayTab", KEY_ENTER)
	await press_on(options, ^"%WindowModeOption", KEY_ENTER)
	var list: OptionButton = options.get_node_or_null(^"%WindowModeOption") as OptionButton
	if list == null or not list.get_popup().visible:
		return
	var steps: int = GameSettings.WINDOW_MODES.keys().find(mode) - list.selected
	for _step: int in absi(steps):
		await tap(KEY_DOWN if steps > 0 else KEY_UP)
	await tap(KEY_ENTER)
	await wait_frames(2)


## Enter on the list at path, and the down arrow and Enter, as the player picks the next item.
func _pick_next_in_list(options: Control, path: NodePath) -> void:
	await press_on(options, path, KEY_ENTER)
	var list: OptionButton = options.get_node_or_null(path) as OptionButton if options != null else null
	if list != null and list.get_popup().visible:
		await tap(KEY_DOWN)
		await tap(KEY_ENTER)
		await wait_frames(2)


## "<how> went back" if the question is shut, the mode kept before is back and the focus is on the
## mode's row; otherwise what is off.
func _went_back_or_not(dialog: ConfirmationDialog, options: Control, how: String) -> String:
	var row: Control = options.get_node_or_null(^"%WindowModeOption") as Control
	if (not dialog.visible and settings.get_window_mode() == GameSettings.DEFAULT_WINDOW_MODE
			and not settings.is_window_pending() and has_focus(row)):
		return "%s went back" % how
	return "(%s: shows %s, mode %s, pending %s, focus %s)" % [how, dialog.visible,
			settings.get_window_mode(), settings.is_window_pending(), root.gui_get_focus_owner()]


## Whether the test file holds key in the display section.
func _file_holds(key: StringName) -> bool:
	var file: ConfigFile = ConfigFile.new()
	return (file.load(SETTINGS_TEST_PATH) == OK
			and file.has_section_key(GameSettings.SECTION_DISPLAY, key))
