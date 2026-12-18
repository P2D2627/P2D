class_name ControlsMenu
extends VBoxContainer

## The options screen's Controls tab.

## A key, mouse button or controller part was taken as action's new binding.
signal rebound(action: StringName)
## The player stopped the wait: Esc or B in the keyboard's column, Esc or Start in the pad's.
signal wait_cancelled
## What was pressed or pushed while a cell waited cannot be that cell's binding.
signal input_refused
signal status_changed(text: String)
signal replace_custom_asked(profile: StringName, from: Control)

## Where the autoload Settings is in the tree, looked up once the screen is ready.
const SETTINGS_PATH: NodePath = ^"/root/Settings"
const LAST_DEVICE_PATH: NodePath = ^"/root/LastDevice"
## What an action's cell shows while it waits.
const PRESS_TEXT: String = "Press…"
const EMPTY_TEXT: String = "—"
const WAITING_KEY_TEXT: String = "Press a key or mouse button. Esc or B cancels."
const WAITING_PAD_TEXT: String = "Press a button, or push a stick or trigger. Esc or Start cancels."
## What the screen says after a key the keyboard's column cannot take, with the key's name.
const REFUSED_TEXT: String = "Can't use %s. Try another key."
## The name shown for a refused key that has none.
const UNNAMED_KEY: String = "that key"
## What the screen says after a pad button no cell can take, with its name.
const PAD_REFUSED_TEXT: String = "Can't use %s. Try another button."
const UNNAMED_BUTTON: String = "that button"
const PAD_IN_KEYS_TEXT: String = "This cell takes a key or mouse button. Esc or B cancels."
const KEYS_IN_PAD_TEXT: String = "This cell takes a controller button. Esc or Start cancels."
const ONLY_ONE_TEXT: String = "%s is the only one %s has. Give it another first."
const ALREADY_TEXT: String = "%s is already one of %s's."
const CELL_DESCRIPTIONS: Array[String] = [
	"Select, then press a key or mouse button. A fixed profile becomes Custom.",
	"Select, then press a button or push a stick or trigger. A fixed profile becomes Custom.",
]
const COLUMN_TITLES: Array[String] = ["Keyboard", "Controller"]
## The keys that only bind as they are let go, with nothing pressed meanwhile.
const MODIFIERS: Array[Key] = [KEY_SHIFT, KEY_CTRL, KEY_ALT]
## What the screen says while a modifier is held, with its name: it binds once let go.
const HELD_TEXT: String = "Let go of %s to use it."
const PAD_CANCEL_ACTION: StringName = &"pause"
## How far back an axis must come, as a share of its way, before its next push counts.
const AXIS_RELEASE: float = 0.3
const AXIS_PRESS: float = 0.5
## The width of a cell, in px, so the rows do not jump as the texts change.
const CELL_WIDTH: float = 166.0
const CELL_GAP: int = 16
## The theme's looks for an action's name and its cells: the size of the other tabs' rows.
const ROW_TITLE: StringName = &"OptionsRowTitle"
const ROW_TEXT: StringName = &"OptionsLabel"
const BINDING: StringName = &"OptionsBinding"
const CHOICE: StringName = &"OptionsChoice"
## The name of the row that picks how the prompts draw the gamepad's buttons.
const PAD_BUTTONS_TITLE: String = "Gamepad buttons"

var _cells: Dictionary[StringName, Array] = {}
var _titles: Array[Label] = []
## The action whose cell waits; empty while none does.
var _waiting_action: StringName = &""
var _waiting_column: InputProfiles.Column = InputProfiles.Column.KEYBOARD
var _waiting_slot: int = 0
## What the screen says after a refused input; empty until one is.
var _refused_text: String = ""
## The gamepad axes pushed past the release during the wait, by device (x) and axis (y).
var _pushed_axes: Dictionary[Vector2i, bool] = {}
## The modifier held down during the wait, which binds as it is let go; KEY_NONE while none is.
var _held_modifier: Key = KEY_NONE
## The list that picks how the prompts draw the gamepad's buttons, made in _ready.
var _pad_buttons_option: OptionButton
var _status: String = ""
var _asked_wait: Callable = Callable()

@onready var _settings: GameSettings = get_node(SETTINGS_PATH) as GameSettings
@onready var _last_device: GameLastDevice = get_node_or_null(LAST_DEVICE_PATH) as GameLastDevice
@onready var _profile_option: OptionButton = %ProfileOption
@onready var _bindings: GridContainer = %Bindings
## The key table's scroll: the rows past its height show as the focus or the wheel reaches them.
@onready var _bindings_scroll: ScrollContainer = %BindingsScroll
@onready var _options: GridContainer = %ControlOptions


## The profile list has the profiles in the order of InputProfiles.PROFILES.
func _ready() -> void:
	for profile: StringName in InputProfiles.PROFILES:
		_profile_option.add_item(InputProfiles.PROFILES[profile])
	_add_column_titles()
	for action: StringName in InputProfiles.ACTIONS:
		_add_binding_row(action)
	_add_pad_buttons_row()
	_profile_option.item_selected.connect(_on_profile_selected)
	if _last_device != null:
		_last_device.pad_changed.connect(_show_settings)
	_show_settings()


## While a cell waits, the next press of its column is its new binding.
func _input(event: InputEvent) -> void:
	if _waiting_action == &"":
		return
	var motion: InputEventJoypadMotion = event as InputEventJoypadMotion
	if motion != null:
		get_viewport().set_input_as_handled()
		_on_axis_moved(motion)
		return
	if _waiting_column == InputProfiles.Column.PAD:
		_on_pad_cell_input(event)
	else:
		_on_key_cell_input(event)


## Losing the focus, as with Alt+Tab, drops a held modifier.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_FOCUS_IN:
		_drop_held_modifier()


## Shows the tab with what Settings holds; the options screen gives the focus.
func open() -> void:
	_asked_wait = Callable()
	_stop_waiting()
	show()


## Hides the tab, and a waiting cell stops waiting.
func close() -> void:
	_asked_wait = Callable()
	_stop_waiting()
	hide()


func is_waiting_for_a_key() -> bool:
	return _waiting_action != &""


func status_text() -> String:
	if _waiting_action == &"":
		return ""
	if _held_modifier != KEY_NONE:
		return HELD_TEXT % OS.get_keycode_string(_held_modifier)
	if not _refused_text.is_empty():
		return _refused_text
	return WAITING_PAD_TEXT if _waiting_column == InputProfiles.Column.PAD else WAITING_KEY_TEXT


func cell(action: StringName, column: InputProfiles.Column, slot: int) -> Button:
	return (_cells[action][column] as Array)[slot] as Button


func cell_descriptions() -> Dictionary[Control, String]:
	var descriptions: Dictionary[Control, String] = {}
	for action: StringName in _cells:
		for column: InputProfiles.Column in InputProfiles.Column.values():
			for each: Button in _cells[action][column]:
				descriptions[each] = CELL_DESCRIPTIONS[column]
	return descriptions


func row_titles() -> Array[Label]:
	return _titles


## The grid over the profile list where the options screen puts the controls' options.
func options_grid() -> GridContainer:
	return _options


## Down from the options grid's last control goes on to the profile list.
func link_options() -> void:
	var last: Control = null
	for child: Node in _options.get_children():
		var control: Control = child as Control
		if control != null and control.focus_mode != Control.FOCUS_NONE:
			last = control
	if last == null:
		return
	last.focus_neighbor_bottom = last.get_path_to(_profile_option)
	_profile_option.focus_neighbor_top = _profile_option.get_path_to(last)


## The tab's last control, over the options screen's Reset and Back: the gamepad buttons' list.
func last_control() -> Control:
	return _pad_buttons_option


func replace_custom() -> void:
	if not _asked_wait.is_valid():
		return
	var wait: Callable = _asked_wait
	_asked_wait = Callable()
	wait.call()


func _on_key_cell_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if (key != null and not key.pressed and _held_modifier != KEY_NONE
			and InputProfiles.keycode_of(key) == _held_modifier):
		get_viewport().set_input_as_handled()
		_held_modifier = KEY_NONE
		_answer(key)
		return
	if not event.is_pressed() or event.is_echo():
		return
	get_viewport().set_input_as_handled()
	_drop_held_modifier()
	if event.is_action(&"ui_cancel"):
		_cancel()
		return
	if key != null and InputProfiles.keycode_of(key) in MODIFIERS:
		_held_modifier = InputProfiles.keycode_of(key)
		_refused_text = ""
		_show_settings()
		return
	if InputProfiles.is_pad_event(event):
		_refuse(PAD_IN_KEYS_TEXT)
		return
	_answer(event)


func _on_pad_cell_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	get_viewport().set_input_as_handled()
	if event.is_action(PAD_CANCEL_ACTION):
		_cancel()
		return
	if not InputProfiles.is_pad_event(event):
		_refuse(KEYS_IN_PAD_TEXT)
		return
	_answer(event)


func _add_column_titles() -> void:
	var corner: Control = Control.new()
	corner.name = "ColumnsCorner"
	_bindings.add_child(corner)
	for column: InputProfiles.Column in InputProfiles.Column.values():
		var title: Label = Label.new()
		title.name = "%sTitle" % COLUMN_TITLES[column]
		title.theme_type_variation = ROW_TEXT
		title.text = COLUMN_TITLES[column]
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_bindings.add_child(title)


func _add_binding_row(action: StringName) -> void:
	var title: Label = Label.new()
	title.theme_type_variation = ROW_TITLE
	title.text = InputProfiles.ACTIONS[action]
	_bindings.add_child(title)
	_titles.append(title)
	var pascal: String = String(action).to_pascal_case()
	var columns: Array = []
	for column: InputProfiles.Column in InputProfiles.Column.values():
		var kind: String = "Key" if column == InputProfiles.Column.KEYBOARD else "Pad"
		var row: HBoxContainer = HBoxContainer.new()
		row.name = "%s%ss" % [pascal, kind]
		row.add_theme_constant_override(&"separation", CELL_GAP)
		var cells: Array[Button] = []
		for slot: int in InputProfiles.SLOTS:
			var each: Button = Button.new()
			each.name = "%s%s%d" % [pascal, kind, slot + 1]
			each.theme_type_variation = BINDING
			each.custom_minimum_size.x = CELL_WIDTH
			each.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			each.pressed.connect(_start_waiting.bind(action, column, slot))
			row.add_child(each)
			cells.append(each)
		_bindings.add_child(row)
		columns.append(cells)
	_cells[action] = columns


## The row under the bindings that picks how the prompts draw the gamepad's buttons.
func _add_pad_buttons_row() -> void:
	var row: HBoxContainer = HBoxContainer.new()
	row.name = "PadButtonsRow"
	var title: Label = Label.new()
	title.theme_type_variation = ROW_TITLE
	title.text = PAD_BUTTONS_TITLE
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pad_buttons_option = OptionButton.new()
	_pad_buttons_option.name = "PadButtonsOption"
	_pad_buttons_option.theme_type_variation = CHOICE
	for style: StringName in GameSettings.PAD_BUTTONS:
		_pad_buttons_option.add_item(GameSettings.PAD_BUTTONS[style])
	_pad_buttons_option.item_selected.connect(_on_pad_buttons_selected)
	row.add_child(title)
	row.add_child(_pad_buttons_option)
	add_child(row)
	move_child(row, _bindings_scroll.get_index() + 1)


## Sets every control to what Settings holds.
func _show_settings() -> void:
	var profile: StringName = _settings.get_input_profile()
	_profile_option.select(InputProfiles.PROFILES.keys().find(profile))
	_pad_buttons_option.select(GameSettings.PAD_BUTTONS.keys().find(_settings.get_pad_buttons()))
	var family: GameLastDevice.PadFamily = _pad_family()
	for action: StringName in _cells:
		var bindings: PackedStringArray = _settings.get_bindings(action)
		for column: InputProfiles.Column in InputProfiles.Column.values():
			var own: PackedStringArray = InputProfiles.in_column(bindings, column)
			var cells: Array = _cells[action][column]
			for slot: int in cells.size():
				var each: Button = cells[slot]
				if action == _waiting_action and column == _waiting_column and slot == _waiting_slot:
					each.text = PRESS_TEXT
				elif slot < own.size():
					each.text = _binding_name(own[slot], family)
				else:
					each.text = EMPTY_TEXT
	_tell_status()


func _tell_status() -> void:
	var status: String = status_text()
	if status != _status:
		_status = status
		status_changed.emit(status)


func _binding_name(binding: String, family: GameLastDevice.PadFamily) -> String:
	if InputProfiles.column_of(binding) == InputProfiles.Column.PAD:
		return PromptGlyph.part_text(InputProfiles.pad_part(binding), family)
	return InputProfiles.binding_title(binding)


func _pad_family() -> GameLastDevice.PadFamily:
	return _last_device.get_pad_family() if _last_device != null else GameLastDevice.PadFamily.XBOX


func _start_waiting(action: StringName, column: InputProfiles.Column, slot: int) -> void:
	if _settings.customize_loses_custom():
		_asked_wait = _wait_on.bind(action, column, slot)
		replace_custom_asked.emit(_settings.get_input_profile(), cell(action, column, slot))
		return
	_wait_on(action, column, slot)


func _wait_on(action: StringName, column: InputProfiles.Column, slot: int) -> void:
	_settings.customize()
	_waiting_action = action
	_waiting_column = column
	_waiting_slot = slot
	_refused_text = ""
	_held_modifier = KEY_NONE
	_seed_pushed_axes()
	_show_settings()


func _seed_pushed_axes() -> void:
	_pushed_axes.clear()
	for device: int in Input.get_connected_joypads():
		for axis: int in InputProfiles.PAD_AXES:
			if absf(Input.get_joy_axis(device, axis as JoyAxis)) >= AXIS_RELEASE:
				_pushed_axes[Vector2i(device, axis)] = true


func _stop_waiting() -> void:
	_waiting_action = &""
	_refused_text = ""
	_held_modifier = KEY_NONE
	_show_settings()


func _cancel() -> void:
	_stop_waiting()
	wait_cancelled.emit()


## Binds what event pressed, or let go for a modifier, to the waiting cell, or refuses it.
func _answer(event: InputEvent) -> void:
	var binding: String = InputProfiles.binding_from_event(event)
	if not binding.is_empty():
		_bind(binding)
		return
	var refusal: String = _refusal_of(event)
	if not refusal.is_empty():
		_refuse(refusal)


func _bind(binding: String) -> void:
	var action: StringName = _waiting_action
	var own: PackedStringArray = InputProfiles.in_column(_settings.get_bindings(action), _waiting_column)
	if binding in own and _waiting_slot >= own.size():
		_refuse(ALREADY_TEXT % [_binding_name(binding, _pad_family()), InputProfiles.ACTIONS.get(action, "")])
		return
	if not _settings.can_bind(action, binding, _waiting_slot):
		var holder: String = InputProfiles.ACTIONS.get(_settings.holder_of(binding, action), "")
		_refuse(ONLY_ONE_TEXT % [_binding_name(binding, _pad_family()), holder])
		return
	_settings.set_custom_binding(action, binding, _waiting_slot)
	_stop_waiting()
	rebound.emit(action)


func _refusal_of(event: InputEvent) -> String:
	var key: InputEventKey = event as InputEventKey
	if key != null:
		return REFUSED_TEXT % _key_name(key)
	var button: InputEventJoypadButton = event as InputEventJoypadButton
	if button != null:
		var part: String = InputProfiles.PAD_BUTTONS.get(button.button_index, "")
		var button_name: String = PromptGlyph.part_text(part, _pad_family())
		return PAD_REFUSED_TEXT % (button_name if not button_name.is_empty() else UNNAMED_BUTTON)
	return ""


## The screen says text, why what was pressed cannot be used, and the wait goes on.
func _refuse(text: String) -> void:
	_refused_text = text
	_show_settings()
	input_refused.emit()


func _on_axis_moved(motion: InputEventJoypadMotion) -> void:
	var axis: Vector2i = Vector2i(motion.device, motion.axis)
	var push: float = absf(motion.axis_value)
	if push < AXIS_RELEASE:
		_pushed_axes.erase(axis)
		return
	if push < AXIS_PRESS or _pushed_axes.has(axis):
		return
	_pushed_axes[axis] = true
	_held_modifier = KEY_NONE
	if _waiting_column == InputProfiles.Column.KEYBOARD:
		_refuse(PAD_IN_KEYS_TEXT)
		return
	var binding: String = InputProfiles.binding_from_event(motion)
	if not binding.is_empty():
		_bind(binding)


## Forgets a held modifier, and the screen says so; nothing if none was held.
func _drop_held_modifier() -> void:
	if _held_modifier != KEY_NONE:
		_held_modifier = KEY_NONE
		_show_settings()


## The key's name, or Unnamed Key for a key that has none.
func _key_name(key: InputEventKey) -> String:
	var key_name: String = OS.get_keycode_string(InputProfiles.keycode_of(key))
	return key_name if not key_name.is_empty() else UNNAMED_KEY


func _on_profile_selected(index: int) -> void:
	_settings.set_input_profile(InputProfiles.PROFILES.keys()[index])
	_show_settings()


func _on_pad_buttons_selected(index: int) -> void:
	_settings.set_pad_buttons(GameSettings.PAD_BUTTONS.keys()[index])
	_show_settings()
