extends "res://tests/support/menu_test.gd"

const CreditsText = preload("res://scenes/screens/credits/credits_text.gd")
const STILL_FRAMES: int = 300
const SCROLL_FRAMES: int = 300
const OPEN_ROUNDS: int = 5
const TEXT_ROUNDS: int = 3
const OPEN_FRAME_LIMIT: int = 120
const SETTLE_FRAMES: int = 30
const SLOW_SHARE: float = 0.95
const USEC_PER_MSEC: float = 1000.0
const UNTHREADED_ARG: String = "--unthreaded"


class MouseBlock:
	extends Node

	func _input(event: InputEvent) -> void:
		if event is InputEventMouse:
			get_viewport().set_input_as_handled()


func _initialize() -> void:
	var started: int = Time.get_ticks_usec()
	var main: Node = await new_main()
	print("Main scene loaded and shown in %.1f ms" % _msec_since(started))
	root.add_child(MouseBlock.new())
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	await _settle()
	print("Main menu still: %s" % _figures(await _time_frames(STILL_FRAMES, null)))
	var screen: Control = main_menu_node(main, ^"%CreditsScreen") as Control
	if screen == null:
		print("No credits screen in the main menu yet: only the baseline was measured.")
		finish([true])
		return
	var menu: Node = main.get_node_or_null(^"%MainMenu")
	await _open_third_party(menu)
	var third_party: ScrollContainer = screen.get_node(^"%ThirdPartyPage") as ScrollContainer
	print("Third party, Down held: %s" % _figures(await _scroll(third_party.get_v_scroll_bar())))
	var licenses: RichTextLabel = screen.get_node(^"%LicensesText") as RichTextLabel
	if UNTHREADED_ARG in OS.get_cmdline_user_args():
		licenses.threaded = false
		print("Licenses laid out on the main thread (%s)" % UNTHREADED_ARG)
	_time_the_text_alone(screen.get(&"data") as Resource)
	var openings: Array[float] = []
	for round_index: int in OPEN_ROUNDS:
		var opening: Vector2 = await _time_opening(licenses)
		openings.append(opening.x)
		print("Licenses opened: all laid out in %.1f ms, worst frame %.1f ms (round %d)"
				% [opening.x, opening.y, round_index])
		await _settle()
		if round_index == 0:
			print("Licenses, Down held: %s" % _figures(await _scroll(licenses.get_v_scroll_bar())))
		await tap(KEY_ESCAPE)
		await _settle()
		await _open_third_party(menu)
	finish([report(openings.max() < INF, "The licenses showed in every round")])


func _open_third_party(menu: Node) -> void:
	await press_on(menu, ^"%CreditsButton", KEY_ENTER)
	await tap(KEY_RIGHT)
	await _settle()


func _time_the_text_alone(data: Resource) -> void:
	for round_index: int in TEXT_ROUNDS:
		var started: int = Time.get_ticks_usec()
		var text: String = CreditsText.licenses(data, true)
		print("Licenses text built alone in %.1f ms, %d characters (round %d)"
				% [_msec_since(started), text.length(), round_index])


func _time_opening(licenses: RichTextLabel) -> Vector2:
	var started: int = Time.get_ticks_usec()
	Input.parse_input_event(_key_event(KEY_RIGHT, true))
	var opening: Vector2 = Vector2(INF, 0.0)
	var last: int = started
	for _frame: int in OPEN_FRAME_LIMIT:
		await RenderingServer.frame_post_draw
		var now: int = Time.get_ticks_usec()
		opening.y = maxf(opening.y, (now - last) / USEC_PER_MSEC)
		last = now
		if licenses.is_visible_in_tree() and licenses.is_finished() and licenses.get_line_count() > 0:
			opening.x = _msec_since(started)
			break
	Input.parse_input_event(_key_event(KEY_RIGHT, false))
	return opening


func _scroll(bar: ScrollBar) -> Dictionary:
	await tap(KEY_HOME)
	await press_key(KEY_DOWN, true)
	var times: Dictionary = await _time_frames(SCROLL_FRAMES, bar)
	await press_key(KEY_DOWN, false)
	return times


func _time_frames(count: int, bar: ScrollBar) -> Dictionary:
	var times: Dictionary = {"frame": [], "render": []}
	var viewport: RID = root.get_viewport_rid()
	var last: int = Time.get_ticks_usec()
	var last_value: float = bar.value if bar != null else 0.0
	for _index: int in count:
		await process_frame
		var now: int = Time.get_ticks_usec()
		if bar == null or not is_equal_approx(bar.value, last_value):
			(times["frame"] as Array).append((now - last) / USEC_PER_MSEC)
			(times["render"] as Array).append(
					RenderingServer.viewport_get_measured_render_time_cpu(viewport)
					+ RenderingServer.get_frame_setup_time_cpu())
		last = now
		if bar != null:
			last_value = bar.value
	return times


func _settle() -> void:
	for _frame: int in SETTLE_FRAMES:
		await process_frame


func _msec_since(started: int) -> float:
	return (Time.get_ticks_usec() - started) / USEC_PER_MSEC


func _figures(times: Dictionary) -> String:
	var parts: PackedStringArray = []
	for key: String in times:
		var values: Array = (times[key] as Array).duplicate()
		if values.is_empty():
			return "no frames"
		values.sort()
		var slow: int = floori(SLOW_SHARE * (values.size() - 1))
		parts.append("%s %.2f / %.2f / %.2f" % [key, values[floori(values.size() / 2.0)],
				values[slow], values.back()])
	return "%d frames, median / %d%% / worst ms: %s" % [(times["frame"] as Array).size(),
			roundi(SLOW_SHARE * 100.0), ", ".join(parts)]
