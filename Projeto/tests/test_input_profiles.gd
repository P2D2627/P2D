# Checks the controls profiles in Settings and the Input Map.
extends "res://tests/support/player_test.gd"

const SETTINGS_SCRIPT: GDScript = preload("res://scenes/autoload/settings.gd")
const TEST_PATH: String = "user://test_input_profiles.cfg"
## Keys whose names are checked to read back as the same key: letters, arrows, modifiers.
const KEYS_TO_READ_BACK: Array[Key] = [
	KEY_A, KEY_Q, KEY_LEFT, KEY_UP, KEY_SPACE, KEY_CTRL, KEY_SHIFT, KEY_ALT, KEY_TAB, KEY_ENTER,
	KEY_F5, KEY_KP_ENTER, KEY_KP_5, KEY_SEMICOLON, KEY_BRACKETLEFT, KEY_1,
]


func _initialize() -> void:
	await process_frame
	var results: Array[bool] = []
	results.append(await _the_default_profile_is_project_godots_input_map())
	results.append(await _arrows_and_qweasd_moves_with_the_arrows_and_raises_with_q())
	results.append(await _every_profile_keeps_the_gamepad())
	results.append(await _look_down_keeps_both_sticks_in_every_profile())
	results.append(await _a_file_with_move_down_keys_gives_them_to_look_down())
	results.append(await _custom_starts_as_the_default_and_remaps_one_action())
	results.append(await _a_binding_another_action_had_swaps_over())
	results.append(await _reserved_keys_and_remaps_outside_custom_change_nothing())
	results.append(await _the_file_keeps_ids_and_readable_bindings_that_read_back())
	results.append(await _wrong_values_in_the_file_give_the_defaults())
	results.append(await _a_file_with_the_old_default_id_gives_wasd_with_shift())
	results.append(_every_key_and_mouse_button_reads_back_from_its_name())
	results.append(await _resets_bring_custom_back_only_when_they_cover_the_controls())
	results.append(_the_gamepad_reads_back_as_bindings())
	results.append(await _custom_remaps_a_gamepad_button_and_keeps_the_keys())
	results.append(await _a_remapped_axis_reads_back_and_a_fixed_profile_keeps_the_default_pad())
	results.append(await _every_remap_keeps_one_of_each_column_and_none_shared())
	results.append(await _a_gamepad_button_another_action_had_swaps_over())
	results.append(await _no_swap_leaves_an_action_without_a_binding())
	results.append(await _a_second_key_is_added_and_kept_in_the_file())
	results.append(await _customizing_starts_custom_as_a_copy_of_the_profile_on())
	results.append(await _customizing_loses_only_a_custom_no_fixed_profile_has())
	results.append(await _a_file_list_keeps_two_of_each_column_and_fills_a_missing_one())
	await _back_to_the_default_controls()
	_delete_test_file()
	finish(results)


## The Input Map's keys, mouse buttons and pad parts, with the default profile on.
func _the_default_profile_is_project_godots_input_map() -> bool:
	_delete_test_file()
	var settings: GameSettings = await _new_settings()
	var profile: StringName = settings.get_input_profile()
	var wrong: PackedStringArray = []
	var bindings_found: int = 0
	for action: StringName in InputProfiles.ACTIONS:
		var saved: PackedStringArray = []
		var setting: Dictionary = ProjectSettings.get_setting("input/%s" % action, {})
		for event: InputEvent in setting.get("events", []):
			var binding: String = InputProfiles.binding_from_event(event)
			if not binding.is_empty():
				saved.append(binding)
		bindings_found += saved.size()
		var mapped: PackedStringArray = _map_bindings(action) + _map_pad_bindings(action)
		if _sorted(saved) != _sorted(mapped):
			wrong.append("%s %s" % [action, mapped])
	settings.queue_free()
	return report(profile == InputProfiles.WASD and bindings_found > 0
			and wrong.is_empty(),
			"The default profile: %s, %d bindings in project.godot, Input Map differs in %s"
			% [profile, bindings_found, wrong])


func _arrows_and_qweasd_moves_with_the_arrows_and_raises_with_q() -> bool:
	_delete_test_file()
	var settings: GameSettings = await _new_settings()
	settings.set_input_profile(InputProfiles.ARROWS_AND_QWEASD)
	var wrong: PackedStringArray = _differences({
		&"move_left": [KEY_LEFT], &"move_right": [KEY_RIGHT],
		&"move_up": [KEY_UP], &"look_down": [KEY_DOWN],
		&"jump": [KEY_SPACE], &"crucifix": [KEY_Q], &"interact": [KEY_CTRL],
		&"power_previous": [KEY_A], &"power_next": [KEY_D],
	})
	# W, E, A, S and D are the upgrades': A and D swap their powers, and none is on any other action.
	var power_keys: Dictionary[Key, StringName] = {KEY_A: &"power_previous", KEY_D: &"power_next"}
	var taken: PackedStringArray = []
	for key: Key in [KEY_W, KEY_E, KEY_A, KEY_S, KEY_D]:
		for action: StringName in InputProfiles.ACTIONS:
			if InputProfiles.key(key) in _map_bindings(action) and power_keys.get(key, &"") != action:
				taken.append("%s on %s" % [OS.get_keycode_string(key), action])
	settings.queue_free()
	return report(wrong.is_empty() and taken.is_empty(),
			"Arrows and QWEASD: Input Map differs in %s; W, E, A, S and D taken by other than the powers: %s"
			% [wrong, taken])


## The gamepad's events of every action are the same in all three profiles until Custom remaps them.
func _every_profile_keeps_the_gamepad() -> bool:
	_delete_test_file()
	var settings: GameSettings = await _new_settings()
	var before: Dictionary = _gamepad_events()
	var same: Array[bool] = []
	for profile: StringName in [InputProfiles.ARROWS_AND_QWEASD, InputProfiles.CUSTOM,
			InputProfiles.WASD]:
		settings.set_input_profile(profile)
		same.append(_gamepad_events() == before)
	settings.queue_free()
	return report(not same.has(false) and not before.is_empty(),
			"The gamepad in every profile: the same %s" % [same])


## Look Down has the left stick and the D-pad to remap, and the right stick always.
func _look_down_keeps_both_sticks_in_every_profile() -> bool:
	_delete_test_file()
	var settings: GameSettings = await _new_settings()
	var lost: PackedStringArray = []
	for profile: StringName in [InputProfiles.ARROWS_AND_QWEASD, InputProfiles.CUSTOM, InputProfiles.WASD]:
		settings.set_input_profile(profile)
		var parts: PackedStringArray = []
		for event: InputEvent in InputMap.action_get_events(&"look_down"):
			if InputProfiles.is_pad_event(event):
				parts.append(InputProfiles.binding_from_event(event))
		for wanted: String in ["pad:ls_down", "pad:down", "pad:rs_down"]:
			if wanted not in parts:
				lost.append("%s without %s" % [profile, wanted])
	settings.queue_free()
	return report(lost.is_empty(), "Look Down's pad in every profile: lost %s" % [lost])


## A file from before, with keys on Move Down, gives them to Look Down.
func _a_file_with_move_down_keys_gives_them_to_look_down() -> bool:
	_delete_test_file()
	var file: ConfigFile = ConfigFile.new()
	file.set_value("meta", "version", GameSettings.FILE_VERSION)
	file.set_value("controls", "profile", "custom")
	file.set_value("bindings", "move_down", PackedStringArray(["key:K"]))
	file.save(TEST_PATH)
	var settings: GameSettings = await _new_settings()
	var keys: PackedStringArray = _keys_of(settings.get_bindings(&"look_down"))
	settings.queue_free()
	return report(keys == PackedStringArray(["key:K"]), "Move Down's key K from an old file: Look Down has %s" % [keys])


func _custom_starts_as_the_default_and_remaps_one_action() -> bool:
	_delete_test_file()
	var settings: GameSettings = await _new_settings()
	var defaults: Dictionary[StringName, PackedStringArray] = {}
	for action: StringName in InputProfiles.ACTIONS:
		defaults[action] = settings.get_bindings(action)
	settings.set_input_profile(InputProfiles.CUSTOM)
	var starts_as_default: bool = true
	for action: StringName in InputProfiles.ACTIONS:
		starts_as_default = starts_as_default and settings.get_bindings(action) == defaults[action]
	settings.set_custom_binding(&"move_left", InputProfiles.key(KEY_J))
	var wrong: PackedStringArray = _differences({&"move_left": [KEY_J, KEY_LEFT],
			&"jump": [KEY_SPACE]})
	settings.queue_free()
	return report(starts_as_default and wrong.is_empty(),
			"Custom: starts as the default %s; after Move left's first key to J, Input Map differs in %s"
			% [starts_as_default, wrong])


## Jump to E, which Interact had alone: Interact takes Space, Jump's old key.
func _a_binding_another_action_had_swaps_over() -> bool:
	_delete_test_file()
	var settings: GameSettings = await _new_settings()
	settings.set_input_profile(InputProfiles.CUSTOM)
	settings.set_custom_binding(&"jump", InputProfiles.key(KEY_E))
	settings.set_custom_binding(&"move_left", InputProfiles.key(KEY_D))
	var wrong: PackedStringArray = _differences({
		&"jump": [KEY_E], &"interact": [KEY_SPACE],
		&"move_left": [KEY_D, KEY_LEFT], &"move_right": [KEY_A, KEY_RIGHT],
	})
	settings.queue_free()
	return report(wrong.is_empty(), "Swaps: Input Map differs in %s" % [wrong])


func _reserved_keys_and_remaps_outside_custom_change_nothing() -> bool:
	_delete_test_file()
	var settings: GameSettings = await _new_settings()
	settings.set_custom_binding(&"jump", InputProfiles.key(KEY_J))
	var outside_custom: PackedStringArray = _differences({&"jump": [KEY_SPACE]})
	settings.set_input_profile(InputProfiles.CUSTOM)
	settings.set_custom_binding(&"jump", InputProfiles.key(KEY_ESCAPE))
	settings.set_custom_binding(&"jump", InputProfiles.key(KEY_F3))
	settings.set_custom_binding(&"jump", InputProfiles.key(KEY_F4))
	settings.set_custom_binding(&"jump", InputProfiles.key(KEY_META))
	settings.set_custom_binding(&"jump", "mouse:wheel")
	settings.set_custom_binding(&"jump", "rubbish")
	var not_on_offer: PackedStringArray = _differences({&"jump": [KEY_SPACE]})
	var esc_event: InputEventKey = InputEventKey.new()
	esc_event.physical_keycode = KEY_ESCAPE
	var esc_as_binding: String = InputProfiles.binding_from_event(esc_event)
	settings.queue_free()
	return report(outside_custom.is_empty() and not_on_offer.is_empty()
			and esc_as_binding.is_empty(),
			"Nothing changes: outside custom differs in %s, not on offer differs in %s, Esc as a binding '%s'"
			% [outside_custom, not_on_offer, esc_as_binding])


## The file holds the profile's id and the bindings as text, such as "key:J" and "mouse:right".
func _the_file_keeps_ids_and_readable_bindings_that_read_back() -> bool:
	_delete_test_file()
	var settings: GameSettings = await _new_settings()
	settings.set_input_profile(InputProfiles.CUSTOM)
	settings.set_custom_binding(&"crucifix", InputProfiles.mouse(MOUSE_BUTTON_RIGHT))
	settings.set_custom_binding(&"jump", InputProfiles.key(KEY_J))
	settings.queue_free()
	var file: ConfigFile = ConfigFile.new()
	file.load(TEST_PATH)
	var in_file: Array = [file.get_value("controls", "profile"),
			file.get_value("bindings", "crucifix"), file.get_value("bindings", "jump")]
	var expected_in_file: Array = ["custom", PackedStringArray(["mouse:right"]),
			PackedStringArray(["key:J"])]
	await _back_to_the_default_controls()
	var again: GameSettings = await _new_settings()
	var profile: StringName = again.get_input_profile()
	var wrong: PackedStringArray = _differences({
		&"crucifix": [MOUSE_BUTTON_RIGHT], &"jump": [KEY_J],
	})
	again.queue_free()
	return report(in_file == expected_in_file and profile == InputProfiles.CUSTOM
			and wrong.is_empty(),
			"The file: holds %s; read back, profile %s, Input Map differs in %s"
			% [in_file, profile, wrong])


func _wrong_values_in_the_file_give_the_defaults() -> bool:
	var outcomes: PackedStringArray = []
	var all_right: bool = true
	for profile_value: Variant in [99, "no_such_profile", 1.5]:
		_delete_test_file()
		var file: ConfigFile = ConfigFile.new()
		file.set_value("input", "profile", profile_value)
		# A file from before the Windows key was reserved may hold it.
		file.set_value("input_custom", "jump", PackedStringArray(["rubbish", "key:Escape",
				InputProfiles.key(KEY_META)]))
		file.set_value("input_custom", "crucifix", "not a list")
		file.save(TEST_PATH)
		var settings: GameSettings = await _new_settings()
		var profile: StringName = settings.get_input_profile()
		var default_crucifix: PackedStringArray = settings.get_bindings(&"crucifix")
		settings.set_input_profile(InputProfiles.CUSTOM)
		var custom_is_default: bool = settings.get_bindings(&"crucifix") == default_crucifix \
				and _keys_of(settings.get_bindings(&"jump")) \
						== PackedStringArray([InputProfiles.key(KEY_SPACE)])
		settings.queue_free()
		var right: bool = profile == InputProfiles.DEFAULT_PROFILE and custom_is_default
		all_right = all_right and right
		outcomes.append("%s gives %s, custom the default %s" % [profile_value, profile,
				custom_is_default])
	return report(all_right, "Wrong values in the file: %s" % ", ".join(outcomes))


## A file saved before ADR 0063, with the old id of the default profile and.
func _a_file_with_the_old_default_id_gives_wasd_with_shift() -> bool:
	_delete_test_file()
	var file: ConfigFile = ConfigFile.new()
	file.set_value("input", "profile", "keyboard_and_mouse")
	file.set_value("input_custom", "crucifix",
			PackedStringArray([InputProfiles.mouse(MOUSE_BUTTON_LEFT)]))
	file.set_value("input_custom", "interact", PackedStringArray([InputProfiles.key(KEY_R)]))
	file.save(TEST_PATH)
	var settings: GameSettings = await _new_settings()
	var profile: StringName = settings.get_input_profile()
	var crucifix: PackedStringArray = _keys_of(settings.get_bindings(&"crucifix"))
	var interact: PackedStringArray = _keys_of(settings.get_bindings(&"interact"))
	settings.queue_free()
	return report(profile == InputProfiles.WASD
			and crucifix == PackedStringArray([InputProfiles.key(KEY_SHIFT)])
			and interact == PackedStringArray([InputProfiles.key(KEY_E)]),
			"The old default id in the file gives %s, Crucifix %s, Interact %s"
			% [profile, crucifix, interact])


## Each key in KEYS_TO_READ_BACK and each mouse button on offer makes a binding whose name reads.
func _every_key_and_mouse_button_reads_back_from_its_name() -> bool:
	var wrong: PackedStringArray = []
	for key: Key in KEYS_TO_READ_BACK:
		var key_event: InputEventKey = InputEventKey.new()
		key_event.physical_keycode = key
		var binding: String = InputProfiles.binding_from_event(key_event)
		var back: InputEventKey = InputProfiles.event_from_binding(binding) as InputEventKey
		if back == null or back.physical_keycode != key:
			wrong.append("%s as '%s'" % [OS.get_keycode_string(key), binding])
	for button: MouseButton in InputProfiles.MOUSE_BUTTONS:
		var mouse_event: InputEventMouseButton = InputEventMouseButton.new()
		mouse_event.button_index = button
		var binding: String = InputProfiles.binding_from_event(mouse_event)
		var back: InputEventMouseButton = InputProfiles.event_from_binding(binding) \
				as InputEventMouseButton
		if back == null or back.button_index != button:
			wrong.append("mouse button %d as '%s'" % [button, binding])
	return report(wrong.is_empty(),
			"Names that read back: %d keys and %d mouse buttons, wrong: %s"
			% [KEYS_TO_READ_BACK.size(), InputProfiles.MOUSE_BUTTONS.size(), wrong])


## Only the resets that cover the controls touch the custom profile, as the Input Map shows.
func _resets_bring_custom_back_only_when_they_cover_the_controls() -> bool:
	_delete_test_file()
	var settings: GameSettings = await _new_settings()
	settings.set_input_profile(InputProfiles.CUSTOM)
	settings.set_custom_binding(&"jump", InputProfiles.key(KEY_J))
	var some_options: Dictionary[String, PackedStringArray] = {
		GameSettings.SECTION_CONTROLS: PackedStringArray(["vibration", "constant_vibration",
				"hold_to_escape"]),
		GameSettings.SECTION_ACCESSIBILITY: PackedStringArray(["show_hidden"]),
	}
	settings.reset_options(some_options)
	var left: PackedStringArray = _differences({&"jump": [KEY_J]})
	var custom_left: bool = settings.get_input_profile() == InputProfiles.CUSTOM
	settings.reset_custom_bindings()
	var custom_back: PackedStringArray = _differences({&"jump": [KEY_SPACE]})
	var still_custom: bool = settings.get_input_profile() == InputProfiles.CUSTOM
	settings.set_custom_binding(&"jump", InputProfiles.key(KEY_J))
	settings.reset_to_defaults()
	var all_back: PackedStringArray = _differences({&"jump": [KEY_SPACE]})
	var default_profile: bool = settings.get_input_profile() == InputProfiles.DEFAULT_PROFILE
	settings.queue_free()
	return report(left.is_empty() and custom_left and custom_back.is_empty() and still_custom
			and all_back.is_empty() and default_profile,
			("Resets: some options' leaves custom %s and its bindings (differs in %s); "
			+ "reset_custom_bindings() brings back the default bindings (differs in %s), still custom %s; the full reset "
			+ "brings back the default profile %s, with its bindings (differs in %s)")
			% [custom_left, left, custom_back, still_custom, default_profile, all_back])


func _the_gamepad_reads_back_as_bindings() -> bool:
	var b_button: InputEventJoypadButton = InputEventJoypadButton.new()
	b_button.button_index = JOY_BUTTON_B
	b_button.pressed = true
	var start: InputEventJoypadButton = InputEventJoypadButton.new()
	start.button_index = JOY_BUTTON_START
	var guide: InputEventJoypadButton = InputEventJoypadButton.new()
	guide.button_index = JOY_BUTTON_GUIDE
	var right_trigger: InputEventJoypadMotion = InputEventJoypadMotion.new()
	right_trigger.axis = JOY_AXIS_TRIGGER_RIGHT
	right_trigger.axis_value = 0.8
	var stick_left: InputEventJoypadMotion = InputEventJoypadMotion.new()
	stick_left.axis = JOY_AXIS_LEFT_X
	stick_left.axis_value = -0.9
	var read: Array = []
	for event: InputEvent in [b_button, right_trigger, stick_left, start, guide]:
		read.append(InputProfiles.binding_from_event(event))
	var b_back: InputEventJoypadButton = InputProfiles.event_from_binding(InputProfiles.pad("b")) \
			as InputEventJoypadButton
	var trigger_back: InputEventJoypadMotion = InputProfiles.event_from_binding(
			InputProfiles.pad("rt")) as InputEventJoypadMotion
	var back_right: bool = (b_back != null and b_back.button_index == JOY_BUTTON_B
			and b_back.device == -1 and trigger_back != null
			and trigger_back.axis == JOY_AXIS_TRIGGER_RIGHT and trigger_back.axis_value > 0.0
			and trigger_back.device == -1)
	var on_offer: Array = []
	for binding: String in ["pad:start", "pad:guide", "pad:rubbish", "pad:"]:
		on_offer.append(InputProfiles.is_valid(binding))
	var expected: Array = ["pad:b", "pad:rt", "pad:ls_left", "", ""]
	return report(read == expected and back_right and on_offer == [false, false, false, false],
			"The gamepad as bindings: read %s (expected %s); read back right %s; Start, Guide and rubbish on offer %s"
			% [read, expected, back_right, on_offer])


func _custom_remaps_a_gamepad_button_and_keeps_the_keys() -> bool:
	_delete_test_file()
	var settings: GameSettings = await _new_settings()
	settings.set_input_profile(InputProfiles.CUSTOM)
	settings.set_custom_binding(&"jump", InputProfiles.pad("b"))
	var keys: PackedStringArray = _differences({&"jump": [KEY_SPACE]})
	var pads: PackedStringArray = _map_pad_bindings(&"jump")
	settings.queue_free()
	var file: ConfigFile = ConfigFile.new()
	file.load(TEST_PATH)
	var in_file: Variant = file.get_value("bindings", "jump")
	await _back_to_the_default_controls()
	var again: GameSettings = await _new_settings()
	var pads_again: PackedStringArray = _map_pad_bindings(&"jump")
	again.queue_free()
	var only_b: PackedStringArray = PackedStringArray(["pad:b"])
	return report(keys.is_empty() and pads == only_b and in_file == only_b and pads_again == only_b,
			"Jump to B: keys differ in %s; pad %s; the file holds %s; read back, pad %s"
			% [keys, pads, in_file, pads_again])


func _a_remapped_axis_reads_back_and_a_fixed_profile_keeps_the_default_pad() -> bool:
	_delete_test_file()
	var settings: GameSettings = await _new_settings()
	settings.set_input_profile(InputProfiles.CUSTOM)
	settings.set_custom_binding(&"jump", InputProfiles.pad("rs_up"), 1)
	settings.set_custom_binding(&"interact", InputProfiles.pad("rt"), 0)
	var custom: Array[PackedStringArray] = _pads_of_jump_interact_and_crucifix()
	settings.set_input_profile(InputProfiles.WASD)
	var fixed: Array[PackedStringArray] = _pads_of_jump_interact_and_crucifix()
	settings.set_input_profile(InputProfiles.CUSTOM)
	settings.queue_free()
	await _back_to_the_default_controls()
	var again: GameSettings = await _new_settings()
	var read_back: Array[PackedStringArray] = _pads_of_jump_interact_and_crucifix()
	again.queue_free()
	var expected_custom: Array[PackedStringArray] = [PackedStringArray(["pad:a", "pad:rs_up"]),
			PackedStringArray(["pad:rt"]), PackedStringArray(["pad:x"])]
	var expected_fixed: Array[PackedStringArray] = [PackedStringArray(["pad:a"]),
			PackedStringArray(["pad:x"]), PackedStringArray(["pad:rt"])]
	return report(custom == expected_custom and fixed == expected_fixed and read_back == expected_custom,
			("RS up as Jump's second button and RT for Interact, pads of Jump, Interact and Crucifix: "
			+ "in Custom %s (%s); in WASD %s (%s); read back in Custom %s")
			% [custom, expected_custom, fixed, expected_fixed, read_back])


func _pads_of_jump_interact_and_crucifix() -> Array[PackedStringArray]:
	return [_map_pad_bindings(&"jump"), _map_pad_bindings(&"interact"), _map_pad_bindings(&"crucifix")]


func _every_remap_keeps_one_of_each_column_and_none_shared() -> bool:
	_delete_test_file()
	var settings: GameSettings = await _new_settings()
	settings.set_input_profile(InputProfiles.CUSTOM)
	var offered: PackedStringArray = [InputProfiles.key(KEY_J), InputProfiles.pad("y"),
			InputProfiles.pad("rs_up")]
	for action: StringName in InputProfiles.ACTIONS:
		offered.append_array(settings.get_bindings(action))
	var steps: int = 0
	var broken: Array[String] = []
	var first_wrong: String = _broken_rule(settings)
	for action: StringName in InputProfiles.ACTIONS:
		for binding: String in offered:
			for slot: int in InputProfiles.SLOTS:
				if not settings.can_bind(action, binding, slot):
					continue
				settings.set_custom_binding(action, binding, slot)
				steps += 1
				var wrong: String = _broken_rule(settings)
				if not wrong.is_empty() and broken.size() < 3:
					broken.append("%s to %s at %d: %s" % [action, binding, slot, wrong])
	settings.queue_free()
	await _back_to_the_default_controls()
	return report(first_wrong.is_empty() and steps > 0 and broken.is_empty(),
			"Remaps one after another: %d made, at the start %s, rules broken %s"
			% [steps, "fine" if first_wrong.is_empty() else first_wrong, broken])


func _broken_rule(settings: GameSettings) -> String:
	var holders: Dictionary[String, StringName] = {}
	for action: StringName in InputProfiles.ACTIONS:
		var bindings: PackedStringArray = settings.get_bindings(action)
		for column: int in [InputProfiles.Column.KEYBOARD, InputProfiles.Column.PAD]:
			var count: int = InputProfiles.in_column(bindings, column as InputProfiles.Column).size()
			if count < 1 or count > InputProfiles.SLOTS:
				return "%s has %d in column %d" % [action, count, column]
		for binding: String in bindings:
			if holders.has(binding):
				return "%s is %s's and %s's" % [binding, holders[binding], action]
			holders[binding] = action
	return ""


func _a_gamepad_button_another_action_had_swaps_over() -> bool:
	_delete_test_file()
	var settings: GameSettings = await _new_settings()
	settings.set_input_profile(InputProfiles.CUSTOM)
	settings.set_custom_binding(&"jump", InputProfiles.pad("x"))
	settings.set_custom_binding(&"move_left", InputProfiles.pad("right"), 1)
	var got: Array = []
	for action: StringName in [&"jump", &"interact", &"move_left", &"move_right"]:
		got.append(_sorted(_map_pad_bindings(action)))
	settings.queue_free()
	var expected: Array = [PackedStringArray(["pad:x"]), PackedStringArray(["pad:a"]),
			PackedStringArray(["pad:ls_left", "pad:right"]),
			PackedStringArray(["pad:left", "pad:ls_right"])]
	return report(got == expected, "Gamepad swaps: Jump, Interact, Move left, Move right %s (expected %s)"
			% [got, expected])


func _no_swap_leaves_an_action_without_a_binding() -> bool:
	_delete_test_file()
	var settings: GameSettings = await _new_settings()
	settings.set_input_profile(InputProfiles.CUSTOM)
	var may_take_e: bool = settings.can_bind(&"jump", InputProfiles.key(KEY_E), 1)
	settings.set_custom_binding(&"jump", InputProfiles.key(KEY_E), 1)
	var after_e: PackedStringArray = _differences({&"jump": [KEY_SPACE], &"interact": [KEY_E]})
	var may_take_x: bool = settings.can_bind(&"jump", InputProfiles.pad("x"), 1)
	var may_take_d: bool = settings.can_bind(&"jump", InputProfiles.key(KEY_D), 1)
	settings.set_custom_binding(&"jump", InputProfiles.key(KEY_D), 1)
	var after_d: PackedStringArray = _differences({&"jump": [KEY_SPACE, KEY_D],
			&"move_right": [KEY_RIGHT]})
	settings.queue_free()
	return report(not may_take_e and after_e.is_empty() and not may_take_x and may_take_d
			and after_d.is_empty(),
			"Never empty: E may be taken %s (Input Map differs in %s); X may be taken %s; D may be taken %s (differs in %s)"
			% [may_take_e, after_e, may_take_x, may_take_d, after_d])


func _a_second_key_is_added_and_kept_in_the_file() -> bool:
	_delete_test_file()
	var settings: GameSettings = await _new_settings()
	settings.set_input_profile(InputProfiles.CUSTOM)
	settings.set_custom_binding(&"jump", InputProfiles.key(KEY_J), 1)
	var wrong: PackedStringArray = _differences({&"jump": [KEY_SPACE, KEY_J]})
	settings.queue_free()
	var file: ConfigFile = ConfigFile.new()
	file.load(TEST_PATH)
	var in_file: Variant = file.get_value("bindings", "jump")
	var expected: PackedStringArray = PackedStringArray([InputProfiles.key(KEY_SPACE),
			InputProfiles.key(KEY_J)])
	return report(wrong.is_empty() and in_file == expected,
			"A second key: Input Map differs in %s; the file holds %s" % [wrong, in_file])


func _customizing_starts_custom_as_a_copy_of_the_profile_on() -> bool:
	_delete_test_file()
	var settings: GameSettings = await _new_settings()
	settings.set_input_profile(InputProfiles.ARROWS_AND_QWEASD)
	settings.customize()
	var custom: bool = settings.get_input_profile() == InputProfiles.CUSTOM
	var expected: Dictionary = {&"move_left": [KEY_LEFT], &"jump": [KEY_SPACE],
			&"crucifix": [KEY_Q], &"interact": [KEY_CTRL]}
	var wrong: PackedStringArray = _differences(expected)
	var pad_kept: bool = _map_pad_bindings(&"jump") == PackedStringArray(["pad:a"])
	settings.set_custom_binding(&"jump", InputProfiles.key(KEY_J))
	settings.customize()
	var kept: PackedStringArray = _differences({&"jump": [KEY_J], &"move_left": [KEY_LEFT]})
	settings.queue_free()
	return report(custom and wrong.is_empty() and pad_kept and kept.is_empty(),
			"Customize from Arrows: custom %s, Input Map differs in %s, pad kept %s; again in Custom, differs in %s"
			% [custom, wrong, pad_kept, kept])


func _customizing_loses_only_a_custom_no_fixed_profile_has() -> bool:
	_delete_test_file()
	var settings: GameSettings = await _new_settings()
	var answers: Array[bool] = []
	for profile: StringName in [InputProfiles.WASD, InputProfiles.ARROWS_AND_QWEASD]:
		settings.set_input_profile(profile)
		answers.append(settings.customize_loses_custom())
	settings.customize()
	answers.append(settings.customize_loses_custom())
	settings.set_input_profile(InputProfiles.WASD)
	answers.append(settings.customize_loses_custom())
	settings.set_input_profile(InputProfiles.CUSTOM)
	settings.set_custom_binding(&"jump", InputProfiles.key(KEY_J))
	for profile: StringName in [InputProfiles.WASD, InputProfiles.ARROWS_AND_QWEASD]:
		settings.set_input_profile(profile)
		answers.append(settings.customize_loses_custom())
	settings.reset_custom_bindings()
	settings.set_input_profile(InputProfiles.CUSTOM)
	settings.set_custom_binding(&"jump", InputProfiles.pad("y"))
	settings.set_input_profile(InputProfiles.WASD)
	answers.append(settings.customize_loses_custom())
	settings.queue_free()
	return report(answers == [false, false, false, false, true, true, true],
			("Customize loses the Custom: as the default, on WASD and Arrows %s; on Custom %s; as a "
			+ "copy of Arrows, on WASD %s; with J on Jump, on WASD and Arrows %s; with Y on Jump, "
			+ "on WASD %s")
			% [answers.slice(0, 2), answers[2], answers[3], answers.slice(4, 6), answers[6]])


func _a_file_list_keeps_two_of_each_column_and_fills_a_missing_one() -> bool:
	_delete_test_file()
	var file: ConfigFile = ConfigFile.new()
	file.set_value("meta", "version", GameSettings.FILE_VERSION)
	file.set_value("controls", "profile", "custom")
	file.set_value("bindings", "jump", PackedStringArray(["key:J", "key:J", "key:K", "key:L",
			"pad:b", "pad:y", "pad:lb"]))
	file.set_value("bindings", "interact", PackedStringArray(["key:Y"]))
	file.save(TEST_PATH)
	var settings: GameSettings = await _new_settings()
	var got: Array = [settings.get_bindings(&"jump"), settings.get_bindings(&"interact")]
	settings.queue_free()
	var expected: Array = [PackedStringArray(["key:J", "key:K", "pad:b", "pad:y"]),
			PackedStringArray(["key:Y", "pad:x"])]
	return report(got == expected, "From the file: Jump and Interact %s (expected %s)"
			% [got, expected])


## For each action, its keys and mouse buttons in the Input Map against those expected.
func _differences(expected: Dictionary) -> PackedStringArray:
	var wrong: PackedStringArray = []
	for action: StringName in expected:
		var wanted: PackedStringArray = []
		for code: int in expected[action]:
			# No key's code is a mouse button's: the lowest, Space, is 32.
			wanted.append(InputProfiles.mouse(code as MouseButton)
					if code in InputProfiles.MOUSE_BUTTONS else InputProfiles.key(code as Key))
		if _sorted(wanted) != _sorted(_map_bindings(action)):
			wrong.append("%s %s" % [action, _map_bindings(action)])
	return wrong


## The keys and mouse buttons the Input Map has for action, as bindings.
func _map_bindings(action: StringName) -> PackedStringArray:
	var found: PackedStringArray = []
	for event: InputEvent in InputMap.action_get_events(action):
		if InputProfiles.is_keyboard_event(event):
			found.append(InputProfiles.binding_from_event(event))
	return found


func _keys_of(bindings: PackedStringArray) -> PackedStringArray:
	return InputProfiles.in_column(bindings, InputProfiles.Column.KEYBOARD)


func _map_pad_bindings(action: StringName) -> PackedStringArray:
	var found: PackedStringArray = []
	for event: InputEvent in InputMap.action_get_events(action):
		if InputProfiles.is_pad_event(event):
			found.append(InputProfiles.binding_from_event(event))
	return found


func _sorted(bindings: PackedStringArray) -> PackedStringArray:
	var copy: PackedStringArray = bindings.duplicate()
	copy.sort()
	return copy


## The gamepad's events of every action the profiles set, as text, by action.
func _gamepad_events() -> Dictionary:
	var events: Dictionary = {}
	for action: StringName in InputProfiles.ACTIONS:
		var texts: PackedStringArray = []
		for event: InputEvent in InputMap.action_get_events(action):
			if InputProfiles.is_pad_event(event):
				texts.append(event.as_text())
		events[action] = texts
	return events


func _new_settings() -> GameSettings:
	var settings: GameSettings = SETTINGS_SCRIPT.new() as GameSettings
	settings.path = TEST_PATH
	root.add_child(settings)
	await process_frame
	return settings


## Puts the default profile back in the Input Map, with a settings node that keeps to memory.
func _back_to_the_default_controls() -> void:
	var settings: GameSettings = SETTINGS_SCRIPT.new() as GameSettings
	settings.path = ""
	root.add_child(settings)
	await process_frame
	settings.set_input_profile(InputProfiles.DEFAULT_PROFILE)
	settings.queue_free()
	await process_frame


func _delete_test_file() -> void:
	if FileAccess.file_exists(TEST_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_PATH))
