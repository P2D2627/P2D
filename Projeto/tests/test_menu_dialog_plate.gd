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


func _initialize() -> void:
	var dialog: Window = (load(DIALOG_PATH) as PackedScene).instantiate() as Window
	var plate: StyleBox = dialog.get_theme_stylebox(&"panel")
	var results: Array[bool] = []
	results.append(_the_centre_is_a_dark_plate(plate))
	results.append(_the_plate_fades_to_nothing_at_the_edges(plate))
	results.append(_the_text_keeps_its_margins(plate))
	results.append(_every_question_stands_on_the_plate())
	dialog.free()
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
