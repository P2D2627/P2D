# Checks the crucifix on a greed imp: it throws it off, stuns it, and leaves it counting with its back to the man.
extends "res://tests/test_imp_steal.gd"

## How far, in px, a throw may land from a dog's throw for its Weight.
const THROW_SLACK: float = 50.0


func _initialize() -> void:
	_ledger = (root.get_node(^"GameState") as GameProgress).ledger
	make_platform(0.0, 1900.0, FLOOR_Y)
	var results: Array[bool] = []
	results.append(await _it_is_thrown_stunned_and_turns_its_back())
	results.append(await _it_stops_the_chase())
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


## The man's crucifix touches the imp, as the crucifix's push says to its Repellable.
func _repel(imp: Imp, player: Player) -> void:
	(imp.get_node(^"%Repellable") as Repellable).repelled.emit(player.global_position)
