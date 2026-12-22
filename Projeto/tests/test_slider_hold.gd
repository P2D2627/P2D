extends "res://tests/support/menu_test.gd"

const HoldRepeat = preload("res://scenes/screens/hold_repeat.gd")
const OPTIONS_SCENE: PackedScene = preload("res://scenes/screens/options_menu.tscn")
const BUS: StringName = &"Master"
const ONE_PERCENT: float = 0.01
const FRAME_TIME: float = 1.0 / 60.0
const FRAME_RATES: Array[float] = [30.0, 60.0, 144.0]
const SWEEP_TOLERANCE: float = 0.1
const HOLD_FRAMES: int = 60
const SWEEP_FRAME_LIMIT: int = 400


func _initialize() -> void:
	await process_frame
	var results: Array[bool] = []
	var options: OptionsMenu = OPTIONS_SCENE.instantiate() as OptionsMenu
	var hold: HoldRepeat = HoldRepeat.new(options.hold_delay, options.hold_start_rate,
			options.hold_sweep_time, OptionsMenu.HOLD_SWEEP_STEPS)
	results.append(_a_tap_waits_the_delay_then_repeats_once(hold))
	results.append(_holding_crosses_the_slider_in_the_sweep_time(hold, options.hold_sweep_time))
	results.append(_the_steps_do_not_depend_on_the_frame_rate(hold))
	results.append(_letting_go_stops_and_the_next_hold_waits_again(hold))
	settings = root.get_node(^"Settings") as GameSettings
	root.add_child(options)
	options.open()
	await process_frame
	results.append(_every_slider_but_text_size_moves_one_percent(options))
	var slider: HSlider = options.get_node(^"%Volumes").find_children("*", "HSlider", false, false)[0] as HSlider
	results.append(await _a_tap_moves_one_percent(slider))
	results.append(await _the_system_s_key_repeat_moves_nothing(slider))
	results.append(await _a_held_key_repeats_as_the_hold_says(slider, hold))
	results.append(await _a_held_d_pad_crosses_the_slider_in_the_sweep_time(slider, options.hold_sweep_time))
	results.append(await _the_question_to_leave_stops_a_held_d_pad(options, slider))
	options.queue_free()
	await process_frame
	finish(results)


func _a_tap_waits_the_delay_then_repeats_once(hold: HoldRepeat) -> bool:
	var before_delay: int = hold.steps_until(hold.delay - FRAME_TIME)
	var at_delay: int = hold.steps_until(hold.delay)
	return report(before_delay == 0 and at_delay == 1,
			"A held key waits %.2f s, then repeats once (%d before, %d at the delay)"
			% [hold.delay, before_delay, at_delay])


func _holding_crosses_the_slider_in_the_sweep_time(hold: HoldRepeat, sweep_time: float) -> bool:
	var repeats: int = OptionsMenu.HOLD_SWEEP_STEPS - 1
	var early: int = hold.steps_until(sweep_time - SWEEP_TOLERANCE)
	var late: int = hold.steps_until(sweep_time + SWEEP_TOLERANCE)
	return report(early < repeats and late >= repeats,
			"Tap and hold cross 0 to 100 in %.1f s (±%.1f s): %d repeats at the early end, %d at the late"
			% [sweep_time, SWEEP_TOLERANCE, early, late])


func _the_steps_do_not_depend_on_the_frame_rate(hold: HoldRepeat) -> bool:
	var totals: Array[int] = []
	for rate: float in FRAME_RATES:
		hold.press()
		var total: int = 0
		for _frame: int in roundi(2.0 * rate):
			total += hold.advance(1.0 / rate)
		hold.release()
		totals.append(total)
	var same: bool = totals.all(func(total: int) -> bool: return absi(total - totals[0]) <= 1)
	return report(same, "Two seconds held give the same steps at %s FPS: %s" % [FRAME_RATES, totals])


func _letting_go_stops_and_the_next_hold_waits_again(hold: HoldRepeat) -> bool:
	hold.press()
	var held: int = hold.advance(1.0)
	hold.release()
	var after_release: int = hold.advance(1.0)
	hold.press()
	var again: int = hold.advance(hold.delay - FRAME_TIME)
	hold.release()
	return report(held > 0 and after_release == 0 and again == 0,
			"Letting go stops the repeats and a new hold waits again (%d, %d, %d)" % [held, after_release, again])


func _every_slider_but_text_size_moves_one_percent(options: OptionsMenu) -> bool:
	var wrong: Array[String] = []
	for slider: HSlider in options.find_children("*", "HSlider", true, false):
		var text_size: bool = is_equal_approx(slider.max_value, GameSettings.TEXT_SIZES.size() - 1.0)
		var expected: float = 1.0 if text_size else ONE_PERCENT
		if not is_equal_approx(slider.step, expected):
			wrong.append("%s step %.2f" % [slider.get_path(), slider.step])
	return report(wrong.is_empty(), "Every slider moves 1 %%, Text size by its three sizes (wrong: %s)" % [wrong])


func _a_tap_moves_one_percent(slider: HSlider) -> bool:
	settings.set_volume(BUS, 0.5)
	slider.set_value_no_signal(0.5)
	slider.grab_focus()
	await process_frame
	await tap(KEY_RIGHT)
	var right: float = settings.get_volume(BUS)
	await tap(KEY_LEFT)
	await tap(KEY_LEFT)
	var left: float = settings.get_volume(BUS)
	return report(is_equal_approx(right, 0.51) and is_equal_approx(left, 0.49),
			"A tap moves the volume 1 %% (right %.2f, then twice left %.2f)" % [right, left])


func _the_system_s_key_repeat_moves_nothing(slider: HSlider) -> bool:
	settings.set_volume(BUS, 0.5)
	slider.set_value_no_signal(0.5)
	var echo: InputEventKey = InputEventKey.new()
	echo.keycode = KEY_RIGHT
	echo.physical_keycode = KEY_RIGHT
	echo.pressed = true
	echo.echo = true
	Input.parse_input_event(echo)
	await process_frame
	await press_key(KEY_RIGHT, false)
	return report(is_equal_approx(settings.get_volume(BUS), 0.5),
			"The system's key repeat moves nothing: the hold sets the pace (%.2f)" % settings.get_volume(BUS))


func _a_held_key_repeats_as_the_hold_says(slider: HSlider, hold: HoldRepeat) -> bool:
	settings.set_volume(BUS, 0.0)
	slider.set_value_no_signal(0.0)
	await press_key(KEY_RIGHT, true)
	for _frame: int in HOLD_FRAMES - TAP_FRAMES:
		await process_frame
	await press_key(KEY_RIGHT, false)
	var moved: int = roundi(settings.get_volume(BUS) / ONE_PERCENT)
	var expected: int = 1 + hold.steps_until(HOLD_FRAMES * FRAME_TIME)
	return report(absi(moved - expected) <= 1,
			"A key held %d frames moves %d steps, as the hold says (%d)" % [HOLD_FRAMES, moved, expected])


func _a_held_d_pad_crosses_the_slider_in_the_sweep_time(slider: HSlider, sweep_time: float) -> bool:
	settings.set_volume(BUS, 0.0)
	slider.set_value_no_signal(0.0)
	Input.parse_input_event(_joypad_event(JOY_BUTTON_DPAD_RIGHT, true))
	var frames: int = 0
	while settings.get_volume(BUS) < 1.0 and frames < SWEEP_FRAME_LIMIT:
		await process_frame
		frames += 1
	await press_joypad(JOY_BUTTON_DPAD_RIGHT, false)
	var seconds: float = frames * FRAME_TIME
	return report(absf(seconds - sweep_time) <= SWEEP_TOLERANCE,
			"A held D-pad crosses 0 to 100 %% in %.2f s (%.1f s ± %.1f)" % [seconds, sweep_time, SWEEP_TOLERANCE])


func _the_question_to_leave_stops_a_held_d_pad(options: OptionsMenu, slider: HSlider) -> bool:
	settings.set_volume(BUS, 0.0)
	slider.set_value_no_signal(0.0)
	slider.grab_focus()
	await process_frame
	Input.parse_input_event(_joypad_event(JOY_BUTTON_DPAD_RIGHT, true))
	for _frame: int in HOLD_FRAMES:
		await process_frame
	await tap_joypad(JOY_BUTTON_B)
	var dialog: ConfirmationDialog = options.get_node_or_null(^"%LeaveDialog") as ConfirmationDialog
	var asked: bool = dialog != null and dialog.visible
	var at_the_question: float = settings.get_volume(BUS)
	for _frame: int in HOLD_FRAMES:
		await process_frame
	var later: float = settings.get_volume(BUS)
	await press_joypad(JOY_BUTTON_DPAD_RIGHT, false)
	if asked:
		await tap(KEY_ESCAPE)
	return report(asked and at_the_question > 0.0 and is_equal_approx(later, at_the_question),
			"With the D-pad held, B asks %s and the volume stays put under the question (%.2f, then %.2f)"
			% [asked, at_the_question, later])
