class_name MenuDialog
extends ConfirmationDialog

## A question a menu asks, in the menus' look: no window of its own, the menu's corners round it, the
## menu's crosses beside the selected answer, and its text centred. What lies behind it is blurred
## while it shows, so the text reads over the rows it covers: the menu that asks it hands it a node
## with the screen blur shader (blur), which it puts over its own place. The main menu asks before a
## new game replaces a save; the options ask before a reset, and whether to keep a new display mode
## or window size.
## Esc and the controller's B both answer Cancel: Godot's dialog takes only a key as its way back.

## The node that blurs what lies behind the question, in the menu that asks it; none leaves the
## background as it is.
@export var blur: Control


func _ready() -> void:
	get_label().horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	visibility_changed.connect(_on_visibility_changed)
	window_input.connect(_on_window_input)


## The way back that is not a key, as B, shuts the question as Esc does: hidden, then canceled.
func _on_window_input(event: InputEvent) -> void:
	if event is InputEventKey or not event.is_action_pressed(&"ui_cancel", false, true):
		return
	set_input_as_handled()
	hide()
	canceled.emit()


func _on_visibility_changed() -> void:
	if blur == null:
		return
	blur.visible = visible
	if visible:
		blur.global_position = Vector2(position)
		blur.size = Vector2(size)
