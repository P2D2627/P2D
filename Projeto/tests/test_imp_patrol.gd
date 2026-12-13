# Checks a greed imp's patrol: it walks between the ends of its patrol and counts at each, is robbed walking, and goes after a walking neighbour.
extends "res://tests/test_imp_steal.gd"

const PATROL_WIDTH: float = 400.0


func _initialize() -> void:
	_ledger = (root.get_node(^"GameState") as GameProgress).ledger
	make_platform(0.0, 1900.0, FLOOR_Y)
	var results: Array[bool] = []
	results.append(await _it_walks_its_patrol_and_counts_at_each_end())
	results.append(await _walking_it_is_robbed_from_behind())
	results.append(await _walking_it_goes_after_a_walking_neighbour())
	finish(results)


func _it_walks_its_patrol_and_counts_at_each_end() -> bool:
	_ledger.reset()
	var imp: Imp = await _add_imp(0.3)
	imp.stats.patrol_width = PATROL_WIDTH
	var counted_at: Array[float] = []
	var walked: Array[bool] = [false]
	imp.state_changed.connect(func(_from: Imp.State, to: Imp.State) -> void:
		if to == Imp.State.PATROL:
			walked[0] = true
		elif to == Imp.State.COUNT:
			counted_at.append(imp.global_position.x))
	var both: bool = await wait_until(func() -> bool: return counted_at.size() >= 2)
	var left_end: float = IMP_X - PATROL_WIDTH / 2.0
	var right_end: float = IMP_X + PATROL_WIDTH / 2.0
	var passed: bool = both and walked[0] and absf(counted_at[0] - left_end) <= Imp.ARRIVE_REACH \
			and absf(counted_at[1] - right_end) <= Imp.ARRIVE_REACH
	imp.queue_free()
	return report(passed, "A %.0f px patrol round x = %.0f: walks %s, counts at %s"
			% [PATROL_WIDTH, IMP_X, walked[0], counted_at])


func _walking_it_is_robbed_from_behind() -> bool:
	_ledger.reset()
	var imp: Imp = await _add_imp(0.3, IMP_X, true)
	imp.stats.patrol_width = 2.0 * PATROL_WIDTH
	# Far behind it once it turns right to walk.
	var player: Player = await spawn_on_floor(Vector2(IMP_X - 600.0, FLOOR_Y))
	var walking: bool = await wait_until(func() -> bool: return imp.get_state() == Imp.State.PATROL)
	player.global_position.x = imp.global_position.x - imp.get_facing() * 50.0
	await wait_frames(SPARE_FRAMES)
	await _press_use()
	var passed: bool = walking and imp.get_state() == Imp.State.ROBBED and _ledger.man_total() == imp.stats.bag
	await remove_player(player)
	var state: String = Imp.State.keys()[imp.get_state()]
	imp.queue_free()
	return report(passed, "Walking %s, Use behind it: %s, he holds %d" % [walking, state, _ledger.man_total()])


func _walking_it_goes_after_a_walking_neighbour() -> bool:
	_ledger.reset()
	var thief: Imp = await _add_imp(0.3, 600.0, true)
	thief.stats.patrol_width = PATROL_WIDTH
	thief.stats.rob_chance = 1.0
	var mark: Imp = await _add_imp(0.3, 900.0, true)
	mark.stats.patrol_width = PATROL_WIDTH
	mark.stats.patrol_speed = 40.0
	mark.stats.rob_chance = 0.0
	var seen: Array[Imp.State] = []
	var mark_when_robbed: Array[Imp.State] = []
	thief.state_changed.connect(func(_from: Imp.State, to: Imp.State) -> void:
		seen.append(to)
		if to == Imp.State.FLEE:
			mark_when_robbed.append(mark.get_state()))
	var robbed: bool = await wait_until(func() -> bool: return seen.has(Imp.State.FLEE))
	var mark_bag: int = _ledger.purse_of(mark.get_purse_id())
	var passed: bool = robbed and seen.slice(0, 4) == [Imp.State.LOOK, Imp.State.PATROL, Imp.State.SNEAK, Imp.State.FLEE] \
			and mark_when_robbed == [Imp.State.PATROL] and mark_bag == mark.stats.bag / 2
	thief.queue_free()
	mark.queue_free()
	return report(passed, "Walking behind a walking neighbour: %s, the neighbour %s when robbed, left with %d"
			% [seen.map(func(state: Imp.State) -> String: return Imp.State.keys()[state]),
			mark_when_robbed.map(func(state: Imp.State) -> String: return Imp.State.keys()[state]), mark_bag])
