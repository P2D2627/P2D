extends "res://tests/test_level1_route.gd"


class Shortest:
	var hold_frames: int = NEVER_REACHED
	var gap: float = 0.0
	var tries: int = 0
	var spots_taken: int = 0


const TUTORIAL_LEG: int = 0
const TUTORIAL_BLOCKS: int = 4
const STANDING_GAP_STEP: float = 8.0
const STANDING_GAP_MAX: float = 96.0
const RUNNING_GAP_STEP: float = 16.0
const FEET_ABOVE_FLOOR: float = 0.1
const RIGHT: float = 1.0

var _half_width: float = 0.0
var _full_hold_frames: int = NEVER_REACHED


func _initialize() -> void:
	await process_frame
	(root.get_node(^"GameState") as GameProgress).mark_event(VELVET_MET)
	await process_frame
	root.size = Vector2i(int(ProjectSettings.get_setting("display/window/size/viewport_width")),
			int(ProjectSettings.get_setting("display/window/size/viewport_height")))
	await process_frame
	var route: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ROUTE_PATH))
	_level = (load(SCENE_PATH) as PackedScene).instantiate()
	prepare_level(_level)
	_see_the_cutscenes(_level)
	root.add_child(_level)
	_player = _level.get_node("Player") as Player
	_stand_in = put_a_stand_in(_player)
	_half_width = body_size(_player).x / 2.0
	var free_from: float = _player.global_position.x - _half_width
	await wait_frames(SETTLE_FRAMES)
	var steps: Array = (route["legs"][TUTORIAL_LEG] as Dictionary)["steps"]
	_full_hold_frames = await _frames_to_the_top((steps[0] as Dictionary)["move"])
	if _full_hold_frames == NEVER_REACHED:
		print("Full jump: the man never jumped")
		quit(1)
		return
	print("Full jump: Jump held %s to the top" % _held(_full_hold_frames))
	var failed: bool = false
	var running_speed: float = _player.stats.max_run_speed
	for index: int in TUTORIAL_BLOCKS:
		var step: Dictionary = steps[index]
		var move: Dictionary = step["move"]
		var target: Dictionary = step["target"]
		var face: float = float(target["first"]) * TILE
		var standing: Shortest = await _shortest_hold(step, 0.0, STANDING_GAP_STEP, STANDING_GAP_MAX)
		var running: Shortest = await _shortest_hold(step, running_speed, RUNNING_GAP_STEP,
				face - free_from - 2.0 * _half_width)
		failed = failed or standing.hold_frames == NEVER_REACHED or running.hold_frames == NEVER_REACHED
		var height: float = float(move["y"]) - float(target["row"]) * TILE
		print("Block of %d tiles, columns %d to %d: standing, %s; running at %.0f px/s, %s"
				% [roundi(height / TILE), int(target["first"]), int(target["last"]), _describe(standing),
				running_speed, _describe(running)])
		free_from = (float(target["last"]) + 1.0) * TILE
	quit(1 if failed else 0)


func _frames_to_the_top(move: Dictionary) -> int:
	await _put_at(Vector2(float(move["x"]), float(move["y"])))
	_stand_in.hold_jump = true
	_stand_in.press_jump()
	for frame: int in MOVE_FRAMES:
		await physics_frame
		if not _player.is_on_floor() and _player.velocity.y >= 0.0:
			_stand_in.hold_jump = false
			return frame + 1
	_stand_in.hold_jump = false
	return NEVER_REACHED


func _shortest_hold(step: Dictionary, speed: float, gap_step: float, gap_max: float) -> Shortest:
	var shortest: Shortest = Shortest.new()
	var gap: float = 0.0
	while gap <= gap_max:
		var spot: Vector2 = Vector2(float((step["target"] as Dictionary)["first"]) * TILE - _half_width - gap,
				float((step["move"] as Dictionary)["y"]))
		if not await _stands_still_at(spot):
			shortest.spots_taken += 1
			gap += gap_step
			continue
		var limit: int = _full_hold_frames if shortest.hold_frames == NEVER_REACHED else shortest.hold_frames - 1
		for hold_frames: int in range(1, limit + 1):
			shortest.tries += 1
			if await _lands_on_top(step, spot, speed, hold_frames):
				shortest.hold_frames = hold_frames
				shortest.gap = gap
				break
		gap += gap_step
	return shortest


func _stands_still_at(spot: Vector2) -> bool:
	await _put_at(spot)
	return _player.is_on_floor() and _player.global_position.distance_to(spot) <= ON_TOP


func _put_at(spot: Vector2) -> void:
	_stand_in.run_direction = 0.0
	_stand_in.hold_jump = false
	_player.global_position = spot - Vector2(0.0, FEET_ABOVE_FLOOR)
	_player.velocity = Vector2.ZERO
	await wait_frames(SETTLE_FRAMES)


func _lands_on_top(step: Dictionary, spot: Vector2, speed: float, hold_frames: int) -> bool:
	var target: Dictionary = step["target"]
	var top: float = float(target["row"]) * TILE
	await _put_at(spot)
	_player.velocity.x = speed
	_stand_in.run_direction = RIGHT
	_stand_in.hold_jump = true
	_stand_in.press_jump()
	for frame: int in MOVE_FRAMES:
		await physics_frame
		if frame + 1 >= hold_frames:
			_stand_in.hold_jump = false
		if _got_there(target):
			return true
		if _player.velocity.y > 0.0 and _player.global_position.y > top + ON_TOP:
			return false
	return false


func _held(frames: int) -> String:
	return "%d frames (%.2f s)" % [frames, float(frames) / Engine.physics_ticks_per_second]


func _describe(shortest: Shortest) -> String:
	var taken: String = ", %d spots taken by something else" % shortest.spots_taken if shortest.spots_taken > 0 else ""
	if shortest.hold_frames == NEVER_REACHED:
		return "never, %d tries%s" % [shortest.tries, taken]
	return "Jump held %s, %.0f px from it, %d tries%s" % [_held(shortest.hold_frames), shortest.gap, shortest.tries,
			taken]
