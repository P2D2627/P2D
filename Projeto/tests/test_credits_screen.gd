extends "res://tests/support/menu_test.gd"

const CreditsText = preload("res://scenes/screens/credits/credits_text.gd")
const CreditsData = preload("res://scenes/screens/credits/credits_data.gd")
const CreditEntry = preload("res://scenes/screens/credits/credit_entry.gd")
const DATA_PATH: String = "res://scenes/screens/credits/credits.tres"
const HALF_HOLD_FRAMES: int = 30
const FRAME_MS: float = 1000.0 / 60.0
const LAYOUT_WAIT_MS: int = 10000
const SCROLL_SLACK: float = 1.0
const ALIGN_SLACK: float = 1.0
const KEY_ECHOES: int = 3
const STICK_PUSH: PackedFloat32Array = [-0.6, -0.8, -1.0, -0.7, 0.0]
const BRACKETS: String = "[yyyy]"
const TAB_NAMES: PackedStringArray = ["TEAM", "THIRD PARTY", "LICENSES"]
const TAB_PATHS: Array[NodePath] = [^"%TeamTab", ^"%ThirdPartyTab", ^"%LicensesTab"]
const PAGE_PATHS: Array[NodePath] = [^"%TeamPage", ^"%ThirdPartyPage", ^"%LicensesText"]
const TEAM: int = 0
const THIRD_PARTY: int = 1
const LICENSES: int = 2
const SELECTED_TAB: StringName = &"OptionsTabSelected"
const NAME_LOOK: StringName = &"OptionsLabel"
const DETAIL_LOOK: StringName = &"OptionsDescription"
const SECTION_LOOK: StringName = &"OptionsSection"
const CARD_LOOK: StringName = &"CreditsPanel"
const REFLOW_CASES: Array[Array] = [
	["The quick brown fox jumps over\nthe lazy dog and keeps on running\nfar away.",
		"The quick brown fox jumps over the lazy dog and keeps on running far away.",
		"a wrapped paragraph becomes one line"],
	["First paragraph.\n\n\nSecond paragraph.", "First paragraph.\n\nSecond paragraph.",
		"paragraphs stay apart, by one blank line"],
	["Conditions are met:\n1. Keep the notice in the source code\n   of every copy.\n2. Keep it in the binary too.",
		"Conditions are met:\n1. Keep the notice in the source code of every copy.\n2. Keep it in the binary too.",
		"each list item opens its own line"],
	["Copyright (c) 2014-present Godot Engine contributors.\nCopyright (c) 2007-2014 Juan Linietsky, Ariel Manzur.",
		"Copyright (c) 2014-present Godot Engine contributors.\nCopyright (c) 2007-2014 Juan Linietsky, Ariel Manzur.",
		"each copyright line keeps its own"],
	["Mozilla Public License Version 2.0\n==================================",
		"Mozilla Public License Version 2.0\n==================================",
		"a heading keeps its rule under it"],
	["and  use of  free  software", "and use of free software", "runs of spaces become one"],
]


func _initialize() -> void:
	var results: Array[bool] = []
	var data := load(DATA_PATH) as CreditsData
	results.append(report(data != null, "%s loads as credits data" % DATA_PATH))
	if data == null:
		finish(results)
		return
	_the_whole_text_is_the_credits_then_the_licenses(data, results)
	_reflow_cases(results)
	_reflow_keeps_every_word_of_every_license(data, results)
	_the_shown_licenses_have_fewer_lines_and_keep_brackets(data, results)
	await _the_screen_is_reached_and_read_by_hand(data, results)
	finish(results)


func _the_whole_text_is_the_credits_then_the_licenses(data: CreditsData,
		results: Array[bool]) -> void:
	var split: String = CreditsText.credits(data) + CreditsText.SECTION_GAP + CreditsText.licenses(data)
	results.append(report(CreditsText.build(data) == split,
			"build() is credits() then licenses(), as one text"))


func _reflow_cases(results: Array[bool]) -> void:
	for reflow_case: Array in REFLOW_CASES:
		var got: String = CreditsText.reflow(reflow_case[0])
		results.append(report(got == reflow_case[1], "reflow: %s (got %s)"
				% [reflow_case[2], got.c_escape()]))


func _reflow_keeps_every_word_of_every_license(data: CreditsData, results: Array[bool]) -> void:
	var texts: PackedStringArray = [Engine.get_license_text()]
	for license: Variant in Engine.get_license_info().values():
		texts.append(str(license))
	for entry: CreditEntry in data.third_party:
		if not entry.license_text_path.is_empty():
			texts.append(FileAccess.get_file_as_string(entry.license_text_path))
	var changed: int = 0
	for text: String in texts:
		if _words(CreditsText.reflow(text)) != _words(text):
			changed += 1
	results.append(report(changed == 0, "reflow keeps every word, in order, in all %d license texts (%d changed)"
			% [texts.size(), changed]))
	results.append(report(_words(CreditsText.licenses(data, true)) == _words(CreditsText.licenses(data)),
			"the shown licenses hold the same words, in order, as the licenses as filed"))


func _the_shown_licenses_have_fewer_lines_and_keep_brackets(data: CreditsData,
		results: Array[bool]) -> void:
	var as_filed: int = CreditsText.licenses(data).count("\n")
	var shown: String = CreditsText.licenses(data, true)
	results.append(report(shown.count("\n") < as_filed, "the shown licenses have fewer lines: %d, from %d"
			% [shown.count("\n"), as_filed]))
	results.append(report(shown.contains(BRACKETS), "the shown licenses keep %s" % BRACKETS))


func _the_screen_is_reached_and_read_by_hand(data: CreditsData, results: Array[bool]) -> void:
	var main: Node = await new_main()
	await _fit_the_root()
	var menu: Node = main.get_node_or_null(^"%MainMenu")
	var options_button: Control = main_menu_node(main, ^"%OptionsButton") as Control
	var credits_button: Control = main_menu_node(main, ^"%CreditsButton") as Control
	var quit_button: Control = main_menu_node(main, ^"%QuitButton") as Control
	var screen: Control = main_menu_node(main, ^"%CreditsScreen") as Control
	if credits_button == null or screen == null:
		results.append(report(false, "the main menu has a CreditsButton and a CreditsScreen"))
		await remove_main(main)
		return
	results.append(report(credits_button.get_index() == options_button.get_index() + 1
			and quit_button.get_index() == credits_button.get_index() + 1,
			"CREDITS sits between SETTINGS and QUIT"))
	var main_panel: Control = main_menu_node(main, ^"%MainPanel") as Control
	var tabs: Array[Button] = []
	var pages: Array[Control] = []
	var missing: int = 0
	for index: int in TAB_PATHS.size():
		var tab: Button = screen.get_node_or_null(TAB_PATHS[index]) as Button
		var page: Control = screen.get_node_or_null(PAGE_PATHS[index]) as Control
		if tab == null or page == null:
			missing += 1
		tabs.append(tab)
		pages.append(page)
	if missing > 0:
		results.append(report(false, "the credits have the tabs %s, each with its page" % ", ".join(TAB_NAMES)))
		await remove_main(main)
		return
	var options: Control = menu.get_node(^"%OptionsMenu") as Control
	var settings_height_unopened: float = options.get_combined_minimum_size().y
	await press_on(menu, ^"%CreditsButton", KEY_ENTER)
	await process_frame
	var first_marks: Array[Rect2] = _marks_of(screen.get_node(^"%Heading") as Control, screen)
	results.append(report(screen.is_visible_in_tree() and not main_panel.visible
			and _on_tab(tabs, pages) == TEAM, "Enter on CREDITS shows the credits, on TEAM"))
	var names: PackedStringArray = []
	for tab: Button in tabs:
		names.append(tab.text)
	results.append(report(names == TAB_NAMES, "the tabs are %s, in that order (got %s)"
			% [", ".join(TAB_NAMES), ", ".join(names)]))
	results.append(report(not screen is PanelContainer
			and not (load(UI_THEME_PATH) as Theme).has_stylebox(&"panel", CARD_LOOK),
			"no card stands behind the credits"))
	_the_team_page_names_everyone(data, pages[TEAM], results)
	var sounds: Array[StringName] = []
	var feedback: MenuFeedback = menu.get_node_or_null(^"MenuFeedback") as MenuFeedback
	if feedback != null:
		feedback.clock = func() -> int: return roundi(Engine.get_process_frames() * FRAME_MS)
		feedback.played.connect(func(sound: StringName) -> void: sounds.append(sound))
	var changes: Array[int] = [0]
	var count_change: Callable = func() -> void: changes[0] += 1
	screen.connect(&"tab_changed", count_change)
	await tap(KEY_DOWN)
	results.append(report(has_focus(screen), "Down keeps the focus on the screen"))
	sounds.clear()
	changes[0] = 0
	await tap(KEY_RIGHT)
	results.append(report(_on_tab(tabs, pages) == THIRD_PARTY and _one_move(sounds) and changes[0] == 1,
			"Right goes to THIRD PARTY, with one click of the selection (sounds: %s) and one change (%d)"
			% [sounds, changes[0]]))
	_the_third_party_page_shows_every_entry(data, pages[THIRD_PARTY], results)
	await _end_and_home_move(_bar_of(pages[THIRD_PARTY]), "THIRD PARTY", results)
	sounds.clear()
	changes[0] = 0
	await tap_joypad(JOY_BUTTON_RIGHT_SHOULDER)
	results.append(report(_on_tab(tabs, pages) == LICENSES and _one_move(sounds) and changes[0] == 1,
			"RB goes to LICENSES, with one click of the selection (sounds: %s) and one change (%d)"
			% [sounds, changes[0]]))
	var licenses: RichTextLabel = pages[LICENSES] as RichTextLabel
	results.append(report(licenses.get_parsed_text() == CreditsText.licenses(data, true),
			"the LICENSES page shows licenses(), reflowed"))
	results.append(report(licenses.get_parsed_text().contains(BRACKETS),
			"%s shows as written: BBCode is off" % BRACKETS))
	results.append(report(await _laid_out(licenses), "the licenses are laid out, in their own thread, within %d ms"
			% LAYOUT_WAIT_MS))
	await _down_held_speeds_up(licenses.get_v_scroll_bar(), results)
	await _the_page_keys_move(licenses.get_v_scroll_bar(), results)
	await _a_page_jump_with_down_held_stays(licenses.get_v_scroll_bar(), results)
	await tap(KEY_RIGHT)
	results.append(report(_on_tab(tabs, pages) == TEAM, "Right on LICENSES goes round to TEAM"))
	await tap(KEY_LEFT)
	results.append(report(_on_tab(tabs, pages) == LICENSES, "Left on TEAM goes round to LICENSES"))
	await tap_joypad(JOY_BUTTON_LEFT_SHOULDER)
	results.append(report(_on_tab(tabs, pages) == THIRD_PARTY, "LB goes back to THIRD PARTY"))
	sounds.clear()
	changes[0] = 0
	await click(MOUSE_BUTTON_LEFT, _on_screen(tabs[TEAM]))
	results.append(report(_on_tab(tabs, pages) == TEAM and has_focus(screen) and _one_move(sounds)
			and changes[0] == 1,
			("a click on TEAM shows it, with one click of the selection and one change, and the keys stay "
			+ "on the screen (sounds: %s, changes: %d)") % [sounds, changes[0]]))
	sounds.clear()
	changes[0] = 0
	await click(MOUSE_BUTTON_LEFT, _on_screen(tabs[TEAM]))
	results.append(report(_on_tab(tabs, pages) == TEAM and sounds.is_empty() and changes[0] == 0,
			"a click on TEAM, already shown, changes nothing and makes no sound (sounds: %s, changes: %d)"
			% [sounds, changes[0]]))
	screen.disconnect(&"tab_changed", count_change)
	await _a_held_push_steps_once(screen, tabs, pages, results)
	await tap(KEY_LEFT)
	await tap(KEY_ESCAPE)
	results.append(report(not screen.is_visible_in_tree() and main_panel.is_visible_in_tree()
			and has_focus(credits_button), "one Esc from LICENSES goes back to the menu, on CREDITS"))
	await press_on(menu, ^"%CreditsButton", KEY_ENTER)
	results.append(report(_on_tab(tabs, pages) == TEAM, "the credits open again on TEAM"))
	await tap(KEY_ESCAPE)
	await press_on(menu, ^"%OptionsButton", KEY_ENTER)
	await process_frame
	var settings_marks: Array[Rect2] = _marks_of(options.get_node(^"Heading") as Control, options)
	var settings_height: float = options.get_combined_minimum_size().y
	await tap(KEY_ESCAPE)
	await press_on(menu, ^"%CreditsButton", KEY_ENTER)
	await process_frame
	_lined_up_with_the_settings(first_marks, settings_marks, "opened first, the settings %.0f px tall then, %.0f px open"
			% [settings_height_unopened, settings_height], results)
	_lined_up_with_the_settings(_marks_of(screen.get_node(^"%Heading") as Control, screen),
			settings_marks, "opened after the settings", results)
	await _the_tabs_follow_the_settings_underline(menu, tabs, results)
	await remove_main(main)


func _the_tabs_follow_the_settings_underline(menu: Node, tabs: Array[Button], results: Array[bool]) -> void:
	var options: OptionsMenu = menu.get_node(^"%OptionsMenu") as OptionsMenu
	var lined: Array[bool] = []
	var others_lined: Array[bool] = []
	for shown: bool in [true, false]:
		await tap(KEY_ESCAPE)
		options.tab_underline_shown = shown
		await press_on(menu, ^"%CreditsButton", KEY_ENTER)
		lined.append(_underline_shows(tabs[TEAM]))
		others_lined.append(_underline_shows(tabs[THIRD_PARTY]) or _underline_shows(tabs[LICENSES]))
	results.append(report(lined[0] and not lined[1] and not others_lined[0] and not others_lined[1],
			("the selected tab is underlined only while the settings underline theirs (settings on: %s, "
			+ "off: %s; the other tabs: %s)") % [lined[0], lined[1], others_lined]))


func _underline_shows(tab: Button) -> bool:
	for style: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed", &"focus"]:
		var box: StyleBoxFlat = tab.get_theme_stylebox(style) as StyleBoxFlat
		if box != null and box.border_width_bottom > 0:
			return true
	return false


func _fit_the_root() -> void:
	await process_frame
	root.size = Vector2i(int(ProjectSettings.get_setting("display/window/size/viewport_width")),
			int(ProjectSettings.get_setting("display/window/size/viewport_height")))
	await process_frame


func _marks_of(heading: Control, back_owner: Node) -> Array[Rect2]:
	return [heading.get_global_rect(), (back_owner.get_node(^"%BackButton") as Control).get_global_rect()]


func _lined_up_with_the_settings(marks: Array[Rect2], settings_marks: Array[Rect2], when: String,
		results: Array[bool]) -> void:
	var heading: Rect2 = marks[0]
	var back: Rect2 = marks[1]
	results.append(report(absf(heading.position.y - settings_marks[0].position.y) <= ALIGN_SLACK
			and absf(heading.get_center().x - settings_marks[0].get_center().x) <= ALIGN_SLACK,
			"the heading stands where the settings have theirs, %s (%s, settings %s)"
			% [when, heading.position, settings_marks[0].position]))
	results.append(report(absf(back.end.x - settings_marks[1].end.x) <= ALIGN_SLACK
			and absf(back.position.y - settings_marks[1].position.y) <= ALIGN_SLACK,
			"BACK stands where the settings have theirs, %s (%s, settings %s)"
			% [when, back.end, settings_marks[1].end]))


func _on_tab(tabs: Array[Button], pages: Array[Control]) -> int:
	var shown: int = -1
	for index: int in tabs.size():
		var selected: bool = tabs[index].theme_type_variation == SELECTED_TAB
		if selected != pages[index].is_visible_in_tree():
			return -1
		if selected:
			if shown != -1:
				return -1
			shown = index
	return shown


func _a_held_push_steps_once(screen: Control, tabs: Array[Button], pages: Array[Control],
		results: Array[bool]) -> void:
	var steps: Array[int] = [0]
	var count_step: Callable = func() -> void: steps[0] += 1
	screen.connect(&"tab_changed", count_step)
	Input.parse_input_event(_key_event(KEY_RIGHT, true))
	await process_frame
	for _echo: int in KEY_ECHOES:
		var echo: InputEventKey = _key_event(KEY_RIGHT, true)
		echo.echo = true
		Input.parse_input_event(echo)
		await process_frame
	Input.parse_input_event(_key_event(KEY_RIGHT, false))
	await process_frame
	results.append(report(_on_tab(tabs, pages) == THIRD_PARTY and steps[0] == 1,
			"Right held on TEAM steps once, to THIRD PARTY, through %d echoes: %d steps"
			% [KEY_ECHOES, steps[0]]))
	steps[0] = 0
	for strength: float in STICK_PUSH:
		var motion: InputEventJoypadMotion = InputEventJoypadMotion.new()
		motion.axis = JOY_AXIS_LEFT_X
		motion.axis_value = strength
		Input.parse_input_event(motion)
		await process_frame
	results.append(report(_on_tab(tabs, pages) == TEAM and steps[0] == 1,
			"one push of the stick to the left steps once, back to TEAM (%s): %d steps"
			% [STICK_PUSH, steps[0]]))
	screen.disconnect(&"tab_changed", count_step)


func _the_team_page_names_everyone(data: CreditsData, page: Control, results: Array[bool]) -> void:
	var looks: Dictionary[String, StringName] = _looks_of_the_texts(page)
	var missing: PackedStringArray = []
	for member: String in data.team:
		if looks.get(member, &"") != NAME_LOOK:
			missing.append(member)
	results.append(report(missing.is_empty(), "TEAM names each member as a row (missing: %s)"
			% ", ".join(missing)))
	var broken: PackedStringArray = []
	for label: Node in page.find_children("*", "Label", true, false):
		if (label as Label).get_line_count() > 1:
			broken.append((label as Label).text)
	results.append(report(broken.is_empty(), "TEAM shows each name on one line (broken: %s)"
			% ", ".join(broken)))


func _the_third_party_page_shows_every_entry(data: CreditsData, page: Control,
		results: Array[bool]) -> void:
	var sections: Dictionary[String, Array] = {}
	var unsectioned: PackedStringArray = []
	for entry: CreditEntry in data.third_party:
		if entry.section.is_empty():
			unsectioned.append(entry.title)
		if not sections.has(entry.section):
			sections[entry.section] = []
		sections[entry.section].append(entry)
	var expected: Array[String] = []
	for section: String in sections:
		expected.append(_line(SECTION_LOOK, section))
		for entry: CreditEntry in sections[section]:
			expected.append(_line(NAME_LOOK, entry.title))
			expected.append(_line(DETAIL_LOOK, CreditsText.AUTHOR_LINE % entry.author))
			expected.append(_line(DETAIL_LOOK, entry.license))
			expected.append(_line(DETAIL_LOOK, entry.source))
	var shown: Array[String] = []
	for control: Control in texts_in(page):
		if control is Label and control.is_visible_in_tree():
			shown.append(_line(control.theme_type_variation, (control as Label).text))
	var first_off: int = 0
	while first_off < mini(shown.size(), expected.size()) and shown[first_off] == expected[first_off]:
		first_off += 1
	results.append(report(unsectioned.is_empty() and shown == expected,
			("THIRD PARTY shows, line by line and in order, each section and under it each entry's title, "
			+ "author, license and source: %d lines of %d, first difference at line %d (%s, expected %s); "
			+ "without a section: %s")
			% [shown.size(), expected.size(), first_off,
			shown[first_off] if first_off < shown.size() else "nothing",
			expected[first_off] if first_off < expected.size() else "nothing", ", ".join(unsectioned)]))


func _line(look: StringName, text: String) -> String:
	return "%s: %s" % [look, text]


func _one_move(sounds: Array[StringName]) -> bool:
	return sounds.size() == 1 and sounds[0] == &"move"


func _looks_of_the_texts(page: Control) -> Dictionary[String, StringName]:
	var looks: Dictionary[String, StringName] = {}
	for control: Control in texts_in(page):
		if control is Label and control.is_visible_in_tree():
			looks[(control as Label).text] = control.theme_type_variation
	return looks


func _end_and_home_move(bar: ScrollBar, page_name: String, results: Array[bool]) -> void:
	var start: float = bar.value
	await tap(KEY_END)
	var bottom: float = maxf(bar.max_value - bar.page, bar.min_value)
	var room: float = bottom - bar.min_value
	results.append(report(room > SCROLL_SLACK and absf(start - bar.min_value) <= SCROLL_SLACK
			and absf(bar.value - bottom) <= SCROLL_SLACK,
			"End goes from the top of %s to its bottom, %.0f px down (at %.0f of %.0f; it scrolls %.0f px)"
			% [page_name, bar.value - start, bar.value, bottom, room]))
	await tap(KEY_HOME)
	results.append(report(room > SCROLL_SLACK and absf(bar.value - bar.min_value) <= SCROLL_SLACK,
			"Home comes back up %.0f px to the top of %s (at %.0f)" % [bottom - bar.value, page_name,
			bar.value]))


func _bar_of(page: Control) -> ScrollBar:
	if page is ScrollContainer:
		return (page as ScrollContainer).get_v_scroll_bar()
	return (page as RichTextLabel).get_v_scroll_bar()


func _on_screen(control: Control) -> Vector2:
	return root.get_final_transform() * (control.get_global_transform_with_canvas() * (control.size / 2.0))


func _laid_out(label: RichTextLabel) -> bool:
	var deadline: int = Time.get_ticks_msec() + LAYOUT_WAIT_MS
	while not label.is_finished() and Time.get_ticks_msec() < deadline:
		await process_frame
	return label.is_finished()


func _down_held_speeds_up(bar: ScrollBar, results: Array[bool]) -> void:
	await tap(KEY_HOME)
	await press_key(KEY_DOWN, true)
	var start: float = bar.value
	for _frame: int in HALF_HOLD_FRAMES:
		await process_frame
	var middle: float = bar.value
	for _frame: int in HALF_HOLD_FRAMES:
		await process_frame
	var end: float = bar.value
	await press_key(KEY_DOWN, false)
	results.append(report(middle > start and end - middle > middle - start,
			"Down held scrolls, faster in its second half: %.0f px, then %.0f px"
			% [middle - start, end - middle]))


func _the_page_keys_move(bar: ScrollBar, results: Array[bool]) -> void:
	var room: float = bar.max_value - bar.page - bar.min_value
	var start: float = bar.value
	await tap(KEY_END)
	results.append(report(room > bar.page and absf(bar.value - (bar.max_value - bar.page)) <= SCROLL_SLACK,
			"End goes to the bottom, %.0f px down (at %.0f of %.0f; it scrolls %.0f px, more than a page)"
			% [bar.value - start, bar.value, bar.max_value - bar.page, room]))
	await tap(KEY_HOME)
	results.append(report(room > bar.page and absf(bar.value - bar.min_value) <= SCROLL_SLACK,
			"Home goes to the top (%.0f)" % bar.value))
	await tap(KEY_PAGEDOWN)
	results.append(report(room > bar.page and absf(bar.value - bar.page) <= SCROLL_SLACK,
			"Page Down goes one page down (%.0f, page %.0f)" % [bar.value, bar.page]))
	await tap(KEY_PAGEUP)
	results.append(report(absf(bar.value - bar.min_value) <= SCROLL_SLACK,
			"Page Up comes one page back (%.0f)" % bar.value))


func _a_page_jump_with_down_held_stays(bar: ScrollBar, results: Array[bool]) -> void:
	await tap(KEY_HOME)
	await press_key(KEY_DOWN, true)
	var before: float = bar.value
	await tap(KEY_PAGEDOWN)
	var after: float = bar.value
	await press_key(KEY_DOWN, false)
	results.append(report(after - before >= bar.page - SCROLL_SLACK,
			"Page Down with Down held jumps a page and the hold goes on from there (%.0f px, page %.0f)"
			% [after - before, bar.page]))


static func _words(text: String) -> PackedStringArray:
	return text.replace("\t", " ").replace("\r", " ").replace("\n", " ").split(" ", false)
