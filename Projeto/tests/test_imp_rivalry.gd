# Checks greed imps robbing each other: one sneaks at a neighbour's back, feigns if caught, and they argue once found out.
extends "res://tests/test_imp.gd"

## Where the thief and its neighbour count, both facing right: the neighbour's back to the thief.
const THIEF_X: float = 800.0
const MARK_X: float = 1000.0

var _ledger: CoinLedger


func _initialize() -> void:
	_ledger = (root.get_node(^"GameState") as GameProgress).ledger
	make_platform(0.0, 1900.0, FLOOR_Y)
	var results: Array[bool] = []
	results.append(await _it_robs_a_neighbour_s_back_and_flees())
	results.append(await _caught_it_feigns_and_goes_back())
	results.append(await _found_out_they_argue_blind_to_the_man())
	finish(results)


func _it_robs_a_neighbour_s_back_and_flees() -> bool:
	var pair: Array[Imp] = await _add_pair(10.0)
	var thief: Imp = pair[0]
	var mark: Imp = pair[1]
	var seen: Array[Imp.State] = _watch(thief)
	var back: bool = await wait_until(func() -> bool: return seen.has(Imp.State.FLEE) \
			and thief.get_state() == Imp.State.COUNT)
	var thief_bag: int = _ledger.purse_of(thief.get_purse_id())
	var mark_bag: int = _ledger.purse_of(mark.get_purse_id())
	var off_post: float = absf(thief.global_position.x - THIEF_X)
	var passed: bool = back and seen.slice(0, 4) == [Imp.State.LOOK, Imp.State.SNEAK, Imp.State.FLEE, Imp.State.COUNT] \
			and thief_bag == thief.stats.bag + mark.stats.bag / 2 and mark_bag == mark.stats.bag / 2 and off_post <= 4.0
	_free(pair)
	return report(passed, "A neighbour's back ahead: %s; its bag %d, the neighbour's %d, %.0f px off its post"
			% [_names(seen), thief_bag, mark_bag, off_post])


func _caught_it_feigns_and_goes_back() -> bool:
	var pair: Array[Imp] = await _add_pair(10.0)
	var thief: Imp = pair[0]
	var mark: Imp = pair[1]
	var seen: Array[Imp.State] = _watch(thief)
	var sneaking: bool = await wait_until(func() -> bool: return thief.get_state() == Imp.State.SNEAK)
	mark.turn_round()
	var back: bool = await wait_until(func() -> bool: return seen.has(Imp.State.FEIGN) \
			and thief.get_state() == Imp.State.COUNT)
	var mark_bag: int = _ledger.purse_of(mark.get_purse_id())
	var passed: bool = sneaking and back and seen.slice(0, 5) \
			== [Imp.State.LOOK, Imp.State.SNEAK, Imp.State.FEIGN, Imp.State.RETURN, Imp.State.COUNT] \
			and mark_bag == mark.stats.bag
	_free(pair)
	return report(passed, "The neighbour turns on it mid-sneak: %s; the neighbour keeps %d"
			% [_names(seen), mark_bag])


func _found_out_they_argue_blind_to_the_man() -> bool:
	var pair: Array[Imp] = await _add_pair(3.0)
	var thief: Imp = pair[0]
	var mark: Imp = pair[1]
	var arguing: bool = await wait_until(func() -> bool:
			return thief.get_state() == Imp.State.ARGUE and mark.get_state() == Imp.State.ARGUE)
	var face_to_face: bool = thief.get_facing() == 1.0 and mark.get_facing() == -1.0
	# The man well inside the thief's sight while they argue.
	var player: Player = await spawn_on_floor(Vector2(THIEF_X + 300.0, FLOOR_Y))
	await wait_frames(SPARE_FRAMES)
	var blind: bool = thief.get_state() == Imp.State.ARGUE and mark.get_state() == Imp.State.ARGUE
	var done: bool = await wait_until(func() -> bool:
			return thief.get_state() != Imp.State.ARGUE and mark.get_state() != Imp.State.ARGUE)
	await remove_player(player)
	_free(pair)
	return report(arguing and face_to_face and blind and done,
			"Robbed, the neighbour turns and finds out: they argue %s face to face %s, blind to the man %s, then stop %s"
			% [arguing, face_to_face, blind, done])


## The thief, counting 0.3 s and always tempted, and its neighbour ahead, counting mark_count s and never tempted.
func _add_pair(mark_count: float) -> Array[Imp]:
	_ledger.reset()
	var thief: Imp = await _add_imp(0.3, THIEF_X)
	thief.stats.rob_chance = 1.0
	var mark: Imp = await _add_imp(mark_count, MARK_X)
	mark.stats.rob_chance = 0.0
	return [thief, mark]


## The states imp goes through from now on.
func _watch(imp: Imp) -> Array[Imp.State]:
	var seen: Array[Imp.State] = []
	imp.state_changed.connect(func(_from: Imp.State, to: Imp.State) -> void: seen.append(to))
	return seen


func _names(states: Array[Imp.State]) -> Array:
	return states.map(func(state: Imp.State) -> String: return Imp.State.keys()[state])


func _free(imps: Array[Imp]) -> void:
	for imp: Imp in imps:
		imp.queue_free()
