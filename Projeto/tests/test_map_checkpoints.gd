extends "res://tests/support/map_test.gd"

const GateCheckpoint := preload("res://scenes/objects/gates/gate_checkpoint.gd")
const MapIcon := preload("res://scenes/screens/level_map/map_icon.gd")
const MapMarks := preload("res://scenes/screens/level_map/map_marks.gd")
const ICONS_FOLDER: String = "res://scenes/screens/level_map/icons"
const LEVELS: Array[String] = [
	"res://scenes/levels/lust/level1_lit.tscn",
	"res://scenes/levels/gluttony/level2_lit.tscn",
	"res://scenes/levels/greed/level3_lit.tscn",
]
const SINS: Array[String] = ["lust", "gluttony", "greed"]
const PAST_THE_OPENINGS: Array[StringName] = [&"velvet_met", &"lust_done", MapLesson.EVENT]
const MODES: Array[GameProgress.Difficulty] = [GameProgress.Difficulty.EASY, GameProgress.Difficulty.NORMAL]
const CLEAR: float = 0.95
const SAME_GAP: float = 0.01
const LEAST_APART: float = 0.05

var _main: Node = null
var _level: Level = null
var _marks: MapMarks = null
var _progress: GameProgress = null
var _gaps: Array[float] = []


func _initialize() -> void:
	await process_frame
	var results: Array[bool] = []
	_main = await new_main(_entries())
	root.size = SCREEN
	await wait_frames(1)
	_progress = root.get_node(^"GameState") as GameProgress
	_marks = minimap_of(_main).get_marks()
	for index: int in LEVELS.size():
		await _open_the_level(index)
		results.append(await _every_gate_passed_in_easy_shows_a_star(index))
		results.append(await _every_save_shows_only_once_used(index))
		results.append(await _every_statue_wears_its_levels_face(index))
		_main.call(&"_clear_level")
		await wait_frames(3)
	results.append(_the_star_sits_at_one_height_over_any_gate())
	results.append(_the_statues_differ_by_their_outline())
	await remove_main(_main)
	finish(results)


func _every_gate_passed_in_easy_shows_a_star(index: int) -> bool:
	_follow_in(GameProgress.Difficulty.EASY)
	var gates: Array[Node] = _nodes_of("Gate")
	var early: PackedStringArray = []
	var missing: PackedStringArray = []
	var unnamed: PackedStringArray = []
	for node: Node in gates:
		var gate: Gate = node as Gate
		var id: StringName = GateCheckpoint.id_of(gate, _level)
		var star: MapMarks.Spot = _star_of(gate)
		await _bring_the_man(gate.shut_rect().get_center())
		if star.then.visible or _marks.seen_icons().has(_marks.saved):
			early.append(gate.name)
		_progress.mark_event(id)
		await _let_it_turn(star)
		if not star.then.visible or star.then.modulate.a < CLEAR:
			missing.append(gate.name)
		if not _marks.seen_icons().has(_marks.saved):
			unnamed.append(gate.name)
		_gaps.append(map_of(_main).place_of(gate.shut_rect().get_center()).y - star.place.y)
		_progress.forget_event(id)
		await _let_it_turn(star, 0.0)
	return report(not gates.is_empty() and early.is_empty() and missing.is_empty() and unnamed.is_empty(),
			"level %d, Easy, %d gates: a star before he passes %s; none once he has %s; out of the legend %s"
			% [index + 1, gates.size(), early, missing, unnamed])


func _every_save_shows_only_once_used(index: int) -> bool:
	var saves: Array[Node] = _nodes_of("SavePoint")
	var early: PackedStringArray = []
	var missing: PackedStringArray = []
	for mode: GameProgress.Difficulty in MODES:
		_follow_in(mode)
		for node: Node in saves:
			var save: SavePoint = node as SavePoint
			var spot: MapMarks.Spot = _spot_of(save)
			await _bring_the_man(save.respawn.global_position + HALF_A_TILE)
			if spot.first != null or spot.then.visible or _marks.seen_icons().has(_marks.saved):
				early.append("%s in mode %d" % [save.name, mode])
			_progress.mark_event(save.event)
			await _let_it_turn(spot)
			if spot.then.modulate.a < CLEAR or not spot.then.visible or not _marks.seen_icons().has(_marks.saved):
				missing.append("%s in mode %d" % [save.name, mode])
			_progress.forget_event(save.event)
			await _let_it_turn(spot, 0.0)
	return report(not saves.is_empty() and early.is_empty() and missing.is_empty(),
			"level %d, Easy and Normal, %d save points: on the map before he uses them %s; missing after %s"
			% [index + 1, saves.size(), early, missing])


func _every_statue_wears_its_levels_face(index: int) -> bool:
	var statues: Array[Node] = _nodes_of("GateUnlocker")
	var unlit: MapIcon = _icon_of(SINS[index])
	var lit: MapIcon = _icon_of(SINS[index] + "_lit")
	var wrong: PackedStringArray = []
	for node: Node in statues:
		var statue: GateUnlocker = node as GateUnlocker
		var spot: MapMarks.Spot = _spot_of(statue)
		if spot == null or spot.first == null or spot.then == null:
			wrong.append("%s has no icon" % statue.name)
			continue
		await _bring_the_man(statue.global_position + HALF_A_TILE)
		if spot.first.icon != unlit or not spot.first.visible or spot.then.visible:
			wrong.append("%s unlit" % statue.name)
		statue.open_as_before()
		await _let_it_turn(spot)
		if spot.then.icon != lit or not spot.then.visible or spot.first.visible:
			wrong.append("%s lit" % statue.name)
	return report(unlit != null and lit != null and not statues.is_empty() and wrong.is_empty(),
			"level %d, %d statues with the face of %s; wrong: %s" % [index + 1, statues.size(), SINS[index], wrong])


func _the_star_sits_at_one_height_over_any_gate() -> bool:
	return report(not _gaps.is_empty() and _gaps.min() > 0.0 and _gaps.max() - _gaps.min() < SAME_GAP,
			"over %d gates the star sits %.2f to %.2f cells above the middle" % [_gaps.size(), _gaps.min(), _gaps.max()])


func _the_statues_differ_by_their_outline() -> bool:
	var outlines: Array[PackedVector2Array] = []
	var flames: int = 0
	for sin_name: String in SINS:
		var unlit: MapIcon = _icon_of(sin_name)
		var lit: MapIcon = _icon_of(sin_name + "_lit")
		if unlit == null or lit == null:
			continue
		outlines.append(unlit.layers[0].get_shape())
		flames += 1 if lit.layers.size() > unlit.layers.size() else 0
	var closest: float = 1.0
	for index: int in outlines.size():
		for other: int in range(index + 1, outlines.size()):
			closest = minf(closest, _share_apart(outlines[index], outlines[other]))
	return report(outlines.size() == SINS.size() and flames == SINS.size() and closest >= LEAST_APART,
			"%d statues, %d with a flame when lit; the two most alike differ in %.0f %% of their shape"
			% [outlines.size(), flames, closest * 100.0])


func _share_apart(one: PackedVector2Array, other: PackedVector2Array) -> float:
	var shared: float = 0.0
	for piece: PackedVector2Array in Geometry2D.intersect_polygons(one, other):
		shared += _area_of(piece)
	return 1.0 - shared / maxf(_area_of(one), _area_of(other))


func _area_of(shape: PackedVector2Array) -> float:
	var twice: float = 0.0
	for index: int in shape.size():
		twice += shape[index].cross(shape[(index + 1) % shape.size()])
	return absf(twice) / 2.0


func _entries() -> Array[LevelEntry]:
	var entries: Array[LevelEntry] = []
	for path: String in LEVELS:
		var entry: LevelEntry = LevelEntry.new()
		entry.title = path.get_file()
		entry.scene = load(path) as PackedScene
		entries.append(entry)
	return entries


func _open_the_level(index: int) -> void:
	for event: StringName in PAST_THE_OPENINGS:
		_progress.mark_event(event)
	_main.call(&"_play_level", index, 1)
	await wait_for_the_change(_main)
	await play_through_the_opening(_main)
	_level = level_in(_main) as Level
	await wait_until(func() -> bool: return minimap_of(_main).get_opacity() >= 1.0)
	for node: Node in _level.get_children():
		node.process_mode = Node.PROCESS_MODE_DISABLED
	for node: Node in _nodes_of("SavePoint"):
		_progress.forget_event((node as SavePoint).event)


func _follow_in(mode: GameProgress.Difficulty) -> void:
	_progress.difficulty = mode
	_marks.follow(map_of(_main), _level.find_children("*", "", true, false))


func _bring_the_man(point: Vector2) -> void:
	_level.player.global_position += point - _level.get_man_body().global_position
	await wait_frames(3)
	await wait_until(func() -> bool: return not map_of(_main).get_painted().is_moving())
	await wait_frames(2)


func _let_it_turn(spot: MapMarks.Spot, until: float = 1.0) -> void:
	await wait_until(func() -> bool: return spot.turn == until)
	await wait_frames(2)


func _nodes_of(type: String) -> Array[Node]:
	return _level.find_children("*", type, true, false)


func _icon_of(sin_name: String) -> MapIcon:
	var path: String = ICONS_FOLDER.path_join("statue_%s.tres" % sin_name)
	return load(path) as MapIcon if ResourceLoader.exists(path) else null


func _spot_of(node: Node2D) -> MapMarks.Spot:
	for spot: MapMarks.Spot in _marks.get(&"_spots"):
		if spot.node == node:
			return spot
	return null


func _star_of(gate: Gate) -> MapMarks.Spot:
	for spot: MapMarks.Spot in _marks.get(&"_spots"):
		if spot.node == gate and spot.first == null:
			return spot
	return null
