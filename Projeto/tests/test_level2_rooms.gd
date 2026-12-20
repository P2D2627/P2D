# Checks level 2's rooms: phase 2's on the path, reached across from the old chimney's middle and
# up the new one, phase 3's round its save, and Beelzebub's alone at the end, through the pit's left wall over a floor
# all spikes.
extends "res://tests/support/base_test.gd"

## Where the rooms were opened, in tiles.
class Rooms:
	const TILE: float = 48.0
	## Phase 2: the room over the hall, the way across from the old chimney's middle, and the new chimney up into it.
	const PHASE_2_ROOM: Rect2i = Rect2i(203, 210, 24, 9)
	const PHASE_2_WAY: Rect2i = Rect2i(203, 226, 24, 5)
	const PHASE_2_CHIMNEY: Rect2i = Rect2i(222, 219, 5, 7)
	## Phase 3: the top corridor widened into a room round its save point.
	const PHASE_3_ROOM: Rect2i = Rect2i(79, 9, 24, 5)
	## The end: Beelzebub's room and the opening to it, left of the old edge.
	const END_ROOM: Rect2i = Rect2i(-30, 214, 22, 12)
	const END_OPENING: Rect2i = Rect2i(-8, 221, 9, 5)
	## The pit's floor at the end, all spikes: its top row of rock.
	const END_FLOOR_ROW: int = 226
const LEVEL: PackedScene = preload("res://scenes/levels/gluttony/level2.tscn")
## The old chimney's top half, where it was air.
const OLD_CHIMNEY_TOP: Rect2i = Rect2i(198, 219, 5, 7)


func _initialize() -> void:
	var level: Node = LEVEL.instantiate()
	root.add_child(level)
	await process_frame
	var tiles: TileMapLayer = level.get_node(^"Tiles") as TileMapLayer
	var results: Array[bool] = []
	results.append(report(_all_air(tiles, [Rooms.PHASE_2_ROOM, Rooms.PHASE_2_WAY, Rooms.PHASE_2_CHIMNEY]),
			"Phase 2's room, the way across and the new chimney are open"))
	results.append(report(_all_rock(tiles, OLD_CHIMNEY_TOP), "The old chimney's top half is rock"))
	results.append(report(_inside(tiles, level, ^"SavePoints/Phase2Save", Rooms.PHASE_2_ROOM), "Phase 2's save is in its room"))
	results.append(report(_all_air(tiles, [Rooms.PHASE_3_ROOM]) and _inside(tiles, level, ^"SavePoints/Phase3Save",
			Rooms.PHASE_3_ROOM.grow_individual(0, 0, 0, 2)), "Phase 3's room is open round its save"))
	results.append(report(_all_air(tiles, [Rooms.END_ROOM, Rooms.END_OPENING]), "Beelzebub's room and its opening are open"))
	var end: Rect2i = Rooms.END_ROOM.merge(Rooms.END_OPENING)
	var all_in: bool = true
	for path: NodePath in [^"Beelzebub", ^"BeelzebubHome", ^"BeelzebubTable", ^"PhaseExit"]:
		all_in = all_in and _inside(tiles, level, path, end.grow_individual(0, 0, 0, 1))
	results.append(report(all_in, "Beelzebub, his home and table and the exit are in his room"))
	var bare: Array[int] = _bare_floor(level)
	results.append(report(bare.is_empty(), "The end floor is all spikes, bare columns %s" % [bare]))
	var cannon: Vector2i = _cell(tiles, level.get_node(^"WindVents/WindP3Left9") as Node2D)
	results.append(report(cannon.y < Rooms.END_OPENING.position.y, "The last left cannon, row %d, is over the opening" % cannon.y))
	var limit: int = (level.get_node(^"GameCamera") as Camera2D).limit_left
	results.append(report(limit <= Rooms.END_ROOM.position.x * Rooms.TILE, "The camera reaches the room, limit_left %d" % limit))
	quit(0 if not results.has(false) else 1)


func _all_air(tiles: TileMapLayer, boxes: Array) -> bool:
	for box: Rect2i in boxes:
		for x: int in range(box.position.x, box.end.x):
			for y: int in range(box.position.y, box.end.y):
				if tiles.get_cell_source_id(Vector2i(x, y)) != -1:
					return false
	return true


func _all_rock(tiles: TileMapLayer, box: Rect2i) -> bool:
	for x: int in range(box.position.x, box.end.x):
		for y: int in range(box.position.y, box.end.y):
			if tiles.get_cell_source_id(Vector2i(x, y)) == -1:
				return false
	return true


func _cell(tiles: TileMapLayer, node: Node2D) -> Vector2i:
	return tiles.local_to_map(tiles.to_local(node.global_position))


## Inside box, or standing on its floor.
func _inside(tiles: TileMapLayer, level: Node, path: NodePath, box: Rect2i) -> bool:
	var node: Node2D = level.get_node_or_null(path) as Node2D
	return node != null and box.has_point(_cell(tiles, node))


func _bare_floor(level: Node) -> Array[int]:
	var covered: Dictionary[int, bool] = {}
	for node: Node in level.get_node(^"Spikes").get_children():
		var spikes: LethalSpikes = node as LethalSpikes
		if spikes == null or not is_zero_approx(spikes.rotation) \
				or not is_equal_approx(spikes.position.y, Rooms.END_FLOOR_ROW * Rooms.TILE):
			continue
		var first: int = roundi(spikes.position.x / Rooms.TILE - spikes.width_tiles / 2.0)
		for k: int in spikes.width_tiles:
			covered[first + k] = true
	for node: Node in level.get_node(^"Gluttons").get_children():
		var glutton: Node2D = node as Node2D
		if glutton != null and is_equal_approx(glutton.position.y, Rooms.END_FLOOR_ROW * Rooms.TILE):
			covered[floori(glutton.position.x / Rooms.TILE)] = true
	var bare: Array[int] = []
	for column: int in range(Rooms.END_FLOOR_COLUMNS.x, Rooms.END_FLOOR_COLUMNS.y + 1):
		if not covered.has(column):
			bare.append(column)
	return bare


func report(passed: bool, what: String) -> bool:
	print(("PASS: " if passed else "FAIL: ") + what)
	return passed
