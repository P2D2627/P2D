class_name GrabPrompt
extends CenterContainer

## A stand-in prompt for the grab, until its art comes: while a demon holds the man.

const PRESS_TEXT: String = "Break free"
const HOLD_TEXT: String = "Hold to break free"
const Scaler = preload("res://scenes/others/text_size/text_scaler.gd")

@export var grab_escape: GrabEscape

@onready var _label: Label = %Label
@onready var _bar: ProgressBar = %Bar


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
