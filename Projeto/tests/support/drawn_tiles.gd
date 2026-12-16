extends RefCounted

const TILE_SET: TileSet = preload("res://scenes/others/tilesets/cave_placeholder_tiles.tres")
const ROCK_MARK: String = "#"
const PLATFORM_MARK: String = "-"
const PLATFORM_ALTERNATIVE: int = 1


static func tiles_of(rows: PackedStringArray, at: Vector2i = Vector2i.ZERO) -> TileMapLayer:
	var tiles: TileMapLayer = TileMapLayer.new()
	tiles.tile_set = TILE_SET
	for y: int in rows.size():
		for x: int in rows[y].length():
			var mark: String = rows[y][x]
			if mark == ROCK_MARK or mark == PLATFORM_MARK:
				tiles.set_cell(at + Vector2i(x, y), StoneRim.ROCK_SOURCE, StoneRim.ROCK_ATLAS,
						StoneRim.ROCK_ALTERNATIVE if mark == ROCK_MARK else PLATFORM_ALTERNATIVE)
	return tiles


static func find(rows: PackedStringArray, mark: String) -> Vector2i:
	for y: int in rows.size():
		var x: int = rows[y].find(mark)
		if x >= 0:
			return Vector2i(x, y)
	return Vector2i(-1, -1)
