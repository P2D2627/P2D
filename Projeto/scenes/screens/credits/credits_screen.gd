extends PanelContainer

signal closed

const CreditsText = preload("res://scenes/screens/credits/credits_text.gd")
const CreditsData = preload("res://scenes/screens/credits/credits_data.gd")
const CREDITS_HEADING: String = "CREDITS"
const LICENSES_HEADING: String = "LICENSES"
const MOVED_ELSEWHERE_PX: float = 1.0

@export var data: CreditsData

@export_group("Scrolling")
@export_range(50.0, 2000.0, 10.0, "suffix:px/s") var scroll_start_speed: float = 300.0
@export_range(500.0, 20000.0, 100.0, "suffix:px/s") var scroll_max_speed: float = 5000.0
@export_range(0.1, 5.0, 0.1, "suffix:s") var scroll_ramp_time: float = 2.0

var _held_time: float = 0.0
var _position: float = 0.0
var _licenses_built: bool = false

@onready var _heading: Label = %Heading
@onready var _credits_text: RichTextLabel = %CreditsText
@onready var _licenses_text: RichTextLabel = %LicensesText
@onready var _licenses_row: Control = %LicensesRow
@onready var _licenses_button: Button = %LicensesButton
@onready var _back_button: Button = %BackButton


func _ready() -> void:
	_licenses_button.pressed.connect(_show_licenses)
	_back_button.pressed.connect(_go_back)
	if data != null:
		_credits_text.text = CreditsText.credits(data)
	if get_parent() == get_tree().root:
		open.call_deferred()


func _process(delta: float) -> void:
	var direction: float = Input.get_axis(&"ui_up", &"ui_down")
	if not is_visible_in_tree() or not has_focus() or is_zero_approx(direction):
		_held_time = 0.0
		return
	var bar: ScrollBar = _shown_text().get_v_scroll_bar()
	if absf(bar.value - _position) >= MOVED_ELSEWHERE_PX:
		_position = bar.value
	_held_time += delta
	var ramp: float = clampf(_held_time / scroll_ramp_time, 0.0, 1.0)
	var speed: float = lerpf(scroll_start_speed, scroll_max_speed, ramp * ramp)
	_position = clampf(_position + direction * speed * delta, bar.min_value,
			maxf(bar.max_value - bar.page, bar.min_value))
	bar.value = _position


func _gui_input(event: InputEvent) -> void:
	var bar: ScrollBar = _shown_text().get_v_scroll_bar()
	if event.is_action_pressed(&"ui_accept") and _licenses_row.visible:
		_licenses_button.pressed.emit()
	elif event.is_action_pressed(&"ui_page_down", true):
		bar.value += bar.page
	elif event.is_action_pressed(&"ui_page_up", true):
		bar.value -= bar.page
	elif event.is_action_pressed(&"ui_home"):
		bar.value = bar.min_value
	elif event.is_action_pressed(&"ui_end"):
		bar.value = bar.max_value
	elif not (event.is_action(&"ui_up") or event.is_action(&"ui_down")):
		return
	accept_event()


func _unhandled_input(event: InputEvent) -> void:
	if is_visible_in_tree() and event.is_action_pressed(&"ui_cancel"):
		_back_button.pressed.emit()
		get_viewport().set_input_as_handled()


func open() -> void:
	_show_credits()
	_credits_text.scroll_to_line(0)
	show()
	grab_focus()


func _show_credits() -> void:
	_heading.text = CREDITS_HEADING
	_licenses_text.hide()
	_credits_text.show()
	_licenses_row.show()
	_held_time = 0.0


func _show_licenses() -> void:
	if not _licenses_built and data != null:
		_licenses_text.text = CreditsText.licenses(data, true)
		_licenses_built = true
	_heading.text = LICENSES_HEADING
	_credits_text.hide()
	_licenses_row.hide()
	_licenses_text.show()
	_licenses_text.scroll_to_line(0)
	_held_time = 0.0
	grab_focus()


func _go_back() -> void:
	if _licenses_text.visible:
		_show_credits()
		grab_focus()
		return
	hide()
	closed.emit()


func _shown_text() -> RichTextLabel:
	return _licenses_text if _licenses_text.visible else _credits_text
