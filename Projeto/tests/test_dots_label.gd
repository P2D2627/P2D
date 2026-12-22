extends "res://tests/support/player_test.gd"

const INDICATOR_SCENE: PackedScene = preload("res://scenes/screens/save_indicator.tscn")
const THEME_PATH: String = "res://themes/ui_theme.tres"
const MAIN_SCENE_PATH: String = "res://main.tscn"
const DOTS_SCRIPT_PATH: String = "res://scenes/screens/dots_label.gd"
const WATCH_FRAMES: int = 90
const LEFT_TOLERANCE: float = 0.5
const LOADING_TEXTS: Array[String] = ["Loading.", "Loading..", "Loading..."]


func _initialize() -> void:
	await process_frame
	var results: Array[bool] = []
	results.append(await _saving_holds_its_word())
	results.append(await _a_dots_label_counts_and_holds_its_word())
	results.append(_loading_is_a_dots_label())
	finish(results)


func _saving_holds_its_word() -> bool:
	var indicator: SaveIndicator = INDICATOR_SCENE.instantiate() as SaveIndicator
	root.add_child(indicator)
	await process_frame
	var label: Label = indicator.get_node(^"%Label") as Label
	indicator.show_saved()
	var seen: Dictionary = await _watch(label)
	indicator.queue_free()
	await process_frame
	return report(seen.texts.size() >= 3 and seen.spread <= LEFT_TOLERANCE,
			"Saving: %d texts %s, the word's left edge moved %.1f px (at most %.1f)"
			% [seen.texts.size(), seen.texts, seen.spread, LEFT_TOLERANCE])


func _a_dots_label_counts_and_holds_its_word() -> bool:
	if not ResourceLoader.exists(DOTS_SCRIPT_PATH):
		return report(false, "Loading: %s does not exist" % DOTS_SCRIPT_PATH)
	var label := Label.new()
	label.set_script(load(DOTS_SCRIPT_PATH))
	label.theme = load(THEME_PATH) as Theme
	label.text = "Loading..."
	label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	label.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	root.add_child(label)
	var seen: Dictionary = await _watch(label)
	label.hide()
	await process_frame
	label.show()
	await process_frame
	var after_showing_again: String = label.text
	label.queue_free()
	await process_frame
	var counted: bool = seen.texts.slice(0, LOADING_TEXTS.size()) == LOADING_TEXTS
	return report(counted and seen.spread <= LEFT_TOLERANCE and after_showing_again == LOADING_TEXTS[0],
			"Loading: texts %s (expected %s first), the word's left edge moved %.1f px; shown again: %s"
			% [seen.texts, LOADING_TEXTS, seen.spread, after_showing_again])


func _loading_is_a_dots_label() -> bool:
	var state: SceneState = (load(MAIN_SCENE_PATH) as PackedScene).get_state()
	var script_path: String = ""
	for node: int in state.get_node_count():
		if state.get_node_name(node) != &"Loading":
			continue
		for property: int in state.get_node_property_count(node):
			if state.get_node_property_name(node, property) == &"script":
				var script: Script = state.get_node_property_value(node, property) as Script
				script_path = script.resource_path if script != null else ""
	return report(script_path == DOTS_SCRIPT_PATH,
			"Main's Loading label runs %s (expected %s)" % [script_path, DOTS_SCRIPT_PATH])


func _watch(label: Label) -> Dictionary:
	var texts: Array[String] = []
	var lefts: Array[float] = []
	for _frame: int in WATCH_FRAMES:
		await process_frame
		if texts.is_empty() or texts.back() != label.text:
			texts.append(label.text)
			lefts.append(_word_left(label))
	var spread: float = (lefts.max() - lefts.min()) if not lefts.is_empty() else INF
	return {texts = texts, spread = spread}


func _word_left(label: Label) -> float:
	var font: Font = label.get_theme_font(&"font")
	var font_size: int = label.get_theme_font_size(&"font_size")
	var line_width: float = font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var box: StyleBox = label.get_theme_stylebox(&"normal")
	var inner_left: float = label.global_position.x + box.get_margin(SIDE_LEFT)
	var inner_width: float = label.size.x - box.get_minimum_size().x
	match label.horizontal_alignment:
		HORIZONTAL_ALIGNMENT_RIGHT:
			return inner_left + inner_width - line_width
		HORIZONTAL_ALIGNMENT_CENTER:
			return inner_left + (inner_width - line_width) / 2.0
	return inner_left
