extends "res://tests/support/player_test.gd"

const TILE_SET: TileSet = preload("res://scenes/others/tilesets/cave_placeholder_tiles.tres")
const TILE: float = 48.0
const SOLID: Vector2i = Vector2i.ZERO
const CORNERS: Dictionary[String, Array] = {
	"res://scenes/levels/lust/level1.tscn": [
		Vector2(2280.5, 17040.0), Vector2(3576.5, 9168.0), Vector2(3911.5, 8784.0), Vector2(5639.5, 5472.0),
		Vector2(5783.5, 3936.0), Vector2(6503.5, 6960.0), Vector2(7415.5, 2496.0), Vector2(7848.5, 6048.0)],
	"res://scenes/levels/gluttony/level2.tscn": [
		Vector2(1319.5, 7200.0), Vector2(2231.5, 816.0), Vector2(2423.5, 3888.0), Vector2(2952.5, 10080.0),
		Vector2(3144.5, 2304.0), Vector2(3576.5, 14256.0), Vector2(4583.5, 12240.0), Vector2(5399.5, 1968.0)],
	"res://scenes/levels/greed/level3.tscn": [Vector2(10728.5, 5664.0), Vector2(25224.5, 6960.0)],
}
const DROPS: Array[float] = [20.0, 60.0, 100.0, 140.0]
const FINE_DROP: float = 0.5
const FINE_DROPS: int = 48
const FALL_FRAMES: int = 60
const PAST: float = 24.0
const BUILT_COLUMNS: Array[int] = [4, 300, 500]
const BUILT_ROW: int = 60
const FLOOR_ROWS_BELOW: int = 6
const FLOOR_REACH: int = 5
const OVERLAPS: Array[float] = [1.0, 2.0, 8.0]
const STAND_TOLERANCE: float = 0.5


func _initialize() -> void:
	var results: Array[bool] = []
	for path: String in CORNERS:
		results.append(await _he_falls_past_the_corners_of(path))
	results.append(await _in_line_with_a_corner_he_lands_once_on_the_floor_below())
	results.append(await _over_a_ledge_he_still_lands_on_it())
	await wait_for_the_sounds_to_stop()
	finish(results)


func _he_falls_past_the_corners_of(path: String) -> bool:
	var level: Node = (load(path) as PackedScene).instantiate()
	var tiles: TileMapLayer = level.get_node(^"Tiles") as TileMapLayer
	tiles.owner = null
	level.remove_child(tiles)
	level.free()
	root.add_child(tiles)
	await physics_frame
	var falls: Array[Fall] = []
	var untried: int = 0
	for corner: Vector2 in CORNERS[path]:
		var before: int = falls.size()
		for drop: float in DROPS:
			var fall: Fall = _drop_over(corner, drop)
			if fall.player.test_move(fall.player.global_transform, Vector2(0.0, drop - 1.0)):
				fall.player.free()
				continue
			falls.append(fall)
		untried += 1 if falls.size() == before else 0
	await _watch(falls)
	var hung: PackedStringArray = []
	for fall: Fall in falls:
		if not fall.past:
			hung.append("%s from %d px over it" % [fall.corner, fall.drop])
	await _clear(falls)
	tiles.queue_free()
	await physics_frame
	return report(hung.is_empty() and untried == 0, "%s: %d falls in line with a corner, %d hung on it %s, %d corners untried"
			% [path.get_file(), falls.size(), hung.size(), hung.slice(0, 4), untried])


func _in_line_with_a_corner_he_lands_once_on_the_floor_below() -> bool:
	var tiles: TileMapLayer = TileMapLayer.new()
	tiles.tile_set = TILE_SET
	for column: int in BUILT_COLUMNS:
		tiles.set_cell(Vector2i(column, BUILT_ROW), 0, SOLID)
		for reach: int in range(-FLOOR_REACH, FLOOR_REACH + 1):
			tiles.set_cell(Vector2i(column + reach, BUILT_ROW + FLOOR_ROWS_BELOW), 0, SOLID)
	root.add_child(tiles)
	await physics_frame
	var falls: Array[Fall] = []
	var half: float = _half_width()
	for column: int in BUILT_COLUMNS:
		for step: int in FINE_DROPS:
			var drop: float = FINE_DROP + step * FINE_DROP
			falls.append(_drop_over(Vector2(column * TILE - half, BUILT_ROW * TILE), drop))
			falls.append(_drop_over(Vector2((column + 1) * TILE + half, BUILT_ROW * TILE), drop))
	await _watch(falls)
	var floor_y: float = (BUILT_ROW + FLOOR_ROWS_BELOW) * TILE
	var wrong: PackedStringArray = []
	for fall: Fall in falls:
		var landed_y: float = fall.player.global_position.y
		if fall.landings != 1 or absf(landed_y - floor_y) > STAND_TOLERANCE:
			wrong.append("%s from %d px: %d landings, ended at y %.1f" % [fall.corner, fall.drop, fall.landings, landed_y])
	await _clear(falls)
	tiles.queue_free()
	await physics_frame
	return report(wrong.is_empty(), "In line with a built corner: %d falls, %d wrong %s, the floor at y %.1f"
			% [falls.size(), wrong.size(), wrong.slice(0, 4), floor_y])


func _over_a_ledge_he_still_lands_on_it() -> bool:
	var tiles: TileMapLayer = TileMapLayer.new()
	tiles.tile_set = TILE_SET
	for column: int in BUILT_COLUMNS:
		tiles.set_cell(Vector2i(column, BUILT_ROW), 0, SOLID)
	root.add_child(tiles)
	await physics_frame
	var falls: Array[Fall] = []
	for column: int in BUILT_COLUMNS:
		for overlap: float in OVERLAPS:
			var half: float = _half_width()
			falls.append(_drop_over(Vector2(column * TILE - half + overlap, BUILT_ROW * TILE), DROPS[-1]))
			falls.append(_drop_over(Vector2((column + 1) * TILE + half - overlap, BUILT_ROW * TILE), DROPS[-1]))
	await _watch(falls)
	var fell: int = 0
	for fall: Fall in falls:
		fell += 1 if absf(fall.player.global_position.y - fall.corner.y) > STAND_TOLERANCE else 0
	await _clear(falls)
	tiles.queue_free()
	await physics_frame
	return report(fell == 0, "With %s px of him over a ledge: %d of %d fell off it" % [OVERLAPS, fell, falls.size()])


func _half_width() -> float:
	var probe: Player = PLAYER_SCENE.instantiate() as Player
	var half: float = body_size(probe).x / 2.0
	probe.free()
	return half


func _drop_over(corner: Vector2, drop: float) -> Fall:
	var fall: Fall = Fall.new()
	fall.corner = corner
	fall.drop = drop
	fall.player = spawn_player(corner - Vector2(0.0, drop))
	fall.player.collision_layer = 0
	put_a_stand_in(fall.player)
	fall.player.landed.connect(func() -> void: fall.landings += 1)
	return fall


func _watch(falls: Array[Fall]) -> void:
	for _frame: int in FALL_FRAMES:
		await physics_frame
		for fall: Fall in falls:
			fall.past = fall.past or fall.player.global_position.y > fall.corner.y + PAST


func _clear(falls: Array[Fall]) -> void:
	for fall: Fall in falls:
		fall.player.queue_free()
	await physics_frame


class Fall:
	var player: Player
	var corner: Vector2
	var drop: float
	var past: bool = false
	var landings: int = 0
