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
const TILE: float = 48.0
const ALWAYS_SHOWN_TILES: float = 8.0
const SHOT_SIZE: Vector2 = Vector2(1536.0, 864.0)
const CUTSCENE_FRAMES: int = 400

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
		results.append(await _each_lever_lights_the_side_of_its_gates_he_can_walk_to(path))
		results.append(await _who_talks_to_him_stands_where_it_shows(path))
	await _start(LEVEL_1)
	results.append(await _a_stretch_near_him_fades_in_and_out())
	results.append(await _far_away_it_changes_at_once())
	results.append(await _a_gate_hides_once_it_is_shut())
	results.append(await _in_a_wall_he_keeps_his_last_stretch())
	results.append(await _a_cut_to_a_gate_lights_it_and_him_at_once())
	results.append(await _a_shot_with_no_gate_lights_its_middle())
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


func _each_lever_lights_the_side_of_its_gates_he_can_walk_to(path: String) -> bool:
	await _start(path)
	var rule: PathRule = PathRule.new(_stretches)
	var wrong: PackedStringArray = []
	var tried: int = 0
	for node: Node in _level.find_children("*", "", true, false):
		if not node is GateUnlocker:
			continue
		var lever: Vector2i = _cell_of((node as GateUnlocker).global_position)
		for gate: Gate in (node as GateUnlocker).gates:
			tried += 1
			var index: int = _stretches.gates.find(LevelStretches.cells_of([gate], _rocks)[0])
			var side: Vector2i = rule.side_of_gate(index, lever)
			var gate_label: int = _stretches.gate_labels[index]
			rule.look_from([side], {gate_label: true})
			if _stretches.label_at(lever) == 0 or _stretches.label_at(side) in [0, gate_label] or not rule.shown.has(gate_label) \
					or not _walk_without(gate_label, _stretches.label_at(lever)).has(_stretches.label_at(side)):
				wrong.append("%s from %s at %s lights %s" % [gate.name, node.name, lever, side])
	await _stop()
	return report(tried > 0 and wrong.is_empty(), "%s: from its lever, each of %d gates shows from the side he can walk to: %s"
			% [path.get_file(), tried, "yes" if wrong.is_empty() else "; ".join(wrong)])


func _who_talks_to_him_stands_where_it_shows(path: String) -> bool:
	await _start(path)
	var wrong: PackedStringArray = []
	var tried: int = 0
	for node: Node in _level.find_children("*", "", true, false):
		if node is Asmodeus:
			tried += 1
			if (node as Asmodeus).appear_distance > ALWAYS_SHOWN_TILES * TILE:
				wrong.append("%s comes %.0f px from him" % [node.name, (node as Asmodeus).appear_distance])
		elif node is AsmodeusDirector and (node as AsmodeusDirector).home != null:
			var home: Vector2i = _cell_of((node as AsmodeusDirector).home.global_position)
			var way_out: Vector2i = _cell_of((node as AsmodeusDirector).exit.global_position)
			var rule: PathRule = PathRule.new(_stretches)
			rule.look_from([way_out], OPEN_GATES)
			tried += 1
			if _stretches.label_at(home) == 0 or not rule.shown.has(_stretches.label_at(home)):
				wrong.append("%s's home at %s does not show from the way out at %s" % [node.name, home, way_out])
	await _stop()
	return report(tried > 0 and wrong.is_empty(), "%s: who talks to him (%d) stands in a stretch that shows: %s"
			% [path.get_file(), tried, "yes" if wrong.is_empty() else "; ".join(wrong)])


func _a_cut_to_a_gate_lights_it_and_him_at_once() -> bool:
	var cutscene: CameraCutscene = _level.get_node(^"Cutscenes/GateBOpening") as CameraCutscene
	var gate: Gate = _level.get_node(^"Gates/GateB") as Gate
	var his: Vector2i = _cell_of((_level.get_node(^"GateUnlockers/UnlockerB") as Node2D).global_position)
	await _put(his)
	await _wait(_fade_frames())
	var rect: Rect2i = LevelStretches.cells_of([gate], _rocks)[0]
	var side: Vector2i = PathRule.new(_stretches).side_of_gate(_stretches.gates.find(rect), his)
	var labels: PackedInt32Array = [_stretches.label_at(his), _stretches.label_at(side), _stretches.gate_label(rect), _past(gate, rect, side)]
	gate.process_mode = Node.PROCESS_MODE_ALWAYS
	cutscene.shot_reached.connect(gate.unlock.unbind(1), CONNECT_ONE_SHOT)
	_let_run(cutscene)
	cutscene.play()
	await _wait(1)
	var leaning: Array = _amounts_of(labels)
	await wait_until(func() -> bool: return cutscene.get_shown_view().has_area(), CUTSCENE_FRAMES)
	await _wait(1)
	var at_the_cut: Array = _amounts_of(labels)
	await wait_until(gate.is_unlocked, CUTSCENE_FRAMES)
	await _wait(_fade_frames())
	var opened: Array = _amounts_of(labels)
	await wait_until(func() -> bool: return not cutscene.is_playing(), CUTSCENE_FRAMES)
	await _wait(1)
	var back: Array = _amounts_of(labels)
	return report(labels[3] > 0 and leaning == [1.0, 0.0, 0.0, 0.0] and at_the_cut == [1.0, 1.0, 1.0, 0.0]
			and opened == [1.0, 1.0, 1.0, 1.0] and back == [1.0, 0.0, 0.0, 0.0] and _wrong_amounts() == 0,
			"him, the near side, the gate and past it: %s before the cut, %s at it, %s once it opens, %s back on him"
			% [leaning, at_the_cut, opened, back])


func _a_shot_with_no_gate_lights_its_middle() -> bool:
	var here: Vector2i = _floors()[0]
	await _put(here)
	await _wait(_fade_frames())
	var gates: Array[Gate] = LevelStretches.gates_in(_level)
	var there: Vector2i = Vector2i.ZERO
	var view: Rect2 = Rect2()
	for cell: Vector2i in _floors():
		view = Rect2(_middle_of(cell) - SHOT_SIZE / 2.0, SHOT_SIZE)
		if Vector2(cell - here).length() > FAR_TILES and gates.all(func(gate: Gate) -> bool: return not view.intersects(gate.shut_rect())):
			there = cell
			break
	var shot: CameraShot = CameraShot.new()
	var frame: ReferenceRect = ReferenceRect.new()
	shot.add_child(frame)
	var cutscene: CameraCutscene = CameraCutscene.new()
	cutscene.camera = _level.get_node(^"GameCamera") as GameCamera
	cutscene.player = _level.player
	cutscene.add_child(shot)
	_level.add_child(cutscene)
	frame.global_position = view.position
	frame.size = view.size
	_let_run(cutscene)
	cutscene.play()
	await wait_until(func() -> bool: return cutscene.get_shown_view().has_area(), CUTSCENE_FRAMES)
	await _wait(1)
	var labels: PackedInt32Array = [_stretches.label_at(here), _stretches.label_at(there)]
	var at_the_cut: Array = _amounts_of(labels)
	await wait_until(func() -> bool: return not cutscene.is_playing(), CUTSCENE_FRAMES)
	await _wait(1)
	var back: Array = _amounts_of(labels)
	cutscene.queue_free()
	return report(at_the_cut == [1.0, 1.0] and back == [1.0, 0.0],
			"him and the middle of a shot with no gate, %d tiles away: %s at the cut, %s back on him"
			% [roundi(Vector2(there - here).length()), at_the_cut, back])


func _let_run(cutscene: CameraCutscene) -> void:
	cutscene.process_mode = Node.PROCESS_MODE_ALWAYS
	cutscene.camera.process_mode = Node.PROCESS_MODE_ALWAYS


func _amounts_of(labels: PackedInt32Array) -> Array:
	return Array(labels).map(func(label: int) -> float: return _cover.amount_of(label))


func _walk_without(gate_label: int, from: int) -> Dictionary[int, bool]:
	var reached: Dictionary[int, bool] = {from: true}
	var to_visit: PackedInt32Array = [from]
	while not to_visit.is_empty():
		var at: int = to_visit[-1]
		to_visit.resize(to_visit.size() - 1)
		for index: int in _stretches.links.size():
			var other: int = _stretches.links[index ^ 1]
			if _stretches.links[index] == at and other != gate_label and not reached.has(other):
				reached[other] = true
				to_visit.append(other)
	return reached


func _middle_of(cell: Vector2i) -> Vector2:
	return _rocks.tiles.to_global(_rocks.tiles.map_to_local(cell + _rocks.origin))


func _cell_of(feet: Vector2) -> Vector2i:
	return _rocks.cell_at(feet + PathCover.TO_HIS_MIDDLE) - _rocks.origin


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
	_level.player.global_position += _middle_of(cell) - PathCover.TO_HIS_MIDDLE - _level.get_man_body().global_position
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
