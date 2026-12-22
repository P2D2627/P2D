extends "res://tests/support/menu_test.gd"

const BAND_SCENE: PackedScene = preload("res://scenes/levels/prompt_band.tscn")
const MOST_MOTION_TIME: float = 5.0
const TEST_IDLE_TIME: float = 1.0
const FPS: float = 60.0


func _initialize() -> void:
	await process_frame
	await main_scene()
	var results: Array[bool] = []
	results.append(await _a_new_hint_rises_a_few_times_then_keeps_still())
	results.append(await _left_alone_it_calls_again())
	results.append(await _the_hint_s_action_puts_off_the_next_call())
	results.append(await _with_reduce_motion_it_only_appears())
	finish(results)


func _a_new_hint_rises_a_few_times_then_keeps_still() -> bool:
	var band: PromptBand = await _new_band()
	var count: Variant = band.get(&"pulse_count")
	var time: Variant = band.get(&"pulse_time")
	band.show_hint([&"jump"] as Array[StringName], "Jump")
	var moving_for: float = float(count) * float(time) if count != null and time != null else 1.0
	var rises: int = await _rises_over(band, moving_for)
	var still_after: bool = await _keeps_still_for(band, 0.5)
	band.queue_free()
	await process_frame
	return report(count != null and rises == int(count) and still_after
			and moving_for < MOST_MOTION_TIME,
			"A new hint: rose %d times (expected Pulse Count, %s), still after %s, moving for %.1f s "
			% [rises, count, still_after, moving_for] + "(under %.0f s)" % MOST_MOTION_TIME)


func _left_alone_it_calls_again() -> bool:
	var band: PromptBand = await _new_band()
	band.set(&"idle_repeat_time", TEST_IDLE_TIME)
	band.show_hint([&"jump"] as Array[StringName], "Jump")
	await _wait(_moving_time(band))
	var still_first: bool = await _keeps_still_for(band, TEST_IDLE_TIME - 0.2)
	var called_again: bool = await _rises_over(band, 0.6) > 0
	band.queue_free()
	await process_frame
	return report(still_first and called_again,
			"Left alone: still until Idle Repeat Time %s, then rose again %s" % [still_first, called_again])


func _the_hint_s_action_puts_off_the_next_call() -> bool:
	var band: PromptBand = await _new_band()
	band.set(&"idle_repeat_time", TEST_IDLE_TIME)
	band.show_hint([&"jump"] as Array[StringName], "Jump")
	await _wait(_moving_time(band))
	await _wait(TEST_IDLE_TIME * 0.7)
	await press_action(&"jump", true)
	await press_action(&"jump", false)
	var put_off: bool = await _keeps_still_for(band, TEST_IDLE_TIME * 0.6)
	var called_later: bool = await _rises_over(band, TEST_IDLE_TIME * 0.6) > 0
	band.queue_free()
	await process_frame
	return report(put_off and called_later,
			"Jump pressed as the hint waits: no call when it was due %s, a call a wait later %s"
			% [put_off, called_later])


func _with_reduce_motion_it_only_appears() -> bool:
	settings.set_reduce_motion(true)
	var band: PromptBand = await _new_band()
	band.show_hint([&"jump"] as Array[StringName], "Jump")
	var still: bool = await _keeps_still_for(band, _moving_time(band) + 0.2)
	var shown: bool = band.is_showing()
	band.queue_free()
	await process_frame
	settings.set_reduce_motion(false)
	return report(still and shown, "With Reduce motion: shown %s, kept still %s" % [shown, still])


func _new_band() -> PromptBand:
	var band: PromptBand = BAND_SCENE.instantiate() as PromptBand
	root.add_child(band)
	await process_frame
	return band


func _rises_over(band: PromptBand, seconds: float) -> int:
	var rise: Variant = band.get(&"pulse_rise")
	var half: float = float(rise) / 2.0 if rise != null else 1.0
	var rises: int = 0
	var up: bool = false
	for _frame: int in int(seconds * FPS) + 2:
		await process_frame
		var now_up: bool = -band.offset.y >= half
		if now_up and not up:
			rises += 1
		up = now_up
	return rises


func _keeps_still_for(band: PromptBand, seconds: float) -> bool:
	for _frame: int in int(seconds * FPS):
		await process_frame
		if not is_zero_approx(band.offset.y):
			return false
	return true


func _moving_time(band: PromptBand) -> float:
	var count: Variant = band.get(&"pulse_count")
	var time: Variant = band.get(&"pulse_time")
	return float(count) * float(time) + 0.1 if count != null and time != null else 1.0


func _wait(seconds: float) -> void:
	for _frame: int in int(seconds * FPS):
		await process_frame
