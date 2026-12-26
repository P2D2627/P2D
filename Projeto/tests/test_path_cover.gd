extends "res://tests/support/player_test.gd"

const LevelStretches := preload("res://scenes/others/path_cover/level_stretches.gd")
const PathCover := preload("res://scenes/others/path_cover/path_cover.gd")
const PathRule := preload("res://scenes/others/path_cover/path_rule.gd")
const TEST_ROOM: String = "res://scenes/levels/test_room/test_room.tscn"
const LEVEL_1: String = "res://scenes/levels/lust/level1_lit.tscn"
const PLAYED_LEVELS: PackedStringArray = [
	LEVEL_1,
	"res://scenes/levels/gluttony/level2_lit.tscn",
	"res://scenes/levels/greed/level3_lit.tscn",
]
const SETTLE_FRAMES: int = 5
const A_FEW_TILES: int = 4
const FAR_TILES: float = 100.0
const OPEN_GATES: Dictionary[int, bool] = {}

var _level: Level
var _cover: PathCover
var _stretches: LevelStretches
var _rocks: RockMap


func _initialize() -> void:
	await process_frame
	root.size = Vector2i(1920, 1080)
	var results: Array[bool] = []
	results.append(await _a_level_without_stretches_has_no_cover())
	for path: String in PLAYED_LEVELS:
		results.append(await _it_covers_a_played_level(path))
	await _start(LEVEL_1)
	results.append(await _a_stretch_near_him_fades_in_and_out())
	results.append(await _far_away_it_changes_at_once())
	results.append(await _a_gate_hides_once_it_is_shut())
	results.append(await _in_a_wall_he_keeps_his_last_stretch())
	results.append(await _turned_off_it_draws_nothing())
	await _stop()
	results.append(await _old_stretches_cover_nothing())
	finish(results)


func _a_level_without_stretches_has_no_cover() -> bool:
	await _start(TEST_ROOM)
	var covers: int = _covers_in(_level)
	await _stop()
	return report(covers == 0, "a level with no stretches has %d covers" % covers)


func _it_covers_a_played_level(path: String) -> bool:
	await _start(path)
	var is_on: bool = _cover != null and _cover.is_on() and _cover.visible
	var wrong: int = _wrong_amounts() if is_on else -1
	var screen: CanvasItem = _cover.get_node(^"%Screen") as CanvasItem if is_on else null
	var size: Vector2 = (screen as Control).size if is_on else Vector2.ZERO
	var mask: SubViewport = _cover.get_node(^"%Mask") as SubViewport if _cover != null else null
	var glows: bool = mask == null or mask.find_world_3d() == root.find_world_3d()
	await _stop()
	return report(is_on and wrong == 0 and size == Vector2(root.size) and not glows,
			"%s: covered %s, %d stretches not as the rule says, over %s of a screen of %s, the level's glow on its mask %s"
			% [path.get_file(), is_on, wrong, size, root.size, glows])


func _a_stretch_near_him_fades_in_and_out() -> bool:
	var steps: Array[Vector2i] = _a_step_that_opens()
	if steps.is_empty():
		return report(false, "no step of %d tiles opens a stretch" % A_FEW_TILES)
	await _put(steps[0])
	await _wait(_fade_frames())
	var label: int = _opened_by(steps)[0]
	var before: float = _cover.amount_of(label)
	await _put(steps[1])
	var first: float = _cover.amount_of(label)
	await _wait(_fade_frames())
	var after: float = _cover.amount_of(label)
	return report(before == 0.0 and first > 0.0 and first < 1.0 and after == 1.0 and _wrong_amounts() == 0,
			"a stretch he comes near shows %.2f before, %.2f a frame later and %.2f after %.2f s"
			% [before, first, after, _cover.fade_time])


func _far_away_it_changes_at_once() -> bool:
	var here: Vector2i = _floors()[0]
	await _put(here)
	await _wait(_fade_frames())
	var there: Vector2i = here
	for cell: Vector2i in _floors():
		if Vector2(cell - here).length() > FAR_TILES:
			there = cell
			break
	var old: int = _stretches.label_at(here)
	var was: float = _cover.amount_of(old)
	await _put(there)
	var now: float = _cover.amount_of(old)
	var new: float = _cover.amount_of(_stretches.label_at(there))
	return report(there != here and was == 1.0 and now == 0.0 and new == 1.0,
			"%d tiles away in one frame, his old stretch goes from %.2f to %.2f and the new one is at %.2f"
			% [roundi(Vector2(there - here).length()), was, now, new])


func _a_gate_hides_once_it_is_shut() -> bool:
	for gate: Gate in LevelStretches.gates_in(_level):
		var rect: Rect2i = LevelStretches.cells_of([gate], _rocks)[0]
		var beside: Vector2i = _floor_beside(rect)
		var past: int = _past(gate, rect, beside)
		if past == 0:
			continue
		gate.process_mode = Node.PROCESS_MODE_ALWAYS
		await _put(beside)
		await _wait(_fade_frames())
		var shut: float = _cover.amount_of(past)
		gate.unlock()
		await _wait(_fade_frames())
		var open: float = _cover.amount_of(past)
		await wait_until(func() -> bool: return not gate.is_sliding())
		gate.lock()
		await _wait(_fade_frames())
		var closing: float = _cover.amount_of(past) if gate.is_sliding() else -1.0
		await wait_until(func() -> bool: return not gate.is_sliding())
		await _wait(_fade_frames())
		var shut_again: float = _cover.amount_of(past)
		return report(shut == 0.0 and open == 1.0 and closing == 1.0 and shut_again == 0.0,
				"past %s: %.2f shut, %.2f as it opens, %.2f as it closes, %.2f shut again"
				% [gate.name, shut, open, closing, shut_again])
	return report(false, "no gate hides a stretch from the floor beside it")


func _in_a_wall_he_keeps_his_last_stretch() -> bool:
	var here: Vector2i = _floors()[0]
	await _put(here)
	await _wait(_fade_frames())
	await _put(here + Vector2i.DOWN)
	await _wait(_fade_frames())
	var is_rock: bool = _stretches.label_at(here + Vector2i.DOWN) == 0
	var amount: float = _cover.amount_of(_stretches.label_at(here))
	return report(is_rock and amount == 1.0, "with his middle in the rock (%s), his last stretch shows %.2f" % [is_rock, amount])


func _turned_off_it_draws_nothing() -> bool:
	_cover.enabled = false
	var off: bool = not _cover.visible and not _cover.is_processing()
	_cover.enabled = true
	await _put(_floors()[-1])
	var on: bool = _cover.visible and _wrong_amounts() == 0
	return report(off and on, "turned off it is gone: %s; on again it covers: %s" % [off, on])


func _old_stretches_cover_nothing() -> bool:
	print("  (an error about another rock or other gates is expected here)")
	var level: Level = (load(LEVEL_1) as PackedScene).instantiate() as Level
	level.stretches = level.stretches.duplicate() as LevelStretches
	level.stretches.key += 1
	await _start_with(level)
	var is_off: bool = _cover != null and not _cover.is_on() and not _cover.visible and not _cover.is_processing()
	await _stop()
	return report(is_off, "stretches of another rock cover nothing: %s" % is_off)


func _start(path: String) -> void:
	await _start_with((load(path) as PackedScene).instantiate() as Level)


func _start_with(level: Level) -> void:
	_level = level
	root.add_child(_level)
	_level.process_mode = Node.PROCESS_MODE_DISABLED
	_stretches = _level.stretches
	_cover = _level.get_path_cover()
	_rocks = RockMap.new(_level.get_rock_tiles()) if _stretches != null else null
	await _wait(SETTLE_FRAMES)


func _stop() -> void:
	_level.queue_free()
	await _wait(SETTLE_FRAMES)
	await wait_for_the_sounds_to_stop()


func _wait(frames: int) -> void:
	for _frame: int in frames:
		await process_frame


func _put(cell: Vector2i) -> void:
	var middle: Vector2 = _rocks.tiles.to_global(_rocks.tiles.map_to_local(cell + _rocks.origin))
	_level.player.global_position += middle - PathCover.TO_HIS_MIDDLE - _level.get_man_body().global_position
	await _wait(2)


func _fade_frames() -> int:
	return ceili(_cover.fade_time * Engine.physics_ticks_per_second) + 2


func _covers_in(level: Level) -> int:
	return level.get_children().filter(func(node: Node) -> bool: return node is PathCover).size()


func _wrong_amounts() -> int:
	var man: Vector2i = _rocks.cell_at(_level.get_man_body().global_position + PathCover.TO_HIS_MIDDLE) - _rocks.origin
	var shut: Dictionary[int, bool] = {}
	for gate: Gate in LevelStretches.gates_in(_level):
		if not gate.is_unlocked():
			shut[_stretches.gate_label(LevelStretches.cells_of([gate], _rocks)[0])] = true
	var rule: PathRule = PathRule.new(_stretches)
	rule.look_from([man], shut)
	var wrong: int = 0
	for label: int in range(1, _stretches.count + 1):
		wrong += int(_cover.amount_of(label) != (1.0 if rule.shown.has(label) else 0.0))
	return wrong


func _a_step_that_opens() -> Array[Vector2i]:
	for cell: Vector2i in _floors():
		var steps: Array[Vector2i] = [cell, cell + Vector2i(A_FEW_TILES, 0)]
		if _stretches.label_at(steps[1]) > 0 and not _opened_by(steps).is_empty():
			return steps
	return []


func _opened_by(steps: Array[Vector2i]) -> PackedInt32Array:
	var shut: Dictionary[int, bool] = {}
	for label: int in _stretches.gate_labels:
		shut[label] = true
	var rule: PathRule = PathRule.new(_stretches)
	rule.look_from([steps[0]], shut)
	var before: Dictionary[int, bool] = rule.shown
	rule.look_from([steps[1]], shut)
	var opened: PackedInt32Array = PackedInt32Array()
	for label: int in rule.shown:
		if not before.has(label):
			opened.append(label)
	return opened


func _past(gate: Gate, rect: Rect2i, beside: Vector2i) -> int:
	if gate.is_unlocked() or _stretches.label_at(beside) == 0:
		return 0
	var others: Dictionary[int, bool] = {}
	for label: int in _stretches.gate_labels:
		if label != _stretches.gate_label(rect):
			others[label] = true
	var with_it: Dictionary[int, bool] = others.duplicate()
	with_it[_stretches.gate_label(rect)] = true
	var open: PathRule = PathRule.new(_stretches)
	open.look_from([beside], others)
	var shut: PathRule = PathRule.new(_stretches)
	shut.look_from([beside], with_it)
	for label: int in open.shown:
		if not shut.shown.has(label):
			return label
	return 0


func _floor_beside(rect: Rect2i) -> Vector2i:
	for cell: Vector2i in [Vector2i(rect.position.x - 1, rect.end.y - 1), Vector2i(rect.end.x, rect.end.y - 1),
			Vector2i(rect.position.x, rect.position.y - 1), Vector2i(rect.position.x, rect.end.y)]:
		if _stretches.label_at(cell) > 0:
			return cell
	return Vector2i.ZERO


func _floors() -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for y: int in _stretches.size.y - 1:
		for x: int in _stretches.size.x:
			var cell: Vector2i = Vector2i(x, y)
			if _stretches.label_at(cell) > 0 and _stretches.label_at(cell + Vector2i.DOWN) == 0:
				cells.append(cell)
	return cells
