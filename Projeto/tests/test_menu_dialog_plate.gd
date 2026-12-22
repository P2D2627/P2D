extends "res://tests/support/player_test.gd"

const DIALOG_PATH: String = "res://scenes/screens/menu_dialog.tscn"
const SCENES_WITH_QUESTIONS: Array[String] = [
	"res://scenes/screens/main_menu.tscn",
	"res://scenes/screens/options_menu.tscn",
	"res://scenes/screens/pause_menu.tscn",
	"res://scenes/screens/dialogue_balloon.tscn",
]
const CENTRE_ALPHA: float = 0.75
const CENTRE_ALPHA_TOLERANCE: float = 0.05
const TEXT_MARGIN_X: float = 100.0
const TEXT_MARGIN_Y: float = 80.0
const KEY_TYPE: StringName = &"PromptKey"
const FRAME_PATH: NodePath = ^"Ornaments/Frame"
const CORNER_NAMES: Array[StringName] = [&"TopLeft", &"TopRight", &"BottomLeft", &"BottomRight"]
const LINE_WIDTH: float = 3.0
const LINE_TUCK: float = 2.0
const SETTLE_FRAMES: int = 2
const PLACE_TOLERANCE: float = 0.5


func _initialize() -> void:
	var dialog: Window = (load(DIALOG_PATH) as PackedScene).instantiate() as Window
	var plate: StyleBox = dialog.get_theme_stylebox(&"panel")
	var results: Array[bool] = []
	results.append(_the_centre_is_a_dark_plate(plate))
	results.append(_the_plate_fades_to_nothing_at_the_edges(plate))
	results.append(_the_text_keeps_its_margins(plate))
	results.append(_every_question_stands_on_the_plate())
	dialog.free()
	results.append(await _a_line_in_the_keys_colour_joins_the_corners())
	finish(results)


func _the_centre_is_a_dark_plate(plate: StyleBox) -> bool:
	var flat: StyleBoxFlat = plate as StyleBoxFlat
	if flat == null:
		return report(false, "The question stands on a dark plate (%s)" % plate.get_class())
	var centre_alpha: float = flat.shadow_color.a
	var stacked: bool = flat.bg_color.a > 0.0
	var dark: bool = flat.shadow_color.get_luminance() < 0.05
	var passed: bool = (flat.draw_center and not stacked and dark
			and absf(centre_alpha - CENTRE_ALPHA) <= CENTRE_ALPHA_TOLERANCE)
	return report(passed, "The plate is dark and %.0f %% opaque at the centre, with no second layer (%.2f, fill %.2f)"
			% [CENTRE_ALPHA * 100.0, centre_alpha, flat.bg_color.a])


func _the_plate_fades_to_nothing_at_the_edges(plate: StyleBox) -> bool:
	var flat: StyleBoxFlat = plate as StyleBoxFlat
	if flat == null:
		return report(false, "The plate fades out at the window's edges (no plate)")
	var fade: float = float(flat.shadow_size)
	var margins: Array[float] = [flat.expand_margin_left, flat.expand_margin_top,
			flat.expand_margin_right, flat.expand_margin_bottom]
	var inset: bool = fade > 0.0 and margins.all(func(margin: float) -> bool: return is_equal_approx(margin, -fade))
	var centred: bool = flat.shadow_offset == Vector2.ZERO
	return report(inset and centred, "The plate fades to nothing exactly at the window's edges (fade %.0f px, margins %s)"
			% [fade, margins])


func _the_text_keeps_its_margins(plate: StyleBox) -> bool:
	var margins: Vector4 = Vector4(plate.content_margin_left, plate.content_margin_top,
			plate.content_margin_right, plate.content_margin_bottom)
	var expected: Vector4 = Vector4(TEXT_MARGIN_X, TEXT_MARGIN_Y, TEXT_MARGIN_X, TEXT_MARGIN_Y)
	return report(margins == expected, "The text keeps the corners' margins (%s)" % margins)


func _every_question_stands_on_the_plate() -> bool:
	var off_plate: Array[String] = []
	var without_questions: Array[String] = []
	for path: String in SCENES_WITH_QUESTIONS:
		var state: SceneState = (load(path) as PackedScene).get_state()
		var questions: int = 0
		for node: int in state.get_node_count():
			var instance: PackedScene = state.get_node_instance(node)
			if instance == null or instance.resource_path != DIALOG_PATH:
				continue
			questions += 1
			for property: int in state.get_node_property_count(node):
				if String(state.get_node_property_name(node, property)).begins_with("theme_override_styles/"):
					off_plate.append("%s:%s" % [path.get_file(), state.get_node_name(node)])
		if questions == 0:
			without_questions.append(path.get_file())
	var passed: bool = off_plate.is_empty() and without_questions.is_empty()
	return report(passed, "Every menu question stands on the dialog's own plate (own style: %s, no question: %s)"
			% [off_plate, without_questions])


func _a_line_in_the_keys_colour_joins_the_corners() -> bool:
	await process_frame
	var dialog: Window = (load(DIALOG_PATH) as PackedScene).instantiate() as Window
	root.add_child(dialog)
	dialog.popup_centered()
	for _frame: int in SETTLE_FRAMES:
		await process_frame
	var frame: Control = dialog.get_node_or_null(FRAME_PATH) as Control
	if frame == null:
		dialog.queue_free()
		return report(false, "A line joins the dialog's corners (no %s)" % FRAME_PATH)
	var corners: Dictionary[StringName, Rect2] = {}
	var under_corners: bool = true
	for corner_name: StringName in CORNER_NAMES:
		var corner: Control = frame.get_parent().get_node(NodePath(corner_name)) as Control
		corners[corner_name] = corner.get_global_rect()
		under_corners = under_corners and frame.get_index() < corner.get_index()
	var top_left: Rect2 = corners[&"TopLeft"]
	var top_right: Rect2 = corners[&"TopRight"]
	var bottom_left: Rect2 = corners[&"BottomLeft"]
	var bottom_right: Rect2 = corners[&"BottomRight"]
	var wanted: Array[Rect2] = [
		Rect2(top_left.end.x, top_left.position.y, top_right.position.x - top_left.end.x, LINE_WIDTH)
				.grow_individual(LINE_TUCK, 0.0, LINE_TUCK, 0.0),
		Rect2(bottom_left.end.x, bottom_left.end.y - LINE_WIDTH,
				bottom_right.position.x - bottom_left.end.x, LINE_WIDTH)
				.grow_individual(LINE_TUCK, 0.0, LINE_TUCK, 0.0),
		Rect2(top_left.position.x, top_left.end.y, LINE_WIDTH, bottom_left.position.y - top_left.end.y)
				.grow_individual(0.0, LINE_TUCK, 0.0, LINE_TUCK),
		Rect2(top_right.end.x - LINE_WIDTH, top_right.end.y, LINE_WIDTH,
				bottom_right.position.y - top_right.end.y)
				.grow_individual(0.0, LINE_TUCK, 0.0, LINE_TUCK),
	]
	var key: StyleBoxFlat = dialog.get_theme_stylebox(&"panel", KEY_TYPE) as StyleBoxFlat
	var key_on_black: Color = Color.BLACK.blend(key.border_color) if key != null else Color.TRANSPARENT
	var drawn: Array[Rect2] = []
	var in_key_colour: bool = key != null and frame.get_child_count() == wanted.size()
	for line: Node in frame.get_children():
		var rect: ColorRect = line as ColorRect
		if rect == null:
			in_key_colour = false
			continue
		drawn.append(rect.get_global_rect())
		in_key_colour = in_key_colour and (frame.modulate * rect.color).is_equal_approx(key_on_black)
	var missing: Array[Rect2] = wanted.filter(func(want: Rect2) -> bool:
			return not drawn.any(func(line: Rect2) -> bool: return _same_place(line, want)))
	dialog.queue_free()
	var passed: bool = missing.is_empty() and under_corners and in_key_colour
	return report(passed, ("A %.0f px line in the keys' colour %s joins each corner to the next, under them %s "
			+ "(lines %s; not drawn %s)") % [LINE_WIDTH, in_key_colour, under_corners, drawn, missing])


static func _same_place(a: Rect2, b: Rect2) -> bool:
	return (a.position.distance_to(b.position) <= PLACE_TOLERANCE
			and a.end.distance_to(b.end) <= PLACE_TOLERANCE)
