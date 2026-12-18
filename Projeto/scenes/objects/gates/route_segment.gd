class_name RouteSegment
extends RefCounted

## A stretch of level 3's routes with no way out but gates of one colour, which would trap him in it.

const MAN_BODY_PATH := ^"CollisionShape2D"
const SIDES: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]

## Every tile of it, its gates' own included: in the doorway he has not left yet.
var _cells: Dictionary[Vector2i, bool] = {}
var _tiles: TileMapLayer
var _man: Player


## Every segment of up to largest tiles that gates close off, told to its gates.
static func find_all(gates: Array[RouteGate], tiles: TileMapLayer, man: Player, largest: int) -> void:
	var gate_at: Dictionary[Vector2i, RouteGate] = {}
	for gate: RouteGate in gates:
		for cell: Vector2i in _cells_of(gate, tiles):
			gate_at[cell] = gate
	var seen: Dictionary[Vector2i, bool] = {}
	for cell: Vector2i in gate_at:
		for side: Vector2i in SIDES:
			var start: Vector2i = cell + side
			if not seen.has(start) and not gate_at.has(start) and not _is_rock(start, tiles):
				_find(start, gate_at, tiles, man, largest, seen)


## Whether the man is in it.
func holds_him() -> bool:
	if not is_instance_valid(_man):
		return false
	var body: Node2D = _man.get_node_or_null(MAN_BODY_PATH) as Node2D
	var at: Vector2 = body.global_position if body != null else _man.global_position
	return _cells.has(_tiles.local_to_map(_tiles.to_local(at)))


## Spreads from start up to the rock and the gates; gives up at a gate of another colour, a way out.
static func _find(start: Vector2i, gate_at: Dictionary[Vector2i, RouteGate], tiles: TileMapLayer,
		man: Player, largest: int, seen: Dictionary[Vector2i, bool]) -> void:
	var segment: RouteSegment = RouteSegment.new()
	var around: Dictionary[RouteGate, bool] = {}
	var color: RouteGate.RouteColor = RouteGate.RouteColor.GREEN
	var open: Array[Vector2i] = [start]
	segment._cells[start] = true
	seen[start] = true
	while not open.is_empty():
		var cell: Vector2i = open.pop_back()
		for side: Vector2i in SIDES:
			var next: Vector2i = cell + side
			if gate_at.has(next):
				var gate: RouteGate = gate_at[next]
				if around.is_empty():
					color = gate.route_color
				elif gate.route_color != color:
					return
				around[gate] = true
			elif not segment._cells.has(next) and not _is_rock(next, tiles):
				segment._cells[next] = true
				seen[next] = true
				open.append(next)
		if segment._cells.size() > largest:
			return
	segment._tiles = tiles
	segment._man = man
	for gate: RouteGate in around:
		for cell: Vector2i in _cells_of(gate, tiles):
			segment._cells[cell] = true
		gate.segments.append(segment)


static func _cells_of(gate: RouteGate, tiles: TileMapLayer) -> Array[Vector2i]:
	var along: Vector2 = Vector2.RIGHT if gate.lies_flat else Vector2.DOWN
	var cells: Array[Vector2i] = []
	for index: int in gate.length_tiles:
		var offset: Vector2 = along * (index + 0.5 - gate.length_tiles / 2.0) * RouteGate.TILE
		cells.append(tiles.local_to_map(tiles.to_local(gate.global_position + offset)))
	return cells


## Solid: a tile that is not a one-way platform.
static func _is_rock(cell: Vector2i, tiles: TileMapLayer) -> bool:
	var tile: TileData = tiles.get_cell_tile_data(cell)
	if tile == null or tile.get_collision_polygons_count(0) == 0:
		return false
	return not tile.is_collision_polygon_one_way(0, 0)
