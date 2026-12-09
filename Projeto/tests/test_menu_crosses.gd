extends "res://tests/support/menu_test.gd"

const DRIFT_TOLERANCE: float = 1.5
const EXTRA_FRAMES: int = 10
const EMPTY_SPOT: Vector2 = Vector2(10.0, 10.0)
const BREATH_KEPT_TOLERANCE: float = 1.5
const WIDE_SHARE: float = 0.8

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
	finish(results)


func _the_crosses_drift_out_and_back() -> bool:
	var main: Node = await new_main()
	var crosses: MenuCrosses = main_menu_node(main, ^"Crosses") as MenuCrosses
	await tap(KEY_DOWN)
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
	var wide: float = crosses.breath_distance * WIDE_SHARE
	var before: float = _drift(crosses)
	for _frame: int in int(crosses.breath_period * 60.0) + EXTRA_FRAMES:
		if before >= wide:
			break
		await process_frame
		before = _drift(crosses)
	await tap(KEY_DOWN)
	var after: float = _drift(crosses)
	await remove_main(main)
	return report(before >= wide and absf(after - before) <= BREATH_KEPT_TOLERANCE,
			"Moving to the next option, the crosses' drift goes from %.1f px to %.1f px (expected the same within %.1f)"
			% [before, after, BREATH_KEPT_TOLERANCE])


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
