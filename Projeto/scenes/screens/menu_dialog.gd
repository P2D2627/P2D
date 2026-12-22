class_name MenuDialog
extends ConfirmationDialog

## A question a menu asks, in the menus' look: no window of its own, the menu's corners round it.

## The node that blurs and darkens the whole screen behind the question, in the menu that asks it.
@export var blur: Control


func _ready() -> void:
	get_label().horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	visibility_changed.connect(_on_visibility_changed)
	window_input.connect(_on_window_input)
	if blur != null:
		blur.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


## The way back that is not a key, as B, shuts the question as Esc does: hidden, then canceled.
func _on_window_input(event: InputEvent) -> void:
	if event is InputEventKey or not event.is_action_pressed(&"ui_cancel", false, true):
		return
	set_input_as_handled()
	hide()
	canceled.emit()


func _on_visibility_changed() -> void:
	if blur != null:
		blur.visible = visible
