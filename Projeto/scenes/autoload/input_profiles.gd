class_name InputProfiles
extends RefCounted

## The controls the player can choose from: the keys and mouse buttons of each profile, and in Custom
## the controller's buttons too.

enum Column { KEYBOARD, PAD }

## The default profile, which needs no mouse (ADR 0063).
const WASD: StringName = &"wasd"
const ARROWS_AND_QWEASD: StringName = &"arrows_and_qweasd"
const CUSTOM: StringName = &"custom"
const DEFAULT_PROFILE: StringName = WASD
## The profiles, by id, in the order the controls screen lists them, with the name it shows.
const PROFILES: Dictionary[StringName, String] = {
	WASD: "WASD",
	ARROWS_AND_QWEASD: "Arrows",
	CUSTOM: "Custom",
}
## The actions the profiles set, in the order the controls screen shows them.
const ACTIONS: Dictionary[StringName, String] = {
	&"move_left": "Move left",
	&"move_right": "Move right",
	&"move_up": "Move up",
	&"move_down": "Move down",
	&"jump": "Jump",
	&"crucifix": "Crucifix",
	&"interact": "Interact",
	&"power_previous": "Previous power",
	&"power_next": "Next power",
	&"map": "Map",
}
## Keys that can never be remapped to an action: Esc pauses and goes back in the menus.
const RESERVED_KEYS: Array[Key] = [KEY_ESCAPE, KEY_F1, KEY_F2, KEY_F3, KEY_F4, KEY_F7, KEY_F8,
		KEY_F9, KEY_F10, KEY_F11, KEY_META]
## The mouse buttons that can be remapped to an action, with the name a binding keeps.
const MOUSE_BUTTONS: Dictionary[MouseButton, String] = {
	MOUSE_BUTTON_LEFT: "left",
	MOUSE_BUTTON_RIGHT: "right",
	MOUSE_BUTTON_MIDDLE: "middle",
	MOUSE_BUTTON_XBUTTON1: "back",
	MOUSE_BUTTON_XBUTTON2: "forward",
}
const SLOTS: int = 2
const PAD_BUTTONS: Dictionary[int, String] = {
	JOY_BUTTON_A: "a", JOY_BUTTON_B: "b", JOY_BUTTON_X: "x", JOY_BUTTON_Y: "y",
	JOY_BUTTON_BACK: "back", JOY_BUTTON_GUIDE: "guide", JOY_BUTTON_START: "start",
	JOY_BUTTON_LEFT_STICK: "l3", JOY_BUTTON_RIGHT_STICK: "r3",
	JOY_BUTTON_LEFT_SHOULDER: "lb", JOY_BUTTON_RIGHT_SHOULDER: "rb",
	JOY_BUTTON_DPAD_UP: "up", JOY_BUTTON_DPAD_DOWN: "down",
	JOY_BUTTON_DPAD_LEFT: "left", JOY_BUTTON_DPAD_RIGHT: "right",
	JOY_BUTTON_TOUCHPAD: "touchpad",
}
const PAD_AXES: Dictionary[int, Array] = {
	JOY_AXIS_LEFT_X: ["ls_left", "ls_right"], JOY_AXIS_LEFT_Y: ["ls_up", "ls_down"],
	JOY_AXIS_RIGHT_X: ["rs_left", "rs_right"], JOY_AXIS_RIGHT_Y: ["rs_up", "rs_down"],
	JOY_AXIS_TRIGGER_LEFT: ["lt", "lt"], JOY_AXIS_TRIGGER_RIGHT: ["rt", "rt"],
}
const RESERVED_PAD_BUTTONS: Array[int] = [JOY_BUTTON_START, JOY_BUTTON_GUIDE]

const _KEY_PREFIX: String = "key:"
const _MOUSE_PREFIX: String = "mouse:"
const _PAD_PREFIX: String = "pad:"
const _ANY_DEVICE: int = -1


## The bindings of a profile, by action.
static func preset(profile: StringName) -> Dictionary[StringName, PackedStringArray]:
	var project: Dictionary[StringName, PackedStringArray] = _project_bindings()
	if profile != ARROWS_AND_QWEASD:
		return project
	# A and D swap the upgrades' powers; W, E and S are left free for them.
	var arrows: Dictionary[StringName, PackedStringArray] = {
		&"move_left": PackedStringArray([key(KEY_LEFT)]),
		&"move_right": PackedStringArray([key(KEY_RIGHT)]),
		&"move_up": PackedStringArray([key(KEY_UP)]),
		&"move_down": PackedStringArray([key(KEY_DOWN)]),
		&"jump": PackedStringArray([key(KEY_SPACE)]),
		&"crucifix": PackedStringArray([key(KEY_Q)]),
		&"interact": PackedStringArray([key(KEY_CTRL)]),
		&"power_previous": PackedStringArray([key(KEY_A)]),
		&"power_next": PackedStringArray([key(KEY_D)]),
		&"map": PackedStringArray([key(KEY_M)]),
	}
	for action: StringName in arrows:
		arrows[action].append_array(in_column(project[action], Column.PAD))
	return arrows


static func key(physical_keycode: Key) -> String:
	return _KEY_PREFIX + OS.get_keycode_string(physical_keycode)


static func mouse(button: MouseButton) -> String:
	return _MOUSE_PREFIX + MOUSE_BUTTONS.get(button, "")


static func pad(part: String) -> String:
	return _PAD_PREFIX + part


static func pad_part(binding: String) -> String:
	return binding.trim_prefix(_PAD_PREFIX) if binding.begins_with(_PAD_PREFIX) else ""


static func column_of(binding: String) -> Column:
	return Column.PAD if binding.begins_with(_PAD_PREFIX) else Column.KEYBOARD


static func in_column(bindings: PackedStringArray, column: Column) -> PackedStringArray:
	var found: PackedStringArray = []
	for binding: String in bindings:
		if column_of(binding) == column:
			found.append(binding)
	return found


## The binding an event would make: a key by where it is on the keyboard, a mouse button, a pad's
## button, or a stick or trigger pushed one way.
static func binding_from_event(event: InputEvent) -> String:
	var key_event: InputEventKey = event as InputEventKey
	if key_event != null:
		var keycode: Key = keycode_of(key_event)
		# Only a key whose name reads back as the same key makes a binding.
		var binding: String = key(keycode)
		var read_back: InputEventKey = event_from_binding(binding) as InputEventKey
		return binding if read_back != null and read_back.physical_keycode == keycode else ""
	var mouse_event: InputEventMouseButton = event as InputEventMouseButton
	if mouse_event != null and MOUSE_BUTTONS.has(mouse_event.button_index):
		return mouse(mouse_event.button_index)
	var button: InputEventJoypadButton = event as InputEventJoypadButton
	if button != null:
		if not PAD_BUTTONS.has(button.button_index) or button.button_index in RESERVED_PAD_BUTTONS:
			return ""
		return pad(PAD_BUTTONS[button.button_index])
	var motion: InputEventJoypadMotion = event as InputEventJoypadMotion
	if motion != null and PAD_AXES.has(motion.axis) and motion.axis_value != 0.0:
		var ways: Array = PAD_AXES[motion.axis]
		if ways[0] == ways[1] and motion.axis_value < 0.0:
			return ""
		return pad(ways[0] if motion.axis_value < 0.0 else ways[1])
	return ""


## The key of key_event by where it is on the keyboard, as bindings keep it.
static func keycode_of(key_event: InputEventKey) -> Key:
	if key_event.physical_keycode != KEY_NONE:
		return key_event.physical_keycode
	return key_event.keycode


## The Input Map event of a binding; null if the text is not a binding on offer.
static func event_from_binding(binding: String) -> InputEvent:
	if binding.begins_with(_KEY_PREFIX):
		var keycode: Key = OS.find_keycode_from_string(binding.trim_prefix(_KEY_PREFIX))
		if (keycode == KEY_NONE or (keycode & KEY_MODIFIER_MASK) != 0
				or keycode in RESERVED_KEYS):
			return null
		var key_event: InputEventKey = InputEventKey.new()
		key_event.physical_keycode = keycode
		return key_event
	if binding.begins_with(_MOUSE_PREFIX):
		var button_name: String = binding.trim_prefix(_MOUSE_PREFIX)
		if button_name.is_empty() or button_name not in MOUSE_BUTTONS.values():
			return null
		var mouse_event: InputEventMouseButton = InputEventMouseButton.new()
		mouse_event.button_index = MOUSE_BUTTONS.find_key(button_name)
		return mouse_event
	if binding.begins_with(_PAD_PREFIX):
		return _pad_event(binding.trim_prefix(_PAD_PREFIX))
	return null


static func is_valid(binding: String) -> bool:
	return event_from_binding(binding) != null


## What the controls screen shows for a key or mouse binding: the key as printed on this keyboard.
static func binding_title(binding: String) -> String:
	var event: InputEvent = event_from_binding(binding)
	var key_event: InputEventKey = event as InputEventKey
	if key_event != null:
		var printed: Key = KEY_NONE
		if DisplayServer.get_name() != "headless":
			printed = DisplayServer.keyboard_get_keycode_from_physical(key_event.physical_keycode)
		return OS.get_keycode_string(printed if printed != KEY_NONE else key_event.physical_keycode)
	var mouse_event: InputEventMouseButton = event as InputEventMouseButton
	if mouse_event != null:
		return "%s mouse button" % MOUSE_BUTTONS[mouse_event.button_index].capitalize()
	return "?"


## True for the events of the keyboard's column: keys and mouse buttons.
static func is_keyboard_event(event: InputEvent) -> bool:
	return event is InputEventKey or event is InputEventMouseButton


static func is_pad_event(event: InputEvent) -> bool:
	return event is InputEventJoypadButton or event is InputEventJoypadMotion


## The default profile: the keys, mouse buttons and pad parts each action has in project.godot.
static func _project_bindings() -> Dictionary[StringName, PackedStringArray]:
	var bindings: Dictionary[StringName, PackedStringArray] = {}
	for action: StringName in ACTIONS:
		var found: PackedStringArray = []
		var setting: Variant = ProjectSettings.get_setting("input/%s" % action, {})
		var events: Array = []
		if setting is Dictionary:
			events = (setting as Dictionary).get("events", [])
		for event: Variant in events:
			var binding: String = binding_from_event(event as InputEvent)
			if not binding.is_empty() and binding not in found:
				found.append(binding)
		bindings[action] = PackedStringArray()
		for column: Column in Column.values():
			bindings[action].append_array(in_column(found, column).slice(0, SLOTS))
	return bindings


static func _pad_event(part: String) -> InputEvent:
	var index: int = PAD_BUTTONS.find_key(part) if part in PAD_BUTTONS.values() else -1
	if index != -1:
		if index in RESERVED_PAD_BUTTONS:
			return null
		var button: InputEventJoypadButton = InputEventJoypadButton.new()
		button.button_index = index as JoyButton
		button.device = _ANY_DEVICE
		return button
	for axis: int in PAD_AXES:
		var ways: Array = PAD_AXES[axis]
		if part in ways:
			var motion: InputEventJoypadMotion = InputEventJoypadMotion.new()
			motion.axis = axis as JoyAxis
			motion.axis_value = 1.0 if part == ways[1] else -1.0
			motion.device = _ANY_DEVICE
			return motion
	return null
