# Checks level 3 in the run: the gates that would trap him, what a death in phase 3's maze keeps, and F11.
extends "res://tests/support/menu_test.gd"

const SAVE_PATH: String = "user://test_level3_run.cfg"
const LEVEL_3_PATH: String = "res://scenes/levels/greed/level3.tscn"
const COIN_ID: StringName = &"Level3/Coins/Phase3Coin1"
const OLD_COIN_ID: StringName = &"Level3/Coins/Phase1Coin1"
const IMP_ID: StringName = &"Level3/Imps/Phase3Imp34"
const MAZE: NodePath = ^"SavePoints/Phase3Maze"
const CLEAR_EVENTS: Array[StringName] = [&"greed_phase_1_maze", &"greed_checkpoint_1", &"greed_phase_2_maze",
		&"greed_checkpoint_2"]
## Mammon's talks at the gates: had on the way, so none holds the gates' clock.
const MAMMON_HEARD: Array[StringName] = [&"answered_gate_1", &"answered_gate_2", &"answered_gate_3"]
const TILE: float = 48.0
const NEAR: float = 12.0
const SHORT_TURN: float = 0.5
const SPARE_FRAMES: int = 5


func _initialize() -> void:
	# The autoloads join the tree on the first frame.
	await process_frame
	SaveFile.default_path = SAVE_PATH
	var results: Array[bool] = []
	results.append(await _gates_that_would_trap_him_wait())
	results.append(await _with_a_way_out_they_close())
	results.append(await _a_death_keeps_the_coins_and_the_clock())
	results.append(await _out_of_rotations_phase_3_starts_over())
	results.append(await _dead_as_they_run_out_phase_3_starts_over_too())
	results.append(_the_clock_goes_in_the_save())
	results.append(await _f11_sets_the_checkpoint())
	_delete_save()
	_progress().reset()
	SaveFile.default_path = ""
	finish(results)


func _gates_that_would_trap_him_wait() -> bool:
	var level: GreedLevel = await _alone()
	_put(level, Vector2(277, 138))
	await level.route_rotation.rotated
	await wait_frames(SPARE_FRAMES)
	var inside: bool = _walls(level, [&"Green1", &"Green2", &"Green3"]) == [false, false, true]
	var clock: bool = level.route_rotation.color() == RouteGate.RouteColor.BLUE \
			and (level.get_node(^"RouteGates/Blue1") as RouteGate).is_open()
	await level.route_rotation.rotated
	await wait_frames(SPARE_FRAMES)
	var still: bool = _walls(level, [&"Green1", &"Green2"]) == [false, false] \
			and level.route_rotation.color() == RouteGate.RouteColor.YELLOW
	_put(level, Vector2(292, 138))
	await wait_frames(SPARE_FRAMES)
	var doorway: bool = _walls(level, [&"Green1", &"Green2"]) == [false, false]
	_put(level, Vector2(330, 138))
	await wait_frames(SPARE_FRAMES)
	var out: bool = _walls(level, [&"Green1", &"Green2"]) == [true, true]
	await _free(level)
	return report(inside and clock and still and doorway and out,
			"between two green gates: only they wait %s, the clock goes on %s, two turns later %s, in the doorway %s, out, they shut %s"
			% [inside, clock, still, doorway, out])


## Between two blue gates and a green one, at blue's turn's end: not a trap of one colour.
func _with_a_way_out_they_close() -> bool:
	var level: GreedLevel = await _alone()
	await level.route_rotation.rotated
	_put(level, Vector2(602, 114))
	await level.route_rotation.rotated
	await wait_frames(SPARE_FRAMES)
	var shut: bool = _walls(level, [&"Blue28", &"Blue29"]) == [true, true]
	await _free(level)
	return report(shut, "with a gate of another colour on his stretch, they shut as always: %s" % shut)


func _a_death_keeps_the_coins_and_the_clock() -> bool:
	var main: Node = await _main_in_the_maze()
	var level: GreedLevel = level_in(main) as GreedLevel
	_progress().ledger.pick(COIN_ID, 1000, false)
	# One turn gone and a bit of the next.
	await wait_frames(60 * 20)
	var left: int = level.rotation_limit.left()
	var before: float = level.route_rotation.time_left()
	level.player.die(&"test")
	var again: bool = await _wait_for_a_new_copy(main, level)
	level = level_in(main) as GreedLevel
	var left_after: int = level.rotation_limit.left()
	var after: float = level.route_rotation.time_left()
	var color: RouteGate.RouteColor = level.route_rotation.color()
	var clock: bool = left == 27 and left_after == 27 and color == RouteGate.RouteColor.BLUE \
			and after < before and after > before - 2.0
	var coins: bool = _progress().ledger.man_total() == 1000 and not level.has_node(^"Coins/Phase3Coin1")
	var place: bool = _at_the_maze(level)
	await remove_main(main)
	_delete_save()
	return report(again and clock and coins and place,
			"dead in the maze: turns left %d and then %d, %.2f s and then %.2f s of the turn, coins kept %s, at the maze's start %s"
			% [left, left_after, before, after, coins, place])


func _out_of_rotations_phase_3_starts_over() -> bool:
	var main: Node = await _main_in_the_maze()
	var level: GreedLevel = level_in(main) as GreedLevel
	var ledger: CoinLedger = _progress().ledger
	ledger.pick(OLD_COIN_ID, 1000, false)
	ledger.pick(COIN_ID, 1000, false)
	ledger.empty_purse(IMP_ID)
	# An earlier death has already put those coins in the save.
	level.player.die(&"test")
	await _wait_for_a_new_copy(main, level)
	level = level_in(main) as GreedLevel
	var kept: bool = ledger.man_total() > 1000
	var bag: int = _bag_of(level)
	await _run_out(level)
	var died: bool = level.player.get_death_cause() == RotationLimit.CAUSE
	await _wait_for_a_new_copy(main, level)
	await wait_frames(SPARE_FRAMES)
	level = level_in(main) as GreedLevel
	var reset: bool = ledger.man_total() == 0 and level.has_node(^"Coins/Phase3Coin1") \
			and ledger.was_picked(OLD_COIN_ID) and ledger.purse_of(IMP_ID) == bag
	var fresh: bool = level.rotation_limit.left() == 28 and level.route_rotation.time_left() > 14.0
	var place: bool = _at_the_maze(level)
	# And a death after that does not bring the coins back.
	level.player.die(&"test")
	await _wait_for_a_new_copy(main, level)
	var gone: bool = ledger.man_total() == 0
	await remove_main(main)
	_delete_save()
	return report(kept and died and reset and fresh and place and gone,
			"rotations gone and short: dies of it %s, no coins and phase 3's back %s, 28 again %s, at the maze's start %s, for good %s"
			% [died, reset, fresh, place, gone])


func _dead_as_they_run_out_phase_3_starts_over_too() -> bool:
	var main: Node = await _main_in_the_maze()
	var level: GreedLevel = level_in(main) as GreedLevel
	_progress().ledger.pick(COIN_ID, 1000, false)
	level.player.die(&"test")
	await _run_out(level)
	await _wait_for_a_new_copy(main, level)
	level = level_in(main) as GreedLevel
	var passed: bool = _progress().ledger.man_total() == 0 and level.rotation_limit.left() == 28
	await remove_main(main)
	_delete_save()
	return report(passed, "the rotations run out while he is already dying: no coins, 28 again")


func _the_clock_goes_in_the_save() -> bool:
	_progress().reset()
	_progress().rotation_clock = {"left": 9, "turn": 2, "time": 4.5}
	var saved: Dictionary = _progress().to_save()
	_progress().reset()
	var empty: bool = _progress().rotation_clock.is_empty()
	_progress().from_save(saved)
	var back: bool = _progress().rotation_clock == {"left": 9, "turn": 2, "time": 4.5}
	_progress().reset()
	return report(empty and back, "the clock goes in the save and comes back, and a new game has none")


func _f11_sets_the_checkpoint() -> bool:
	var main: Node = await _main_in_the_maze()
	var level: GreedLevel = level_in(main) as GreedLevel
	var keys: bool = InputProfiles.RESERVED_KEYS.has(KEY_F11)
	await wait_until_on_floor(level.player)
	level.player.global_position.x += 0.75 * TILE
	await wait_frames(30)
	var at: Vector2 = level.player.global_position
	_progress().ledger.receive(500, false)
	await tap(KEY_F11)
	var says: String = (level.get_node(^"DebugOverlay/%CheatLabel") as Label).text
	level.player.global_position.x -= 2.0 * TILE
	level.player.die(&"test")
	await _wait_for_a_new_copy(main, level)
	level = level_in(main) as GreedLevel
	await wait_frames(30)
	var there: bool = level.player.global_position.distance_to(at) < NEAR and level.player.is_on_floor()
	var camera: float = (level.get_node(^"GameCamera") as Camera2D).global_position.distance_to(at)
	level.player.die(&"test")
	await _wait_for_a_new_copy(main, level)
	level = level_in(main) as GreedLevel
	var twice: bool = level.player.global_position.distance_to(at) < NEAR
	level.jump_to_phase(2)
	await _wait_for_a_new_copy(main, level)
	level = level_in(main) as GreedLevel
	var point: SavePoint = level.get_node(^"SavePoints/Checkpoint1") as SavePoint
	var jumped: bool = level.player.global_position.distance_to(point.respawn.global_position) < NEAR
	await remove_main(main)
	_delete_save()
	main = await _main_in_the_maze()
	var new_game: bool = _at_the_maze(level_in(main) as GreedLevel)
	await remove_main(main)
	_delete_save()
	return report(keys and says == DebugOverlay.CHECKPOINT_TEXT and there and twice and jumped and new_game and camera < 1200.0,
			"F11: reserved %s, says '%s', he comes back there %s and again %s (camera %.0f px off); a phase jump %s and a new game %s drop it"
			% [keys, says, there, twice, camera, jumped, new_game])


## Level 3 on its own, quick, with the man out of reach of everything.
func _alone() -> GreedLevel:
	_progress().reset()
	for event: StringName in MAMMON_HEARD:
		_progress().mark_event(event)
	var level: GreedLevel = (load(LEVEL_3_PATH) as PackedScene).instantiate() as GreedLevel
	level.rotation_time = SHORT_TURN
	root.add_child(level)
	level.player.noclip = true
	return level


func _free(level: GreedLevel) -> void:
	level.queue_free()
	await wait_frames(SPARE_FRAMES)


## The man's body in the middle of the tile at cell.
func _put(level: GreedLevel, cell: Vector2) -> void:
	var body: Node2D = level.player.get_node(^"CollisionShape2D") as Node2D
	level.player.global_position += (cell + Vector2.ONE / 2.0) * TILE - body.global_position


func _walls(level: GreedLevel, names: Array[StringName]) -> Array:
	var walls: Array = []
	for gate: StringName in names:
		walls.append(not (level.get_node("RouteGates/%s/Shape" % gate) as CollisionShape2D).disabled)
	return walls


## The level in Main, in a new game that has just walked into phase 3's maze.
func _main_in_the_maze() -> Node:
	_delete_save()
	_progress().reset()
	var entry: LevelEntry = LevelEntry.new()
	entry.title = "Level 3"
	entry.scene = load(LEVEL_3_PATH) as PackedScene
	entry.starts_game = true
	var entries: Array[LevelEntry] = [entry]
	var main: Node = await new_main(entries)
	await tap(KEY_ENTER)
	await tap(KEY_ENTER)
	await wait_for_the_change(main)
	for event: StringName in CLEAR_EVENTS + MAMMON_HEARD:
		_progress().mark_event(event)
	var level: GreedLevel = level_in(main) as GreedLevel
	# Mammon's welcome, begun as the level came in: ended, as heard on the way.
	for child: Node in level.get_node(^"Mammon").get_children():
		if child is DialogueBalloon:
			child.queue_free()
	await wait_until(func() -> bool: return not (level.get_node(^"Mammon") as Asmodeus).is_talking())
	var maze: SavePoint = level.get_node(MAZE) as SavePoint
	level.player.global_position = maze.global_position
	await wait_until(func() -> bool: return maze.is_reached())
	level.player.global_position = maze.respawn.global_position
	await wait_frames(1)
	return main


## Brings on the last turn's end.
func _run_out(level: GreedLevel) -> void:
	level.rotation_limit.set(&"_left", 1)
	level.route_rotation.set(&"_time_left", 0.02)
	await wait_frames(SPARE_FRAMES)


func _bag_of(level: GreedLevel) -> int:
	for node: Node in level.get_node(^"Imps").get_children():
		if (node as Imp).get_purse_id() == IMP_ID:
			return (node as Imp).stats.bag
	return -1


func _at_the_maze(level: GreedLevel) -> bool:
	return level.player.global_position.distance_to(
			(level.get_node(MAZE) as SavePoint).respawn.global_position) < NEAR


func _wait_for_a_new_copy(main: Node, old: Level) -> bool:
	var old_id: int = old.get_instance_id()
	return await wait_until(func() -> bool:
		var now: Node = level_in(main)
		return now != null and now.get_instance_id() != old_id)


func _progress() -> GameProgress:
	return root.get_node(^"GameState") as GameProgress


func _delete_save() -> void:
	DirAccess.remove_absolute(SAVE_PATH)
	DirAccess.remove_absolute(SAVE_PATH + SaveFile.COPY_SUFFIX)
	var run_path: String = SaveFile.new().get_run_path()
	DirAccess.remove_absolute(run_path)
	DirAccess.remove_absolute(run_path + SaveFile.COPY_SUFFIX)
