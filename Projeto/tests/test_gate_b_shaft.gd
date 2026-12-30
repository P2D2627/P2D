extends "res://tests/support/player_test.gd"

const STATS: PlayerMovementStats = preload("res://scenes/characters/player/player_movement_stats.tres")
const LEVEL_PATH: String = "res://scenes/levels/lust/level1.tscn"
const TILE: float = 48.0
const DROP_ROW: int = 164
const MOUTH_COLUMNS: Vector2i = Vector2i(352, 356)
const DROP_MARGIN: float = 24.0
const DROP_STEP: float = 12.0
const DROP_RUNS: Array[float] = [-1.0, 0.0, 1.0]
const FALL_FRAMES: int = 620
const WIDE_ROWS: Vector2i = Vector2i(170, 201)
const PHASE_2_START: String = "the start of phase 2"
const PHASE_1_END: String = "the end of phase 1"
const CORRIDOR: String = "the corridor beside it"
const PHASE_2_START_ROWS: Vector2i = Vector2i(239, 247)
const PHASE_1_END_ROW: int = 261
const CORRIDOR_ROW: int = 201
const CORRIDOR_LAST_COLUMN: int = 349
const MIDDLE_COLUMN: float = 354.0
const WALL_REACH: float = 480.0
const LEFT_WALL_ROWS: Array[int] = [174, 181, 187]
const RIGHT_WALL_ROWS: Array[int] = [174, 186, 198]
const SETTLE_FRAMES: int = 4
const JUMP_FRAMES: int = 90
const LAST_TURN_FRAME: int = 40
const TURN_STEP: int = 4
const NO_TURN: int = 1000


func _initialize() -> void:
	var level: Node = (load(LEVEL_PATH) as PackedScene).instantiate()
	var tiles: TileMapLayer = level.get_node(^"Tiles") as TileMapLayer
	tiles.owner = null
	level.remove_child(tiles)
	level.free()
	root.add_child(tiles)
	await physics_frame
	var results: Array[bool] = await _he_falls_all_the_way_down()
	results.append(await _no_wall_jump_gains_height())
	await wait_for_the_sounds_to_stop()
	finish(results)


func _he_falls_all_the_way_down() -> Array[bool]:
	var falls: Array[Fall] = []
	for direction: int in [-1, 0, 1]:
		for run: float in DROP_RUNS:
			var x: float = MOUTH_COLUMNS.x * TILE + DROP_MARGIN
			while x <= (MOUTH_COLUMNS.y + 1) * TILE - DROP_MARGIN:
				falls.append(_drop(x, run, direction))
				x += DROP_STEP
	for _frame: int in FALL_FRAMES:
		await physics_frame
		for fall: Fall in falls:
			fall.watch()
	var results: Array[bool] = [
		_report_the_falls(falls, 0, "With no key", [PHASE_2_START, PHASE_1_END]),
		_report_the_falls(falls, 1, "Holding right", [PHASE_2_START, PHASE_1_END]),
		_report_the_falls(falls, -1, "Holding left", [PHASE_2_START, PHASE_1_END, CORRIDOR]),
	]
	for fall: Fall in falls:
		fall.player.queue_free()
	await physics_frame
	return results


func _drop(x: float, run: float, direction: int) -> Fall:
	var fall: Fall = Fall.new()
	fall.direction = direction
	fall.player = spawn_player(Vector2(x, DROP_ROW * TILE))
	fall.player.collision_layer = 0
	fall.player.velocity = Vector2(run * STATS.max_run_speed, 0.0)
	put_a_stand_in(fall.player).run_direction = direction
	return fall


func _report_the_falls(falls: Array[Fall], direction: int, what: String, ways_out: Array[String]) -> bool:
	var places: Dictionary[String, int] = {}
	var stopped: int = 0
	var scraped: int = 0
	for fall: Fall in falls:
		if fall.direction != direction:
			continue
		var place: String = _place_of(fall)
		places[place] = places.get(place, 0) + 1
		stopped += 0 if ways_out.has(place) else 1
		scraped += 1 if fall.scraped_frames > 0 else 0
	var into_a_wall: bool = direction != 0
	return report(stopped == 0 and (scraped == 0 or into_a_wall),
			"%s, he falls to %s: %d stopped on the way, %d touched a wall of the wide part%s"
			% [what, places, stopped, scraped, " he was held into" if into_a_wall else ""])


func _place_of(fall: Fall) -> String:
	if not fall.landed:
		return "nowhere, still at row %.1f" % (fall.player.global_position.y / TILE)
	var row: int = roundi(fall.landed_at.y / TILE)
	var column: int = floori(fall.landed_at.x / TILE)
	if row >= PHASE_2_START_ROWS.x and row <= PHASE_2_START_ROWS.y:
		return PHASE_2_START
	if row == PHASE_1_END_ROW:
		return PHASE_1_END
	if row == CORRIDOR_ROW and column <= CORRIDOR_LAST_COLUMN:
		return CORRIDOR
	return "column %d, row %d" % [column, row]


func _no_wall_jump_gains_height() -> bool:
	var jumps: Array[WallJump] = []
	for row: int in LEFT_WALL_ROWS:
		_add_the_jumps_from(jumps, row, -1.0)
	for row: int in RIGHT_WALL_ROWS:
		_add_the_jumps_from(jumps, row, 1.0)
	for frame: int in range(-SETTLE_FRAMES, JUMP_FRAMES):
		for jump: WallJump in jumps:
			jump.drive(frame)
		await physics_frame
		for jump: WallJump in jumps:
			jump.watch(frame)
	var best: WallJump = jumps[0]
	var untried: int = 0
	var rising: int = 0
	var falling: int = 0
	for jump: WallJump in jumps:
		best = jump if jump.height_gained() > best.height_gained() else best
		untried += 0 if jump.jumped else 1
		rising += 1 if jump.arrived and jump.arrived_speed < 0.0 else 0
		falling += 0 if jump.arrived else 1
	var passed: bool = report(best.height_gained() < 0.0 and untried == 0 and rising == 0,
			"%d wall jumps: the best, off the %s wall at row %d, ends %.0f px over where it left; %d untried, %d end rising, %d still fall after %d frames"
			% [jumps.size(), "left" if best.side < 0.0 else "right", best.row, best.height_gained(), untried, rising, falling, JUMP_FRAMES])
	for jump: WallJump in jumps:
		jump.player.queue_free()
	await physics_frame
	return passed


func _add_the_jumps_from(jumps: Array[WallJump], row: int, side: float) -> void:
	var turns: Array[int] = [NO_TURN]
	turns.append_array(range(0, LAST_TURN_FRAME + 1, TURN_STEP))
	for turn: int in turns:
		for late: int in STATS.get_coyote_frames() + 1:
			var jump: WallJump = WallJump.new()
			jump.row = row
			jump.side = side
			jump.late = late
			jump.turn = turn
			jump.player = spawn_player(Vector2(MIDDLE_COLUMN * TILE, row * TILE))
			jump.player.collision_layer = 0
			jump.player.move_and_collide(Vector2(side * WALL_REACH, 0.0))
			jump.player.wall_jumped.connect(func(_late: int, _buffered: int) -> void: jump.jumped = true)
			jump.input = put_a_stand_in(jump.player)
			jumps.append(jump)


class Fall:
	var player: Player
	var direction: int
	var landed: bool = false
	var landed_at: Vector2
	var scraped_frames: int = 0

	func watch() -> void:
		if landed:
			return
		var row: float = player.global_position.y / TILE
		if player.is_on_wall() and row >= WIDE_ROWS.x and row <= WIDE_ROWS.y:
			scraped_frames += 1
		if player.is_on_floor():
			landed = true
			landed_at = player.global_position


class WallJump:
	var player: Player
	var input: StandInInput
	var row: int
	var side: float
	var late: int
	var turn: int
	var jumped: bool = false
	var arrived: bool = false
	var arrived_speed: float = 0.0
	var _start_y: float
	var _end_y: float
	var _left_the_wall: bool = false

	func drive(frame: int) -> void:
		var leaves: bool = frame >= 0 and frame < late + turn
		input.run_direction = -side if leaves else side
		if frame == late:
			input.press_jump()
			input.hold_jump = true

	func watch(frame: int) -> void:
		if arrived:
			return
		if frame <= 0:
			_start_y = player.global_position.y
		_end_y = player.global_position.y
		if frame <= late:
			return
		_left_the_wall = _left_the_wall or not player.is_on_wall()
		if player.is_on_floor() or (_left_the_wall and player.is_on_wall()):
			arrived = true
			arrived_speed = player.velocity.y

	func height_gained() -> float:
		return _start_y - _end_y
