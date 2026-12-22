extends "res://tests/support/menu_test.gd"

const BALLOON_SCENE: PackedScene = preload("res://scenes/screens/dialogue_balloon.tscn")
const FLOOR_PX: float = 26.0
const FLOOR_CONTRAST: float = 4.5
const SHOT_SIZE: Vector2i = Vector2i(1920, 1080)
const SETTLE_FRAMES: int = 30
const HIDDEN_FRAMES: int = 2
const SAMPLE_SIZE: int = 200
const SAMPLE_TEXT: String = "bdfhklgjpqy"
const INK_LIGHT: float = 0.5
const DRAWN: float = 0.02
const BEHIND_SHARES: Array[float] = [0.1, 0.9]
const TABS: Array[String] = ["Audio", "Display", "Controls", "Accessibility"]
const ANSWERS: Array[String] = ["(Say you're not weak like them)", "(Admit you might be like them)",
		"(Say you've earned a reward)", "(Ask what happened to them)"]
const DIALOGUE_DIR: String = "res://dialogue"
const LONGEST_LINES: int = 5
const LONGEST_SPEAKER: String = "Beelzebub"
const BALLOON_SIZES: Array[Vector2i] = [Vector2i(28, 36), Vector2i(37, 40)]
const OPENING_FRAMES: int = 600
const OPENING_STEPS: int = 40
const TEXT_COLOURS: Array[StringName] = [&"font_color", &"font_focus_color", &"font_hover_color",
		&"font_pressed_color", &"font_hover_pressed_color", &"font_disabled_color",
		&"font_outline_color", &"font_shadow_color", &"default_color", &"font_placeholder_color",
		&"font_uneditable_color", &"font_selected_color"]
const CLEAR: Color = Color(0.0, 0.0, 0.0, 0.0)

var _ink_shares: Dictionary[Font, float] = {}
var _low: Array[String] = []
var _out_dir: String = ""
var _shots: int = 0


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if not args.is_empty() and DirAccess.dir_exists_absolute(args[0]):
		_out_dir = args[0]
	await _measure_the_longest_lines()
	var main: Node = await new_main()
	settings.reset_to_defaults()
	settings.preview_window_mode(GameSettings.WINDOW_WINDOWED)
	settings.preview_window_size(SHOT_SIZE)
	settings.keep_window()
	await _measure("Main menu")
	await press_on(main.get_node_or_null(^"%MainMenu"), ^"%OptionsButton", KEY_ENTER)
	var options: OptionsMenu = main_menu_node(main, ^"%OptionsMenu") as OptionsMenu
	for tab_name: String in TABS:
		(options.get_node(NodePath("%" + tab_name + "Tab")) as Control).grab_focus()
		await tap(KEY_DOWN)
		await _measure("Options, " + tab_name)
	await remove_main(main)
	main = await new_main()
	await tap(KEY_ENTER)
	await tap(KEY_ENTER)
	await wait_for_the_change(main)
	var level: Node = level_in(main)
	if level == null:
		print("No level after Play: the level's part is not measured.")
	else:
		await _measure_the_opening(level)
		await wait_for_the_camera_back(level)
		await _measure("Level start")
		_measure_world_texts(level)
		await tap(KEY_ESCAPE)
		await _measure("Pause", main.get_node_or_null(^"%PauseMenu"))
		await tap(KEY_ESCAPE)
		var balloon: DialogueBalloon = BALLOON_SCENE.instantiate()
		root.add_child(balloon)
		var wheel: DialogueWheel = balloon.get_node(^"%Wheel") as DialogueWheel
		wheel.responses = _answers()
		(balloon.get_node(^"%Balloon") as Control).show()
		wheel.show()
		await _measure("Answer wheel over the level", balloon)
		balloon.queue_free()
	print("Below %.0f px or %.1f:1: %d" % [FLOOR_PX, FLOOR_CONTRAST, _low.size()])
	for line: String in _low:
		print("  " + line)
	await remove_main(main)
	finish([])


func _measure_the_longest_lines() -> void:
	for sizes: Vector2i in BALLOON_SIZES:
		var balloon: DialogueBalloon = BALLOON_SCENE.instantiate()
		balloon.min_text_size = sizes.x
		balloon.max_text_size = sizes.y
		root.add_child(balloon)
		await process_frame
		var area: Control = balloon.get_node(^"%TextArea") as Control
		var speaker: RichTextLabel = balloon.get_node(^"%CharacterLabel") as RichTextLabel
		var talk: RichTextLabel = balloon.get_node(^"%DialogueLabel") as RichTextLabel
		print("Balloon text from %d to %d px:" % [sizes.x, sizes.y])
		for text: String in _longest_lines():
			var line: DialogueLine = DialogueLine.new()
			line.character = LONGEST_SPEAKER
			line.text = text
			balloon.dialogue_line = line
			for _frame: int in HIDDEN_FRAMES:
				await process_frame
			var chosen: int = talk.get_theme_font_size(&"normal_font_size")
			var room: float = area.size.y - speaker.get_content_height() - area.get_theme_constant(&"separation")
			var height: float = talk.get_theme_font(&"normal_font").get_multiline_string_size(text,
					HORIZONTAL_ALIGNMENT_LEFT, area.size.x, chosen).y
			print("  %d chars at %d px: %.0f of %.0f px%s" % [text.length(), chosen, height, room,
					"" if height <= room else " (over)"])
		balloon.queue_free()
		await process_frame


func _longest_lines() -> Array[String]:
	var spoken: RegEx = RegEx.create_from_string("^\\s*[A-Z][A-Za-z ]+: (.+)$")
	var tags: RegEx = RegEx.create_from_string("\\[[^\\]]*\\]")
	var lines: Array[String] = []
	for file_name: String in DirAccess.get_files_at(DIALOGUE_DIR):
		if not file_name.ends_with(".dialogue"):
			continue
		for raw: String in FileAccess.get_file_as_string(DIALOGUE_DIR.path_join(file_name)).split("\n"):
			var found: RegExMatch = spoken.search(raw)
			if found != null:
				lines.append(tags.sub(found.get_string(1), "", true).strip_edges())
	lines.sort_custom(func(a: String, b: String) -> bool: return a.length() > b.length())
	return lines.slice(0, LONGEST_LINES)


func _measure_the_opening(level: Node) -> void:
	var opening: Opening = opening_in(level)
	if opening == null:
		print("The level has no opening.")
		return
	await wait_until(func() -> bool: return _has_balloon(opening), OPENING_FRAMES)
	var balloon_seen: bool = false
	var entry_seen: bool = false
	for _step: int in OPENING_STEPS:
		var entry: Control = opening.get_node_or_null(^"%NameEntry") as Control
		if entry != null and entry.is_visible_in_tree():
			if not entry_seen:
				await _measure("Name entry")
				entry_seen = true
			await tap(KEY_ENTER)
		elif _has_balloon(opening):
			if not balloon_seen:
				await _measure("Opening balloon")
				balloon_seen = true
			await press_action(&"jump", true)
			await press_action(&"jump", false)
		elif not opening.is_playing():
			return
		else:
			await process_frame


func _measure(state: String, under: Node = null) -> void:
	for _frame: int in SETTLE_FRAMES:
		await process_frame
	var texts: Array[Control] = _shown_texts(under if under != null else root)
	var drawn: Image = root.get_texture().get_image()
	var undo: Array[Callable] = _hide(texts)
	for _frame: int in HIDDEN_FRAMES:
		await process_frame
	var behind: Image = root.get_texture().get_image()
	for step: Callable in undo:
		step.call()
	_save(drawn, state)
	print("%s: %d texts, shot %dx%d, canvas scale %.3f" % [state, texts.size(), drawn.get_width(),
			drawn.get_height(), root.get_final_transform().get_scale().y])
	for text: Control in texts:
		var share: float = await _ink_share(_font_of(text))
		var font_px: float = _size_of(text) * text.get_global_transform_with_canvas().get_scale().y
		var ink: float = font_px * share
		var contrast: float = _contrast(drawn, behind, _window_area(text, drawn))
		var shown_contrast: String = "  n/a " if is_nan(contrast) else "%5.2f:1" % contrast
		var line: String = "%-40s %5.1f px (font %5.1f) %s \"%s\"" % [_short_path(text), ink, font_px,
				shown_contrast, _text_of(text).left(40).replace("\n", " ")]
		print("  " + line)
		if ink < FLOOR_PX or (not is_nan(contrast) and contrast < FLOOR_CONTRAST):
			_low.append("%s: %s" % [state, line])


func _measure_world_texts(level: Node) -> void:
	var camera: GameCamera = level.get_node_or_null(CAMERA_PATH) as GameCamera
	if camera == null or camera.stats == null:
		print("No camera stats: the world's texts are not measured.")
		return
	var zooms: Array[float] = [camera.stats.min_lookout_zoom, camera.stats.idle_zoom]
	print("World texts at zoom %.2f and %.2f, wherever they are:" % zooms)
	var seen: Dictionary[String, bool] = {}
	for node: Node in level.find_children("*", "Label", true, false):
		var label: Label = node as Label
		var kind: String = "%s|%s" % [_short_path(label), label.text]
		if label.get_canvas_layer_node() != null or label.text.strip_edges().is_empty() or seen.has(kind):
			continue
		seen[kind] = true
		var share: float = await _ink_share(_font_of(label))
		var world_px: float = _size_of(label) * label.get_global_transform().get_scale().y
		print("  %-40s %5.1f to %5.1f px \"%s\"" % [_short_path(label), world_px * zooms[0] * share,
				world_px * zooms[1] * share, label.text.left(40).replace("\n", " ")])


func _shown_texts(under: Node) -> Array[Control]:
	var texts: Array[Control] = []
	var screen: Rect2 = root.get_visible_rect()
	for node: Node in under.find_children("*", "Control", true, false):
		var control: Control = node as Control
		if not (control is Label or control is Button or control is RichTextLabel or control is LineEdit):
			continue
		if _text_of(control).strip_edges().is_empty() or not _shown(control):
			continue
		if screen.intersects(control.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, control.size)):
			texts.append(control)
	return texts


func _shown(control: Control) -> bool:
	if not control.is_visible_in_tree():
		return false
	var alpha: float = control.self_modulate.a
	var node: Node = control
	while node != null:
		if node is CanvasItem:
			alpha *= (node as CanvasItem).modulate.a
		elif node is CanvasLayer and not (node as CanvasLayer).visible:
			return false
		node = node.get_parent()
	return alpha > DRAWN


func _hide(texts: Array[Control]) -> Array[Callable]:
	var undo: Array[Callable] = []
	for text: Control in texts:
		for colour: StringName in TEXT_COLOURS:
			if text.has_theme_color_override(colour):
				undo.append(text.add_theme_color_override.bind(colour, text.get_theme_color(colour)))
			else:
				undo.append(text.remove_theme_color_override.bind(colour))
			text.add_theme_color_override(colour, CLEAR)
		var label: Label = text as Label
		if label != null and label.label_settings != null:
			var settings_before: LabelSettings = label.label_settings
			var clear: LabelSettings = settings_before.duplicate() as LabelSettings
			clear.font_color = CLEAR
			clear.outline_color = CLEAR
			clear.shadow_color = CLEAR
			label.label_settings = clear
			undo.append(label.set.bind(&"label_settings", settings_before))
	return undo


func _ink_share(font: Font) -> float:
	if _ink_shares.has(font):
		return _ink_shares[font]
	var layer: CanvasLayer = CanvasLayer.new()
	layer.layer = 128
	var paper: ColorRect = ColorRect.new()
	paper.color = Color.WHITE
	paper.size = root.get_visible_rect().size
	var sample: Label = Label.new()
	sample.text = SAMPLE_TEXT
	sample.add_theme_font_override(&"font", font)
	sample.add_theme_font_size_override(&"font_size", SAMPLE_SIZE)
	sample.add_theme_color_override(&"font_color", Color.BLACK)
	paper.add_child(sample)
	layer.add_child(paper)
	root.add_child(layer)
	for _frame: int in HIDDEN_FRAMES + 1:
		await process_frame
	var image: Image = root.get_texture().get_image()
	var area: Rect2i = _window_area(sample, image)
	layer.queue_free()
	var top: int = -1
	var bottom: int = -1
	for y: int in range(area.position.y, area.end.y):
		for x: int in range(area.position.x, area.end.x):
			if image.get_pixel(x, y).get_luminance() < INK_LIGHT:
				if top < 0:
					top = y
				bottom = y
				break
	var share: float = float(bottom - top + 1) / (SAMPLE_SIZE * root.get_final_transform().get_scale().y)
	print("  ink of %s: %.3f of the font size" % [font.get_font_name(), share])
	_ink_shares[font] = share
	return share


func _contrast(drawn: Image, behind: Image, area: Rect2i) -> float:
	var biggest: float = 0.0
	var gaps: PackedFloat32Array = []
	var inks: PackedFloat32Array = []
	var backs: PackedFloat32Array = []
	for y: int in range(area.position.y, area.end.y):
		for x: int in range(area.position.x, area.end.x):
			var front: Color = drawn.get_pixel(x, y)
			var back: Color = behind.get_pixel(x, y)
			var gap: float = maxf(absf(front.r - back.r), maxf(absf(front.g - back.g), absf(front.b - back.b)))
			gaps.append(gap)
			inks.append(_relative_luminance(front))
			backs.append(_relative_luminance(back))
			biggest = maxf(biggest, gap)
	if biggest < DRAWN:
		return NAN
	var ink: float = inks[gaps.find(biggest)]
	backs.sort()
	var worst: float = INF
	for share: float in BEHIND_SHARES:
		var back: float = backs[mini(floori(share * backs.size()), backs.size() - 1)]
		worst = minf(worst, (maxf(ink, back) + 0.05) / (minf(ink, back) + 0.05))
	return worst


func _relative_luminance(colour: Color) -> float:
	var linear: Color = colour.srgb_to_linear()
	return 0.2126 * linear.r + 0.7152 * linear.g + 0.0722 * linear.b


func _window_area(control: Control, image: Image) -> Rect2i:
	var on_canvas: Rect2 = control.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, control.size)
	var in_window: Rect2i = Rect2i(root.get_final_transform() * on_canvas)
	return in_window.intersection(Rect2i(Vector2i.ZERO, image.get_size()))


func _font_of(control: Control) -> Font:
	var label: Label = control as Label
	if label != null and label.label_settings != null and label.label_settings.font != null:
		return label.label_settings.font
	return control.get_theme_font(&"normal_font" if control is RichTextLabel else &"font")


func _size_of(control: Control) -> int:
	var label: Label = control as Label
	if label != null and label.label_settings != null:
		return label.label_settings.font_size
	return control.get_theme_font_size(&"normal_font_size" if control is RichTextLabel else &"font_size")


func _text_of(control: Control) -> String:
	if control is Label:
		return (control as Label).text
	if control is Button:
		return (control as Button).text
	if control is RichTextLabel:
		return (control as RichTextLabel).get_parsed_text()
	if control is LineEdit:
		var line: LineEdit = control as LineEdit
		return line.text if not line.text.is_empty() else line.placeholder_text
	return ""


func _short_path(control: Control) -> String:
	return "%s/%s" % [control.get_parent().name, control.name]


func _answers() -> Array:
	var answers: Array = []
	for text: String in ANSWERS:
		var answer: DialogueResponse = DialogueResponse.new()
		answer.text = text
		answer.next_id = DMConstants.ID_END
		answers.append(answer)
	return answers


func _save(image: Image, state: String) -> void:
	if _out_dir.is_empty():
		return
	_shots += 1
	image.save_png("%s/%02d_%s.png" % [_out_dir, _shots, state.to_snake_case().replace(",", "")])
