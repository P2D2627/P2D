extends "res://tests/support/player_test.gd"

const ScriptAnswers = preload("res://tests/support/script_answers.gd")
const LEVEL_1_LINES: DialogueResource = preload("res://dialogue/lust.dialogue")
const UI_THEME: Theme = preload("res://themes/ui_theme.tres")
const BALLOON_SCENE: PackedScene = preload("res://scenes/screens/dialogue_balloon.tscn")
const LEVEL_SCENE_PATH: String = "res://scenes/levels/lust/level1.tscn"
const CAMERA_STATS: CameraStats = preload("res://scenes/others/camera/camera_stats.tres")
const FLOOR_PX: float = 26.0
const SAMPLE_SIZE: int = 800
const SAMPLE_TEXT: String = "bdfhklgjpqy"
const MENU_TYPES: Dictionary[StringName, String] = {
	&"MenuFirstOption": "Button", &"MenuOption": "Button", &"MenuSlot": "Button",
	&"OptionsLabel": "Label", &"OptionsChoice": "Label", &"OptionsBinding": "Button",
	&"OptionsDescription": "Label", &"OptionsPrompt": "Button", &"OptionsTab": "Button",
	&"OptionsTabSelected": "Button", &"PromptCaption": "Label", &"PromptKeyName": "Label",
	&"OptionsSection": "Label", &"OptionsRowTitle": "Label",
}


func _initialize() -> void:
	await process_frame
	var results: Array[bool] = []
	results.append(_ink_is_read_from_the_glyphs())
	results.append(await _menu_texts_reach_the_floor())
	results.append(await _balloon_lines_reach_the_floor_at_their_smallest())
	results.append(await _every_level_1_answer_shows_whole_at_the_floor())
	results.append(await _world_texts_reach_the_floor_zoomed_out())
	finish(results)


func _ink_is_read_from_the_glyphs() -> bool:
	var share: float = ink_share(UI_THEME.default_font)
	return report(share > 0.5 and share < 1.5, "the theme font's ink, ascender to descender, is %.3f of its size"
			% share)


func _menu_texts_reach_the_floor() -> bool:
	var low: Array[String] = []
	for type: StringName in MENU_TYPES:
		var text: Control = ClassDB.instantiate(MENU_TYPES[type]) as Control
		text.theme = UI_THEME
		text.theme_type_variation = type
		root.add_child(text)
		var ink: float = text.get_theme_font_size(&"font_size") * ink_share(text.get_theme_font(&"font"))
		if ink < FLOOR_PX:
			low.append("%s %.1f px" % [type, ink])
		text.queue_free()
	await process_frame
	return report(low.is_empty(), "every menu text is at least %.0f px from ascender to descender at 1080p; below: %s"
			% [FLOOR_PX, low])


func _balloon_lines_reach_the_floor_at_their_smallest() -> bool:
	var balloon: DialogueBalloon = BALLOON_SCENE.instantiate()
	root.add_child(balloon)
	await process_frame
	var talk: RichTextLabel = balloon.get_node(^"%DialogueLabel") as RichTextLabel
	var speaker: RichTextLabel = balloon.get_node(^"%CharacterLabel") as RichTextLabel
	var wheel: DialogueWheel = balloon.get_node(^"%Wheel") as DialogueWheel
	var stage: float = talk.get_global_transform_with_canvas().get_scale().y
	var inks: Dictionary[String, float] = {
		"line": balloon.min_text_size * stage * ink_share(talk.get_theme_font(&"normal_font")),
		"speaker": speaker.get_theme_font_size(&"normal_font_size") * stage
				* ink_share(speaker.get_theme_font(&"normal_font")),
		"answer": wheel.min_font_size * stage * ink_share(wheel.answer_font),
		"intent": wheel.min_font_size * stage * ink_share(wheel.intent_font),
	}
	balloon.queue_free()
	await process_frame
	var low: Array[String] = []
	for part: String in inks:
		if inks[part] < FLOOR_PX:
			low.append("%s %.1f px" % [part, inks[part]])
	return report(low.is_empty(), "the balloon's line, speaker and answers at their smallest are at least %.0f px; below: %s"
			% [FLOOR_PX, low])


func _every_level_1_answer_shows_whole_at_the_floor() -> bool:
	var balloon: DialogueBalloon = BALLOON_SCENE.instantiate()
	root.add_child(balloon)
	await process_frame
	var wheel: DialogueWheel = balloon.get_node(^"%Wheel") as DialogueWheel
	var texts: Array[String] = []
	for line: Dictionary in LEVEL_1_LINES.lines.values():
		var text: String = line.get("text", "")
		if line.get("type") == DMConstants.TYPE_RESPONSE and not texts.has(text):
			texts.append(text)
	var cut: Array[String] = []
	var seen: int = 0
	for text: String in texts:
		wheel.responses = ScriptAnswers.as_responses([text])
		await wait_frames(2)
		for slot: Control in wheel.slots:
			var label: Label = slot.get_node(^"Text") as Label
			if not slot.visible or label.text.is_empty():
				continue
			seen += 1
			if label.get_line_count() > wheel.max_text_lines:
				cut.append("\"%s\" %d lines at %d" % [label.text, label.get_line_count(),
						label.get_theme_font_size(&"font_size")])
	var smallest: int = wheel.min_font_size
	var most_lines: int = wheel.max_text_lines
	balloon.queue_free()
	await process_frame
	return report(not texts.is_empty() and seen == texts.size() and cut.is_empty(),
			"all %d answers of level 1's script (%d seen) show whole at the wheel's smallest size (%d), in up to %d lines; cut: %s"
			% [texts.size(), seen, smallest, most_lines, cut])


func _world_texts_reach_the_floor_zoomed_out() -> bool:
	var level: Node = (load(LEVEL_SCENE_PATH) as PackedScene).instantiate()
	root.add_child(level)
	await process_frame
	var zoom: float = CAMERA_STATS.min_lookout_zoom
	var low: Dictionary[String, bool] = {}
	var seen: int = 0
	for node: Node in level.find_children("*", "Label", true, false):
		var label: Label = node as Label
		if label.get_canvas_layer_node() != null or label.text.strip_edges().is_empty():
			continue
		seen += 1
		var settings: LabelSettings = label.label_settings
		var font: Font = settings.font if settings != null and settings.font != null else label.get_theme_font(&"font")
		var size: int = settings.font_size if settings != null else label.get_theme_font_size(&"font_size")
		var ink: float = size * label.get_global_transform().get_scale().y * zoom * ink_share(font)
		if ink < FLOOR_PX:
			low["\"%s\" %.1f px" % [label.text, ink]] = true
	level.queue_free()
	await process_frame
	return report(seen > 0 and low.is_empty(), "level 1's %d world texts are at least %.0f px at the farthest zoom (%.2f); below: %s"
			% [seen, FLOOR_PX, zoom, low.keys()])


func ink_share(font: Font) -> float:
	return (_ink_height(font, SAMPLE_SIZE) - _ink_height(font, SAMPLE_SIZE / 2)) / (SAMPLE_SIZE / 2.0)


func _ink_height(font: Font, font_size: int) -> float:
	var server: TextServer = TextServerManager.get_primary_interface()
	var size: Vector2i = Vector2i(font_size, 0)
	var top: float = 0.0
	var bottom: float = 0.0
	for character: String in SAMPLE_TEXT:
		for rid: RID in font.get_rids():
			var glyph: int = server.font_get_glyph_index(rid, font_size, character.unicode_at(0), 0)
			if glyph == 0:
				continue
			server.font_render_glyph(rid, size, glyph)
			var offset: Vector2 = server.font_get_glyph_offset(rid, size, glyph)
			top = minf(top, offset.y)
			bottom = maxf(bottom, offset.y + server.font_get_glyph_size(rid, size, glyph).y)
			break
	return bottom - top
