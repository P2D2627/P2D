extends "res://tests/support/menu_test.gd"

const DRIFT_TOLERANCE: float = 1.5
const EXTRA_FRAMES: int = 10
const EMPTY_SPOT: Vector2 = Vector2(10.0, 10.0)
const BREATH_KEPT_TOLERANCE: float = 1.5
const WIDE_SHARE: float = 0.8
const FRAMES_PER_SECOND: float = 60.0
const MOST_STEP_SHARE: float = 0.25
const FEWEST_GLIDE_FRAMES: int = 5
const MOVED: float = 0.5
const LEVEL_TOLERANCE: float = 0.5
const WATCH_FRAMES: int = 30
const SETTLE_SECONDS: float = 0.5
const GLIDE_MARGIN: int = 2
const FIRST_FRAME_MOST_ALPHA: float = 0.5
const OPAQUE: float = 0.999
const FADE_MARGIN: int = 1
const QUICK_RETURN_FRAMES: int = 4
const MOST_KEY_FRAMES: int = 2
const ALPHA_SLACK: float = 0.01

var _mouse_at: Vector2 = Vector2.ZERO


func _initialize() -> void:
	await process_frame
	root.size = Vector2i(int(ProjectSettings.get_setting("display/window/size/viewport_width")),
			int(ProjectSettings.get_setting("display/window/size/viewport_height")))
	await process_frame
	var results: Array[bool] = []
	results.append(await _the_crosses_drift_out_and_back())
	results.append(await _reduce_motion_keeps_them_still())
	results.append(await _with_the_mouse_they_show_only_under_it())
	results.append(await _a_new_option_keeps_the_breath())
	results.append(await _a_new_option_is_reached_in_a_glide())
	results.append(await _they_fade_in_as_they_show())
	results.append(await _reduce_motion_jumps_and_still_fades_in())
	results.append(await _a_question_s_crosses_fade_across_not_over_the_words())
	results.append(await _a_quick_return_in_a_question_never_dims_the_cross())
	finish(results)


func _the_crosses_drift_out_and_back() -> bool:
	var main: Node = await new_main()
	var crosses: MenuCrosses = main_menu_node(main, ^"Crosses") as MenuCrosses
	await tap(KEY_DOWN)
	await _wait_to_settle(crosses)
	var distance: Variant = crosses.get(&"breath_distance")
	var spread: float = await _gap_spread(crosses)
	await remove_main(main)
	var expected: float = 2.0 * float(distance) if distance != null else NAN
	return report(distance != null and absf(spread - expected) <= DRIFT_TOLERANCE,
			"The crosses' gap over a period widens by %.1f px (expected %.1f, twice Breath Distance)"
			% [spread, expected])


func _reduce_motion_keeps_them_still() -> bool:
	var main: Node = await new_main()
	var crosses: MenuCrosses = main_menu_node(main, ^"Crosses") as MenuCrosses
	settings.set_reduce_motion(true)
	await tap(KEY_DOWN)
	var spread: float = await _gap_spread(crosses)
	settings.set_reduce_motion(false)
	await remove_main(main)
	return report(spread < 0.5, "With Reduce motion, the crosses' gap moves %.1f px (expected 0)"
			% spread)


func _with_the_mouse_they_show_only_under_it() -> bool:
	var main: Node = await new_main()
	var crosses: MenuCrosses = main_menu_node(main, ^"Crosses") as MenuCrosses
	var buttons: Array[Button] = _main_buttons(main)
	var pointed: Button = buttons[1]
	await _move_mouse_to(pointed.get_global_rect().get_center())
	var shown_under: bool = has_focus(pointed) and _crosses_shown(crosses)
	await _move_mouse_to(EMPTY_SPOT)
	var gone_off: bool = has_focus(pointed) and not _crosses_shown(crosses)
	await tap(KEY_DOWN)
	var back_with_the_arrow: bool = _crosses_shown(crosses)
	await remove_main(main)
	return report(shown_under and gone_off and back_with_the_arrow,
			("With the mouse: shown on the option under it %s; gone with the mouse off it, the "
			+ "selection kept %s; back with Down %s") % [shown_under, gone_off, back_with_the_arrow])


func _a_new_option_keeps_the_breath() -> bool:
	var main: Node = await new_main()
	var crosses: MenuCrosses = main_menu_node(main, ^"Crosses") as MenuCrosses
	await tap(KEY_DOWN)
	await _wait_to_settle(crosses)
	var wide: float = crosses.breath_distance * WIDE_SHARE
	var peak: float = _drift(crosses)
	var rising: bool = false
	var turned: bool = false
	for _frame: int in 2 * int(crosses.breath_period * FRAMES_PER_SECOND) + EXTRA_FRAMES:
		await process_frame
		var now: float = _drift(crosses)
		if rising and peak >= wide and now < peak:
			turned = true
			break
		rising = now > peak
		peak = now
	var since_peak: int = 1 + 2 * TAP_FRAMES
	await tap(KEY_DOWN)
	var glide_frames: int = _glide_frames(crosses)
	await wait_frames(glide_frames)
	since_peak += glide_frames
	var after: float = _drift(crosses)
	var expected: float = crosses.breath_distance * (0.5 + 0.5 * cos(TAU * since_peak
			/ FRAMES_PER_SECOND / crosses.breath_period))
	await remove_main(main)
	return report(turned and absf(after - expected) <= BREATH_KEPT_TOLERANCE,
			("From the widest point of a breath (%.1f px), %d frames and a move to the next option later, "
			+ "the crosses' drift is %.1f px (expected %.1f within %.1f, the breath kept)")
			% [peak, since_peak, after, expected, BREATH_KEPT_TOLERANCE])


func _a_new_option_is_reached_in_a_glide() -> bool:
	var main: Node = await new_main()
	var crosses: MenuCrosses = main_menu_node(main, ^"Crosses") as MenuCrosses
	await tap(KEY_DOWN)
	await _wait_to_settle(crosses)
	var heights: Array[float] = await _left_heights_after(KEY_DOWN, crosses)
	var option: Control = root.gui_get_focus_owner()
	var left: TextureRect = _left_cross(crosses)
	var level: float = heights[heights.size() - 1] + left.size.y / 2.0 - option.get_global_rect().get_center().y
	var glide_frames: int = _glide_frames(crosses)
	await remove_main(main)
	var travel: float = absf(heights[heights.size() - 1] - heights[0])
	var biggest: float = _biggest_step(heights)
	var moving: int = _moving_frames(heights)
	var last_moving: int = _last_moving_frame(heights)
	return report(travel > MOVED and biggest <= MOST_STEP_SHARE * travel
			and moving >= FEWEST_GLIDE_FRAMES and last_moving <= glide_frames and absf(level) <= LEVEL_TOLERANCE,
			("On a Down, the left cross goes %.1f px down; its biggest step in a frame is %.1f px "
			+ "(%.0f %% of the way, at most %.0f %%), moving on %d frames (at least %d), the last on frame %d "
			+ "(at most %d); it ends %.1f px off the option's middle (at most %.1f)")
			% [travel, biggest, 100.0 * biggest / maxf(travel, MOVED), 100.0 * MOST_STEP_SHARE, moving,
			FEWEST_GLIDE_FRAMES, last_moving, glide_frames, level, LEVEL_TOLERANCE])


func _they_fade_in_as_they_show() -> bool:
	var main: Node = await new_main()
	var crosses: MenuCrosses = main_menu_node(main, ^"Crosses") as MenuCrosses
	await tap(KEY_DOWN)
	await _wait_to_settle(crosses)
	await _move_mouse_to(EMPTY_SPOT)
	var hidden: bool = not _crosses_shown(crosses)
	var alphas: Array[float] = await _left_alphas_after(KEY_DOWN, crosses)
	var fade_frames: int = _fade_frames(crosses)
	await remove_main(main)
	var verdict: String = _fade_verdict(alphas, fade_frames)
	return report(hidden and verdict.is_empty(),
			"Hidden with the mouse off the option %s; on the next Down the left cross's opacity, frame by frame, %s%s"
			% [hidden, _first_alphas(alphas), "" if verdict.is_empty() else ": " + verdict])


func _reduce_motion_jumps_and_still_fades_in() -> bool:
	var main: Node = await new_main()
	var crosses: MenuCrosses = main_menu_node(main, ^"Crosses") as MenuCrosses
	settings.set_reduce_motion(true)
	await tap(KEY_DOWN)
	await _wait_to_settle(crosses)
	var heights: Array[float] = await _left_heights_after(KEY_DOWN, crosses)
	await _wait_to_settle(crosses)
	await _move_mouse_to(EMPTY_SPOT)
	var alphas: Array[float] = await _left_alphas_after(KEY_DOWN, crosses)
	var fade_frames: int = _fade_frames(crosses)
	settings.set_reduce_motion(false)
	await remove_main(main)
	var travel: float = absf(heights[heights.size() - 1] - heights[0])
	var moving: int = _moving_frames(heights)
	var verdict: String = _fade_verdict(alphas, fade_frames)
	return report(travel > MOVED and moving == 1 and verdict.is_empty(),
			("With Reduce motion, on a Down the left cross goes %.1f px, moving on %d frames (expected 1); "
			+ "as it shows again, its opacity %s%s")
			% [travel, moving, _first_alphas(alphas), "" if verdict.is_empty() else ": " + verdict])


func _a_question_s_crosses_fade_across_not_over_the_words() -> bool:
	var main: Node = await new_main()
	var dialog: MenuDialog = main_menu_node(main, ^"%ReplaceSaveDialog") as MenuDialog
	var crosses: MenuCrosses = dialog.get_node(^"Crosses") as MenuCrosses
	dialog.popup_centered()
	await _wait_to_settle(crosses)
	var answers: Array[Button] = _answers(dialog)
	var from: Control = dialog.gui_get_focus_owner()
	var key: Key = KEY_LEFT if from == answers[answers.size() - 1] else KEY_RIGHT
	var from_x: float = from.get_global_rect().get_center().x
	var over_words: int = 0
	var fading_out: int = 0
	Input.parse_input_event(_key_event(key, true))
	for _frame: int in WATCH_FRAMES:
		await process_frame
		var to_x: float = dialog.gui_get_focus_owner().get_global_rect().get_center().x
		var fading_by_the_old: bool = false
		for child: Node in crosses.get_children():
			var cross: TextureRect = child as TextureRect
			if cross == null or not cross.visible:
				continue
			var rect: Rect2 = cross.get_global_rect()
			for answer: Button in answers:
				if rect.intersects(_words(answer)):
					over_words += 1
			var alpha: float = cross.self_modulate.a * cross.modulate.a
			var x: float = rect.get_center().x
			if alpha > 0.0 and alpha < OPAQUE and absf(x - from_x) < absf(x - to_x):
				fading_by_the_old = true
		if fading_by_the_old:
			fading_out += 1
	Input.parse_input_event(_key_event(key, false))
	await process_frame
	var moved: bool = dialog.gui_get_focus_owner() != from
	dialog.hide()
	await remove_main(main)
	return report(moved and over_words == 0 and fading_out >= FEWEST_GLIDE_FRAMES,
			("In a question, to the answer beside: moved %s; a cross over an answer's words %d times "
			+ "(expected 0); crosses fading out by the old answer on %d frames (at least %d)")
			% [moved, over_words, fading_out, FEWEST_GLIDE_FRAMES])


func _a_quick_return_in_a_question_never_dims_the_cross() -> bool:
	var main: Node = await new_main()
	var dialog: MenuDialog = main_menu_node(main, ^"%ReplaceSaveDialog") as MenuDialog
	var crosses: MenuCrosses = dialog.get_node(^"Crosses") as MenuCrosses
	dialog.popup_centered()
	await _wait_to_settle(crosses)
	var answers: Array[Button] = _answers(dialog)
	var home: Control = dialog.gui_get_focus_owner()
	var home_spot: Vector2 = _left_cross(crosses).get_global_rect().get_center()
	var away: Key = KEY_LEFT if home == answers[answers.size() - 1] else KEY_RIGHT
	var back: Key = KEY_RIGHT if away == KEY_LEFT else KEY_LEFT
	await _press_for_a_frame(away)
	var left_home: bool = dialog.gui_get_focus_owner() != home
	await wait_frames(QUICK_RETURN_FRAMES)
	var lights: Array[float] = [_light_at(crosses, home_spot)]
	var back_at: int = -1
	var fade_step: float = 1.0 / _fade_frames(crosses)
	Input.parse_input_event(_key_event(back, true))
	for _frame: int in WATCH_FRAMES:
		await process_frame
		lights.append(_light_at(crosses, home_spot))
		if back_at < 0 and dialog.gui_get_focus_owner() == home:
			back_at = lights.size() - 1
	Input.parse_input_event(_key_event(back, false))
	await process_frame
	var returned: bool = dialog.gui_get_focus_owner() == home
	dialog.hide()
	await remove_main(main)
	var dimmed_at: int = -1
	for index: int in range(1, lights.size()):
		var fading: float = fade_step if back_at < 0 or index <= back_at else 0.0
		if lights[index] < lights[index - 1] - fading - ALPHA_SLACK:
			dimmed_at = index
			break
	return report(left_home and returned and lights[0] > 0.0 and dimmed_at < 0
			and back_at >= 0 and back_at <= MOST_KEY_FRAMES,
			("In a question, to the answer beside and back within %d frames: left %s, back %s; the light by "
			+ "the first answer, from the frame before the return, %s%s")
			% [QUICK_RETURN_FRAMES, left_home, returned, _first_alphas(lights),
			"" if dimmed_at < 0 else " (dimmer on frame %d)" % dimmed_at])


func _press_for_a_frame(key: Key) -> void:
	Input.parse_input_event(_key_event(key, true))
	await process_frame
	Input.parse_input_event(_key_event(key, false))
	await process_frame


func _light_at(crosses: MenuCrosses, spot: Vector2) -> float:
	var light: float = 0.0
	for child: Node in crosses.get_children():
		var cross: TextureRect = child as TextureRect
		if cross == null or not cross.visible:
			continue
		var rect: Rect2 = cross.get_global_rect()
		if rect.get_center().distance_to(spot) < rect.size.x / 2.0:
			light = maxf(light, cross.self_modulate.a * cross.modulate.a)
	return light


func _answers(dialog: MenuDialog) -> Array[Button]:
	var answers: Array[Button] = []
	for child: Node in dialog.get_ok_button().get_parent().get_children():
		if child is Button and (child as Button).visible:
			answers.append(child as Button)
	return answers


func _words(answer: Button) -> Rect2:
	var font_size: int = answer.get_theme_font_size(&"font_size")
	var width: float = answer.get_theme_font(&"font").get_multiline_string_size(answer.text,
			HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var words: Vector2 = Vector2(width, font_size)
	return Rect2(answer.get_global_rect().get_center() - words / 2.0, words)


func _fade_verdict(alphas: Array[float], fade_frames: int) -> String:
	var shown: Array[float] = []
	for alpha: float in alphas:
		if alpha >= 0.0:
			shown.append(alpha)
	if shown.is_empty():
		return "never shown"
	if shown[0] > FIRST_FRAME_MOST_ALPHA:
		return "%.2f on its first frame (at most %.2f)" % [shown[0], FIRST_FRAME_MOST_ALPHA]
	for index: int in range(1, shown.size()):
		if shown[index] < shown[index - 1]:
			return "dimmer on frame %d" % index
	var opaque_at: int = shown.find_custom(func(alpha: float) -> bool: return alpha >= OPAQUE)
	if opaque_at < 0 or opaque_at > fade_frames + FADE_MARGIN:
		return "opaque on frame %d (expected by frame %d)" % [opaque_at, fade_frames + FADE_MARGIN]
	return ""


func _first_alphas(alphas: Array[float]) -> String:
	var shown: PackedStringArray = []
	for alpha: float in alphas.slice(0, 12):
		shown.append("-" if alpha < 0.0 else "%.2f" % alpha)
	return " ".join(shown)


func _left_heights_after(key: Key, crosses: MenuCrosses) -> Array[float]:
	var left: TextureRect = _left_cross(crosses)
	var heights: Array[float] = [left.global_position.y]
	Input.parse_input_event(_key_event(key, true))
	for _frame: int in WATCH_FRAMES:
		await process_frame
		heights.append(left.global_position.y)
	Input.parse_input_event(_key_event(key, false))
	await process_frame
	return heights


func _left_alphas_after(key: Key, crosses: MenuCrosses) -> Array[float]:
	var left: TextureRect = _left_cross(crosses)
	var alphas: Array[float] = []
	Input.parse_input_event(_key_event(key, true))
	for _frame: int in WATCH_FRAMES:
		await process_frame
		alphas.append(left.self_modulate.a * left.modulate.a if left.visible else -1.0)
	Input.parse_input_event(_key_event(key, false))
	await process_frame
	return alphas


func _biggest_step(heights: Array[float]) -> float:
	var biggest: float = 0.0
	for index: int in range(1, heights.size()):
		biggest = maxf(biggest, absf(heights[index] - heights[index - 1]))
	return biggest


func _last_moving_frame(heights: Array[float]) -> int:
	var last: int = 0
	for index: int in range(1, heights.size()):
		if absf(heights[index] - heights[index - 1]) > MOVED:
			last = index
	return last


func _moving_frames(heights: Array[float]) -> int:
	var moving: int = 0
	for index: int in range(1, heights.size()):
		if absf(heights[index] - heights[index - 1]) > MOVED:
			moving += 1
	return moving


func _wait_to_settle(crosses: MenuCrosses) -> void:
	var longest: float = SETTLE_SECONDS
	for property: StringName in [&"glide_time", &"fade_time"]:
		var seconds: Variant = crosses.get(property)
		if seconds != null:
			longest = maxf(longest, float(seconds))
	await wait_frames(ceili(longest * FRAMES_PER_SECOND) + EXTRA_FRAMES)


func _glide_frames(crosses: MenuCrosses) -> int:
	var seconds: Variant = crosses.get(&"glide_time")
	return ceili(float(seconds) * FRAMES_PER_SECOND) + GLIDE_MARGIN if seconds != null else GLIDE_MARGIN


func _fade_frames(crosses: MenuCrosses) -> int:
	var seconds: Variant = crosses.get(&"fade_time")
	return ceili(float(seconds) * FRAMES_PER_SECOND) if seconds != null else 0


func _drift(crosses: MenuCrosses) -> float:
	var option: Button = root.gui_get_focus_owner() as Button
	var font_size: int = option.get_theme_font_size(&"font_size")
	var text_width: float = option.get_theme_font(&"font").get_multiline_string_size(
			option.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var left: TextureRect = _left_cross(crosses)
	return (option.get_global_rect().get_center().x - text_width / 2.0 - crosses.gap
			- left.global_position.x - left.size.x)


func _gap_spread(crosses: MenuCrosses) -> float:
	var period: Variant = crosses.get(&"breath_period")
	var frames: int = int(float(period) * 60.0) + EXTRA_FRAMES if period != null else 60
	var narrowest: float = INF
	var widest: float = -INF
	for _frame: int in frames:
		await process_frame
		var gap: float = _right_cross(crosses).global_position.x - _left_cross(crosses).global_position.x
		narrowest = minf(narrowest, gap)
		widest = maxf(widest, gap)
	return widest - narrowest


func _crosses_shown(crosses: MenuCrosses) -> bool:
	return _left_cross(crosses).visible and _right_cross(crosses).visible


func _left_cross(crosses: MenuCrosses) -> TextureRect:
	return crosses.get_child(0) as TextureRect


func _right_cross(crosses: MenuCrosses) -> TextureRect:
	return crosses.get_child(1) as TextureRect


func _main_buttons(main: Node) -> Array[Button]:
	var buttons: Array[Button] = []
	for node: Node in main_menu_node(main, ^"%MainPanel").find_children("*", "Button", true, false):
		if (node as Button).is_visible_in_tree():
			buttons.append(node as Button)
	return buttons


func _move_mouse_to(at: Vector2) -> void:
	var motion: InputEventMouseMotion = InputEventMouseMotion.new()
	motion.position = at
	motion.global_position = at
	motion.relative = at - _mouse_at
	_mouse_at = at
	root.push_input(motion, true)
	await process_frame
	await process_frame
