extends "res://tests/support/map_test.gd"

const BigMap := preload("res://scenes/screens/level_map/big_map.gd")
const MapSpring := preload("res://scenes/screens/level_map/map_spring.gd")
const SETTINGS_SCRIPT: GDScript = preload("res://scenes/autoload/settings.gd")
const FIRE_SOUND: PackedScene = preload("res://scenes/others/ambience/fire_sound.tscn")
const OLD_FILE_PATH: String = "user://test_big_map.cfg"
const MAP_PARTS: PackedStringArray = ["key M", "button 4", "button 20"]
const FAINT_CELLS: int = 20
const SPRING_TIME: float = 0.5
const CLOSE: float = 0.001
const NEARLY_THERE: float = 0.985
const BIGGEST_STEP: float = 0.1
const BIGGEST_STILL_STEP: float = 0.2
const MIDWAY: float = 0.5
const GROWN: float = 1.0
const STIRRED_CLOSE: float = 0.02
const BIGGEST_DB_STEP: float = 1.5
const HALF_VOLUME: float = 0.5
const BEFORE_THE_END: float = 0.3
const REAL_WAIT_MSEC: int = 3000
const PAN_FRAMES: int = 40
const PAN_SETTLE_FRAMES: int = 90
const FAR_FRAMES: int = 1200
const SHUT_FRAMES: int = 10
const WATCH_FRAMES: int = 30
const LOOK: Array[StringName] = [
	&"cell_size", &"line_width", &"fill_alpha", &"radius", &"radius_fade", &"blur", &"blur_level", &"brightness",
	&"blur_until", &"blur_from", &"veil", &"clear_until", &"clear_from", &"smoke", &"hollow", &"ragged", &"curl_size",
	&"rect_size", &"shift", &"opacity", &"place",
]


func _initialize() -> void:
	await process_frame
	var results: Array[bool] = []
	results.append(_the_spring_is_the_same_at_any_frame_rate())
	results.append(_the_spring_turns_back_without_a_jump())
	var main: Node = await main_in_the_level()
	results.append(_the_map_button_is_the_planned_one())
	results.append(await _every_button_closes_it_and_the_game_goes_on(main))
	results.append(await _the_game_stops_while_it_is_open(main))
	results.append(await _it_grows_from_the_corner_to_the_middle(main))
	results.append(await _it_turns_back_midway(main))
	results.append(await _opening_it_stirs_the_smoke(main))
	results.append(await _the_air_and_the_fires_go_on_lower_under_it(main))
	results.append(await _the_small_map_comes_back_as_it_was(main))
	results.append(await _reduce_motion_never_shows_it_travelling(main))
	results.append(await _a_held_direction_waits_for_a_new_press(main))
	results.append(await _looking_around_stops_at_what_he_knows(main))
	results.append(await _the_legend_names_only_what_he_has_seen(main))
	results.append(await _losing_the_focus_pauses_once_it_closes(main))
	results.append(await _the_focus_back_in_time_does_not_pause(main))
	results.append(await _esc_pauses_as_the_map_lands(main))
	results.append(await _it_stays_shut_in_the_pause(main))
	results.append(await _it_stays_shut_when_the_hud_is_hidden(main))
	results.append(await _it_stays_shut_while_a_scene_holds_the_camera(main))
	results.append(await _it_stays_shut_in_a_phase_change(main))
	results.append(await _it_stays_shut_once_he_is_dead(main))
	results.append(await _it_goes_with_the_level(main))
	await remove_main(main)
	results.append(await _an_old_custom_profile_keeps_its_keys())
	finish(results)


func _the_spring_is_the_same_at_any_frame_rate() -> bool:
	var values: PackedFloat64Array = []
	var highest: float = 0.0
	var goes_back: bool = false
	for frames_per_second: int in [30, 60, 144]:
		var spring: MapSpring = MapSpring.new()
		spring.goal = 1.0
		for _frame: int in ceili(frames_per_second * SPRING_TIME):
			var before: float = spring.value
			spring.advance(1.0 / frames_per_second, SPRING_TIME)
			goes_back = goes_back or spring.value < before
			highest = maxf(highest, spring.value)
		values.append(spring.value)
	var spread: float = maxf(absf(values[0] - values[1]), absf(values[1] - values[2]))
	return report(spread < CLOSE and values[0] >= NEARLY_THERE and highest <= 1.0 and not goes_back,
			"after %.1f s the spring is at %.4f, %.4f and %.4f at 30, 60 and 144 fps, never past its goal (%.4f) nor back %s"
			% [SPRING_TIME, values[0], values[1], values[2], highest, not goes_back])


func _the_spring_turns_back_without_a_jump() -> bool:
	var spring: MapSpring = MapSpring.new()
	var delta: float = 1.0 / Engine.physics_ticks_per_second
	spring.goal = 1.0
	while spring.value < MIDWAY:
		spring.advance(delta, SPRING_TIME)
	var speed: float = spring.speed
	spring.goal = 0.0
	var biggest: float = 0.0
	var lowest: float = 1.0
	for _frame: int in MAX_FRAMES:
		var before: float = spring.value
		spring.advance(delta, SPRING_TIME)
		biggest = maxf(biggest, absf(spring.value - before))
		lowest = minf(lowest, spring.value)
	return report(speed > 0.0 and biggest < BIGGEST_STEP and lowest >= 0.0 and spring.is_settled(),
			"turned back midway at %.2f /s, it moves %.3f at most in a frame, ends still %s and never goes under 0 (%.3f)"
			% [speed, biggest, spring.is_settled(), lowest])


func _the_map_button_is_the_planned_one() -> bool:
	var parts: PackedStringArray = []
	for event: InputEvent in InputMap.action_get_events(&"map"):
		if event is InputEventKey:
			parts.append("key " + OS.get_keycode_string((event as InputEventKey).physical_keycode))
		elif event is InputEventJoypadButton:
			parts.append("button %d" % (event as InputEventJoypadButton).button_index)
	var before: StringName = settings.get_input_profile()
	var keys: Dictionary[StringName, bool] = {}
	for profile: StringName in InputProfiles.PROFILES:
		settings.set_input_profile(profile)
		keys[profile] = InputMap.action_get_events(&"map").any(func(event: InputEvent) -> bool:
			return event is InputEventKey and (event as InputEventKey).physical_keycode == KEY_M)
	settings.set_input_profile(before)
	return report(parts == MAP_PARTS and not keys.values().has(false) and InputProfiles.ACTIONS.has(&"map"),
			"the map opens with %s (expected %s); M in every profile: %s" % [parts, MAP_PARTS, keys])


func _every_button_closes_it_and_the_game_goes_on(main: Node) -> bool:
	var ways: Dictionary[String, Callable] = {
		"M": tap.bind(KEY_M),
		"Esc": tap.bind(KEY_ESCAPE),
		"B": tap_joypad.bind(JOY_BUTTON_B),
		"Start": tap_joypad.bind(JOY_BUTTON_START),
		"Back": tap_joypad.bind(JOY_BUTTON_BACK),
		"the touchpad": tap_joypad.bind(JOY_BUTTON_TOUCHPAD),
	}
	var wrong: PackedStringArray = []
	for way: String in ways:
		for opener: Callable in [tap.bind(KEY_M), tap_joypad.bind(JOY_BUTTON_BACK), tap_joypad.bind(JOY_BUTTON_TOUCHPAD)]:
			await opener.call()
			var opened: bool = _big_map_of(main).is_open() and paused and await _wait_until_grown(main)
			await ways[way].call()
			var closed: bool = await _wait_until_shut(main)
			if not opened or not closed or paused or _pause_is_open(main):
				wrong.append("%s: opened %s, closed %s, still paused %s, pause menu %s"
						% [way, opened, closed, paused, _pause_is_open(main)])
	return report(wrong.is_empty(), "M, Back and the touchpad open it, and %s close it without the pause menu; wrong: %s"
			% [ways.keys(), wrong])


func _the_game_stops_while_it_is_open(main: Node) -> bool:
	var player: Player = (level_in(main) as Level).player
	await _open(main)
	player.velocity = Vector2(200.0, -300.0)
	var at: Vector2 = player.global_position
	await wait_frames(WATCH_FRAMES)
	var moved: float = player.global_position.distance_to(at)
	player.velocity = Vector2.ZERO
	await tap(KEY_M)
	var left: float = INF
	while paused:
		left = _big_map_of(main).get_growth()
		await process_frame
	await _wait_until_shut(main)
	return report(moved == 0.0 and left < BIGGEST_STEP * 2.0 and left > 0.0,
			"the man moves %.1f px with the map open; the game goes on with the map at %.2f of the way to the corner"
			% [moved, 1.0 - left])


func _it_grows_from_the_corner_to_the_middle(main: Node) -> bool:
	var cave: ColorRect = minimap_of(main).get_node(^"%Cave") as ColorRect
	var small: float = uniform(minimap_of(main), &"cell_size")
	var corner: Vector2 = _middle_of(cave)
	Input.parse_input_event(_press_of(&"map"))
	var biggest: float = 0.0
	var biggest_way: float = 0.0
	var goes_back: bool = false
	var frames: int = 0
	var growth: float = 0.0
	var middle: Vector2 = corner
	var dimmest: float = 1.0
	while growth < GROWN and frames < MAX_FRAMES:
		await process_frame
		var now: float = _big_map_of(main).get_growth()
		biggest = maxf(biggest, now - growth)
		goes_back = goes_back or now < growth
		growth = now
		biggest_way = maxf(biggest_way, _middle_of(cave).distance_to(middle))
		middle = _middle_of(cave)
		dimmest = minf(dimmest, uniform(minimap_of(main), &"opacity"))
		frames += 1
	await wait_frames(2)
	var big: float = uniform(minimap_of(main), &"cell_size")
	var off: float = _middle_of(cave).distance_to(Vector2(SCREEN) / 2.0)
	var whole: float = corner.distance_to(Vector2(SCREEN) / 2.0)
	await _close(main)
	return report(biggest < BIGGEST_STEP and not goes_back and frames > 10 and big > small and off < 1.0
			and biggest_way < whole * BIGGEST_STEP and dimmest >= 1.0,
			("from the corner to the middle in %d frames, by %.3f of the way at most in one (%.0f of %.0f px), never back %s, "
			+ "never dimmer than %.2f; a cell goes from %.1f to %.1f px, %.1f px from the middle")
			% [frames, biggest, biggest_way, whole, not goes_back, dimmest, small, big, off])


func _it_turns_back_midway(main: Node) -> bool:
	var map: BigMap = _big_map_of(main)
	var turns: PackedFloat64Array = []
	var biggest: float = 0.0
	var last: float = 0.0
	Input.parse_input_event(_press_of(&"map"))
	for turn: int in 3:
		var rising: bool = turn % 2 == 0
		var frames: int = 0
		while (map.get_growth() < MIDWAY if rising else map.get_growth() > MIDWAY / 2.0) and frames < MAX_FRAMES:
			await process_frame
			biggest = maxf(biggest, absf(map.get_growth() - last))
			last = map.get_growth()
			frames += 1
		turns.append(last)
		Input.parse_input_event(_press_of(&"map"))
	var highest: float = last
	while map.visible:
		await process_frame
		biggest = maxf(biggest, absf(map.get_growth() - last))
		last = map.get_growth()
		highest = maxf(highest, last)
	await process_frame
	return report(biggest < BIGGEST_STEP and highest < GROWN and not paused and not map.is_open(),
			"pressed again at %s it turns from where it is, by %.3f at most in a frame, up to %.2f, and the game goes on %s"
			% [turns, biggest, highest, not paused])


func _opening_it_stirs_the_smoke(main: Node) -> bool:
	var minimap: Minimap = minimap_of(main)
	var usual: Vector2 = Vector2(minimap.smoke_speed, minimap.big_smoke_speed)
	minimap.smoke_speed = 0.0
	minimap.big_smoke_speed = 0.0
	var before: float = uniform(minimap, &"phase")
	await _open(main)
	await wait_frames(SHUT_FRAMES)
	var opened: float = uniform(minimap, &"phase") - before
	await wait_frames(SHUT_FRAMES)
	var resting: float = uniform(minimap, &"phase") - before
	settings.set_reduce_motion(true)
	await _close(main)
	await _open(main)
	var held: float = uniform(minimap, &"phase") - before
	await _close(main)
	settings.set_reduce_motion(false)
	minimap.smoke_speed = usual.x
	minimap.big_smoke_speed = usual.y
	return report(absf(opened - minimap.opening_swirl) < STIRRED_CLOSE and resting == opened and held == opened,
			("opening stirs the smoke by %.2f curls (expected %.2f), it rests at %.2f, and with Reduce motion another look"
			+ " leaves it at %.2f") % [opened, minimap.opening_swirl, resting, held])


func _the_air_and_the_fires_go_on_lower_under_it(main: Node) -> bool:
	var level: Level = level_in(main) as Level
	var map: BigMap = _big_map_of(main)
	var near: SoundEmitter = FIRE_SOUND.instantiate() as SoundEmitter
	var far: SoundEmitter = FIRE_SOUND.instantiate() as SoundEmitter
	level.add_child(near)
	level.add_child(far)
	near.global_position = level.player.global_position
	far.global_position = level.player.global_position + Vector2.RIGHT * far.hearing_distance * 2.0
	await wait_until(near.is_hearing)
	var beds: Array[Node] = level.find_children("*", "AmbienceBed", true, false)
	var go_on: Array[Node] = beds + ([near, near.loop_player] as Array[Node])
	var stop: Array[Node] = level.find_children("*", "AmbienceLayer", true, false)
	stop.append_array([near.one_shot_player, near.get_node(^"%RisingEmbers"), far, far.loop_player])
	var modes: Array = (go_on + stop).map(_mode_of)
	var volume: float = settings.get_volume(BigMap.HUSHED_BUS)
	settings.set_volume(BigMap.HUSHED_BUS, HALF_VOLUME)
	var usual: float = _ambience_db()
	var last: float = usual
	var biggest: float = 0.0
	Input.parse_input_event(_press_of(&"map"))
	while map.get_growth() < GROWN or not paused:
		await process_frame
		biggest = maxf(biggest, absf(_ambience_db() - last))
		last = _ambience_db()
	var lowered: float = _ambience_db() - usual
	var heard: bool = go_on.all(_can_process) and near.loop_player.playing
	var still: bool = not stop.any(_can_process)
	var goes_round: bool = await _goes_round(near)
	var kept: bool = settings.get_volume(BigMap.HUSHED_BUS) == HALF_VOLUME
	Input.parse_input_event(_press_of(&"map"))
	while map.visible:
		await process_frame
		biggest = maxf(biggest, absf(_ambience_db() - last))
		last = _ambience_db()
	await wait_frames(2)
	var back: bool = _ambience_db() == usual and (go_on + stop).map(_mode_of) == modes
	settings.set_volume(BigMap.HUSHED_BUS, volume)
	await tap(KEY_ESCAPE)
	var silent_in_pause: bool = _pause_is_open(main) and not go_on.any(_can_process)
	await tap(KEY_ESCAPE)
	await wait_until(func() -> bool: return not paused)
	near.queue_free()
	far.queue_free()
	return report(not beds.is_empty() and heard and still and is_equal_approx(lowered, map.ambience_hush)
			and biggest < BIGGEST_DB_STEP and goes_round and kept and back and silent_in_pause,
			("%d beds and the fire he hears go on %s, by %.1f dB (%.2f dB at most in a frame), while the thunder, the crackles,"
			+ " the embers and a far fire stop %s; the fire's loop goes round %s, the chosen volume stays %s; closed, all is as"
			+ " it was %s; in the pause menu they stop too %s")
			% [beds.size(), heard, lowered, biggest, still, goes_round, kept, back, silent_in_pause])


func _the_small_map_comes_back_as_it_was(main: Node) -> bool:
	var minimap: Minimap = minimap_of(main)
	await wait_until(func() -> bool: return not map_of(main).get_painted().is_moving())
	await wait_frames(2)
	var before: Array = _look_of(minimap)
	await _open(main)
	var big: Array = _look_of(minimap)
	await _close(main)
	await wait_frames(2)
	var after: Array = _look_of(minimap)
	var changed: int = 0
	var off: PackedStringArray = []
	for index: int in before.size():
		changed += int(before[index] != big[index])
		if before[index] != after[index]:
			off.append("%d: %s, was %s" % [index, after[index], before[index]])
	return report(changed > LOOK.size() / 2.0 and off.is_empty(),
			"of %d values the big map changes %d, and all come back once it closes; off: %s" % [before.size(), changed, off])


func _reduce_motion_never_shows_it_travelling(main: Node) -> bool:
	settings.set_reduce_motion(true)
	var midway: int = 0
	var seen_at_the_change: float = 0.0
	var biggest: float = 0.0
	var frames: PackedInt32Array = []
	for _way: int in 2:
		var growth: float = _big_map_of(main).get_growth()
		var opacity: float = uniform(minimap_of(main), &"opacity")
		Input.parse_input_event(_press_of(&"map"))
		var passed: int = 0
		while passed < WATCH_FRAMES:
			await process_frame
			var now: float = _big_map_of(main).get_growth()
			var opacity_now: float = uniform(minimap_of(main), &"opacity")
			midway += int(now > 0.0 and now < GROWN)
			if now != growth:
				seen_at_the_change = maxf(seen_at_the_change, maxf(opacity, opacity_now))
				frames.append(passed)
			biggest = maxf(biggest, absf(opacity_now - opacity))
			growth = now
			opacity = opacity_now
			passed += 1
	settings.set_reduce_motion(false)
	return report(midway == 0 and frames.size() == 2 and seen_at_the_change < BIGGEST_STILL_STEP
			and biggest < BIGGEST_STILL_STEP and not _big_map_of(main).visible and not paused,
			("with Reduce motion it is never between the corner and the middle (%d frames); it changes at frames %s, "
			+ "seen at %.2f, and fades by %.2f at most in one") % [midway, frames, seen_at_the_change, biggest])


func _a_held_direction_waits_for_a_new_press(main: Node) -> bool:
	await press_action(&"move_right", true)
	await _open(main)
	await _wait_frames_drawn(PAN_FRAMES)
	var held: Vector2 = _big_map_of(main).get_pan()
	await press_action(&"move_right", false)
	await press_action(&"move_right", true)
	var biggest: float = 0.0
	var last: Vector2 = held
	for _frame: int in PAN_FRAMES:
		await process_frame
		biggest = maxf(biggest, (_big_map_of(main).get_pan() - last).length())
		last = _big_map_of(main).get_pan()
	await press_action(&"move_right", false)
	var cells: float = _big_map_of(main).pan_speed / Engine.physics_ticks_per_second / float(uniform(minimap_of(main), &"cell_size"))
	await _close(main)
	return report(held == Vector2.ZERO and last.x > 1.0 and last.y == 0.0 and biggest <= cells * 1.01
			and _big_map_of(main).get_pan() == Vector2.ZERO,
			("a direction held from before moves it %s; pressed again, %.1f cells right, by %.2f at most in a frame "
			+ "(the speed gives %.2f); closed, it is back on the man") % [held, last.x, biggest, cells])


func _looking_around_stops_at_what_he_knows(main: Node) -> bool:
	var known: Rect2 = map_of(main).get_painted().get_known()
	var man: Vector2 = map_of(main).man_place()
	var sides: Dictionary[StringName, float] = {
		&"move_left": known.position.x, &"move_right": known.end.x,
		&"move_up": known.position.y, &"move_down": known.end.y,
	}
	var off: float = 0.0
	await _open(main)
	for action: StringName in sides:
		await press_action(action, true)
		await _wait_frames_drawn(FAR_FRAMES)
		await press_action(action, false)
		await _wait_frames_drawn(PAN_SETTLE_FRAMES)
		var centre: Vector2 = man + _big_map_of(main).get_pan()
		var along: float = centre.x if action in [&"move_left", &"move_right"] else centre.y
		off = maxf(off, absf(along - sides[action]))
	var shown: Vector2 = uniform(minimap_of(main), &"place")
	var centre_off: float = shown.distance_to(man + _big_map_of(main).get_pan())
	await _close(main)
	return report(known.has_area() and off < 0.1 and centre_off < 0.1,
			"held each way it stops at the edges of the %s cells he knows, %.2f cells off at most" % [known.size, off])


func _the_legend_names_only_what_he_has_seen(main: Node) -> bool:
	await _open(main)
	var before: PackedStringArray = _big_map_of(main).get_legend().get_names()
	await _close(main)
	var statue: GateUnlocker = level_in(main).find_children("*", "GateUnlocker", true, false)[0] as GateUnlocker
	var faint: float = await _show_faintly(main, statue.global_position + HALF_A_TILE)
	await _open(main)
	var still: PackedStringArray = _big_map_of(main).get_legend().get_names()
	await _close(main)
	await show_to_him(map_of(main), statue.global_position + HALF_A_TILE)
	await wait_frames(2)
	await _open(main)
	var after: PackedStringArray = _big_map_of(main).get_legend().get_names()
	await _close(main)
	var once: bool = true
	for title: String in after:
		once = once and after.count(title) == 1
	return report(faint > 0.0 and faint < MIDWAY and before == still and not before.has("Gate statue")
			and after.has("Gate statue") and once and after.size() == before.size() + 1,
			"the legend is %s, still %s with a statue drawn at %.2f, and %s once he has seen it, each name once %s"
			% [before, still, faint, after, once])


func _losing_the_focus_pauses_once_it_closes(main: Node) -> bool:
	await _open(main)
	root.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	await wait_frames(2)
	var still_open: bool = _big_map_of(main).is_open() and not _pause_is_open(main)
	await tap(KEY_M)
	await _wait_until_shut(main)
	await wait_frames(2)
	var asks: bool = paused and _pause_is_open(main)
	root.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	await tap(KEY_ESCAPE)
	await wait_until(func() -> bool: return not paused)
	return report(still_open and asks and not paused,
			"with the focus lost the map stays %s; closed, the game is paused with its menu %s, and Esc resumes it %s"
			% [still_open, asks, not paused])


func _the_focus_back_in_time_does_not_pause(main: Node) -> bool:
	await _open(main)
	root.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	await wait_frames(2)
	root.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	var still_open: bool = _big_map_of(main).is_open()
	await _close(main)
	await wait_frames(2)
	return report(still_open and not paused and not _pause_is_open(main),
			"with the focus lost and back the map stays %s, and closed it leaves the game running %s"
			% [still_open, not paused])


func _esc_pauses_as_the_map_lands(main: Node) -> bool:
	await _open(main)
	await tap(KEY_M)
	await wait_until(func() -> bool: return not _big_map_of(main).holds_the_game() and not paused)
	var landing: bool = _big_map_of(main).visible
	await tap(KEY_ESCAPE)
	var asks: bool = paused and _pause_is_open(main)
	var shut: bool = await _wait_until_shut(main)
	var stays: bool = paused and _pause_is_open(main)
	await tap(KEY_ESCAPE)
	await wait_until(func() -> bool: return not paused)
	return report(landing and asks and shut and stays and not paused,
			"Esc with the map still landing %s opens the pause %s, which stays once it is shut %s"
			% [landing, asks, shut and stays])


func _an_old_custom_profile_keeps_its_keys() -> bool:
	var file: ConfigFile = ConfigFile.new()
	file.set_value("meta", "version", GameSettings.FILE_VERSION)
	file.set_value("controls", "profile", "custom")
	file.set_value("bindings", "jump", PackedStringArray(["key:M"]))
	file.set_value("bindings", "interact", PackedStringArray(["pad:back"]))
	file.save(OLD_FILE_PATH)
	var old: GameSettings = SETTINGS_SCRIPT.new() as GameSettings
	old.path = OLD_FILE_PATH
	root.add_child(old)
	await process_frame
	var map: PackedStringArray = old.get_bindings(&"map")
	var kept: bool = old.get_bindings(&"jump").has("key:M") and old.get_bindings(&"interact").has("pad:back")
	var press: InputEventKey = InputEventKey.new()
	press.physical_keycode = KEY_M
	var only_jumps: bool = press.is_action(&"jump") and not press.is_action(&"map")
	old.set_custom_binding(&"jump", "key:Space")
	var freed: PackedStringArray = old.get_bindings(&"map")
	old.queue_free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(OLD_FILE_PATH))
	return report(kept and only_jumps and map == PackedStringArray(["pad:touchpad"])
			and freed == PackedStringArray(["key:M", "pad:touchpad"]),
			("a file from before the map, with M to jump and Back to interact, keeps both %s, M only jumps %s; the map has %s, "
			+ "and %s once jump leaves M") % [kept, only_jumps, map, freed])


func _it_stays_shut_in_the_pause(main: Node) -> bool:
	await tap(KEY_ESCAPE)
	var in_pause: bool = _pause_is_open(main)
	var shut: bool = await _stays_shut(main)
	await tap(KEY_ESCAPE)
	await wait_until(func() -> bool: return not paused)
	return report(in_pause and shut and not paused, "in the pause menu %s, M leaves the map shut %s" % [in_pause, shut])


func _it_stays_shut_when_the_hud_is_hidden(main: Node) -> bool:
	var minimap: Minimap = minimap_of(main)
	call_group(Minimap.HUD_GROUP, &"set_visible", false)
	var shut: bool = await _stays_shut(main)
	call_group(Minimap.HUD_GROUP, &"set_visible", true)
	await _open(main)
	var opens: bool = _big_map_of(main).is_open()
	await _close(main)
	return report(shut and opens and minimap.visible, "hidden as in a talk it stays shut %s, and after it opens %s" % [shut, opens])


func _it_stays_shut_while_a_scene_holds_the_camera(main: Node) -> bool:
	var level: Level = level_in(main) as Level
	var camera: GameCamera = level.get_node(CAMERA_PATH) as GameCamera
	camera.direct()
	var directed: bool = level.is_camera_directed()
	var shut: bool = await _stays_shut(main)
	camera.release()
	await wait_for_the_camera_back(level)
	return report(directed and shut and not level.is_camera_directed(),
			"while a scene holds the camera %s it stays shut %s" % [directed, shut])


func _it_stays_shut_in_a_phase_change(main: Node) -> bool:
	main.set(&"_changing_phase", true)
	var shut: bool = await _stays_shut(main)
	main.set(&"_changing_phase", false)
	return report(shut, "in a phase change it stays shut %s" % shut)


func _it_stays_shut_once_he_is_dead(main: Node) -> bool:
	var player: Player = (level_in(main) as Level).player
	player.die()
	var dead: bool = player.is_dead()
	Input.parse_input_event(_press_of(&"map"))
	await process_frame
	await process_frame
	var shut: bool = not _big_map_of(main).is_open()
	await wait_until(func() -> bool: return not main.call(&"is_changing") and _is_alive(main))
	await wait_until(func() -> bool: return minimap_of(main).get_opacity() >= 1.0)
	return report(dead and shut, "dead %s, it stays shut %s" % [dead, shut])


func _it_goes_with_the_level(main: Node) -> bool:
	var beds: Array[Node] = level_in(main).find_children("*", "AmbienceBed", true, false)
	var modes: Array = beds.map(_mode_of)
	var usual: float = _ambience_db()
	await _open(main)
	var open: bool = _big_map_of(main).is_open() and _ambience_db() < usual and beds.map(_mode_of) != modes
	map_of(main).let_go()
	await wait_frames(2)
	var minimap: Minimap = minimap_of(main)
	var sounds_as_before: bool = _ambience_db() == usual and beds.map(_mode_of) == modes
	return report(open and not _big_map_of(main).visible and not _big_map_of(main).holds_the_game() and not paused
			and minimap.layer < _big_map_of(main).layer - 1 and minimap.process_mode == Node.PROCESS_MODE_PAUSABLE
			and sounds_as_before,
			"open %s when its level goes, it shuts at once %s, lets the game go on %s and gives the sound back %s"
			% [open, not _big_map_of(main).visible, not paused, sounds_as_before])


func _big_map_of(main: Node) -> BigMap:
	return main.get_node(^"%BigMap") as BigMap


func _open(main: Node) -> void:
	await tap(KEY_M)
	await _wait_until_grown(main)


func _close(main: Node) -> void:
	await tap(KEY_M)
	await _wait_until_shut(main)


func _wait_until_grown(main: Node) -> bool:
	return await wait_until(func() -> bool: return _big_map_of(main).get_growth() >= GROWN)


func _wait_until_shut(main: Node) -> bool:
	var shut: bool = await wait_until(func() -> bool: return not _big_map_of(main).visible)
	await process_frame
	return shut


func _show_faintly(main: Node, point: Vector2) -> float:
	var map: LevelMap = map_of(main)
	var discovery: MapDiscovery = map.get_discovery()
	var place: Vector2 = map.place_of(point)
	for away: int in range(FAINT_CELLS, 0, -1):
		for side: int in [-1, 1]:
			var cell: Vector2i = Vector2i(place.floor()) + Vector2i(away * side, 0)
			if (not Rect2i(Vector2i.ZERO, discovery.size).has_point(cell)
					or not discovery.is_open_at(cell.y * discovery.size.x + cell.x)):
				continue
			map.get_painted().reveal(discovery.walk_to(cell + discovery.origin))
			await wait_until(func() -> bool: return not map.get_painted().is_moving())
			if map.shown_at(place) > 0.0:
				await wait_frames(2)
				return map.shown_at(place)
	return 0.0


func _wait_frames_drawn(frames: int) -> void:
	for _frame: int in frames:
		await process_frame


func _ambience_db() -> float:
	return AudioServer.get_bus_volume_db(AudioServer.get_bus_index(BigMap.HUSHED_BUS))


func _can_process(node: Node) -> bool:
	return node.can_process()


func _mode_of(node: Node) -> int:
	return node.process_mode


func _goes_round(fire: SoundEmitter) -> bool:
	var player: AudioStreamPlayer2D = fire.loop_player
	player.play(fire.loop_end - BEFORE_THE_END)
	var near_the_end: bool = await _wait_in_real_time(
			func() -> bool: return player.get_playback_position() > fire.loop_end - BEFORE_THE_END * 2.0)
	var round_again: bool = await _wait_in_real_time(
			func() -> bool: return player.get_playback_position() < fire.loop_start + BEFORE_THE_END * 2.0)
	return near_the_end and round_again and player.playing


func _wait_in_real_time(condition: Callable) -> bool:
	var until: int = Time.get_ticks_msec() + REAL_WAIT_MSEC
	while not condition.call() and Time.get_ticks_msec() < until:
		await process_frame
	return condition.call()


func _stays_shut(main: Node) -> bool:
	await tap(KEY_M)
	await _wait_frames_drawn(SHUT_FRAMES)
	return not _big_map_of(main).is_open() and not _big_map_of(main).visible


func _is_alive(main: Node) -> bool:
	var level: Level = level_in(main) as Level
	return level != null and not level.player.is_dead()


func _pause_is_open(main: Node) -> bool:
	return (main.get_node(^"%PauseMenu") as CanvasLayer).visible


func _press_of(action: StringName) -> InputEventAction:
	var event: InputEventAction = InputEventAction.new()
	event.action = action
	event.pressed = true
	return event


func _middle_of(cave: ColorRect) -> Vector2:
	var shift: Vector2 = (cave.material as ShaderMaterial).get_shader_parameter(&"shift")
	return cave.get_global_rect().get_center() + shift


func _look_of(minimap: Minimap) -> Array:
	var look: Array = []
	for part: StringName in LOOK:
		look.append(uniform(minimap, part))
	var cave: ColorRect = minimap.get_node(^"%Cave") as ColorRect
	var man: Control = minimap.get_node(^"%Man") as Control
	for value: Variant in [cave.position, cave.size, man.get(&"icon_size"), man.get(&"moved_by"), man.modulate.a,
			(minimap.get_node(^"%Marks") as Node2D).position, (minimap.get_node(^"%Enemies") as Node2D).position,
			minimap.get_view().icon_size, minimap.get_view().growth, minimap.layer, minimap.process_mode]:
		look.append(value)
	return look
