extends "res://tests/support/menu_test.gd"

const SAVE_PATH: String = "user://measure_loading.cfg"
const WINDOW_SIZE: Vector2i = Vector2i(1600, 900)
const SETTLE_FRAMES: int = 30
const LONG_FRAME_MS: float = 33.3
const MS: float = 1000.0
const MOST_SECONDS: float = 30.0
const BLACK_ALPHA: float = 0.999
const SHOTS_ENV: String = "PROBE_SHOTS"
const DOT_TIME_ENV: String = "PROBE_DOT_TIME"

var _rows: Array[Array] = []
var _loading: Label
var _saving: SaveIndicator
var _fade: ColorRect
var _slot: Node
var _shots_dir: String = ""
var _case: String = ""


func _initialize() -> void:
	SaveFile.default_path = SAVE_PATH
	_shots_dir = OS.get_environment(SHOTS_ENV)
	_delete_slots()
	var main: Node = await new_main()
	settings.preview_window_mode(GameSettings.WINDOW_WINDOWED)
	settings.preview_window_size(WINDOW_SIZE)
	_loading = main.get_node(^"%Loading") as Label
	_saving = main.get_node(^"%SaveIndicator") as SaveIndicator
	_fade = main.get_node(^"%Fade") as ColorRect
	_slot = main.get_node(^"%LevelSlot")
	if not OS.get_environment(DOT_TIME_ENV).is_empty():
		(_loading as DotsLabel).dot_time = OS.get_environment(DOT_TIME_ENV).to_float()
	var menu: MainMenu = main.get_node(^"%MainMenu") as MainMenu
	await wait_frames(SETTLE_FRAMES)
	print("%s | window %s | %d Hz" % [RenderingServer.get_video_adapter_name(),
			DisplayServer.window_get_size(), roundi(DisplayServer.screen_get_refresh_rate())])
	await _measure(main, "New Game", func() -> void: menu.level_chosen.emit(0))
	await _measure(main, "to the menu", func() -> void: main.call(&"_on_main_menu_requested"))
	await _measure(main, "Continue", func() -> void: menu.continue_requested.emit())
	await _measure(main, "next level", func() -> void: main.call(&"_finish_level"))
	_delete_slots()
	await remove_main(main)
	(root.get_node(^"GameState") as GameProgress).reset()
	(root.get_node(^"RunStats") as GameRunStats).reset()
	SaveFile.default_path = ""
	finish([])


func _measure(main: Node, title: String, action: Callable) -> void:
	await wait_frames(SETTLE_FRAMES)
	_rows.clear()
	_case = title.to_lower().replace(" ", "_")
	var start: int = Time.get_ticks_usec()
	RenderingServer.frame_post_draw.connect(_log_frame)
	action.call()
	while main.call(&"is_changing") and (Time.get_ticks_usec() - start) / MS / MS < MOST_SECONDS:
		await process_frame
	RenderingServer.frame_post_draw.disconnect(_log_frame)
	_print_case(title, start)


func _log_frame() -> void:
	var shown: bool = _loading.is_visible_in_tree()
	_rows.append([Time.get_ticks_usec(), shown, _loading.text, _fade.color.a,
			_slot.get_child_count(), _saving.is_showing()])
	if not shown or _shots_dir.is_empty():
		return
	var index: int = _rows.size() - 1
	if index == 0 or not _rows[index - 1][1] or _rows[index - 1][2] != _rows[index][2]:
		root.get_texture().get_image().save_png("%s/%s_%03d.png" % [_shots_dir, _case, index])


func _print_case(title: String, start: int) -> void:
	var shown: int = 0
	var texts: PackedStringArray = []
	var first: int = 0
	var last: int = 0
	var black: int = 0
	var both: int = 0
	var longest: float = 0.0
	for index: int in _rows.size():
		var row: Array = _rows[index]
		if row[3] >= BLACK_ALPHA:
			black += 1
		if not row[1]:
			continue
		shown += 1
		if row[5]:
			both += 1
		if first == 0:
			first = row[0]
		var stays_until: int = _rows[index + 1][0] if index + 1 < _rows.size() else row[0]
		last = stays_until
		longest = maxf(longest, (stays_until - row[0]) / MS)
		if texts.is_empty() or not texts[texts.size() - 1].begins_with(row[2] + " "):
			texts.append("%s at %.0f ms" % [row[2], (row[0] - start) / MS])
	print("%s: %d frames drawn, %d black, %d with Loading on, up for %.0f ms; longest frozen %.0f ms; %d with Saving too"
			% [title, _rows.size(), black, shown, (last - first) / MS, longest, both])
	print("  texts: ", ", ".join(texts))
	for index: int in range(1, _rows.size()):
		var ms: float = (_rows[index][0] - _rows[index - 1][0]) / MS
		if ms > LONG_FRAME_MS:
			print("  a frame of %.0f ms ends at %.0f ms, Loading %s, levels in the slot %d to %d"
					% [ms, (_rows[index][0] - start) / MS, "on" if _rows[index - 1][1] else "off",
					_rows[index - 1][4], _rows[index][4]])


func _delete_slots() -> void:
	for slot: int in range(1, SaveSlots.COUNT + 1):
		var file: SaveFile = SaveSlots.file_of(slot)
		for path: String in [file.path, file.get_run_path()]:
			DirAccess.remove_absolute(path)
			DirAccess.remove_absolute(path + SaveFile.COPY_SUFFIX)
