# Checks a robbed greed imp: it chases the man while he has money, snatches a coin and SP, never grabs, and goes back.
extends "res://tests/test_imp_steal.gd"


func _initialize() -> void:
	_ledger = (root.get_node(^"GameState") as GameProgress).ledger
	make_platform(0.0, 1900.0, FLOOR_Y)
	var results: Array[bool] = []
	results.append(await _robbed_it_chases_and_snatches_a_coin())
	results.append(await _it_never_grabs_a_man_low_on_sp())
	results.append(await _out_of_its_leash_it_gives_up_and_goes_back())
	results.append(await _a_man_with_no_money_is_not_chased())
	finish(results)


func _robbed_it_chases_and_snatches_a_coin() -> bool:
	_ledger.reset()
	var imp: Imp = await _add_imp(10.0)
	var player: Player = await spawn_on_floor(Vector2(BEHIND_X, FLOOR_Y))
	var sp_before: float = player.soul_points.get_sp()
	await _press_use()
	var chased: bool = await wait_until(func() -> bool: return imp.get_state() == Imp.State.CHASE)
	var snatched: bool = await wait_until(func() -> bool: return imp.get_state() == Imp.State.SNATCH)
	var held: int = _ledger.man_total()
	var purse: int = _ledger.purse_of(_imp_id(imp))
	var sp_lost: float = sp_before - player.soul_points.get_sp()
	var passed: bool = chased and snatched and held == imp.stats.bag - imp.stats.snatch_value \
			and purse == imp.stats.snatch_value and is_equal_approx(sp_lost, imp.stats.snatch_damage)
	await remove_player(player)
	imp.queue_free()
	return report(passed, "Robbed: chases %s, snatches %s; he holds %d, its purse %d, he lost %.0f SP"
			% [chased, snatched, held, purse, sp_lost])


func _it_never_grabs_a_man_low_on_sp() -> bool:
	_ledger.reset()
	var imp: Imp = await _add_imp(10.0)
	var player: Player = await spawn_on_floor(Vector2(BEHIND_X, FLOOR_Y))
	await _press_use()
	player.soul_points.take_damage(player.soul_points.get_sp() - 2.0)
	var snatched: bool = await wait_until(func() -> bool: return imp.get_state() == Imp.State.SNATCH)
	var grabbed: bool = player.is_grabbed()
	var sp: float = player.soul_points.get_sp()
	await remove_player(player)
	imp.queue_free()
	return report(snatched and not grabbed and sp == 0.0,
			"Man at 2 SP: snatched %s, grabbed %s, SP left %.0f" % [snatched, grabbed, sp])


func _out_of_its_leash_it_gives_up_and_goes_back() -> bool:
	_ledger.reset()
	var post_x: float = 1500.0
	var imp: Imp = await _add_imp(10.0, post_x)
	var player: Player = await spawn_on_floor(Vector2(post_x - (IMP_X - BEHIND_X), FLOOR_Y))
	await _press_use()
	var chased: bool = await wait_until(func() -> bool: return imp.get_state() == Imp.State.CHASE)
	# Out of its sight, past its Leash: it runs to where it last saw him, then gives up.
	player.global_position.x = post_x - imp.stats.leash - 300.0
	var returned: bool = await wait_until(func() -> bool: return imp.get_state() == Imp.State.RETURN)
	var counting: bool = await wait_until(func() -> bool: return imp.get_state() == Imp.State.COUNT)
	var off_post: float = absf(imp.global_position.x - post_x)
	var facing: float = imp.get_facing()
	await remove_player(player)
	imp.queue_free()
	return report(chased and returned and counting and off_post <= 4.0 and facing == 1.0,
			"Man past its leash: chases %s, gives up %s, counts again %s, %.0f px off its post, facing %+.0f"
			% [chased, returned, counting, off_post, facing])


func _a_man_with_no_money_is_not_chased() -> bool:
	_ledger.reset()
	var imp: Imp = await _add_imp(10.0)
	var player: Player = await spawn_on_floor(Vector2(BEHIND_X, FLOOR_Y))
	await _press_use()
	_ledger.pay(_ledger.man_total(), false)
	await wait_frames(imp.stats.get_robbed_frames() + SPARE_FRAMES)
	var state: Imp.State = imp.get_state()
	await remove_player(player)
	imp.queue_free()
	return report(state == Imp.State.GUARD, "Robbed, then he spends it all: %s" % Imp.State.keys()[state])


## The name of the imp's purse in the ledger, as the imp makes it.
func _imp_id(imp: Imp) -> StringName:
	return StringName(str(imp.get_path()))
