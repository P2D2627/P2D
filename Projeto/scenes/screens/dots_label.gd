class_name DotsLabel
extends Label

@export_range(0.1, 2.0, 0.05, "suffix:s") var dot_time: float = 0.4
@export_range(1, 6, 1) var most_dots: int = 3

var _word: String = ""
var _shown_time: float = 0.0


func _ready() -> void:
	_word = text.rstrip(".")
	horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	visibility_changed.connect(_on_visibility_changed)
	_on_visibility_changed()


func _notification(what: int) -> void:
	if what == NOTIFICATION_THEME_CHANGED and is_node_ready():
		_hold_the_word()


func _process(delta: float) -> void:
	_shown_time += delta
	_show_dots()


func restart() -> void:
	_shown_time = 0.0
	_hold_the_word()
	_show_dots()
	set_process(true)


func _on_visibility_changed() -> void:
	if is_visible_in_tree():
		restart()
	else:
		set_process(false)


func _show_dots() -> void:
	var dots: int = 1 + int(_shown_time / dot_time) % most_dots
	text = _word + ".".repeat(dots)


func _hold_the_word() -> void:
	var font_size: int = get_theme_font_size(&"font_size")
	var widest: float = get_theme_font(&"font").get_string_size(_word + ".".repeat(most_dots),
			HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	offset_left = offset_right - ceilf(widest + get_theme_stylebox(&"normal").get_minimum_size().x)
