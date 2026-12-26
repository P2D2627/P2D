extends "res://tests/support/menu_test.gd"

const OPTIONS_SCENE: PackedScene = preload("res://scenes/screens/options_menu.tscn")
const SECTION_LOOK: StringName = &"OptionsSection"
const KEY_TABLE: String = "(key table)"
const SCREEN_HEIGHT: float = 1080.0
const PAGES: Dictionary[String, NodePath] = {
	"Audio": ^"%AudioPage",
	"Display": ^"%DisplayPage",
	"Controls": ^"%ControlsMenu",
	"Accessibility": ^"%AccessibilityPage",
}
const EXPECTED: Dictionary[String, Array] = {
	"Audio": [
		["VOLUME", ["Master", "Music", "Effects", "Ambience", "Interface"]],
		["SOUND", ["Mono", "Sound in background"]],
	],
	"Display": [
		["WINDOW", ["Display mode", "Window size", "Pause when unfocused"]],
		["FRAMES", ["V-Sync", "Frame rate limit"]],
		["PICTURE", ["Brightness", "Fewer particles"]],
	],
	"Controls": [
		["PLAYING", ["Crucifix", "Hold to escape"]],
		["VIBRATION", ["Vibration", "Constant vibration"]],
		["KEYS", [KEY_TABLE]],
	],
	"Accessibility": [
		["MOTION", ["Screen shake", "Reduce motion", "Background motion"]],
		["SCREEN", ["Flashes", "Cinematic bars", "Text size"]],
		["HELP", ["Show hidden dangers"]],
	],
}
const PICTURE_WITH_MOTION_BLUR: Array = ["PICTURE", ["Brightness", "Motion blur", "Fewer particles"]]


func _initialize() -> void:
	await process_frame
	root.size = Vector2i(1920, 1080)
	await process_frame
	var options: OptionsMenu = OPTIONS_SCENE.instantiate() as OptionsMenu
	options.theme = load(UI_THEME_PATH) as Theme
	root.add_child(options)
	options.open()
	await process_frame
	var results: Array[bool] = []
	results.append(_each_tab_groups_its_rows_under_headings(options))
	results.append(_no_heading_takes_the_focus(options))
	results.append(_the_screen_fits_1080_px(options))
	results.append(_motion_blur_shows_only_switched_on(options))
	options.queue_free()
	await process_frame
	finish(results)


func _each_tab_groups_its_rows_under_headings(options: OptionsMenu) -> bool:
	var wrong: Array[String] = []
	for tab: String in PAGES:
		var sections: Array = _sections_in(options.get_node(PAGES[tab]) as Control)
		if sections != EXPECTED[tab]:
			wrong.append("%s: %s" % [tab, sections])
	return report(wrong.is_empty(), "Each tab groups its rows under its headings (wrong: %s)" % [wrong])


func _no_heading_takes_the_focus(options: OptionsMenu) -> bool:
	var focusable: Array[String] = []
	var headings: int = 0
	for node: Node in options.find_children("*", "Label", true, false):
		var label: Label = node as Label
		if label.theme_type_variation != SECTION_LOOK:
			continue
		headings += 1
		if label.focus_mode != Control.FOCUS_NONE or label.mouse_filter != Control.MOUSE_FILTER_IGNORE:
			focusable.append(label.text)
	return report(headings > 0 and focusable.is_empty(),
			"No heading takes the focus or the mouse (%d headings; taking it: %s)" % [headings, focusable])


func _the_screen_fits_1080_px(options: OptionsMenu) -> bool:
	var height: float = options.get_combined_minimum_size().y
	var pages: Array[String] = []
	for tab: String in PAGES:
		pages.append("%s %.0f" % [tab, (options.get_node(PAGES[tab]) as Control).get_combined_minimum_size().y])
	return report(height <= SCREEN_HEIGHT, "The options screen fits a 1080 px screen: %.0f px (pages: %s)"
			% [height, ", ".join(pages)])


func _motion_blur_shows_only_switched_on(options: OptionsMenu) -> bool:
	var page: Control = options.get_node(PAGES["Display"]) as Control
	var grid: GridContainer = options.get_node(^"%Display") as GridContainer
	var whole_rows: Array[bool] = [_shows_whole_rows(grid)]
	options.motion_blur_shown = true
	var shown: Array = _sections_in(page).back()
	var height: float = options.get_combined_minimum_size().y
	whole_rows.append(_shows_whole_rows(grid))
	options.motion_blur_shown = false
	var hidden_again: bool = _sections_in(page) == EXPECTED["Display"]
	return report(shown == PICTURE_WITH_MOTION_BLUR and height <= SCREEN_HEIGHT and hidden_again
			and whole_rows == [true, true],
			"Motion Blur Shown on: %s, the screen %.0f px tall; off again, hidden %s; whole rows off and on %s"
			% [shown, height, hidden_again, whole_rows])


func _shows_whole_rows(grid: GridContainer) -> bool:
	for first: int in range(0, grid.get_child_count(), grid.columns):
		var row: Array[Node] = grid.get_children().slice(first, first + grid.columns)
		if not row.all(func(cell: Control) -> bool: return cell.visible == (row[0] as Control).visible):
			return false
	return true


func _sections_in(page: Control) -> Array:
	var sections: Array = []
	for child: Node in page.get_children():
		var label: Label = child as Label
		if child is HBoxContainer and child.get_child_count() > 0:
			label = child.get_child(0) as Label
		if label != null and label.theme_type_variation == SECTION_LOOK:
			sections.append([label.text, []])
			continue
		var grid: GridContainer = child as GridContainer
		# The key table scrolls, inside its own container.
		if child is ScrollContainer and child.get_child_count() > 0:
			grid = child.get_child(0) as GridContainer
		if grid == null:
			continue
		if grid.name == &"Bindings":
			if not sections.is_empty():
				(sections.back()[1] as Array).append(KEY_TABLE)
			continue
		for first: int in range(0, grid.get_child_count(), grid.columns):
			var title: Label = grid.get_child(first) as Label
			if title == null or not title.visible:
				continue
			if title.theme_type_variation == SECTION_LOOK:
				sections.append([title.text, []])
			elif sections.is_empty():
				sections.append(["(no heading)", [title.text]])
			else:
				(sections.back()[1] as Array).append(title.text)
	return sections
