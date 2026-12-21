# Checks the name screen, NameEntry, as the player uses it.
extends "res://tests/support/player_test.gd"

const Entry = preload("res://scenes/screens/name_entry/name_entry.gd")
const Rules = preload("res://scenes/screens/name_entry/name_rules.gd")
const ENTRY_SCENE: PackedScene = preload("res://scenes/screens/name_entry/name_entry.tscn")
## The menus' tests, for the time they give the audio server at the end.
const MenuTest = preload("res://tests/support/menu_test.gd")
const DIALOGUE_FOLDER: String = "res://dialogue/"
const SCREEN_SIZE: Vector2i = Vector2i(1920, 1080)
## Process frames after a key or button goes down, and again after it comes up.
const TAP_FRAMES: int = 2
## Frames at 60 fps a gamepad button is held: with the press's own, less than the repeat delay.
const SHORT_HOLD_FRAMES: int = 18
const LONG_HOLD_FRAMES: int = 60
## Fewest characters a long hold types, or deletes: the press and the repeats after the delay.
const LONG_HOLD_LEAST: int = 4
## Echoes the system sends for a key held down, in the keyboard's part of the repeat case.
const ECHOES: int = 3
## Frames with nothing pressed: ten seconds at 60 fps.
const IDLE_FRAMES: int = 600
const LEAST_FONT_SIZE: int = 32
## WCAG 2.2, 1.4.3: text against its background.
const LEAST_CONTRAST: float = 4.5
const KEY_BORDER: int = 2
const SHIFT_ON_BORDER: int = 6
## The last code point the font check runs to: the end of Latin Extended-B.
const LAST_CODE_POINT: int = 0x024F
const NOT_LETTERS: Array[String] = [" ", "-", "'"]
## The menus' serif, the screen's font.
const MENU_FONT: Font = preload("res://themes/menu_font.tres")
## What the screen asks for, over the field.
const TITLE: String = "Your name"
const TAKEN_MESSAGE: String = "Someone down here already has that name."
const WRONG_MESSAGE: String = "Only letters, spaces, hyphens and apostrophes."
const NO_LETTER_MESSAGE: String = "A name needs at least one letter."
## The length message, with Max Length in it.
const LONG_MESSAGE: String = "%d characters at most."
## How far the feedback's clock moves each time it is read, in ms.
const CALM_MS: int = 500
## The sounds of the actions in _each_action_sounds_as_the_menus, in order.
const ACTION_SOUNDS: Array[StringName] = [&"move", &"switch", &"refuse", &"back", &"switch", &"switch",
		&"switch", &"switch", &"refuse", &"back", &"switch", &"confirm"]

## What chosen gave, once per time it was emitted, since the last screen was made.
var _chosen: Array[String] = []
## The feedback's clock in the sound case.
var _now_ms: int = 0


func _initialize() -> void:
	var results: Array[bool] = []
	results.append(_the_names_come_from_every_dialogue())
	results.append(await _it_opens_empty_on_the_first_letter())
	results.append(await _the_key_down_from_the_line_does_not_count())
	results.append(await _the_keyboard_types_wherever_the_focus_is())
	results.append(await _a_refused_name_says_why())
	results.append(await _done_with_nothing_is_taken())
	results.append(await _the_gamepad_presses_the_key_in_focus())
	results.append(await _holding_repeats_on_the_gamepad_only())
	results.append(await _shift_works_once())
	results.append(await _l2_is_shift_and_r2_is_done())
	results.append(await _a_trigger_held_as_it_opens_does_nothing_until_let_go())
	results.append(await _the_pad_keys_show_their_buttons())
	results.append(await _pause_goes_through())
	results.append(await _after_the_pause_it_waits_and_refocuses())
	results.append(await _it_waits_without_a_limit())
	results.append(await _each_action_sounds_as_the_menus())
	results.append(await _a_held_refusal_sounds_once_per_press())
	results.append(await _it_reads_large_with_the_focus_turned_over())
	results.append(await _it_says_what_it_asks_for())
	results.append(await _it_reads_at_4_5_to_1())
	results.append(await _every_character_the_rules_take_is_drawn())
	await _let_the_sounds_go()
	finish(results)


func _the_names_come_from_every_dialogue() -> bool:
	var entry: Entry = ENTRY_SCENE.instantiate() as Entry
	var listed: Array[String] = []
	for dialogue: DialogueResource in entry.dialogues:
		listed.append(dialogue.resource_path)
	entry.free()
	var on_disk: Array[String] = []
	for file: String in DirAccess.get_files_at(DIALOGUE_FOLDER):
		if file.get_extension() == "dialogue":
			on_disk.append(DIALOGUE_FOLDER + file)
	listed.sort()
	on_disk.sort()
	return report(not on_disk.is_empty() and listed == on_disk,
			"the taken names come from every .dialogue in %s: listed %s, on disk %s"
			% [DIALOGUE_FOLDER, listed, on_disk])


func _it_opens_empty_on_the_first_letter() -> bool:
	var entry: Entry = await _make_entry()
	var closed_before: bool = not entry.is_open()
	await _open(entry)
	var focus: Button = root.gui_get_focus_owner() as Button
	var focus_text: String = focus.text if focus != null else "nothing"
	var passed: bool = (closed_before and entry.is_open() and focus != null and focus == _key(entry, "q")
			and _field(entry) == "" and _message(entry) == "")
	await _drop(entry)
	return report(passed, "it opens empty, on the first letter: closed before %s, focus on %s"
			% [closed_before, focus_text])


func _the_key_down_from_the_line_does_not_count() -> bool:
	var entry: Entry = await _make_entry()
	await _press_key(KEY_ENTER, 0, true)
	var accept_down: bool = Input.is_action_pressed(&"ui_accept")
	await _open(entry)
	await _type("ab")
	await _tap_key(KEY_BACKSPACE)
	await _tap_button(JOY_BUTTON_A)
	await _tap_button(JOY_BUTTON_B)
	var while_enter_down: String = _field(entry)
	var open_while_down: bool = entry.is_open()
	await _press_key(KEY_ENTER, 0, false)
	await _type("c")
	var after_enter: String = _field(entry)
	await _press_button(JOY_BUTTON_A, true)
	await _open(entry)
	await _press_button(JOY_BUTTON_A, false)
	var after_a_up: String = _field(entry)
	await _tap_button(JOY_BUTTON_A)
	var after_a: String = _field(entry)
	var passed: bool = (accept_down and while_enter_down == "" and open_while_down and _chosen.is_empty()
			and after_enter == "c" and after_a_up == "" and after_a == "Q")
	await _drop(entry)
	return report(passed, ("the Enter or A down from the line does not count: Accept down %s; while Enter"
			+ " is down \"%s\"; after it is up \"%s\"; after A is up \"%s\"; after a new A \"%s\"")
			% [accept_down, while_enter_down, after_enter, after_a_up, after_a])


func _the_keyboard_types_wherever_the_focus_is() -> bool:
	var entry: Entry = await _open_new()
	var done: Button = _key(entry, "Done")
	done.grab_focus()
	await _type("Jo")
	await _type("ã")
	await _type(" -'")
	var typed: String = _field(entry)
	var focus_kept: bool = root.gui_get_focus_owner() == done
	var chosen_before_enter: int = _chosen.size()
	for _press: int in 3:
		await _tap_key(KEY_BACKSPACE)
	var deleted: String = _field(entry)
	var game_state: Node = root.get_node_or_null(^"/root/GameState")
	var name_before: Variant = game_state.get(&"player_name") if game_state != null else null
	await _tap_key(KEY_ENTER)
	var name_after: Variant = game_state.get(&"player_name") if game_state != null else null
	var passed: bool = (typed == "Joã -'" and focus_kept and chosen_before_enter == 0 and deleted == "Joã"
			and _chosen.size() == 1 and _chosen[0] == "Joã" and not entry.is_open()
			and name_after == name_before)
	await _drop(entry)
	return report(passed, ("the keyboard types with the focus on Done, Space without pressing it: \"%s\";"
			+ " Backspace x3 \"%s\"; Enter gives %s; the game's name untouched %s")
			% [typed, deleted, _chosen, name_after == name_before])


func _a_refused_name_says_why() -> bool:
	var entry: Entry = await _open_new()
	await _type("1[")
	var after_wrong: String = _field(entry)
	var wrong_message: String = _message(entry)
	await _type("Abcdefghijkl")
	var twelve_message: String = _message(entry)
	await _type("m")
	var after_thirteenth: String = _field(entry)
	var long_message: String = _message(entry)
	for _press: int in Rules.MAX_LENGTH:
		await _tap_key(KEY_BACKSPACE)
	await _type("velvet")
	await _tap_key(KEY_ENTER)
	var taken_message: String = _message(entry)
	for _press: int in "velvet".length():
		await _tap_key(KEY_BACKSPACE)
	await _type("---")
	await _tap_key(KEY_ENTER)
	var no_letter_message: String = _message(entry)
	var still_open: bool = entry.is_open()
	var passed: bool = (after_wrong == "" and wrong_message == WRONG_MESSAGE and twelve_message == ""
			and after_thirteenth == "Abcdefghijkl" and long_message == LONG_MESSAGE % Rules.MAX_LENGTH
			and taken_message == TAKEN_MESSAGE and no_letter_message == NO_LETTER_MESSAGE and still_open
			and _chosen.is_empty())
	await _drop(entry)
	return report(passed, "a refused name says why: \"%s\", \"%s\", \"%s\", \"%s\"; still open %s"
			% [wrong_message, long_message, taken_message, no_letter_message, still_open])


func _done_with_nothing_is_taken() -> bool:
	var entry: Entry = await _open_new()
	await _tap_key(KEY_ENTER)
	var closed: bool = not entry.is_open()
	await _open(entry)
	var focus_again: bool = root.gui_get_focus_owner() == _key(entry, "q")
	await _type("  ")
	_key(entry, "Done").grab_focus()
	await _tap_button(JOY_BUTTON_A)
	var passed: bool = (closed and focus_again and _chosen.size() == 2 and _chosen[0] == ""
			and _chosen[1] == "" and not entry.is_open())
	await _drop(entry)
	return report(passed, "Done with nothing, or only spaces, is taken as \"\": %s; open again on the first letter %s"
			% [_chosen, focus_again])


func _the_gamepad_presses_the_key_in_focus() -> bool:
	var entry: Entry = await _open_new()
	await _tap_button(JOY_BUTTON_A)
	await _tap_button(JOY_BUTTON_DPAD_RIGHT)
	var moved: bool = root.gui_get_focus_owner() == _key(entry, "w")
	await _tap_button(JOY_BUTTON_A)
	var two: String = _field(entry)
	await _tap_button(JOY_BUTTON_B)
	var one: String = _field(entry)
	_key(entry, "Space").grab_focus()
	await _tap_button(JOY_BUTTON_A)
	var spaced: String = _field(entry)
	_key(entry, "Delete").grab_focus()
	await _tap_button(JOY_BUTTON_A)
	var unspaced: String = _field(entry)
	_key(entry, "Done").grab_focus()
	await _tap_button(JOY_BUTTON_A)
	var passed: bool = (moved and two == "Qw" and one == "Q" and spaced == "Q " and unspaced == "Q"
			and _chosen.size() == 1 and _chosen[0] == "Q")
	await _drop(entry)
	return report(passed, ("the gamepad: A on Q, right, A \"%s\" (moved %s); B \"%s\"; Space \"%s\"; Delete"
			+ " \"%s\"; Done %s") % [two, moved, one, spaced, unspaced, _chosen])


func _holding_repeats_on_the_gamepad_only() -> bool:
	var entry: Entry = await _open_new()
	await _hold_button(JOY_BUTTON_A, SHORT_HOLD_FRAMES)
	var short: int = _field(entry).length()
	await _hold_button(JOY_BUTTON_A, LONG_HOLD_FRAMES)
	var long: int = _field(entry).length() - short
	var before_b: int = _field(entry).length()
	await _hold_button(JOY_BUTTON_B, LONG_HOLD_FRAMES)
	var deleted: int = before_b - _field(entry).length()
	await _open(entry)
	var a: int = "a".unicode_at(0)
	await _press_key(KEY_A, a, true)
	await _idle(LONG_HOLD_FRAMES)
	var held_key: int = _field(entry).length()
	for _echo: int in ECHOES:
		Input.parse_input_event(_key_event(KEY_A, a, true, true))
		await _idle(TAP_FRAMES)
	await _press_key(KEY_A, a, false)
	var echoed: int = _field(entry).length()
	var passed: bool = (short == 1 and long >= LONG_HOLD_LEAST and deleted >= LONG_HOLD_LEAST
			and held_key == 1 and echoed == 1 + ECHOES)
	await _drop(entry)
	return report(passed, ("holding repeats on the gamepad only: A short %d, A long %d, B long %d deleted;"
			+ " a key held %d, with %d echoes %d") % [short, long, deleted, held_key, ECHOES, echoed])


func _shift_works_once() -> bool:
	var entry: Entry = await _open_new()
	var shift: Button = _key(entry, "Shift")
	var on_at_open: bool = _key(entry, "w").text == "W" and shift.button_pressed
	await _tap_button(JOY_BUTTON_A)
	await _tap_button(JOY_BUTTON_A)
	var off_after: bool = _key(entry, "w").text == "w" and not shift.button_pressed
	shift.grab_focus()
	await _tap_button(JOY_BUTTON_A)
	var on_again: bool = _key(entry, "w").text == "W" and shift.button_pressed
	_key(entry, "e").grab_focus()
	await _tap_button(JOY_BUTTON_A)
	await _tap_button(JOY_BUTTON_A)
	var typed: String = _field(entry)
	for _press: int in typed.length():
		await _tap_button(JOY_BUTTON_B)
	var on_when_empty: bool = _key(entry, "w").text == "W" and shift.button_pressed
	var passed: bool = on_at_open and off_after and on_again and typed == "QqEe" and on_when_empty
	await _drop(entry)
	return report(passed, ("Shift works once: on at open %s, off after a letter %s, on when pressed %s,"
			+ " \"%s\", on when empty %s") % [on_at_open, off_after, on_again, typed, on_when_empty])


## L2 is Shift and R2 is Done, once for each squeeze however long it is held.
func _l2_is_shift_and_r2_is_done() -> bool:
	var entry: Entry = await _open_new()
	var shift: Button = _key(entry, "Shift")
	var on_at_open: bool = shift.button_pressed
	await _squeeze(JOY_AXIS_TRIGGER_LEFT, LONG_HOLD_FRAMES)
	var off_after_one: bool = not shift.button_pressed
	await _squeeze(JOY_AXIS_TRIGGER_LEFT, TAP_FRAMES)
	var on_after_two: bool = shift.button_pressed
	await _type("Jo")
	var typed: String = _field(entry)
	await _squeeze(JOY_AXIS_TRIGGER_RIGHT, LONG_HOLD_FRAMES)
	var closed: bool = not entry.is_open()
	var passed: bool = (on_at_open and off_after_one and on_after_two and typed == "Jo"
			and _chosen.size() == 1 and _chosen[0] == "Jo" and closed)
	await _drop(entry)
	return report(passed, ("L2 is Shift: on at open %s, off after one long squeeze %s, on after two %s; R2 is Done"
			+ " once: typed \"%s\" gave %s, closed %s") % [on_at_open, off_after_one, on_after_two, typed,
			_chosen, closed])


## A trigger down since before the screen opened counts only after it has been let go.
func _a_trigger_held_as_it_opens_does_nothing_until_let_go() -> bool:
	var entry: Entry = await _make_entry()
	await _set_axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	await _open(entry)
	await _idle(LONG_HOLD_FRAMES)
	var waited: bool = entry.is_open() and _chosen.is_empty()
	await _set_axis(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	await _squeeze(JOY_AXIS_TRIGGER_RIGHT, TAP_FRAMES)
	var then_works: bool = not entry.is_open() and _chosen.size() == 1 and _chosen[0] == ""
	await _drop(entry)
	return report(waited and then_works, "R2 held as the screen opens: waits %s; let go and squeezed again, it is Done %s"
			% [waited, then_works])


## On a pad, Shift, Delete and Done wear the pad's buttons: L2, Circle and R2 on a PlayStation pad.
func _the_pad_keys_show_their_buttons() -> bool:
	var entry: Entry = await _open_new()
	var last_device: GameLastDevice = root.get_node(^"LastDevice") as GameLastDevice
	await _tap_button(JOY_BUTTON_A)
	var shown: Array[bool] = []
	for text: String in ["Shift", "Delete", "Done"]:
		shown.append(_key(entry, text).icon != null)
	var pad_used: bool = last_device.is_pad()
	await _drop(entry)
	return report(pad_used and not shown.has(false), "On a pad (%s), Shift, Delete and Done show a button picture: %s"
			% [pad_used, shown])


func _pause_goes_through() -> bool:
	var counter: PauseCounter = PauseCounter.new()
	root.add_child(counter)
	var entry: Entry = await _open_new()
	await _tap_key(KEY_ESCAPE)
	await _tap_button(JOY_BUTTON_START)
	await _press_key(KEY_ENTER, 0, true)
	await _open(entry)
	await _tap_key(KEY_ESCAPE)
	await _press_key(KEY_ENTER, 0, false)
	var presses: int = counter.presses
	var passed: bool = presses == 3 and _field(entry) == "" and entry.is_open()
	counter.queue_free()
	await _drop(entry)
	return report(passed, "Esc and Start go through to the pause, listening or not: %d of 3" % presses)


func _after_the_pause_it_waits_and_refocuses() -> bool:
	var entry: Entry = await _open_new()
	await _tap_button(JOY_BUTTON_DPAD_RIGHT)
	paused = true
	var pause_menu: Button = Button.new()
	pause_menu.process_mode = Node.PROCESS_MODE_ALWAYS
	root.add_child(pause_menu)
	pause_menu.grab_focus()
	await _idle(TAP_FRAMES)
	await _press_key(KEY_ENTER, 0, true)
	pause_menu.hide()
	paused = false
	await _idle(TAP_FRAMES)
	var refocused: bool = root.gui_get_focus_owner() == _key(entry, "w")
	await _type("x")
	var while_down: String = _field(entry)
	await _press_key(KEY_ENTER, 0, false)
	await _type("x")
	var after: String = _field(entry)
	var passed: bool = refocused and while_down == "" and after == "x" and _chosen.is_empty()
	pause_menu.queue_free()
	await _drop(entry)
	return report(passed, ("after the pause, the focus is back on W %s; with Resume's Enter down \"%s\";"
			+ " after it is up \"%s\"") % [refocused, while_down, after])


func _it_waits_without_a_limit() -> bool:
	var entry: Entry = await _open_new()
	await _idle(IDLE_FRAMES)
	var still_open: bool = entry.is_open()
	var passed: bool = still_open and _chosen.is_empty()
	await _drop(entry)
	return report(passed, "it waits without a limit: open after %d frames %s" % [IDLE_FRAMES, still_open])


## Each action sounds, with its pulse, as in the menus: a move of the focus by the player clicks.
func _each_action_sounds_as_the_menus() -> bool:
	var entry: Entry = await _open_new()
	var feedback: MenuFeedback = entry.get_node_or_null(^"%Feedback") as MenuFeedback
	if feedback == null:
		await _drop(entry)
		return report(false, "the screen sounds: it has no %Feedback")
	feedback.clock = func() -> int:
		_now_ms += CALM_MS
		return _now_ms
	var heard: Array[StringName] = []
	feedback.played.connect(func(sound: StringName) -> void: heard.append(sound))
	await _tap_action(&"ui_right")
	await _type("a")
	await _type("1")
	for _press: int in 2:
		await _tap_key(KEY_BACKSPACE)
	_key(entry, "Shift").grab_focus()
	await _tap_button(JOY_BUTTON_A)
	await _type("---")
	await _tap_key(KEY_ENTER)
	await _tap_button(JOY_BUTTON_B)
	await _type("a")
	await _tap_key(KEY_ENTER)
	var asked_only: bool = feedback.only_asked and feedback.menu == null
	var pulses: bool = (feedback.switch_pulse != null and feedback.confirm_pulse != null
			and feedback.back_pulse != null)
	await _drop(entry)
	return report(heard == ACTION_SOUNDS and asked_only and pulses,
			"the screen sounds as the menus: heard %s (%s expected); Only Asked %s, pulses from the scene %s"
			% [heard, ACTION_SOUNDS, asked_only, pulses])


## A refusal sounds once for each press: A held on a letter at the limit stops repeating.
func _a_held_refusal_sounds_once_per_press() -> bool:
	var entry: Entry = await _open_new()
	var feedback: MenuFeedback = entry.get_node_or_null(^"%Feedback") as MenuFeedback
	if feedback == null:
		await _drop(entry)
		return report(false, "a held refusal: the screen has no %Feedback")
	feedback.clock = func() -> int:
		_now_ms += CALM_MS
		return _now_ms
	var full: String = "a".repeat(Rules.MAX_LENGTH)
	await _type(full)
	var heard: Array[StringName] = []
	feedback.played.connect(func(sound: StringName) -> void: heard.append(sound))
	_key(entry, "q").grab_focus()
	await _hold_button(JOY_BUTTON_A, LONG_HOLD_FRAMES)
	var on_the_gamepad: int = heard.count(&"refuse")
	var m: int = "m".unicode_at(0)
	await _press_key(KEY_M, m, true)
	for _echo: int in ECHOES:
		Input.parse_input_event(_key_event(KEY_M, m, true, true))
		await _idle(TAP_FRAMES)
	await _press_key(KEY_M, m, false)
	var on_the_keyboard: int = heard.count(&"refuse") - on_the_gamepad
	await _tap_button(JOY_BUTTON_A)
	var again: int = heard.count(&"refuse") - on_the_gamepad - on_the_keyboard
	var kept: String = _field(entry)
	var said: String = _message(entry)
	await _drop(entry)
	return report(on_the_gamepad == 1 and on_the_keyboard == 1 and again == 1 and heard.size() == 3
			and kept == full and said == LONG_MESSAGE % Rules.MAX_LENGTH,
			("a held refusal sounds once per press: A held %d, a key and %d echoes %d, A again %d; heard %s;"
			+ " kept \"%s\", says \"%s\"") % [on_the_gamepad, ECHOES, on_the_keyboard, again, heard, kept, said])


func _it_reads_large_with_the_focus_turned_over() -> bool:
	var entry: Entry = await _open_new()
	var controls: Array[Control] = []
	controls.append_array(_keys(entry))
	controls.append(entry.get_node(^"%Typed") as Control)
	controls.append(entry.get_node(^"%Message") as Control)
	var smallest: int = 1 << 30
	for control: Control in controls:
		smallest = mini(smallest, control.get_theme_font_size(&"font_size"))
	var key: Button = _key(entry, "q")
	var normal: StyleBoxFlat = key.get_theme_stylebox(&"normal") as StyleBoxFlat
	var focus: StyleBoxFlat = key.get_theme_stylebox(&"focus") as StyleBoxFlat
	var shift_on: StyleBoxFlat = _key(entry, "Shift").get_theme_stylebox(&"pressed") as StyleBoxFlat
	var normal_border: int = _border(normal)
	var on_border: int = _border(shift_on)
	var turned_over: bool = (normal != null and focus != null and focus.draw_center
			and _contrast(focus.bg_color, normal.bg_color) >= LEAST_CONTRAST)
	var passed: bool = (controls.size() > 3 and smallest >= LEAST_FONT_SIZE and normal_border == KEY_BORDER
			and turned_over and on_border == SHIFT_ON_BORDER)
	await _drop(entry)
	return report(passed, ("it reads at %d px or more (smallest %d); a key's border %d px; the key in focus"
			+ " turned over %s; Shift on's border %d px") % [LEAST_FONT_SIZE, smallest, normal_border,
			turned_over, on_border])


## The screen says what it asks for, as Velvet's balloon hides while it waits.
func _it_says_what_it_asks_for() -> bool:
	var entry: Entry = await _open_new()
	var title: Label = entry.get_node_or_null(^"%Title") as Label
	if title == null:
		await _drop(entry)
		return report(false, "it says what it asks for: the screen has no %Title")
	var panel_box: StyleBoxFlat = (entry.get_node(^"%Panel") as Control).get_theme_stylebox(&"panel") as StyleBoxFlat
	var font_size: int = title.get_theme_font_size(&"font_size")
	var ratio: float = _contrast(title.get_theme_color(&"font_color"), panel_box.bg_color)
	var field_top: float = (entry.get_node(^"%Typed") as Control).get_global_rect().position.y
	var above: bool = title.get_global_rect().end.y <= field_top
	var text: String = title.text
	var shown: bool = title.is_visible_in_tree() and text == TITLE
	await _drop(entry)
	return report(shown and above and font_size >= LEAST_FONT_SIZE and ratio >= LEAST_CONTRAST,
			("it says what it asks for: \"%s\" shown %s, over the field %s, %d px, %.1f:1")
			% [text, shown, above, font_size, ratio])


func _it_reads_at_4_5_to_1() -> bool:
	var entry: Entry = await _open_new()
	var key: Button = _key(entry, "q")
	var key_box: StyleBoxFlat = key.get_theme_stylebox(&"normal") as StyleBoxFlat
	var on_box: StyleBoxFlat = key.get_theme_stylebox(&"pressed") as StyleBoxFlat
	var focus_box: StyleBoxFlat = key.get_theme_stylebox(&"focus") as StyleBoxFlat
	var panel_box: StyleBoxFlat = (entry.get_node(^"%Panel") as Control).get_theme_stylebox(&"panel") as StyleBoxFlat
	var typed: Label = entry.get_node(^"%Typed") as Label
	var message: Label = entry.get_node(^"%Message") as Label
	var shift: Button = _key(entry, "Shift")
	var shift_on: Color = shift.get_theme_color(&"font_pressed_color")
	# Shift is on at open: in focus, its letters are on the focus's plate.
	shift.grab_focus()
	await _idle(TAP_FRAMES)
	var shift_on_in_focus: Color = shift.get_theme_color(&"font_pressed_color")
	var ratios: Dictionary[String, float] = {
		"key": _contrast(key.get_theme_color(&"font_color"), key_box.bg_color),
		"key in focus": _contrast(key.get_theme_color(&"font_focus_color"), _behind(focus_box, key_box)),
		"Shift on": _contrast(shift_on, on_box.bg_color),
		"Shift on in focus": _contrast(shift_on_in_focus, _behind(focus_box, on_box)),
		"focus plate": _contrast(_behind(focus_box, key_box), key_box.bg_color),
		"name": _contrast(typed.get_theme_color(&"font_color"), panel_box.bg_color),
		"message": _contrast(message.get_theme_color(&"font_color"), panel_box.bg_color),
	}
	var opaque: bool = (key_box.bg_color.a == 1.0 and on_box.bg_color.a == 1.0
			and panel_box.bg_color.a == 1.0 and _behind(focus_box, key_box).a == 1.0)
	var lowest: float = ratios.values().min()
	var shown: Array[String] = []
	for what: String in ratios:
		shown.append("%s %.1f" % [what, ratios[what]])
	await _drop(entry)
	return report(opaque and lowest >= LEAST_CONTRAST, "it reads at %.1f:1 or more on opaque backgrounds %s: %s"
			% [LEAST_CONTRAST, opaque, ", ".join(shown)])


func _every_character_the_rules_take_is_drawn() -> bool:
	var entry: Entry = await _open_new()
	var key_font: Font = _key(entry, "q").get_theme_font(&"font")
	var field_font: Font = (entry.get_node(^"%Typed") as Label).get_theme_font(&"font")
	var rules: Rules = Rules.new()
	var characters: Array[String] = NOT_LETTERS.duplicate()
	for code_point: int in range(0x21, LAST_CODE_POINT + 1):
		var letter: String = String.chr(code_point)
		if rules.check(letter) == Rules.Verdict.ACCEPTED:
			characters.append(letter)
	var not_drawn: Array[String] = []
	for character: String in characters:
		var code_point: int = character.unicode_at(0)
		if not key_font.has_char(code_point) or not field_font.has_char(code_point):
			not_drawn.append("U+%04X" % code_point)
	var family: String = key_font.get_font_name()
	var passed: bool = (family == MENU_FONT.get_font_name() and characters.size() > NOT_LETTERS.size()
			and not_drawn.is_empty())
	await _drop(entry)
	return report(passed, "every character the rules take (%d) is drawn by %s or its fallback; not drawn: %s"
			% [characters.size(), family, not_drawn])


## A screen in the tree at the viewport's size, closed, with what it chooses counted in _chosen.
func _make_entry() -> Entry:
	_chosen.clear()
	var entry: Entry = ENTRY_SCENE.instantiate() as Entry
	root.add_child(entry)
	entry.chosen.connect(_on_chosen)
	await process_frame
	root.size = SCREEN_SIZE
	await process_frame
	return entry


func _open(entry: Entry) -> void:
	entry.open()
	await _idle(TAP_FRAMES)


func _open_new() -> Entry:
	var entry: Entry = await _make_entry()
	await _open(entry)
	return entry


## Takes the screen out, so it does not take the next case's keys.
func _drop(entry: Entry) -> void:
	entry.queue_free()
	await _idle(TAP_FRAMES)


func _on_chosen(typed_name: String) -> void:
	_chosen.append(typed_name)


func _field(entry: Entry) -> String:
	return (entry.get_node(^"%Typed") as Label).text


func _message(entry: Entry) -> String:
	return (entry.get_node(^"%Message") as Label).text


func _keys(entry: Entry) -> Array[Button]:
	var keys: Array[Button] = []
	for row: Node in entry.get_node(^"%Keys").get_children():
		for child: Node in row.get_children():
			if child is Button:
				keys.append(child as Button)
	return keys


## The key that shows text, in either case; null if none.
func _key(entry: Entry, text: String) -> Button:
	for key: Button in _keys(entry):
		if key.text.to_lower() == text.to_lower():
			return key
	return null


## A box's border width, if it is the same on its four sides; -1 if not, or if there is no box.
func _border(box: StyleBoxFlat) -> int:
	if box == null:
		return -1
	var width: int = box.border_width_left
	var same: bool = (box.border_width_top == width and box.border_width_right == width
			and box.border_width_bottom == width)
	return width if same else -1


## The WCAG contrast ratio of two opaque sRGB colours, from 1 to 21.
func _behind(focus: StyleBoxFlat, under: StyleBoxFlat) -> Color:
	return focus.bg_color if focus.draw_center else under.bg_color


func _contrast(first: Color, second: Color) -> float:
	var first_luminance: float = first.srgb_to_linear().get_luminance()
	var second_luminance: float = second.srgb_to_linear().get_luminance()
	return ((maxf(first_luminance, second_luminance) + 0.05)
			/ (minf(first_luminance, second_luminance) + 0.05))


## Types each character as a keyboard does: its key goes down with the character, and comes up.
func _type(text: String) -> void:
	for character: String in text:
		var code: int = character.to_upper().unicode_at(0)
		var keycode: Key = (code as Key) if code < 128 else KEY_NONE
		await _tap_key(keycode, character.unicode_at(0))


func _tap_key(keycode: Key, unicode: int = 0) -> void:
	await _press_key(keycode, unicode, true)
	await _press_key(keycode, unicode, false)


func _press_key(keycode: Key, unicode: int, pressed: bool) -> void:
	Input.parse_input_event(_key_event(keycode, unicode, pressed))
	await _idle(TAP_FRAMES)


func _key_event(keycode: Key, unicode: int, pressed: bool, echo: bool = false) -> InputEventKey:
	var event: InputEventKey = InputEventKey.new()
	event.keycode = keycode
	event.physical_keycode = keycode
	event.unicode = unicode if pressed else 0
	event.pressed = pressed
	event.echo = echo
	return event


## A tap of action, as the Input Map sends it, as the focus moves.
func _tap_action(action: StringName) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventAction = InputEventAction.new()
		event.action = action
		event.pressed = pressed
		Input.parse_input_event(event)
		await wait_frames(TAP_FRAMES)


func _tap_button(button: JoyButton) -> void:
	await _press_button(button, true)
	await _press_button(button, false)


func _hold_button(button: JoyButton, frames: int) -> void:
	await _press_button(button, true)
	await _idle(frames)
	await _press_button(button, false)


## Squeezes a trigger all the way for frames, and lets it go.
func _squeeze(axis: JoyAxis, frames: int) -> void:
	await _set_axis(axis, 1.0)
	await _idle(frames)
	await _set_axis(axis, 0.0)


func _set_axis(axis: JoyAxis, value: float) -> void:
	var event: InputEventJoypadMotion = InputEventJoypadMotion.new()
	event.axis = axis
	event.axis_value = value
	Input.parse_input_event(event)
	await _idle(TAP_FRAMES)


func _press_button(button: JoyButton, pressed: bool) -> void:
	var event: InputEventJoypadButton = InputEventJoypadButton.new()
	event.button_index = button
	event.pressed = pressed
	Input.parse_input_event(event)
	await _idle(TAP_FRAMES)


## The audio server's time to free the screen's sounds before the test quits.
func _let_the_sounds_go() -> void:
	OS.delay_msec(MenuTest.AUDIO_SETTLE_MS)
	await _idle(MenuTest.AUDIO_SETTLE_FRAMES)


func _idle(frames: int) -> void:
	for _frame: int in frames:
		await process_frame


## Counts the presses of Pause, Esc or Start, that reach it unhandled.
class PauseCounter extends Node:
	var presses: int = 0

	func _init() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS

	func _unhandled_input(event: InputEvent) -> void:
		if event.is_action_pressed(&"pause"):
			presses += 1
