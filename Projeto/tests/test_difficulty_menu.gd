extends "res://tests/support/menu_test.gd"

const SAVE_PATH: String = "user://test_difficulty_menu.cfg"
const TEST_ROOM_PATH: String = "res://scenes/levels/test_room/test_room.tscn"
const PHASE_2_PATH: String = "res://scenes/levels/lust/LustLevel_Phase2.tscn"
const LEVEL_TITLE: String = "Level 1: Lust"


func _initialize() -> void:
	await process_frame
	SaveFile.default_path = SAVE_PATH
	var results: Array[bool] = []
	results.append(await _new_game_asks_the_difficulty_with_normal_selected())
	results.append(await _esc_and_back_go_back_to_new_game())
	results.append(await _the_difficulty_picked_is_the_new_game_s())
	results.append(await _with_a_save_the_slots_come_after_and_esc_goes_back_through_them())
	results.append(await _only_a_level_that_starts_the_game_asks())
	results.append(_the_slot_text_says_the_difficulty_and_the_fall())
	results.append(await _the_longest_lines_fit_their_buttons())
	results.append(await _a_fallen_slot_can_t_be_continued_or_loaded())
	_delete_slots()
	_progress().reset()
	(root.get_node(^"RunStats") as GameRunStats).reset()
	SaveFile.default_path = ""
	finish(results)


func _progress() -> GameProgress:
	return root.get_node(^"GameState") as GameProgress


func _delete_slots() -> void:
	for slot: int in range(1, SaveSlots.COUNT + 1):
		var file: SaveFile = SaveSlots.file_of(slot)
		for path: String in [file.path, file.get_run_path()]:
			DirAccess.remove_absolute(path)
			DirAccess.remove_absolute(path + SaveFile.COPY_SUFFIX)


func _write_slot(slot: int, mode: GameProgress.Difficulty, seconds: float) -> SaveFile:
	_progress().reset()
	_progress().difficulty = mode
	var file: SaveFile = SaveSlots.file_of(slot)
	file.clock = func() -> float: return seconds
	file.write(PHASE_2_PATH, _progress().to_save(), 2)
	_progress().reset()
	return file


func _room(title: String, starts_game: bool) -> LevelEntry:
	var entry: LevelEntry = LevelEntry.new()
	entry.title = title
	entry.scene = load(TEST_ROOM_PATH) as PackedScene
	entry.starts_game = starts_game
	return entry


func _main_with_a_new_game() -> Node:
	var levels: Array[LevelEntry] = [_room(LEVEL_TITLE, true)]
	return await new_main(levels)


func _difficulty_button(main: Node, mode: GameProgress.Difficulty) -> Button:
	var buttons: Node = main_menu_node(main, ^"%DifficultyButtons")
	return buttons.get_child(mode) as Button if buttons != null else null


func _shows(main: Node, path: NodePath) -> bool:
	var control: Control = main_menu_node(main, path) as Control
	return control != null and control.is_visible_in_tree()


func _new_game_asks_the_difficulty_with_normal_selected() -> bool:
	_delete_slots()
	var main: Node = await _main_with_a_new_game()
	await press_on(main_menu_node(main, ^"%PlayButton"), ^".", KEY_ENTER)
	var asked: bool = _shows(main, ^"%DifficultyPanel") and not _shows(main, ^"%MainPanel")
	var normal: bool = has_focus(_difficulty_button(main, GameProgress.Difficulty.NORMAL))
	var texts: PackedStringArray = []
	for mode: GameProgress.Difficulty in [GameProgress.Difficulty.EASY,
			GameProgress.Difficulty.NORMAL, GameProgress.Difficulty.HARDCORE]:
		var button: Button = _difficulty_button(main, mode)
		texts.append(button.text.get_slice("\n", 0) if button != null else "")
	var named: bool = texts == PackedStringArray(["Easy", "Normal", "Hardcore"])
	var described: bool = _difficulty_button(main, GameProgress.Difficulty.HARDCORE).text.split(
			"\n").size() == 2
	var no_level: bool = levels_in(main) == 0
	await remove_main(main)
	return report(asked and normal and named and described and no_level,
			("Difficulty: asked after New Game %s, Normal selected %s, Easy, Normal and Hardcore "
			+ "%s %s, each with a line on what it changes %s, no level yet %s")
			% [asked, normal, named, texts, described, no_level])


func _esc_and_back_go_back_to_new_game() -> bool:
	_delete_slots()
	var main: Node = await _main_with_a_new_game()
	var play: Button = main_menu_node(main, ^"%PlayButton") as Button
	await press_on(play, ^".", KEY_ENTER)
	await tap(KEY_ESCAPE)
	var esc_back: bool = (not _shows(main, ^"%DifficultyPanel") and _shows(main, ^"%MainPanel")
			and has_focus(play))
	await tap(KEY_ENTER)
	var again: bool = _shows(main, ^"%DifficultyPanel")
	await press_on(main_menu_node(main, ^"%DifficultyPanel/BackButton"), ^".", KEY_ENTER)
	var back_back: bool = (not _shows(main, ^"%DifficultyPanel") and _shows(main, ^"%MainPanel")
			and has_focus(play))
	var no_level: bool = levels_in(main) == 0
	await remove_main(main)
	return report(esc_back and again and back_back and no_level,
			("Difficulty, going back: Esc to New Game %s, asked again %s, Back to New Game %s, no "
			+ "level %s") % [esc_back, again, back_back, no_level])


func _the_difficulty_picked_is_the_new_game_s() -> bool:
	_delete_slots()
	var main: Node = await _main_with_a_new_game()
	await press_on(main_menu_node(main, ^"%PlayButton"), ^".", KEY_ENTER)
	await tap(KEY_DOWN)
	var on_hardcore: bool = has_focus(_difficulty_button(main, GameProgress.Difficulty.HARDCORE))
	await tap(KEY_ENTER)
	var started: bool = await wait_for_the_change(main) and levels_in(main) == 1
	var in_it: bool = _progress().difficulty == GameProgress.Difficulty.HARDCORE
	var saved: Dictionary = SaveSlots.file_of(1).read()
	var on_disk: bool = (not saved.is_empty()
			and (saved["state"] as Dictionary).get("difficulty") == "hardcore")
	main.call(&"_on_main_menu_requested")
	var in_the_menu: bool = await wait_for_the_change(main) and levels_in(main) == 0
	(main.get_node(^"%MainMenu") as MainMenu).new_game_confirmed.emit(0, 2)
	await wait_for_the_change(main)
	var plain: bool = _progress().difficulty == GameProgress.Difficulty.NORMAL
	await remove_main(main)
	_delete_slots()
	return report(on_hardcore and started and in_it and on_disk and in_the_menu and plain,
			("Difficulty picked: Down to Hardcore %s, the game starts %s in Hardcore %s, saved so "
			+ "%s; back in the menu %s, a new game there with none picked is Normal %s")
			% [on_hardcore, started, in_it, on_disk, in_the_menu, plain])


func _with_a_save_the_slots_come_after_and_esc_goes_back_through_them() -> bool:
	_delete_slots()
	_write_slot(1, GameProgress.Difficulty.NORMAL, 100.0)
	var main: Node = await _main_with_a_new_game()
	var play: Button = main_menu_node(main, ^"%PlayButton") as Button
	await press_on(play, ^".", KEY_ENTER)
	await tap(KEY_UP)
	var easy: Button = _difficulty_button(main, GameProgress.Difficulty.EASY)
	var on_easy: bool = has_focus(easy)
	await tap(KEY_ENTER)
	var slots: bool = (_shows(main, ^"%SlotPanel") and not _shows(main, ^"%DifficultyPanel")
			and (main_menu_node(main, ^"%SlotHeading") as Label).text == MainMenu.NEW_GAME_HEADING)
	await tap(KEY_ESCAPE)
	var back_on_easy: bool = (_shows(main, ^"%DifficultyPanel") and not _shows(main, ^"%SlotPanel")
			and has_focus(easy))
	await tap(KEY_ESCAPE)
	var back_on_play: bool = _shows(main, ^"%MainPanel") and has_focus(play)
	var no_level: bool = levels_in(main) == 0
	await remove_main(main)
	_delete_slots()
	return report(on_easy and slots and back_on_easy and back_on_play and no_level,
			("Difficulty with a save: Up to Easy %s, then the New Game slots %s, Esc back to Easy "
			+ "%s, Esc back to New Game %s, no level %s")
			% [on_easy, slots, back_on_easy, back_on_play, no_level])


func _only_a_level_that_starts_the_game_asks() -> bool:
	_delete_slots()
	var levels: Array[LevelEntry] = [_room("A room", false), _room(LEVEL_TITLE, true)]
	var main: Node = await new_main(levels)
	await press_on(main_menu_node(main, ^"%PlayButton"), ^".", KEY_ENTER)
	var level_buttons: Node = main_menu_node(main, ^"%LevelButtons")
	var game_button: Button = level_buttons.get_child(1) as Button
	await press_on(game_button, ^".", KEY_ENTER)
	var asked: bool = _shows(main, ^"%DifficultyPanel") and not _shows(main, ^"%LevelPanel")
	await tap(KEY_ESCAPE)
	var back_to_it: bool = (_shows(main, ^"%LevelPanel") and not _shows(main, ^"%DifficultyPanel")
			and has_focus(game_button))
	await press_on(level_buttons.get_child(0), ^".", KEY_ENTER)
	var straight_in: bool = not _shows(main, ^"%DifficultyPanel")
	var started: bool = await wait_for_the_change(main) and levels_in(main) == 1
	await remove_main(main)
	return report(asked and back_to_it and straight_in and started,
			("Difficulty, by level: the game's level asks %s, Esc back to it %s; a level outside "
			+ "the game goes straight in %s and starts %s")
			% [asked, back_to_it, straight_in, started])


func _summary(slot: int, state: SaveSlots.State, mode: GameProgress.Difficulty) -> SaveSlots.Summary:
	var summary: SaveSlots.Summary = SaveSlots.Summary.new()
	summary.slot = slot
	summary.state = state
	summary.difficulty = mode
	summary.phase = 2
	summary.seconds = 600.0
	summary.deaths = 1
	return summary


func _the_slot_text_says_the_difficulty_and_the_fall() -> bool:
	var normal: String = MainMenu.slot_text(
			_summary(1, SaveSlots.State.READY, GameProgress.Difficulty.NORMAL), LEVEL_TITLE)
	var easy: String = MainMenu.slot_text(
			_summary(2, SaveSlots.State.READY, GameProgress.Difficulty.EASY), LEVEL_TITLE)
	var fallen: String = MainMenu.slot_text(
			_summary(3, SaveSlots.State.FALLEN, GameProgress.Difficulty.HARDCORE), LEVEL_TITLE)
	var as_before: bool = normal.get_slice("\n", 0) == "Slot 1 · Level 1: Lust · Phase 2"
	var says_easy: bool = easy.get_slice("\n", 0) == "Slot 2 · Level 1: Lust · Easy · Phase 2"
	var says_fallen: bool = (fallen.get_slice("\n", 0) == "Slot 3 · Level 1: Lust · Hardcore · Fallen"
			and fallen.get_slice("\n", 1).begins_with("10m · 1 death"))
	return report(as_before and says_easy and says_fallen,
			"Slot text: Normal as before %s, Easy named %s, Hardcore fallen named with its numbers %s %s"
			% [as_before, says_easy, says_fallen, [normal, easy, fallen]])


func _widest_line(button: Button, text: String) -> float:
	var font: Font = button.get_theme_font(&"font")
	var size: int = button.get_theme_font_size(&"font_size")
	var box: StyleBox = button.get_theme_stylebox(&"normal")
	var widest: float = 0.0
	for line: String in text.split("\n"):
		widest = maxf(widest, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x)
	return widest + box.get_margin(SIDE_LEFT) + box.get_margin(SIDE_RIGHT)


func _the_longest_lines_fit_their_buttons() -> bool:
	var main: Node = await _main_with_a_new_game()
	var room: float = (main_menu_node(main, ^"Center/SlotPanel") as Control).custom_minimum_size.x
	var slot_button: Button = main_menu_node(main, ^"%SlotButtons").get_child(0) as Button
	var longest: SaveSlots.Summary = _summary(3, SaveSlots.State.READY, GameProgress.Difficulty.HARDCORE)
	longest.phase = 3
	longest.seconds = 10.0 * 3600.0 + 33.0 * 60.0
	longest.deaths = 127
	var fallen: SaveSlots.Summary = _summary(3, SaveSlots.State.FALLEN, GameProgress.Difficulty.HARDCORE)
	fallen.seconds = longest.seconds
	fallen.deaths = longest.deaths
	var titles: PackedStringArray = _titles_in_the_game()
	var slot_widths: Array[float] = []
	for title: String in titles:
		slot_widths.append(_widest_line(slot_button, MainMenu.slot_text(longest, title)))
		slot_widths.append(_widest_line(slot_button, MainMenu.slot_text(fallen, title)))
	var widths: Array[float] = []
	for button: Node in main_menu_node(main, ^"%DifficultyButtons").get_children():
		widths.append(_widest_line(button as Button, (button as Button).text))
	var fits: bool = (slot_widths + widths).all(func(width: float) -> bool: return width <= room)
	await remove_main(main)
	return report(fits and titles.size() > 1,
			("Widest lines: slots at most %s px over the %d saved levels in main.tscn %s, difficulties "
			+ "%s px, room %s px") % [slot_widths.max(), titles.size(), titles, widths, room])


func _titles_in_the_game() -> PackedStringArray:
	var main: Node = (load("res://main.tscn") as PackedScene).instantiate()
	var titles: PackedStringArray = []
	for entry: Variant in main.get(&"levels"):
		var level: LevelEntry = entry as LevelEntry
		if level.starts_game or level.continues_run:
			titles.append(level.title)
	main.free()
	return titles


func _a_fallen_slot_can_t_be_continued_or_loaded() -> bool:
	_delete_slots()
	_write_slot(2, GameProgress.Difficulty.HARDCORE, 900.0).mark_fallen()
	var main: Node = await _main_with_a_new_game()
	var no_continue: bool = (not _shows(main, ^"%ContinueButton") and not _shows(main, ^"%LoadButton")
			and has_focus(main_menu_node(main, ^"%PlayButton")))
	await remove_main(main)
	_write_slot(1, GameProgress.Difficulty.NORMAL, 100.0)
	main = await _main_with_a_new_game()
	await press_on(main_menu_node(main, ^"%LoadButton"), ^".", KEY_ENTER)
	var slot_buttons: Node = main_menu_node(main, ^"%SlotButtons")
	var fallen_button: Button = slot_buttons.get_child(1) as Button
	var load_skips_it: bool = (fallen_button.disabled
			and fallen_button.focus_mode == Control.FOCUS_NONE
			and has_focus(slot_buttons.get_child(0)))
	(main.get_node(^"%MainMenu") as MainMenu).load_slot_chosen.emit(2)
	await wait_frames(TAP_FRAMES)
	var refused: bool = levels_in(main) == 0 and not main.call(&"is_changing")
	await remove_main(main)
	_delete_slots()
	return report(no_continue and load_skips_it and refused,
			("Fallen slot: with only it, no Continue or Load %s; Load can't pick it %s, and asked "
			+ "for anyway it opens nothing %s") % [no_continue, load_skips_it, refused])
