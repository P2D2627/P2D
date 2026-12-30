# Checks the crucifix on a greed imp: it throws it off, stuns it, and leaves it counting with its back to the man.
extends "res://tests/test_imp_steal.gd"

## How far, in px, a throw may land from a dog's throw for its Weight.
const THROW_SLACK: float = 50.0
## Frames the crucifix, or the watch, goes on for.
const HELD_FRAMES: int = 180
## From how high, in px, one falls on the other, and the most frames the imp may stay on his head.
const HEAD_DROP: float = 200.0
const MOST_ON_HEAD: int = 12


func _initialize() -> void:
	_ledger = (root.get_node(^"GameState") as GameProgress).ledger
	make_platform(0.0, 1900.0, FLOOR_Y)
	var results: Array[bool] = []
	results.append(await _it_is_thrown_stunned_and_turns_its_back())
	results.append(await _it_stops_the_chase())
	results.append(await _against_a_wall_each_throw_stuns_it())
	results.append(await _on_the_man_s_head_it_is_shoved_off())
	results.append(await _the_crucifix_stays_down_on_its_head())
	finish(results)


func _it_is_thrown_stunned_and_turns_its_back() -> bool:
	_ledger.reset()
	var imp: Imp = await _add_imp(10.0)
	var player: Player = await spawn_on_floor(Vector2(IMP_X + 100.0, FLOOR_Y))
	await wait_frames(SPARE_FRAMES)
	var guarding: bool = imp.get_state() == Imp.State.GUARD
	var seen: Array[Imp.State] = []
	imp.state_changed.connect(func(_from: Imp.State, to: Imp.State) -> void: seen.append(to))
	_repel(imp, player)
	var air_frames: int = 0
	while imp.get_state() == Imp.State.THROWN and air_frames < MAX_FRAMES:
		await physics_frame
		air_frames += 1
	var counting: bool = await wait_until(func() -> bool: return imp.get_state() == Imp.State.COUNT)
	var thrown: float = IMP_X - imp.global_position.x
	# As a common dog: the same arc, only further for Weight 8 against the dog's 10.
	var expected: float = imp.stats.throw.distance * Repellable.REFERENCE_WEIGHT / 8.0
	var dog_air_frames: int = roundi(2.0 * imp.stats.throw.time_to_peak * Engine.physics_ticks_per_second)
	var dog_stats: DemonStats = load("res://scenes/characters/demon/lust_demon_stats.tres") as DemonStats
	var shared: bool = imp.stats.throw == dog_stats.throw
	var passed: bool = guarding and counting and shared and seen.slice(0, 3) == [Imp.State.THROWN, Imp.State.STUNNED, Imp.State.COUNT] \
			and absf(thrown - expected) <= THROW_SLACK and absi(air_frames - dog_air_frames) <= SPARE_FRAMES \
			and imp.get_facing() == -1.0 and imp.get_node(^"%Bag").visible
	await remove_player(player)
	imp.queue_free()
	return report(passed, "Guarding %s, the crucifix (the dogs' throw %s): %s, thrown %.0f px (about %.0f) in %d frames (a dog: %d), then faces %+.0f with its bag out %s"
			% [guarding, shared, seen.map(func(state: Imp.State) -> String: return Imp.State.keys()[state]),
			thrown, expected, air_frames, dog_air_frames, imp.get_facing(), imp.get_node(^"%Bag").visible])


func _it_stops_the_chase() -> bool:
	_ledger.reset()
	var imp: Imp = await _add_imp(10.0)
	var player: Player = await spawn_on_floor(Vector2(BEHIND_X, FLOOR_Y))
	await _press_use()
	var chasing: bool = await wait_until(func() -> bool: return imp.get_state() == Imp.State.CHASE)
	_repel(imp, player)
	var counting: bool = await wait_until(func() -> bool: return imp.get_state() == Imp.State.COUNT)
	var back_turned: bool = signf(player.global_position.x - imp.global_position.x) == -imp.get_facing()
	await wait_frames(SPARE_FRAMES)
	var still_counting: bool = imp.get_state() == Imp.State.COUNT
	var passed: bool = chasing and counting and back_turned and still_counting
	await remove_player(player)
	imp.queue_free()
	return report(passed, "Chasing %s, the crucifix: counts %s with its back to him %s, and stays counting %s"
			% [chasing, counting, back_turned, still_counting])


## With the crucifix up all along and no room to fly off, it still lies its Stunned Time after each throw.
func _against_a_wall_each_throw_stuns_it() -> bool:
	_ledger.reset()
	var wall: StaticBody2D = make_wall(IMP_X - 140.0, IMP_X - 60.0, FLOOR_Y - 400.0, FLOOR_Y)
	var imp: Imp = await _add_imp(10.0)
	var player: Player = await spawn_on_floor(Vector2(IMP_X + 100.0, FLOOR_Y))
	var input: StandInInput = put_a_stand_in(player)
	await physics_frame
	input.crucifix_held = true
	var throws: int = 0
	var stunned: int = 0
	var shortest: int = MAX_FRAMES
	for _frame: int in HELD_FRAMES:
		var before: Imp.State = imp.get_state()
		await physics_frame
		var now: Imp.State = imp.get_state()
		if now == Imp.State.THROWN and before != now:
			throws += 1
		if before == Imp.State.STUNNED:
			stunned += 1
			if now != before:
				shortest = mini(shortest, stunned)
				stunned = 0
	var needed: int = imp.stats.get_stunned_frames()
	await remove_player(player)
	imp.queue_free()
	wall.queue_free()
	return report(throws > 1 and shortest >= needed - 1 and shortest < MAX_FRAMES,
			"Crucifix up against an imp by a wall: thrown %d times, its shortest stun %d frames (at least %d)"
			% [throws, shortest, needed - 1])


func _on_the_man_s_head_it_is_shoved_off() -> bool:
	_ledger.reset()
	var player: Player = await spawn_on_floor(Vector2(IMP_X, FLOOR_Y))
	var imp: Imp = await _add_imp(10.0, IMP_X, false)
	imp.global_position = player.global_position + Vector2(0.0, -HEAD_DROP)
	var frames_on: int = 0
	for _frame: int in HELD_FRAMES:
		await physics_frame
		if KnockOff.floor_body_of(imp) == player:
			frames_on += 1
	var down: bool = absf(imp.global_position.y - FLOOR_Y) < 2.0
	await remove_player(player)
	imp.queue_free()
	return report(down and frames_on <= MOST_ON_HEAD, "An imp dropped on the man's head: %d frames on it (at most %d), on the floor after %s"
			% [frames_on, MOST_ON_HEAD, down])


func _the_crucifix_stays_down_on_its_head() -> bool:
	_ledger.reset()
	var imps: Array[Imp] = []
	for index: int in 3:
		imps.append(await _add_imp(10.0, IMP_X + (index - 1) * 80.0))
	var player: Player = spawn_player(Vector2(IMP_X + 25.0, FLOOR_Y - HEAD_DROP))
	var input: StandInInput = put_a_stand_in(player)
	var crucifix: Crucifix = player.get_node(^"Crucifix") as Crucifix
	var frames_on: int = 0
	var raised_on: int = 0
	for frame: int in HELD_FRAMES:
		input.crucifix_held = frame % 12 != 0
		await physics_frame
		if player.is_on_a_demon():
			frames_on += 1
			if crucifix.is_raised():
				raised_on += 1
	await remove_player(player)
	for imp: Imp in imps:
		imp.queue_free()
	return report(frames_on > 0 and raised_on == 0, "Crucifix pressed over and over falling on three imps: %d frames on them, up on %d (none)"
			% [frames_on, raised_on])


## The man's crucifix touches the imp, as the crucifix's push says to its Repellable.
func _repel(imp: Imp, player: Player) -> void:
	(imp.get_node(^"%Repellable") as Repellable).repelled.emit(player.global_position)
