extends "res://tests/support/player_test.gd"

const LOG_PATH: String = "user://test_events_log.csv"
const LINE: String = "^\\d{4}-\\d{2}-\\d{2}T\\d{2}:\\d{2}:\\d{2},%s$"
const SPAWN_AT: Vector2 = Vector2(0.0, -40.0)
const FLOOR_AT: Vector2 = Vector2(2000.0, -2.0)
const FLOOR_LEFT: float = 1500.0
const FLOOR_RIGHT: float = 2500.0
const DRAIN_FRAMES: int = 3600
const MAIN_SCENE: String = "res://main.tscn"


func _initialize() -> void:
	await process_frame
	make_platform(FLOOR_LEFT, FLOOR_RIGHT)
	var results: Array[bool] = []
	results.append(_a_new_phase_adds_a_line())
	results.append(_a_comma_in_the_detail_keeps_the_columns())
	results.append(await _the_crucifix_logs_its_signals_but_not_its_loss())
	results.append(await _a_refusal_says_why())
	results.append(await _a_level_without_the_crucifix_logs_no_loss())
	results.append(await _losing_the_crucifix_in_a_level_logs_it_once())
	results.append(await _closing_the_window_during_quit_logs_one_close())
	results.append(_an_empty_path_writes_nothing())
	_stats().set_events_path("")
	_stats().reset()
	DirAccess.remove_absolute(LOG_PATH)
	finish(results)


func _a_new_phase_adds_a_line() -> bool:
	_fresh_log()
	_stats().enter(&"level1", 1)
	_stats().enter(&"level1", 1)
	_stats().enter(&"level1", 2)
	var lines: PackedStringArray = _lines()
	var header: bool = lines.size() > 0 and lines[0] == GameRunStats.EVENTS_HEADER
	var rows: bool = lines.size() == 3
	var first: bool = rows and _matches(lines[1], "level1,1,phase_started,")
	var second: bool = rows and _matches(lines[2], "level1,2,phase_started,")
	return report(header and rows and first and second,
			"Each new phase a line: the header %s, two lines for two phases %s, phase 1 %s, phase 2 %s"
			% [header, rows, first, second])


func _a_comma_in_the_detail_keeps_the_columns() -> bool:
	_fresh_log()
	_stats().enter(&"level1", 3)
	_stats().record_event(&"note", "a,b")
	var lines: PackedStringArray = _lines()
	var kept: bool = lines.size() == 3 and _matches(lines[2], "level1,3,note,a;b")
	return report(kept, "A comma in the detail becomes a semicolon, five columns kept %s" % kept)


func _the_crucifix_logs_its_signals_but_not_its_loss() -> bool:
	_fresh_log()
	_stats().enter(&"level1", 3)
	var player: Player = spawn_player(SPAWN_AT)
	await process_frame
	var crucifix: Crucifix = player.get_node(^"Crucifix") as Crucifix
	crucifix.raised.emit()
	crucifix.ran_out.emit()
	crucifix.lost.emit()
	await remove_player(player)
	var lines: PackedStringArray = _lines()
	var rows: bool = lines.size() == 4
	var raised: bool = rows and _matches(lines[2], "level1,3,crucifix_raised,")
	var ran_out: bool = rows and _matches(lines[3], "level1,3,crucifix_ran_out,")
	return report(rows and raised and ran_out,
			("The crucifix logs raised and ran out, and leaves the loss to the level: two lines %s, "
			+ "raised %s, ran out %s (%s)") % [rows, raised, ran_out, lines])


func _a_refusal_says_why() -> bool:
	_fresh_log()
	_stats().enter(&"level1", 2)
	var player: Player = await spawn_on_floor(FLOOR_AT)
	if player == null:
		return report(false, "A refusal says why: the man never landed")
	var stand_in: StandInInput = put_a_stand_in(player)
	var crucifix: Crucifix = player.get_node(^"Crucifix") as Crucifix
	crucifix.block(&"quiet", true)
	await _tap(stand_in)
	crucifix.unblock(&"quiet")
	crucifix.block(&"test")
	await _tap(stand_in)
	crucifix.unblock(&"test")
	var ran: Array[bool] = [false]
	crucifix.ran_out.connect(func() -> void: ran[0] = true)
	stand_in.crucifix_held = true
	var emptied: bool = await wait_until(func() -> bool: return ran[0], DRAIN_FRAMES)
	stand_in.crucifix_held = false
	await physics_frame
	await _tap(stand_in)
	await remove_player(player)
	var refusals: PackedStringArray = []
	for line: String in _lines():
		if line.contains(",crucifix_refused,"):
			refusals.append(line.get_slice(",", 4))
	var passed: bool = emptied and refusals == PackedStringArray(["blocked", "cooldown"])
	return report(passed, "A refusal says why: ran out %s, details %s (none for the silent block, then blocked, then cooldown)"
			% [emptied, refusals])


func _a_level_without_the_crucifix_logs_no_loss() -> bool:
	_fresh_log()
	_progress().reset()
	_progress().lose_crucifix()
	var level: Level = await _make_level()
	var lost: int = _count(",crucifix_lost,")
	await _free_level(level)
	_progress().reset()
	return report(lost == 0, "A level started without the crucifix logs no loss: %d lines" % lost)


func _losing_the_crucifix_in_a_level_logs_it_once() -> bool:
	_fresh_log()
	_progress().reset()
	var level: Level = await _make_level()
	_progress().grant_upgrade(Charm.UPGRADE)
	await physics_frame
	var lost: int = _count(",crucifix_lost,")
	await _free_level(level)
	_progress().reset()
	return report(lost == 1, "Losing the crucifix in a level logs it once: %d lines" % lost)


func _an_empty_path_writes_nothing() -> bool:
	DirAccess.remove_absolute(LOG_PATH)
	_stats().set_events_path("")
	_stats().record_event(&"note")
	var nothing: bool = not FileAccess.file_exists(LOG_PATH)
	return report(nothing, "An empty path writes nothing %s" % nothing)


func _fresh_log() -> void:
	DirAccess.remove_absolute(LOG_PATH)
	_stats().set_events_path("")
	_stats().reset()
	_stats().enter(&"", 1)
	_stats().set_events_path(LOG_PATH)


func _closing_the_window_during_quit_logs_one_close() -> bool:
	_fresh_log()
	var main: Node = (load(MAIN_SCENE) as PackedScene).instantiate()
	main.set(&"quit_game", func() -> void: pass)
	root.add_child(main)
	await process_frame
	main.call(&"_on_quit_requested")
	var by_quit: int = _count(",game_closed,")
	main.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	var after_quit: int = _count(",game_closed,")
	main.queue_free()
	await process_frame
	_fresh_log()
	main = (load(MAIN_SCENE) as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	main.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	var window_only: int = _count(",game_closed,")
	main.queue_free()
	await process_frame
	paused = false
	return report(by_quit == 1 and after_quit == 1 and window_only == 1,
			"One close a session: Quit %d, Quit then the window %d, the window alone %d (1 each)"
			% [by_quit, after_quit, window_only])


func _make_level() -> Level:
	var level: Level = Level.new()
	var player: Player = PLAYER_SCENE.instantiate() as Player
	player.name = "Player"
	player.position = FLOOR_AT
	level.player = player
	level.add_child(player)
	root.add_child(level)
	await physics_frame
	return level


func _free_level(level: Level) -> void:
	level.queue_free()
	await physics_frame


func _tap(stand_in: StandInInput) -> void:
	stand_in.crucifix_held = true
	await physics_frame
	stand_in.crucifix_held = false
	await physics_frame


func _count(fragment: String) -> int:
	var count: int = 0
	for line: String in _lines():
		if line.contains(fragment):
			count += 1
	return count


func _progress() -> GameProgress:
	return root.get_node(^"GameState") as GameProgress


func _lines() -> PackedStringArray:
	return FileAccess.get_file_as_string(LOG_PATH).strip_edges().split("\n")


func _matches(line: String, rest: String) -> bool:
	return RegEx.create_from_string(LINE % rest).search(line) != null


func _stats() -> GameRunStats:
	return root.get_node(^"RunStats") as GameRunStats
