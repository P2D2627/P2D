extends "res://tests/support/menu_test.gd"

const SAVE_PATH: String = "user://test_loading_label.cfg"
const ROOM_PATH: String = "res://scenes/levels/test_room/test_room.tscn"
const SLOW_LEVEL := preload("res://tests/support/slow_level.gd")
const LOADING_PATH: NodePath = ^"%Loading"
const LOADING_PATTERN: String = "^Loading\\.{1,3}$"
const MISSING: String = "main.tscn has no %Loading label"
const FADE_TIME: float = 0.5
const HOLD_TIME: float = 0.4
const FRAME_SLACK: int = 4
const STEPS: PackedStringArray = ["Loading.", "Loading..", "Loading..."]
const PLACE_SLACK: float = 0.5


class DrawnLog extends RefCounted:
	var label: Label
	var fade: ColorRect
	var slot: Node
	var saving: SaveIndicator
	var shown: Array[bool] = []
	var alphas: Array[float] = []
	var levels: Array[int] = []
	var with_saving: int = 0
	var saving_frames: int = 0

	func _init(main: Node, loading: Label) -> void:
		label = loading
		fade = main.get_node(^"%Fade") as ColorRect
		slot = main.get_node(^"%LevelSlot")
		saving = main.get_node(^"%SaveIndicator") as SaveIndicator

	func sample() -> void:
		shown.append(label.is_visible_in_tree())
		alphas.append(fade.color.a)
		levels.append(slot.get_child_count())
		if saving.is_showing():
			saving_frames += 1
			if label.is_visible_in_tree():
				with_saving += 1

	func went_black() -> bool:
		return alphas.any(func(alpha: float) -> bool: return alpha >= 1.0)

	func shown_on_black_before_the_level() -> bool:
		for frame: int in shown.size():
			if shown[frame] and alphas[frame] >= 1.0 and levels[frame] == 0:
				return true
		return false

	func shown_only_on_black() -> bool:
		for frame: int in shown.size():
			if shown[frame] and alphas[frame] < 1.0:
				return false
		return true

	func frames_shown() -> int:
		return shown.count(true)


func _initialize() -> void:
	await process_frame
	root.size = Vector2i(int(ProjectSettings.get_setting("display/window/size/viewport_width")),
			int(ProjectSettings.get_setting("display/window/size/viewport_height")))
	await process_frame
	SaveFile.default_path = SAVE_PATH
	var results: Array[bool] = []
	results.append_array(await _a_level_from_the_menu_shows_loading_on_the_black())
	results.append_array(await _continue_shows_loading_on_the_black_too())
	results.append_array(await _a_new_game_shows_loading_then_saving())
	results.append_array(await _loading_counts_while_the_level_is_built())
	results.append_array(await _going_back_to_the_menu_never_shows_loading())
	results.append_array(await _a_phase_change_never_shows_loading())
	results.append_array(await _the_next_level_never_shows_loading())
	results.append_array(await _switched_off_it_never_shows())
	results.append_array(await _loading_sits_over_the_black_where_saving_does())
	_delete_slots()
	(root.get_node(^"GameState") as GameProgress).reset()
	(root.get_node(^"RunStats") as GameRunStats).reset()
	SaveFile.default_path = ""
	finish(results)


func _a_level_from_the_menu_shows_loading_on_the_black() -> Array[bool]:
	var main: Node = await _new_main_drawn(false)
	var loading: Label = _loading_in(main)
	if loading == null:
		await remove_main(main)
		return [report(false, MISSING)]
	var hidden_in_the_menu: bool = not loading.is_visible_in_tree()
	var drawn: DrawnLog = _log_of(main, loading)
	(main.get_node(^"%MainMenu") as MainMenu).level_chosen.emit(0)
	var ended: bool = await wait_for_the_change(main)
	process_frame.disconnect(drawn.sample)
	var results: Array[bool] = [
		report(hidden_in_the_menu, "Loading is hidden while the menu is up"),
		report(drawn.shown_on_black_before_the_level(),
				"a frame is drawn black with Loading on it before the level is in"),
		report(drawn.shown_only_on_black(), "Loading is never on while the screen is less than black"),
		report(drawn.frames_shown() >= _hold_frames() - FRAME_SLACK,
				"Loading stays through the hold: %d frames (expected %d or more)"
				% [drawn.frames_shown(), _hold_frames() - FRAME_SLACK]),
		report(ended and levels_in(main) == 1 and not loading.is_visible_in_tree(),
				"Loading is gone once the level is in"),
	]
	await remove_main(main)
	return results


func _continue_shows_loading_on_the_black_too() -> Array[bool]:
	_delete_slots()
	_write_slot(1)
	var main: Node = await _new_main_drawn(true)
	var loading: Label = _loading_in(main)
	if loading == null:
		await remove_main(main)
		return [report(false, MISSING)]
	var drawn: DrawnLog = _log_of(main, loading)
	(main.get_node(^"%MainMenu") as MainMenu).continue_requested.emit()
	var ended: bool = await wait_for_the_change(main)
	process_frame.disconnect(drawn.sample)
	var results: Array[bool] = [
		report(drawn.shown_on_black_before_the_level() and drawn.shown_only_on_black(),
				"Continue: a frame is drawn black with Loading on it before the level is in"),
		report(ended and levels_in(main) == 1 and not loading.is_visible_in_tree(),
				"Continue: Loading is gone once the level is in"),
	]
	await remove_main(main)
	return results


func _a_new_game_shows_loading_then_saving() -> Array[bool]:
	_delete_slots()
	var main: Node = await _new_main_drawn(true)
	var loading: Label = _loading_in(main)
	if loading == null:
		await remove_main(main)
		return [report(false, MISSING)]
	var drawn: DrawnLog = _log_of(main, loading)
	(main.get_node(^"%MainMenu") as MainMenu).level_chosen.emit(0)
	var ended: bool = await wait_for_the_change(main)
	process_frame.disconnect(drawn.sample)
	var saved: bool = SaveSlots.summary_of(1).state != SaveSlots.State.EMPTY
	var results: Array[bool] = [
		report(ended and levels_in(main) == 1 and saved,
				"New Game: the level goes in and the game is saved in slot 1 (in %s, saved %s)"
				% [ended and levels_in(main) == 1, saved]),
		report(drawn.shown_on_black_before_the_level() and drawn.shown_only_on_black(),
				"New Game: a frame is drawn black with Loading on it before the level is in"),
		report(drawn.saving_frames > 0, "New Game: Saving shows once Loading goes (%d frames)"
				% drawn.saving_frames),
		report(drawn.with_saving == 0, "New Game: Loading and Saving are never up together (%d frames)"
				% drawn.with_saving),
	]
	await remove_main(main)
	return results


func _loading_counts_while_the_level_is_built() -> Array[bool]:
	var main: Node = await _new_main_drawn(false, false, _slow_scene())
	var loading: Label = _loading_in(main)
	if loading == null:
		await remove_main(main)
		return [report(false, MISSING)]
	var steps: PackedStringArray = []
	var log_step: Callable = func() -> void:
		if loading.is_visible_in_tree() and (steps.is_empty() or steps[steps.size() - 1] != loading.text):
			steps.append(loading.text)
	RenderingServer.frame_post_draw.connect(log_step)
	process_frame.connect(log_step)
	var listeners: int = node_added.get_connections().size()
	var building: Array[int] = [0]
	var count_builds: Callable = func() -> void: building[0] += 1
	(main.get_node(^"%MainMenu") as MainMenu).level_chosen.emit(0)
	await wait_until(func() -> bool: return loading.visible, _hold_frames() * 4)
	RenderingServer.frame_post_draw.connect(count_builds)
	var ended: bool = await wait_for_the_change(main)
	RenderingServer.frame_post_draw.disconnect(count_builds)
	RenderingServer.frame_post_draw.disconnect(log_step)
	process_frame.disconnect(log_step)
	var in_order: bool = steps.size() >= STEPS.size()
	for index: int in steps.size():
		in_order = in_order and steps[index] == STEPS[index % STEPS.size()]
	var left: int = node_added.get_connections().size() - listeners
	var results: Array[bool] = [
		report(ended and levels_in(main) == 1, "a level slow to build goes in (%s)" % ended),
		report(building[0] >= 2, "frames are drawn while it is built: %d (expected 2 or more)" % building[0]),
		report(in_order, "Loading counts its dots in order meanwhile: %s" % ", ".join(steps)),
		report(not loading.is_visible_in_tree() and left == 0,
				"and nothing is drawn out of turn after it (%d listeners left)" % left),
	]
	await remove_main(main)
	return results


func _going_back_to_the_menu_never_shows_loading() -> Array[bool]:
	var main: Node = await _new_main_drawn(false)
	var loading: Label = _loading_in(main)
	if loading == null:
		await remove_main(main)
		return [report(false, MISSING)]
	var menu: MainMenu = main.get_node(^"%MainMenu") as MainMenu
	menu.level_chosen.emit(0)
	var went_in: bool = await wait_for_the_change(main) and levels_in(main) == 1
	var drawn: DrawnLog = _log_of(main, loading)
	main.call(&"_on_main_menu_requested")
	var came_back: bool = await wait_for_the_change(main) and levels_in(main) == 0 and menu.visible
	process_frame.disconnect(drawn.sample)
	var results: Array[bool] = [
		report(went_in and came_back, "the level goes in and the menu comes back (in %s, back %s)"
				% [went_in, came_back]),
		report(drawn.frames_shown() == 0, "back to the menu, Loading never shows (%d frames)"
				% drawn.frames_shown()),
	]
	await remove_main(main)
	return results


func _a_phase_change_never_shows_loading() -> Array[bool]:
	var main: Node = await _new_main_drawn(false)
	var loading: Label = _loading_in(main)
	if loading == null:
		await remove_main(main)
		return [report(false, MISSING)]
	(main.get_node(^"%MainMenu") as MainMenu).level_chosen.emit(0)
	var went_in: bool = await wait_for_the_change(main) and levels_in(main) == 1
	var before: int = level_in(main).get_instance_id() if went_in else 0
	var drawn: DrawnLog = _log_of(main, loading)
	main.call(&"_change_phase", ROOM_PATH, &"")
	var changed: bool = (await wait_for_the_change(main) and levels_in(main) == 1
			and level_in(main).get_instance_id() != before)
	process_frame.disconnect(drawn.sample)
	var results: Array[bool] = [
		report(went_in and changed and drawn.went_black(),
				"the level goes in, then a phase change goes black to the next phase (in %s, changed %s)"
				% [went_in, changed]),
		report(drawn.frames_shown() == 0, "a phase change never shows Loading (%d frames)"
				% drawn.frames_shown()),
	]
	await remove_main(main)
	return results


func _the_next_level_never_shows_loading() -> Array[bool]:
	_delete_slots()
	var main: Node = await _new_main_drawn(true, true)
	var loading: Label = _loading_in(main)
	if loading == null:
		await remove_main(main)
		return [report(false, MISSING)]
	(main.get_node(^"%MainMenu") as MainMenu).level_chosen.emit(0)
	var went_in: bool = await wait_for_the_change(main) and levels_in(main) == 1
	var before: int = level_in(main).get_instance_id() if went_in else 0
	var drawn: DrawnLog = _log_of(main, loading)
	main.call(&"_finish_level")
	var next_in: bool = (await wait_for_the_change(main) and levels_in(main) == 1
			and level_in(main).get_instance_id() != before)
	process_frame.disconnect(drawn.sample)
	var results: Array[bool] = [
		report(went_in and next_in and drawn.went_black(),
				"a new game goes in, then its level's end goes black to the next level (in %s, next %s)"
				% [went_in, next_in]),
		report(drawn.frames_shown() == 0, "the way to the next level never shows Loading (%d frames)"
				% drawn.frames_shown()),
	]
	await remove_main(main)
	return results


func _switched_off_it_never_shows() -> Array[bool]:
	var main: Node = await _new_main_drawn(false)
	var loading: Label = _loading_in(main)
	if loading == null:
		await remove_main(main)
		return [report(false, MISSING)]
	main.set(&"show_loading", false)
	var drawn: DrawnLog = _log_of(main, loading)
	(main.get_node(^"%MainMenu") as MainMenu).level_chosen.emit(0)
	var ended: bool = await wait_for_the_change(main)
	process_frame.disconnect(drawn.sample)
	var results: Array[bool] = [
		report(ended and levels_in(main) == 1 and drawn.frames_shown() == 0,
				"with Show Loading off, the level goes in and Loading never shows (%d frames)"
				% drawn.frames_shown()),
	]
	await remove_main(main)
	return results


func _loading_sits_over_the_black_where_saving_does() -> Array[bool]:
	var main: Node = await _new_main_drawn(false)
	var loading: Label = _loading_in(main)
	if loading == null:
		await remove_main(main)
		return [report(false, MISSING)]
	var fade: ColorRect = main.get_node(^"%Fade") as ColorRect
	var saving: Label = main.get_node(^"%SaveIndicator").get_node(^"%Label") as Label
	loading.show()
	await process_frame
	var rect: Rect2 = loading.get_global_rect()
	var screen: Rect2 = Rect2(Vector2.ZERO, root.get_visible_rect().size)
	var off: Array[String] = off_size([loading] as Array[Control], theme_font_size())
	var results: Array[bool] = [
		report(loading.get_parent() == fade.get_parent() and loading.get_index() > fade.get_index(),
				"Loading is drawn after the black, in its layer"),
		report(RegEx.create_from_string(LOADING_PATTERN).search(loading.text) != null,
				"it reads '%s' (expected Loading and 1 to 3 dots)" % loading.text),
		report(loading.mouse_filter == Control.MOUSE_FILTER_IGNORE, "it lets the mouse through"),
		report(off.is_empty(), "its text is the theme's size (off: %s)" % ", ".join(off)),
		report(rect.has_area() and screen.encloses(rect), "it is inside the screen: %s in %s" % [rect, screen]),
		report(rect.position.distance_to(saving.get_global_rect().position) <= PLACE_SLACK
				and absf(rect.end.y - saving.get_global_rect().end.y) <= PLACE_SLACK
				and loading.vertical_alignment == saving.vertical_alignment,
				"its word is where Saving's is: %s and %s" % [rect, saving.get_global_rect()]),
	]
	await remove_main(main)
	return results


func _slow_scene() -> PackedScene:
	var level: Node2D = SLOW_LEVEL.new()
	var scene: PackedScene = PackedScene.new()
	scene.pack(level)
	level.free()
	return scene


func _new_main_drawn(starts_game: bool, next_level: bool = false, scene: PackedScene = null) -> Node:
	var entry: LevelEntry = LevelEntry.new()
	entry.title = "Test room"
	entry.scene = scene if scene != null else load(ROOM_PATH) as PackedScene
	entry.starts_game = starts_game
	var entries: Array[LevelEntry] = [entry]
	if next_level:
		var next: LevelEntry = LevelEntry.new()
		next.title = "Test room again"
		next.scene = entry.scene
		next.continues_run = true
		entries.append(next)
	var main: Node = (await main_scene()).instantiate()
	main.set(&"levels", entries)
	main.set(&"warm_shaders", false)
	main.set(&"drawn_frame", process_frame)
	main.set(&"menu_fade_time", FADE_TIME)
	main.set(&"menu_hold_time", HOLD_TIME)
	main.set(&"level_fade_time", FADE_TIME)
	main.set(&"level_hold_time", HOLD_TIME)
	root.add_child(main)
	await process_frame
	_count_quit_instead(main)
	return main


func _loading_in(main: Node) -> Label:
	return main.get_node_or_null(LOADING_PATH) as Label


func _log_of(main: Node, loading: Label) -> DrawnLog:
	var drawn: DrawnLog = DrawnLog.new(main, loading)
	process_frame.connect(drawn.sample)
	return drawn


func _hold_frames() -> int:
	return ceili(HOLD_TIME * Engine.physics_ticks_per_second)


func _delete_slots() -> void:
	for slot: int in range(1, SaveSlots.COUNT + 1):
		var file: SaveFile = SaveSlots.file_of(slot)
		for path: String in [file.path, file.get_run_path()]:
			DirAccess.remove_absolute(path)
			DirAccess.remove_absolute(path + SaveFile.COPY_SUFFIX)


func _write_slot(slot: int) -> void:
	var progress: GameProgress = root.get_node(^"GameState") as GameProgress
	progress.reset()
	SaveSlots.file_of(slot).write(ROOM_PATH, progress.to_save(), 1)
