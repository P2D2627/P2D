# Checks that he falls through a gap one tile wide between a ledge and a wall (#443).
extends "res://tests/support/player_test.gd"

const TILE_SET: TileSet = preload("res://scenes/others/tilesets/cave_placeholder_tiles.tres")
const TILE: float = 48.0
const SOLID_ATLAS: Vector2i = Vector2i.ZERO
const SOLID: int = 0
const ONE_WAY: int = 1
## Each case's cells: a ledge, a gap of one tile, and a wall beside it from over his head to the floor.
const LEDGE_ROW: int = 60
const LEDGE_COLUMNS: int = 4
const WALL_ROWS_UP: int = 5
const DROP_ROWS: int = 8
const CASE_COLUMNS: int = 40
const FIRST_COLUMN: int = 260
## Frames he has to cross the ledge, and to fall the drop at Wall Slide Speed.
const LAND_FRAMES: int = 10
const CROSS_FRAMES: int = 60
const FALL_FRAMES: int = 90
## Frames the engine may take a wall he runs into for a floor, before the player sees it is not one.
const MOST_ON_THE_WALL: int = 1
## Changes of state a fall may take: off the floor, onto the wall, onto the floor.
const MOST_CHANGES: int = 4


func _initialize() -> void:
	var results: Array[bool] = []
	var index: int = 0
	for alternative: int in [SOLID, ONE_WAY]:
		for side: int in [-1, 1]:
			for keeps_pushing: bool in [true, false]:
				results.append(await _he_falls_through_the_gap(index, alternative, side, keeps_pushing))
				index += 1
	results.append(await _the_corners_of_level_1_let_him_go())
	finish(results)


## Runs off the ledge into the wall, and goes on pushing into it or lets go as he touches it.
func _he_falls_through_the_gap(index: int, alternative: int, side: int, keeps_pushing: bool) -> bool:
	var gap: int = FIRST_COLUMN + index * CASE_COLUMNS
	var tiles: TileMapLayer = TileMapLayer.new()
	tiles.tile_set = TILE_SET
	for column: int in range(1, LEDGE_COLUMNS + 1):
		tiles.set_cell(Vector2i(gap - side * column, LEDGE_ROW), 0, SOLID_ATLAS, alternative)
	for row: int in range(LEDGE_ROW - WALL_ROWS_UP, LEDGE_ROW + DROP_ROWS):
		tiles.set_cell(Vector2i(gap + side, row), 0, SOLID_ATLAS)
	for column: int in range(gap - LEDGE_COLUMNS - 1, gap + LEDGE_COLUMNS + 2):
		tiles.set_cell(Vector2i(column, LEDGE_ROW + DROP_ROWS), 0, SOLID_ATLAS)
	root.add_child(tiles)
	await physics_frame
	var start := Vector2(gap + 0.5 - side * (LEDGE_COLUMNS - 0.5), LEDGE_ROW) * TILE
	var fall: Fall = await _run_into_the_wall(start, float(side), keeps_pushing, (LEDGE_ROW + DROP_ROWS) * TILE)
	tiles.queue_free()
	return _report_fall(fall, "Off a %s ledge, going %s, %s" % ["one-way" if alternative == ONE_WAY else "solid",
			"right" if side > 0 else "left", "pushing on" if keeps_pushing else "letting go at the wall"])


## Where he stuck in level 1: the ends of two platforms, one tile off a wall and off a low corner.
func _the_corners_of_level_1_let_him_go() -> bool:
	var level: Node = (load("res://scenes/levels/lust/level1.tscn") as PackedScene).instantiate()
	var tiles: TileMapLayer = level.get_node(^"Tiles") as TileMapLayer
	tiles.owner = null
	level.remove_child(tiles)
	level.free()
	root.add_child(tiles)
	await physics_frame
	var all_fell: bool = true
	var what: PackedStringArray = []
	for spot: Dictionary in [{"at": Vector2(286.5, 64.0), "side": -1.0, "push": false},
			{"at": Vector2(266.5, 33.0), "side": 1.0, "push": true}]:
		var start: Vector2 = spot["at"] * TILE
		var fall: Fall = await _run_into_the_wall(start, spot["side"], spot["push"], start.y + TILE)
		all_fell = all_fell and fall.reached and fall.changes <= MOST_CHANGES
		what.append("at %s fell %s, state changes %d" % [start, fall.reached, fall.changes])
	tiles.queue_free()
	return report(all_fell, "Level 1's corners: %s" % "; ".join(what))


func _run_into_the_wall(start: Vector2, side: float, keeps_pushing: bool, down_to: float) -> Fall:
	var fall: Fall = Fall.new()
	var player: Player = spawn_player(start - Vector2(0.0, 1.0))
	var stand_in: StandInInput = put_a_stand_in(player)
	await wait_frames(LAND_FRAMES)
	stand_in.run_direction = side
	var state: Player.State = player.get_state()
	for _frame: int in CROSS_FRAMES + FALL_FRAMES:
		await physics_frame
		fall.changes += 1 if player.get_state() != state else 0
		state = player.get_state()
		if not keeps_pushing and player.is_on_wall():
			stand_in.run_direction = 0.0
		# Standing on the wall's side, as the engine once had it, he sinks a px a frame.
		if player.is_on_floor() and player.get_floor_angle() > player.floor_max_angle + Player.FLOOR_ANGLE_THRESHOLD:
			fall.stood_on_the_wall += 1
		if player.global_position.y >= down_to - 1.0:
			fall.reached = true
			break
	fall.end = player.global_position
	await remove_player(player)
	return fall


func _report_fall(fall: Fall, what: String) -> bool:
	return report(fall.reached and fall.changes <= MOST_CHANGES and fall.stood_on_the_wall <= MOST_ON_THE_WALL,
			"%s: fell to the floor %s, ended at %s, state changes %d (at most %d), frames standing on the wall's side %d (at most %d)"
			% [what, fall.reached, fall.end, fall.changes, MOST_CHANGES, fall.stood_on_the_wall,
			MOST_ON_THE_WALL])


class Fall:
	var reached: bool = false
	var changes: int = 0
	var stood_on_the_wall: int = 0
	var end: Vector2 = Vector2.ZERO
