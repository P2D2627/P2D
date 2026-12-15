# Checks level 3, greed: its numbers reach its parts, the gates take turns, phase 3's limit and where he comes back.
extends "res://tests/support/player_test.gd"

const LEVEL_SCENE: PackedScene = preload("res://scenes/levels/greed/level3.tscn")
const ROUTE_GATE_SCENE: PackedScene = preload("res://scenes/objects/gates/route_gate.tscn")
const MAZE_START: StringName = &"greed_phase_3_maze"
## The level's save points, in the order he meets them.
const SAVES: Array[StringName] = [&"Phase1Maze", &"Checkpoint1", &"Phase2Maze", &"Checkpoint2", &"Phase3Maze"]
## How near the point he is to come back at, in px, the little drop onto the floor included.
const NEAR: float = 12.0
const PRICES: Array[int] = [10000, 12000, 15000]
const COINS: Array[int] = [12, 14, 15]
const FLOOR_Y: float = 500.0
const SPARE_FRAMES: int = 5
## A quick clock for the checks that wait for it.
const SHORT_TURN: float = 0.5
## Mammon's talks at the gates: had, as on the way here, so none holds the gates' clock.
const MAMMON_CUES: Array[String] = ["gate_1", "gate_2", "gate_3"]

var _state: GameProgress


func _initialize() -> void:
	await process_frame
	_state = root.get_node(^"GameState") as GameProgress
	var results: Array[bool] = []
	results.append(await _it_starts_with_the_numbers_agreed())
	results.append(await _the_level_s_numbers_reach_its_parts())
	results.append(await _the_gates_take_turns())
	results.append(await _a_gate_waits_for_the_man())
	results.append(await _out_of_rotations_and_short_he_dies())
	results.append(await _out_of_rotations_with_the_price_he_lives())
	results.append(await _the_last_toll_paid_stops_the_count())
	results.append(await _each_save_point_is_where_he_comes_back())
	results.append(await _into_a_maze_the_checkpoint_is_set())
	results.append(await _a_death_starts_him_where_the_maze_says())
	results.append(await _phase_2_s_maze_does_not_start_with_a_fall())
	results.append(await _a_jump_to_phase_1_starts_in_its_base_room())
	_state.reset()
	finish(results)


func _it_starts_with_the_numbers_agreed() -> bool:
	var level: GreedLevel = await _run_level([])
	var prices: Array[int] = []
	for toll: TollGate in level.tolls:
		prices.append(toll.price)
	var coins: Array[int] = [0, 0, 0]
	var values: Dictionary[int, bool] = {}
	for coin: Coin in level.get_node(^"Coins").get_children():
		coins[String(coin.name).substr(5, 1).to_int() - 1] += 1
		values[coin.value] = true
	var passed: bool = prices == PRICES and coins == COINS and values.keys() == [1000] \
			and level.route_rotation.rotation_time == 15.0 and level.rotation_limit.rotations == 28 \
			and level.rotation_limit.left() == 0
	await _free_level(level)
	return report(passed, "tolls %s, coins by phase %s worth %s each, 15 s a turn, 28 rotations, none counted before phase 3"
			% [prices, coins, values.keys()])


func _the_level_s_numbers_reach_its_parts() -> bool:
	var level: GreedLevel = LEVEL_SCENE.instantiate() as GreedLevel
	level.toll_2_price = 500
	level.coin_value = 7
	level.rotation_time = 3.0
	level.rotation_order = [RouteGate.RouteColor.YELLOW, RouteGate.RouteColor.GREEN]
	level.phase_3_rotations = 4
	_state.reset()
	root.add_child(level)
	await wait_frames(SPARE_FRAMES)
	var coin: Coin = level.get_node(^"Coins").get_child(0) as Coin
	var passed: bool = level.tolls[1].price == 500 and coin.value == 7 \
			and level.route_rotation.rotation_time == 3.0 \
			and level.route_rotation.color() == RouteGate.RouteColor.YELLOW and level.rotation_limit.rotations == 4
	await _free_level(level)
	return report(passed, "a price, the coins' value, the turn's time and order and the rotations set on the level reach its parts")


func _the_gates_take_turns() -> bool:
	var level: GreedLevel = await _run_level([], SHORT_TURN)
	var gates: Array[Node] = level.get_node(^"RouteGates").get_children()
	var turns: Array[RouteGate.RouteColor] = []
	var right: bool = not gates.is_empty()
	for _turn: int in 4:
		var open: RouteGate.RouteColor = level.route_rotation.color()
		turns.append(open)
		for node: Node in gates:
			var gate: RouteGate = node as RouteGate
			var walled: bool = not (gate.get_node(^"Shape") as CollisionShape2D).disabled
			if gate.is_open() != (gate.route_color == open) or walled == gate.is_open():
				right = false
		await level.route_rotation.rotated
		await wait_frames(SPARE_FRAMES)
	var expected: Array[RouteGate.RouteColor] = [RouteGate.RouteColor.GREEN, RouteGate.RouteColor.BLUE,
			RouteGate.RouteColor.YELLOW, RouteGate.RouteColor.GREEN]
	var passed: bool = right and turns == expected
	await _free_level(level)
	return report(passed, "%d gates: only the colour of the turn is open, green, blue, yellow, green" % gates.size())


func _a_gate_waits_for_the_man() -> bool:
	var platform: StaticBody2D = make_platform(-600.0, 600.0, FLOOR_Y)
	var player: Player = await spawn_on_floor(Vector2(-300.0, FLOOR_Y))
	var gate: RouteGate = ROUTE_GATE_SCENE.instantiate() as RouteGate
	gate.position = Vector2(0.0, FLOOR_Y - 144.0)
	root.add_child(gate)
	gate.set_open(true)
	await wait_frames(SPARE_FRAMES)
	player.global_position.x = 0.0
	await wait_frames(SPARE_FRAMES)
	gate.set_open(false)
	await wait_frames(SPARE_FRAMES)
	var waited: bool = not gate.is_barring()
	player.global_position.x = 200.0
	await wait_frames(SPARE_FRAMES)
	var passed: bool = waited and gate.is_barring()
	for node: Node in [gate, player, platform]:
		node.queue_free()
	await wait_frames(SPARE_FRAMES)
	return report(passed, "a gate told to close on the man stays open until he is out of it")


func _out_of_rotations_and_short_he_dies() -> bool:
	var level: GreedLevel = await _run_level([MAZE_START], SHORT_TURN, 2)
	var respawn: Marker2D = level.get_node(^"SavePoints/Phase3Maze/Respawn") as Marker2D
	var at_the_start: bool = level.player.global_position.distance_to(respawn.global_position) < 96.0
	_state.ledger.receive(14000, false)
	await wait_frames(45)
	var alive_at_one: bool = not level.player.is_dead() and level.rotation_limit.left() == 1
	await wait_frames(30)
	var passed: bool = at_the_start and alive_at_one and level.player.is_dead() \
			and level.player.get_death_cause() == RotationLimit.CAUSE
	await _free_level(level)
	return report(passed, "phase 3 from its maze's start: 2 rotations gone with 14 000, he dies (start %s, alive at 1 left %s)"
			% [at_the_start, alive_at_one])


func _out_of_rotations_with_the_price_he_lives() -> bool:
	var level: GreedLevel = await _run_level([MAZE_START], SHORT_TURN, 2)
	_state.ledger.receive(15000, false)
	await wait_frames(120)
	var passed: bool = not level.player.is_dead() and level.rotation_limit.left() == 0
	await _free_level(level)
	return report(passed, "2 rotations gone with 15 000, he lives")


func _the_last_toll_paid_stops_the_count() -> bool:
	var level: GreedLevel = await _run_level([MAZE_START, &"greed_toll_3_paid"], SHORT_TURN, 2)
	var counted: int = level.rotation_limit.left()
	await wait_frames(120)
	var passed: bool = counted == 0 and not level.player.is_dead()
	await _free_level(level)
	return report(passed, "with the last toll paid nothing counts, and he lives with nothing")


## With no save point reached, the level's start; then, one by one, the last one reached.
func _each_save_point_is_where_he_comes_back() -> bool:
	var wrong: PackedStringArray = []
	var events: Array[StringName] = []
	for count: int in SAVES.size() + 1:
		var level: GreedLevel = await _run_level(events)
		var expected: Vector2 = _start_of_the_level() if count == 0 else _respawn_at(level, SAVES[count - 1])
		await wait_frames(60)
		if level.player.global_position.distance_to(expected) > NEAR or not level.player.is_on_floor():
			wrong.append("%d reached: %s, not %s" % [count, level.player.global_position, expected])
		if count < SAVES.size():
			events.append(_save_point(level, SAVES[count]).event)
		await _free_level(level)
	return report(wrong.is_empty(), "he comes back on his feet at the last save point reached, or at the start with none: wrong %s"
			% [wrong])


func _into_a_maze_the_checkpoint_is_set() -> bool:
	var wrong: PackedStringArray = []
	for maze: StringName in [&"Phase1Maze", &"Phase2Maze", &"Phase3Maze"]:
		var level: GreedLevel = await _run_level([])
		var point: SavePoint = _save_point(level, maze)
		var before: bool = point.is_reached()
		level.player.global_position = point.global_position
		await wait_frames(SPARE_FRAMES)
		if before or not point.is_reached():
			wrong.append("%s: before %s, after %s" % [maze, before, point.is_reached()])
		await _free_level(level)
	return report(wrong.is_empty(), "each maze's start sets the checkpoint as he enters, not before: wrong %s" % [wrong])


## Run as F6 does: the level reloads itself, and GameState keeps where he got to.
func _a_death_starts_him_where_the_maze_says() -> bool:
	_state.reset()
	_heard_mammon()
	var level: GreedLevel = LEVEL_SCENE.instantiate() as GreedLevel
	root.add_child(level)
	current_scene = level
	await wait_frames(SPARE_FRAMES)
	level.player.global_position += Vector2(96.0, 0.0)
	level = await _die_and_come_back(level)
	var in_the_base_room: bool = level.player.global_position.distance_to(_start_of_the_level()) < NEAR
	level.player.global_position = _save_point(level, &"Phase1Maze").global_position
	await wait_frames(SPARE_FRAMES)
	level = await _die_and_come_back(level)
	var in_the_maze: bool = level.player.global_position.distance_to(_respawn_at(level, &"Phase1Maze")) < NEAR
	await wait_frames(60)
	var stands: bool = level.player.is_on_floor() and not level.player.is_dead()
	current_scene = null
	await _free_level(level)
	return report(in_the_base_room and in_the_maze and stands,
			"dead in the base room he is back at its start %s; dead in the maze, at the maze's %s, on his feet %s"
			% [in_the_base_room, in_the_maze, stands])


func _phase_2_s_maze_does_not_start_with_a_fall() -> bool:
	var level: GreedLevel = await _run_level([&"greed_phase_2_maze"])
	await wait_frames(120)
	var stands: bool = level.player.is_on_floor() \
			and level.player.global_position.distance_to(_respawn_at(level, &"Phase2Maze")) < NEAR
	var blue: bool = level.route_rotation.color() == RouteGate.RouteColor.BLUE
	await _free_level(level)
	level = await _run_level([&"greed_phase_2_maze", &"greed_checkpoint_2"])
	var green: bool = level.route_rotation.color() == RouteGate.RouteColor.GREEN
	await _free_level(level)
	return report(stands and blue and green,
			"phase 2's maze starts on its green gate, with blue's turn: stands %s, blue %s; past it, green again %s"
			% [stands, blue, green])


func _a_jump_to_phase_1_starts_in_its_base_room() -> bool:
	var level: GreedLevel = await _run_level([&"greed_phase_1_maze"])
	current_scene = level
	level.jump_to_phase(1)
	level = await _come_back(level)
	var passed: bool = level.player.global_position.distance_to(_start_of_the_level()) < NEAR
	current_scene = null
	await _free_level(level)
	return report(passed, "the debug jump to phase 1 starts in its base room, not in its maze")


func _die_and_come_back(level: GreedLevel) -> GreedLevel:
	level.player.die(&"test")
	return await _come_back(level)


## Waits for the copy that takes level's place.
func _come_back(level: GreedLevel) -> GreedLevel:
	var old: int = level.get_instance_id()
	await wait_until(func() -> bool: return current_scene != null and current_scene.get_instance_id() != old)
	await wait_frames(SPARE_FRAMES)
	return current_scene as GreedLevel


func _save_point(level: GreedLevel, named: StringName) -> SavePoint:
	return level.get_node("SavePoints/%s" % named) as SavePoint


func _respawn_at(level: GreedLevel, named: StringName) -> Vector2:
	return _save_point(level, named).respawn.global_position


## Where the man is in the scene as it was saved.
func _start_of_the_level() -> Vector2:
	var copy: GreedLevel = LEVEL_SCENE.instantiate() as GreedLevel
	var at: Vector2 = copy.player.position
	copy.free()
	return at


## The level running, with events already marked in a new game.
func _run_level(events: Array[StringName], turn: float = 15.0, rotations: int = 28) -> GreedLevel:
	_state.reset()
	_heard_mammon()
	for event: StringName in events:
		_state.mark_event(event)
	var level: GreedLevel = LEVEL_SCENE.instantiate() as GreedLevel
	level.rotation_time = turn
	level.phase_3_rotations = rotations
	root.add_child(level)
	await wait_frames(SPARE_FRAMES)
	return level


func _free_level(level: GreedLevel) -> void:
	level.queue_free()
	await wait_frames(SPARE_FRAMES)


func _heard_mammon() -> void:
	for cue: String in MAMMON_CUES:
		_state.mark_event(StringName(AsmodeusDirector.ANSWERED_PREFIX + cue))
