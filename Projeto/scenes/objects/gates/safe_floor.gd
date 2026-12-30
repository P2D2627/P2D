extends RefCounted

## Finds the nearest floor below a hatch where the man can come back.

const NEIGHBOURS: Array[Vector2i] = [Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP]
## Cells looked at before giving up.
const MOST_CELLS: int = 3000


## The feet on the first floor reached from start, a global point, never above it; INF for none.
## The floor is three tiles wide, with no hazard on it and no demon starting within demon_distance.
static func below(tiles: TileMapLayer, start: Vector2, demon_starts: PackedVector2Array,
		demon_distance: float) -> Vector2:
	var first: Vector2i = tiles.local_to_map(tiles.to_local(start))
	var queue: Array[Vector2i] = [first]
	var seen: Dictionary[Vector2i, bool] = {first: true}
	var hazards: Array[Rect2] = _hazard_rects(tiles.get_tree())
	var next: int = 0
	while next < queue.size() and next < MOST_CELLS:
		var cell: Vector2i = queue[next]
		next += 1
		if _is_floor(tiles, cell):
			var feet: Vector2 = _feet_in(tiles, cell)
			if is_clear_of(demon_starts, feet, demon_distance) and _is_free_of(hazards, tiles, feet):
				return feet
		for step: Vector2i in NEIGHBOURS:
			var beside: Vector2i = cell + step
			if beside.y >= first.y and not seen.has(beside) and not _is_taken(tiles, beside):
				seen[beside] = true
				queue.append(beside)
	return Vector2.INF


static func is_clear_of(starts: PackedVector2Array, feet: Vector2, distance: float) -> bool:
	for start: Vector2 in starts:
		if feet.distance_to(start) < distance:
			return false
	return true


static func _is_taken(tiles: TileMapLayer, cell: Vector2i) -> bool:
	return tiles.get_cell_source_id(cell) != -1


## Room for him in cell and the one above, and floor under it and to each side.
static func _is_floor(tiles: TileMapLayer, cell: Vector2i) -> bool:
	for column: int in [-1, 0, 1]:
		var side: Vector2i = cell + Vector2i(column, 0)
		if (not _is_taken(tiles, side + Vector2i.DOWN) or _is_taken(tiles, side)
				or _is_taken(tiles, side + Vector2i.UP)):
			return false
	return true


static func _feet_in(tiles: TileMapLayer, cell: Vector2i) -> Vector2:
	var half: float = tiles.tile_set.tile_size.y / 2.0
	return tiles.to_global(tiles.map_to_local(cell) + Vector2(0.0, half))


## The areas that hurt him in the level, in the world; hazards have no physics layer to ask by.
static func _hazard_rects(tree: SceneTree) -> Array[Rect2]:
	var rects: Array[Rect2] = []
	for node: Node in (tree.get_nodes_in_group(LethalSpikes.GROUP)
			+ tree.get_nodes_in_group(Hazard.GROUP)):
		for child: Node in node.get_children():
			var part: CollisionShape2D = child as CollisionShape2D
			if part != null and part.shape != null:
				rects.append(part.global_transform * part.shape.get_rect())
	return rects


static func _is_free_of(hazards: Array[Rect2], tiles: TileMapLayer, feet: Vector2) -> bool:
	var tile: Vector2 = Vector2(tiles.tile_set.tile_size)
	var room: Rect2 = Rect2(feet - Vector2(1.5 * tile.x, 2.0 * tile.y), Vector2(3.0, 2.0) * tile)
	for hazard: Rect2 in hazards:
		if room.intersects(hazard):
			return false
	return true
