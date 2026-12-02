class_name NameEntry
extends CanvasLayer

## The screen where the player names the man, after Velvet asks: a title that says what it asks for,
## as her balloon hides while it waits, the name as typed, a line that says
## what is wrong with it, and a keyboard on the screen, of letters, hyphen and apostrophe, with Shift,
## Space, Delete and Done. The gamepad's A presses the key in focus and B deletes, and holding either
## repeats. The keyboard types at any time, whatever key has the focus; Backspace deletes and Enter is
## Done; it repeats on its own, at the system's rate. Pause, Esc or Start, goes through to the pause.
## The Accept or Back that closed Velvet's line may still be down when the screen opens: the screen
## listens only once both are up, and again after a pause. There is no time limit. Done with nothing
## is taken, as ""; Done with a name the rules refuse says why and waits. The screen only says what
## was chosen: what the name does to the game is for whoever listens.
## It looks like the balloon: a black plate in a double light line, with the balloon's ornaments on
## it, and keys as small plates; the key in focus turns over, a light plate under a dark letter.
## It sounds as the menus, through Feedback, which plays only what it is asked: the player's moves of
## the focus click, a character, Space or Shift clicks as a switch, a delete thuds, Done blows and a
## refusal is the two thuds, each with its pulse on the controller in use. The focus it moves itself,
## and a delete with nothing to delete, are silent.

## The player pressed Done on a name the rules take, as kept, or on nothing, as "". The screen has
## closed.
signal chosen(typed_name: String)

const Rules = preload("res://scenes/screens/name_entry/name_rules.gd")
## The keyboard's letter rows, top to bottom, as Shift shows them.
const ROWS: PackedStringArray = ["QWERTYUIOP", "ASDFGHJKL", "ZXCVBNM-'"]
const SHIFT_TEXT: String = "Shift"
const SPACE_TEXT: String = "Space"
const DELETE_TEXT: String = "Delete"
const DONE_TEXT: String = "Done"
const TAKEN_MESSAGE: String = "Someone down here already has that name."
const WRONG_CHARACTERS_MESSAGE: String = "Only letters, spaces, hyphens and apostrophes."
const NO_LETTER_MESSAGE: String = "A name needs at least one letter."
## Said with the rules' Max Length in it.
const TOO_LONG_MESSAGE: String = "%d characters at most."
## The actions that move the focus between keys, which go on to the keys.
const NAVIGATION_ACTIONS: Array[StringName] = [&"ui_left", &"ui_right", &"ui_up", &"ui_down",
		&"ui_focus_next", &"ui_focus_prev"]
## The first character a key types: below it are the control characters, as Tab.
const FIRST_PRINTABLE: int = 0x20
## The delete control character, which some keyboards send.
const DELETE_CHARACTER: int = 0x7F
## A key's letter colours that would not show on the focus's light plate: Shift on, and the mouse
## over it.
const COLORS_UNDER_FOCUS: Array[StringName] = [&"font_pressed_color", &"font_hover_color",
		&"font_hover_pressed_color"]

## The levels' lines: no one may take the name of someone who speaks in them. test_name_entry.gd
## checks the list has every .dialogue in res://dialogue/.
@export var dialogues: Array[DialogueResource] = []

@export_group("Keys")
## A letter key's size, in px.
@export var key_size: Vector2 = Vector2(104.0, 96.0)
## The width of Shift, Delete and Done, in px.
@export var wide_key_width: float = 216.0
## The width of Space, in px.
@export var space_key_width: float = 432.0
## The room between two keys, across and down, in px.
@export var key_gap: int = 12

@export_group("Gamepad repeat")
## Seconds A or B is held before its key repeats.
@export_range(0.1, 1.0, 0.01, "suffix:s") var repeat_delay: float = 0.4
## Seconds between repeats, after the delay.
@export_range(0.02, 0.5, 0.01, "suffix:s") var repeat_interval: float = 0.08

var _rules: Rules
var _typed: String = ""
## Whether the next letter is a capital. It turns off after a character and on when the name is
## empty.
var _shift: bool = false
## False from opening, and from the end of a pause, until Accept and Back are both up.
var _listening: bool = false
var _keys: Array[Button] = []
var _letter_keys: Array[Button] = []
var _shift_key: Button
var _space_key: Button
var _delete_key: Button
var _done_key: Button
## The key the focus was on last, for after a pause.
var _last_focus: Button
## The key the gamepad holds down to repeat, null if none, and the action that holds it.
var _held_key: Button
var _held_action: StringName = &""
var _repeat_left: float = 0.0
## The process frame of the player's last press of a navigation action: a focus change in it is theirs.
var _navigation_frame: int = -1

@onready var _screen: Control = %Screen
@onready var _field: Label = %Typed
@onready var _message: Label = %Message
@onready var _rows: VBoxContainer = %Keys
@onready var _feedback: MenuFeedback = %Feedback


func _ready() -> void:
	_rules = Rules.new(Rules.speakers_of(dialogues))
	_build_keys()
	_close()
	_open_if_alone.call_deferred()


func _notification(what: int) -> void:
	if what == NOTIFICATION_UNPAUSED and is_node_ready() and is_open():
		_let_go()
		_listening = false
		_listen_if_up()
		(_last_focus if _last_focus != null else _keys[0]).grab_focus()


func _input(event: InputEvent) -> void:
	if event.is_action(&"pause"):
		return
	if not _listening:
		_listen_if_up()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouse:
		return
	if _is_navigation(event):
		if event.is_pressed():
			_navigation_frame = Engine.get_process_frames()
		return
	get_viewport().set_input_as_handled()
	if event is InputEventKey:
		_on_key(event as InputEventKey)
	elif event is InputEventJoypadButton:
		_on_button(event as InputEventJoypadButton)


func _process(delta: float) -> void:
	if not _listening:
		_listen_if_up()
	if _held_key == null:
		return
	if not Input.is_action_pressed(_held_action):
		_let_go()
		return
	_repeat_left -= delta
	if _repeat_left <= 0.0:
		_repeat_left = repeat_interval
		_press(_held_key)


## Shows the screen empty, with Shift on and the focus on the first letter.
func open() -> void:
	_set_typed("")
	_set_shift(true)
	_let_go()
	_listening = false
	_listen_if_up()
	_screen.show()
	_keys[0].grab_focus()
	set_process(true)
	set_process_input(true)


func is_open() -> bool:
	return _screen.visible


## What the screen says of a name the rules refuse; "" for one it takes.
static func message_for(verdict: Rules.Verdict) -> String:
	match verdict:
		Rules.Verdict.TAKEN:
			return TAKEN_MESSAGE
		Rules.Verdict.WRONG_CHARACTERS:
			return WRONG_CHARACTERS_MESSAGE
		Rules.Verdict.NO_LETTER:
			return NO_LETTER_MESSAGE
		Rules.Verdict.TOO_LONG:
			return TOO_LONG_MESSAGE % Rules.MAX_LENGTH
	return ""


## Run on its own, with F6, the screen opens, so it can be tried without a level.
func _open_if_alone() -> void:
	if get_tree().current_scene == self:
		open()


func _close() -> void:
	_let_go()
	set_process(false)
	set_process_input(false)
	_screen.hide()


func _build_keys() -> void:
	_rows.add_theme_constant_override(&"separation", key_gap)
	for letters: String in ROWS:
		var row: HBoxContainer = _add_row()
		for letter: String in letters:
			_letter_keys.append(_add_key(row, letter, key_size.x))
	var bottom: HBoxContainer = _add_row()
	_shift_key = _add_key(bottom, SHIFT_TEXT, wide_key_width)
	_shift_key.toggle_mode = true
	_space_key = _add_key(bottom, SPACE_TEXT, space_key_width)
	_delete_key = _add_key(bottom, DELETE_TEXT, wide_key_width)
	_done_key = _add_key(bottom, DONE_TEXT, wide_key_width)


func _add_row() -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override(&"separation", key_gap)
	_rows.add_child(row)
	return row


func _add_key(row: HBoxContainer, text: String, width: float) -> Button:
	var key: Button = Button.new()
	key.text = text
	key.custom_minimum_size = Vector2(width, key_size.y)
	key.focus_mode = Control.FOCUS_ALL
	key.pressed.connect(_press.bind(key))
	key.focus_entered.connect(_on_key_focused.bind(key))
	key.focus_exited.connect(_paint_focus.bind(key, false))
	row.add_child(key)
	_keys.append(key)
	return key


## The screen listens once Accept and Back, the actions that close a line, are both up.
func _listen_if_up() -> void:
	if not Input.is_action_pressed(&"ui_accept") and not Input.is_action_pressed(&"ui_cancel"):
		_listening = true


func _is_navigation(event: InputEvent) -> bool:
	for action: StringName in NAVIGATION_ACTIONS:
		if event.is_action(action):
			return true
	return false


func _on_key(event: InputEventKey) -> void:
	if event.is_action_pressed(&"ui_text_submit"):
		_submit()
	elif event.is_action_pressed(&"ui_text_backspace", true):
		_delete()
	elif event.pressed and event.unicode >= FIRST_PRINTABLE and event.unicode != DELETE_CHARACTER:
		_type(String.chr(event.unicode), event.echo)


func _on_button(event: InputEventJoypadButton) -> void:
	if event.is_action_pressed(&"ui_accept"):
		var key: Button = _focused_key()
		if key != null:
			# Held before it is pressed, so that a refusal can stop the repeat.
			_hold(key, &"ui_accept")
			_press(key)
	elif event.is_action_pressed(&"ui_cancel"):
		_delete()
		_hold(_delete_key, &"ui_cancel")
	elif _held_key != null and event.is_action_released(_held_action):
		_let_go()


func _focused_key() -> Button:
	var focus: Control = get_viewport().gui_get_focus_owner()
	return focus as Button if focus != null and _keys.has(focus) else null


## Starts repeating a key the gamepad holds down, if it is one that repeats: not Shift nor Done.
func _hold(key: Button, action: StringName) -> void:
	if key == _shift_key or key == _done_key or not is_open():
		return
	_held_key = key
	_held_action = action
	_repeat_left = repeat_delay


func _let_go() -> void:
	_held_key = null
	_held_action = &""


func _press(key: Button) -> void:
	if key == _shift_key:
		_set_shift(not _shift)
		_feedback.play_switch()
	elif key == _space_key:
		_type(" ")
	elif key == _delete_key:
		_delete()
	elif key == _done_key:
		_submit()
	else:
		_type(key.text)


## Echo: the keyboard's repeat of a key held down.
func _type(character: String, echo: bool = false) -> void:
	if _typed.length() >= Rules.MAX_LENGTH:
		_refuse(Rules.Verdict.TOO_LONG, echo)
	elif not _rules.allows(character):
		_refuse(Rules.Verdict.WRONG_CHARACTERS, echo)
	else:
		_set_typed(_typed + character)
		_set_shift(false)
		_feedback.play_switch()


func _delete() -> void:
	if _typed.is_empty():
		return
	_set_typed(_typed.left(-1))
	if _typed.is_empty():
		_set_shift(true)
	_feedback.play_back()


func _submit() -> void:
	var verdict: Rules.Verdict = _rules.check(_typed)
	if verdict == Rules.Verdict.ACCEPTED or verdict == Rules.Verdict.EMPTY:
		_feedback.play_confirm()
		_close()
		chosen.emit(Rules.clean(_typed))
	else:
		_refuse(verdict)


## Says why, and what is typed stays. It sounds once for each press: the gamepad's key stops repeating, and the keyboard's
## echoes of the same refusal are silent, as it cannot be stopped.
func _refuse(verdict: Rules.Verdict, echo: bool = false) -> void:
	_let_go()
	var said_already: bool = _message.text == message_for(verdict)
	_message.text = message_for(verdict)
	if not (echo and said_already):
		_feedback.play_refuse()


func _set_typed(typed: String) -> void:
	_typed = typed
	_field.text = typed
	_message.text = ""


func _set_shift(on: bool) -> void:
	_shift = on
	_shift_key.set_pressed_no_signal(on)
	for key: Button in _letter_keys:
		key.text = key.text.to_upper() if on else key.text.to_lower()


func _on_key_focused(key: Button) -> void:
	_last_focus = key
	_paint_focus(key, true)
	if Engine.get_process_frames() == _navigation_frame:
		_feedback.play_move()


## The focus's plate is drawn over the key in whatever state it is, but the letter takes the state's
## colour: in focus, the key's letters take the focus's colour in every state, so they show.
func _paint_focus(key: Button, focused: bool) -> void:
	for color: StringName in COLORS_UNDER_FOCUS:
		if focused:
			key.add_theme_color_override(color, key.get_theme_color(&"font_focus_color"))
		else:
			key.remove_theme_color_override(color)
