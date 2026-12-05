extends "res://tests/support/menu_test.gd"

const CreditsText = preload("res://scenes/screens/credits/credits_text.gd")
const CreditsData = preload("res://scenes/screens/credits/credits_data.gd")
const CreditEntry = preload("res://scenes/screens/credits/credit_entry.gd")
const DATA_PATH: String = "res://scenes/screens/credits/credits.tres"
const HALF_HOLD_FRAMES: int = 30
const LAYOUT_WAIT_MS: int = 10000
const SCROLL_SLACK: float = 1.0
const BRACKETS: String = "[yyyy]"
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
	var credits: RichTextLabel = screen.get_node(^"%CreditsText") as RichTextLabel
	var licenses: RichTextLabel = screen.get_node(^"%LicensesText") as RichTextLabel
	await press_on(menu, ^"%CreditsButton", KEY_ENTER)
	results.append(report(screen.is_visible_in_tree() and credits.is_visible_in_tree()
			and not licenses.is_visible_in_tree() and not main_panel.visible,
			"Enter on CREDITS shows the credits alone"))
	results.append(report(credits.text == CreditsText.credits(data), "the credits view shows credits()"))
	await tap(KEY_DOWN)
	results.append(report(has_focus(screen), "Down keeps the focus on the screen"))
	await tap(KEY_ENTER)
	results.append(report(licenses.is_visible_in_tree() and not credits.is_visible_in_tree(),
			"Enter shows the licenses in place of the credits"))
	results.append(report(licenses.text == CreditsText.licenses(data, true),
			"the licenses view shows licenses(), reflowed"))
	results.append(report(licenses.get_parsed_text().contains(BRACKETS),
			"%s shows as written: BBCode is off" % BRACKETS))
	results.append(report(await _laid_out(licenses), "the licenses are laid out, in their own thread, within %d ms"
			% LAYOUT_WAIT_MS))
	await _down_held_speeds_up(licenses.get_v_scroll_bar(), results)
	await _the_page_keys_move(licenses.get_v_scroll_bar(), results)
	await _a_page_jump_with_down_held_stays(licenses.get_v_scroll_bar(), results)
	await tap(KEY_ESCAPE)
	results.append(report(screen.is_visible_in_tree() and credits.is_visible_in_tree()
			and not licenses.is_visible_in_tree(), "Esc from the licenses goes back to the credits"))
	await tap(KEY_ESCAPE)
	results.append(report(not screen.is_visible_in_tree() and main_panel.is_visible_in_tree()
			and has_focus(credits_button), "Esc from the credits goes back to the menu, on CREDITS"))
	await remove_main(main)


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
	await tap(KEY_END)
	results.append(report(absf(bar.value - (bar.max_value - bar.page)) <= SCROLL_SLACK,
			"End goes to the bottom (%.0f of %.0f)" % [bar.value, bar.max_value - bar.page]))
	await tap(KEY_HOME)
	results.append(report(absf(bar.value - bar.min_value) <= SCROLL_SLACK,
			"Home goes to the top (%.0f)" % bar.value))
	await tap(KEY_PAGEDOWN)
	results.append(report(absf(bar.value - bar.page) <= SCROLL_SLACK,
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
