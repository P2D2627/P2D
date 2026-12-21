extends "res://tests/support/menu_test.gd"

const SAVE_PATH: String = "user://test_coins_kept_on_death.cfg"
const TEST_ROOM_PATH: String = "res://scenes/levels/test_room/test_room.tscn"


func _initialize() -> void:
	await process_frame
	SaveFile.default_path = SAVE_PATH
	var results: Array[bool] = []
	_delete_slots()
	results.append(await _a_death_keeps_his_coins())
	_delete_slots()
	_progress().reset()
	(root.get_node(^"RunStats") as GameRunStats).reset()
	SaveFile.default_path = ""
	finish(results)


func _delete_slots() -> void:
	for slot: int in range(1, SaveSlots.COUNT + 1):
		var file: SaveFile = SaveSlots.file_of(slot)
		for path: String in [file.path, file.get_run_path()]:
			DirAccess.remove_absolute(path)
			DirAccess.remove_absolute(path + SaveFile.COPY_SUFFIX)


func _progress() -> GameProgress:
	return root.get_node(^"GameState") as GameProgress


func _a_death_keeps_his_coins() -> bool:
	var entry: LevelEntry = LevelEntry.new()
	entry.title = "Level 1: Lust"
	entry.scene = load(TEST_ROOM_PATH) as PackedScene
	entry.starts_game = true
	var levels: Array[LevelEntry] = [entry]
	var main: Node = await new_main(levels)
	var menu: MainMenu = main.get_node(^"%MainMenu") as MainMenu
	menu.difficulty_chosen.emit(GameProgress.Difficulty.NORMAL)
	menu.level_chosen.emit(0)
	await wait_for_the_change(main)
	await wait_until(func() -> bool: return level_in(main) != null)
	var level: Node = level_in(main)
	main.call(&"_on_level_keep_requested")
	var ledger: CoinLedger = _progress().ledger
	ledger.pick(&"a_coin", 1000, false)
	ledger.receive(500, false)
	var level_id: int = level.get_instance_id()
	((level as Level).player.get_node(^"GrabEscape") as GrabEscape).died.emit()
	await wait_until(func() -> bool:
		var now: Node = level_in(main)
		return now != null and now.get_instance_id() != level_id)
	var kept: bool = _progress().ledger.man_total() == 1500 and _progress().ledger.was_picked(&"a_coin")
	report(kept, "a death keeps his coins (%d)" % _progress().ledger.man_total())
	main.queue_free()
	return kept
