extends "res://tests/support/player_test.gd"

const LOG_PATH: String = "user://test_events_log.csv"
const LINE: String = "^\\d{4}-\\d{2}-\\d{2}T\\d{2}:\\d{2}:\\d{2},%s$"
const SPAWN_AT: Vector2 = Vector2(0.0, -40.0)


func _initialize() -> void:
	await process_frame
	var results: Array[bool] = []
	results.append(_a_new_phase_adds_a_line())
	results.append(_a_comma_in_the_detail_keeps_the_columns())
	results.append(await _the_crucifix_adds_a_line_for_each_signal())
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


func _the_crucifix_adds_a_line_for_each_signal() -> bool:
	_fresh_log()
	_stats().enter(&"level1", 3)
	var player: Player = spawn_player(SPAWN_AT)
	await process_frame
	var crucifix: Crucifix = player.get_node(^"Crucifix") as Crucifix
	crucifix.raised.emit()
	crucifix.ran_out.emit()
	crucifix.refused.emit()
	crucifix.lost.emit()
	remove_player(player)
	var lines: PackedStringArray = _lines()
	var rows: bool = lines.size() == 6
	var raised: bool = rows and _matches(lines[2], "level1,3,crucifix_raised,")
	var ran_out: bool = rows and _matches(lines[3], "level1,3,crucifix_ran_out,")
	var refused: bool = rows and _matches(lines[4], "level1,3,crucifix_refused,")
	var lost: bool = rows and _matches(lines[5], "level1,3,crucifix_lost,")
	return report(rows and raised and ran_out and refused and lost,
			"The crucifix logs each signal: four lines %s, raised %s, ran out %s, refused %s, lost %s"
			% [rows, raised, ran_out, refused, lost])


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


func _lines() -> PackedStringArray:
	return FileAccess.get_file_as_string(LOG_PATH).strip_edges().split("\n")


func _matches(line: String, rest: String) -> bool:
	return RegEx.create_from_string(LINE % rest).search(line) != null


func _stats() -> GameRunStats:
	return root.get_node(^"RunStats") as GameRunStats
