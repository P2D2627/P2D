class_name GrabPrompt
extends CenterContainer

## A stand-in prompt for the grab, until its art comes: while a demon holds the man.

const PRESS_TEXT: String = "Break free"
const HOLD_TEXT: String = "Hold to break free"
const Scaler = preload("res://scenes/others/text_size/text_scaler.gd")

@export var grab_escape: GrabEscape
@export_range(0.0, 100.0, 1.0, "suffix:px") var screen_margin: float = 16.0

@onready var _label: Label = %Label
@onready var _bar: ProgressBar = %Bar
@onready var _plate: Control = %Plate
@onready var _rest: Vector2 = Vector2(offset_left, offset_top)


## Hidden and still first, so a scene run without a GrabEscape only fails the assert.
func _ready() -> void:
	add_child(Scaler.new(self))
	_on_grab_ended()
	assert(grab_escape != null, "GrabPrompt: assign the player's GrabEscape to Grab Escape.")
	grab_escape.grabbed.connect(_on_grabbed)
	grab_escape.broke_free.connect(_on_grab_ended)
	grab_escape.died.connect(_on_grab_ended)


func _process(_delta: float) -> void:
	_show_what_frees_him()
	_bar.value = grab_escape.get_escape_progress()
	_keep_on_screen()


func _on_grabbed() -> void:
	_show_what_frees_him()
	_bar.value = 0.0
	show()
	set_process(true)


func _on_grab_ended() -> void:
	hide()
	set_process(false)


## The label only takes a new text when the option changed, so it is not laid out again each frame.
func _show_what_frees_him() -> void:
	var text: String = HOLD_TEXT if grab_escape.is_hold_to_escape() else PRESS_TEXT
	if _label.text != text:
		_label.text = text


func _keep_on_screen() -> void:
	var canvas: Transform2D = (get_parent() as CanvasItem).get_global_transform_with_canvas()
	var to_screen: Vector2 = canvas.get_scale()
	var extent: Vector2 = _plate.get_combined_minimum_size() * scale * to_screen
	var corner: Vector2 = canvas * _rest - extent * Scaler.BOTTOM_CENTRE
	var view: Rect2 = get_viewport_rect().grow(-screen_margin)
	var last: Vector2 = view.position.max(view.end - extent)
	var place: Vector2 = _rest + (corner.clamp(view.position, last) - corner) / to_screen
	if place.is_equal_approx(Vector2(offset_left, offset_top)):
		return
	offset_left = place.x
	offset_right = place.x
	offset_top = place.y
	offset_bottom = place.y
