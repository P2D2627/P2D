extends "res://tests/support/menu_test.gd"

const FEEDBACK_SCENE: PackedScene = preload("res://scenes/screens/menu_feedback.tscn")
const CALM_PRESS_MS: int = 500
const CLOCK_START_MS: int = 100000

var _heard: Array[StringName] = []
var _pulsed: Array[StringName] = []
var _now_ms: int = CLOCK_START_MS


func _initialize() -> void:
	await process_frame
	var results: Array[bool] = []
	results.append(await _a_move_sounds_and_does_not_pulse())
	results.append(await _a_press_sounds_and_pulses())
	results.append(await _a_switch_pressed_pulses_as_any_press())
	results.append(await _a_slider_the_player_moves_only_sounds())
	results.append(await _moving_in_the_replace_question_clicks())
	results.append(await _the_replace_question_blurs_the_whole_screen())
	finish(results)


func _a_move_sounds_and_does_not_pulse() -> bool:
	var menu: CanvasLayer = await _new_menu()
	(menu.get_node(^"List/First") as Control).grab_focus()
	await process_frame
	_clear()
	await _tap_calmly(KEY_DOWN)
	var heard: Array[StringName] = _heard.duplicate()
	var pulsed: Array[StringName] = _pulsed.duplicate()
	await _free(menu)
	return report(heard == [&"move"] and pulsed.is_empty(),
			"Down on a menu: heard %s (expected [move]), pulsed %s (expected none)" % [heard, pulsed])


func _a_press_sounds_and_pulses() -> bool:
	var menu: CanvasLayer = await _new_menu()
	(menu.get_node(^"List/Second") as Control).grab_focus()
	await process_frame
	_clear()
	await _tap_calmly(KEY_ENTER)
	var heard: Array[StringName] = _heard.duplicate()
	var pulsed: Array[StringName] = _pulsed.duplicate()
	await _free(menu)
	return report(heard == [&"confirm"] and pulsed == [&"confirm"],
			"Enter on a button: heard %s, pulsed %s (expected [confirm] and [confirm])"
			% [heard, pulsed])


func _a_switch_pressed_pulses_as_any_press() -> bool:
	var menu: CanvasLayer = await _new_menu()
	var feedback: MenuFeedback = menu.get_node(^"MenuFeedback") as MenuFeedback
	(menu.get_node(^"List/Switch") as Control).grab_focus()
	await process_frame
	_clear()
	await _tap_calmly(KEY_ENTER)
	var heard: Array[StringName] = _heard.duplicate()
	var pulsed: Array[StringName] = _pulsed.duplicate()
	var switch_pulse: RumblePulse = feedback.get(&"switch_pulse") as RumblePulse
	var lighter: bool = (switch_pulse != null
			and switch_pulse.weak + switch_pulse.strong
			< feedback.confirm_pulse.weak + feedback.confirm_pulse.strong)
	await _free(menu)
	return report(heard == [&"switch"] and pulsed == [&"switch"] and lighter,
			"Enter on a switch: heard %s, pulsed %s (expected [switch] and [switch]); its pulse "
			% [heard, pulsed] + "lighter than a choice's %s" % lighter)


func _a_slider_the_player_moves_only_sounds() -> bool:
	var menu: CanvasLayer = await _new_menu()
	(menu.get_node(^"List/Slider") as Control).grab_focus()
	await process_frame
	_clear()
	await _tap_calmly(KEY_RIGHT)
	var heard: Array[StringName] = _heard.duplicate()
	var pulsed: Array[StringName] = _pulsed.duplicate()
	await _free(menu)
	return report(heard == [&"slider"] and pulsed.is_empty(),
			"Right on a slider: heard %s (expected [slider]), pulsed %s (expected none)"
			% [heard, pulsed])


func _moving_in_the_replace_question_clicks() -> bool:
	var main: Node = await new_main()
	var dialog: ConfirmationDialog = main_menu_node(main, ^"%ReplaceSaveDialog") as ConfirmationDialog
	var feedback: MenuFeedback = main.get_node(^"%MainMenu").get_node(^"MenuFeedback") as MenuFeedback
	_listen_to(feedback)
	main.get_node(^"%MainMenu").call(&"ask_to_replace_save", 1)
	await process_frame
	_clear()
	var ok_on_the_left: bool = (dialog.get_ok_button().global_position.x
			< dialog.get_cancel_button().global_position.x)
	await _tap_calmly(KEY_LEFT if ok_on_the_left else KEY_RIGHT)
	var moved_to_ok: bool = dialog.get_ok_button().has_focus()
	var heard: Array[StringName] = _heard.duplicate()
	var pulsed: Array[StringName] = _pulsed.duplicate()
	dialog.hide()
	await remove_main(main)
	return report(moved_to_ok and heard == [&"move"] and pulsed.is_empty(),
			"Left in the replace question: on its OK %s, heard %s (expected [move]), pulsed %s"
			% [moved_to_ok, heard, pulsed])


func _the_replace_question_blurs_the_whole_screen() -> bool:
	var main: Node = await new_main()
	var blur: Control = main_menu_node(main, ^"Blur") as Control
	main.get_node(^"%MainMenu").call(&"ask_to_replace_save", 1)
	await process_frame
	await process_frame
	var shown: bool = blur.is_visible_in_tree()
	var blurred: Rect2 = blur.get_global_rect()
	var screen: Rect2 = blur.get_viewport_rect()
	(main_menu_node(main, ^"%ReplaceSaveDialog") as Window).hide()
	await remove_main(main)
	return report(shown and blurred.is_equal_approx(screen),
			"The replace question's blur: shown %s, over %s (expected the screen, %s)"
			% [shown, blurred, screen])


func _new_menu() -> CanvasLayer:
	var menu: CanvasLayer = CanvasLayer.new()
	var list: VBoxContainer = VBoxContainer.new()
	list.name = &"List"
	menu.add_child(list)
	for button_name: StringName in [&"First", &"Second"]:
		var button: Button = Button.new()
		button.name = button_name
		button.text = String(button_name)
		list.add_child(button)
	var switch: CheckButton = CheckButton.new()
	switch.name = &"Switch"
	list.add_child(switch)
	var slider: HSlider = HSlider.new()
	slider.name = &"Slider"
	slider.custom_minimum_size = Vector2(200.0, 20.0)
	slider.max_value = 10.0
	slider.value = 5.0
	list.add_child(slider)
	var feedback: MenuFeedback = FEEDBACK_SCENE.instantiate() as MenuFeedback
	feedback.menu = menu
	menu.add_child(feedback)
	root.add_child(menu)
	await process_frame
	_listen_to(feedback)
	return menu


func _listen_to(feedback: MenuFeedback) -> void:
	feedback.clock = func() -> int: return _now_ms
	feedback.played.connect(func(sound: StringName) -> void: _heard.append(sound))
	if feedback.has_signal(&"pulsed"):
		feedback.connect(&"pulsed", func(sound: StringName) -> void: _pulsed.append(sound))
	else:
		_pulsed.append(&"MenuFeedback has no pulsed signal")


func _clear() -> void:
	_heard.clear()
	_pulsed = _pulsed.filter(func(entry: StringName) -> bool: return entry.contains(" "))


func _tap_calmly(key: Key) -> void:
	_now_ms += CALM_PRESS_MS
	await tap(key)


func _free(menu: CanvasLayer) -> void:
	menu.queue_free()
	await process_frame
