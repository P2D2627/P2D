extends "res://tests/support/menu_test.gd"

const ROW_INDENT: float = 32.0
const TOLERANCE: float = 0.5
const SCREEN_SIZE: Vector2i = Vector2i(1920, 1080)
const SETTLE_FRAMES: int = 30
const SECTION_LOOK: StringName = &"OptionsSection"
const OPTIONS_PATH: NodePath = ^"%OptionsMenu"
const OPTIONS_BUTTON_PATH: NodePath = ^"%OptionsButton"
const CHARACTER_ART_PATH: NodePath = ^"MenuBackdrop/Character/Art"


func _initialize() -> void:
	await process_frame
	root.size = SCREEN_SIZE
	await process_frame
	var main: Node = await new_main()
	(main_menu_node(main, OPTIONS_BUTTON_PATH) as Button).pressed.emit()
	await wait_frames(SETTLE_FRAMES)
	var options: OptionsMenu = main_menu_node(main, OPTIONS_PATH) as OptionsMenu
	var results: Array[bool] = []
	results.append(await _every_tab_indents_its_rows_under_its_headings(options))
	results.append(_the_band_keeps_clear_of_the_character(main, options))
	await remove_main(main)
	finish(results)


func _every_tab_indents_its_rows_under_its_headings(options: OptionsMenu) -> bool:
	var seen: Array[String] = []
	var wrong: Array[String] = []
	for tab: Node in options.get_node(^"%Tabs").get_children():
		(tab as Button).grab_focus()
		await wait_frames(SETTLE_FRAMES)
		var headings: Array[float] = []
		var titles: Array[float] = []
		for label: Label in _visible_labels(options):
			if label.theme_type_variation == SECTION_LOOK:
				headings.append(_text_left(label))
			elif _is_row_title(label):
				titles.append(_text_left(label))
		var line: String = "%s: %d headings at %s, %d row titles at %s" % [(tab as Button).text,
				headings.size(), _span(headings), titles.size(), _span(titles)]
		seen.append(line)
		if headings.is_empty() or titles.is_empty() or not _all_at(headings, headings[0]) \
				or not _all_at(titles, headings[0] + ROW_INDENT):
			wrong.append(line)
	return report(wrong.is_empty(), "Every tab's row titles start %.0f px right of its headings (%s; wrong: %s)"
			% [ROW_INDENT, "; ".join(seen), wrong])


func _the_band_keeps_clear_of_the_character(main: Node, options: OptionsMenu) -> bool:
	var art: TextureRect = main_menu_node(main, CHARACTER_ART_PATH) as TextureRect
	var drawn: Rect2i = art.texture.get_image().get_used_rect()
	var art_rect: Rect2 = art.get_global_rect()
	var art_right: float = art_rect.position.x + drawn.end.x * art_rect.size.x / art.texture.get_width()
	var menu: Rect2 = options.get_global_rect()
	var band_left: float = menu.position.x - options.highlight_margin.x
	var band_right: float = menu.end.x + options.highlight_margin.x
	return report(band_left >= art_right and band_right <= SCREEN_SIZE.x,
			"The options' band, at %.1f to %.1f px, keeps clear of the character's art, drawn up to %.1f px, "
			% [band_left, band_right, art_right] + "and inside the %d px screen" % SCREEN_SIZE.x)


func _visible_labels(options: OptionsMenu) -> Array[Label]:
	var labels: Array[Label] = []
	for node: Node in options.get_node(^"Pages").find_children("*", "Label", true, false):
		if (node as Label).is_visible_in_tree():
			labels.append(node as Label)
	return labels


func _is_row_title(label: Label) -> bool:
	var parent: Node = label.get_parent()
	if parent is GridContainer:
		return label.get_index() % (parent as GridContainer).columns == 0
	return parent is HBoxContainer and label.get_index() == 0


func _text_left(label: Label) -> float:
	return label.get_global_rect().position.x + label.get_theme_stylebox(&"normal").get_margin(SIDE_LEFT)


func _all_at(values: Array[float], at: float) -> bool:
	for value: float in values:
		if absf(value - at) > TOLERANCE:
			return false
	return true


func _span(values: Array[float]) -> String:
	if values.is_empty():
		return "none"
	return "%.1f to %.1f" % [values.min(), values.max()]
