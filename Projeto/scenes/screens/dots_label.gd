class_name DotsLabel
extends Label

const MS_PER_SECOND: float = 1000.0

@export_range(0.1, 2.0, 0.05, "suffix:s") var dot_time: float = 0.4
@export_range(1, 6, 1) var most_dots: int = 3
@export var room_for: String = "Loading"

var _word: String = ""
var _shown_time: float = 0.0
var _last_step_ms: int = 0


func _ready() -> void:
	_word = text.rstrip(".")
	horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	visibility_changed.connect(_on_visibility_changed)
	_on_visibility_changed()


func _notification(what: int) -> void:
	if what == NOTIFICATION_THEME_CHANGED and is_node_ready():
		_hold_the_word()


func _process(delta: float) -> void:
	_shown_time += minf(delta, dot_time)
	_show_dots()


func restart() -> void:
	_shown_time = 0.0
	_hold_the_word()
	_show_dots()
	set_process(true)


func count_through_a_build() -> void:
	_last_step_ms = Time.get_ticks_msec()
	if not is_counting_through_a_build():
		get_tree().node_added.connect(_on_node_added)


func end_the_build() -> void:
	if is_counting_through_a_build():
		get_tree().node_added.disconnect(_on_node_added)


func is_counting_through_a_build() -> bool:
	return get_tree().node_added.is_connected(_on_node_added)


func _on_node_added(_node: Node) -> void:
	var now: int = Time.get_ticks_msec()
	if now - _last_step_ms < dot_time * MS_PER_SECOND:
		return
	_last_step_ms = now
	_shown_time += dot_time
	_show_dots()
	_draw_now()


func _draw_now() -> void:
	RenderingServer.canvas_item_clear(get_canvas_item())
	notification(NOTIFICATION_DRAW)
	RenderingServer.force_draw()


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
	var font: Font = get_theme_font(&"font")
	var dots: String = ".".repeat(most_dots)
	var widest: float = maxf(
			font.get_string_size(_word + dots, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x,
			font.get_string_size(room_for + dots, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x)
	offset_left = offset_right - ceilf(widest + get_theme_stylebox(&"normal").get_minimum_size().x)
