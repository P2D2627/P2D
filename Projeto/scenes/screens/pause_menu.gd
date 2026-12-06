class_name PauseMenu
extends CanvasLayer

## The pause screen, over the game seen through the MenuBackdrop (the character in the light.

signal resume_requested
signal main_menu_requested

## Whether Back went down while the pause showed.
var _back_went_down_here: bool = false

@onready var _panel: Control = %Panel
@onready var _resume_button: Button = %ResumeButton
@onready var _options_button: Button = %OptionsButton
@onready var _main_menu_button: Button = %MainMenuButton
@onready var _options_menu: OptionsMenu = %OptionsMenu
@onready var _backdrop: MenuBackdrop = $MenuBackdrop
@onready var _main_menu_dialog: ConfirmationDialog = %MainMenuDialog
@onready var _crosses: MenuCrosses = $Crosses


func _ready() -> void:
	_resume_button.pressed.connect(resume_requested.emit)
	_options_button.pressed.connect(_show_options)
	_main_menu_button.pressed.connect(_ask_before_leaving)
	_main_menu_dialog.confirmed.connect(main_menu_requested.emit)
	_main_menu_dialog.canceled.connect(_on_leaving_canceled)
	_main_menu_dialog.visibility_changed.connect(_on_dialog_visibility_changed)
	_options_menu.closed.connect(_on_options_closed)
	_options_menu.resume_requested.connect(resume_requested.emit)


## Back (B on the gamepad) closes the pause when it is let go, as the buttons do.
func _unhandled_input(event: InputEvent) -> void:
	if not visible or not event.is_action(&"ui_cancel"):
		return
	if event.is_pressed():
		_back_went_down_here = true
	elif _back_went_down_here:
		_back_went_down_here = false
		resume_requested.emit()
		get_viewport().set_input_as_handled()


## Shows the pause screen on its own panel with Resume selected.
func open() -> void:
	_back_went_down_here = false
	_main_menu_dialog.hide()
	_options_menu.hide()
	_backdrop.recede(false, true)
	_panel.show()
	show()
	_resume_button.grab_focus()


## The character steps back while the options show, so the two do not fight for the eye.
func _show_options() -> void:
	_panel.hide()
	_backdrop.recede(true)
	_options_menu.open()


func _on_options_closed() -> void:
	_backdrop.recede(false)
	_panel.show()
	_options_button.grab_focus()


func _ask_before_leaving() -> void:
	_main_menu_dialog.popup_centered()
	_main_menu_dialog.get_cancel_button().grab_focus()


func _on_leaving_canceled() -> void:
	_main_menu_button.grab_focus()


func _on_dialog_visibility_changed() -> void:
	_crosses.visible = not _main_menu_dialog.visible
