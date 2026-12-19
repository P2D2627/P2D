# Checks stealing from a greed imp: the Use key behind its back while it counts takes the whole bag.
extends "res://tests/test_imp.gd"

## Where the man stands behind the imp facing right: his body overlaps the reach behind its back.
const BEHIND_X: float = IMP_X - 50.0
## Frames the Use key is held.
const PRESS_FRAMES: int = 2

var _ledger: CoinLedger


func _initialize() -> void:
	_ledger = (root.get_node(^"GameState") as GameProgress).ledger
	make_platform(0.0, 1900.0, FLOOR_Y)
	var results: Array[bool] = []
	results.append(await _behind_it_the_use_key_takes_the_bag())
	results.append(await _behind_one_facing_left_the_use_key_takes_the_bag())
	results.append(await _seen_it_keeps_its_bag())
	results.append(await _too_far_behind_nothing_is_taken())
	results.append(await _its_squeal_turns_the_imps_near_it())
	results.append(await _an_empty_bag_cannot_be_robbed_again())
	results.append(await _behind_it_the_steal_key_shows())
	results.append(await _robbing_it_plays_the_steal_sound())
	finish(results)


func _behind_it_the_steal_key_shows() -> bool:
	_ledger.reset()
	var imp: Imp = await _add_imp(10.0)
	var key: CanvasItem = imp.get_node_or_null(^"%StealKey") as CanvasItem
	if key == null:
		imp.queue_free()
		return report(false, "The imp has no StealKey to show over it")
	var alone: bool = key.visible
	var player: Player = await spawn_on_floor(Vector2(BEHIND_X, FLOOR_Y))
	await wait_frames(SPARE_FRAMES)
	var behind: bool = key.visible
	player.global_position.x = IMP_X - 400.0
	await wait_frames(SPARE_FRAMES)
	var far: bool = key.visible
	player.global_position.x = BEHIND_X
	await wait_frames(SPARE_FRAMES)
	await _press_use()
	var robbed: bool = imp.get_state() == Imp.State.ROBBED
	var after: bool = key.visible
	await remove_player(player)
	imp.queue_free()
	return report(not alone and behind and not far and robbed and not after,
			"Steal key: alone %s, behind it %s, 400 px off %s, after the theft %s (robbed %s)"
			% [alone, behind, far, after, robbed])


func _behind_it_the_use_key_takes_the_bag() -> bool:
	_ledger.reset()
	var imp: Imp = await _add_imp(10.0)
	var player: Player = await spawn_on_floor(Vector2(BEHIND_X, FLOOR_Y))
	var robbed_of: Array[int] = []
	imp.robbed.connect(func(value: int) -> void: robbed_of.append(value))
	var facing_at_chase: Array[float] = []
	imp.state_changed.connect(func(_from: Imp.State, to: Imp.State) -> void:
		if to == Imp.State.CHASE:
			facing_at_chase.append(imp.get_facing()))
	await _press_use()
	var squealing: bool = imp.get_state() == Imp.State.ROBBED and not imp.get_node(^"%Bag").visible
	var held: int = _ledger.man_total()
	await wait_frames(imp.stats.get_robbed_frames() + SPARE_FRAMES)
	var turned: bool = facing_at_chase.slice(0, 1) == [-1.0]
	var passed: bool = squealing and turned and robbed_of == [imp.stats.bag] \
			and held == imp.stats.bag and _ledger.sources(1) == CoinLedger.STOLEN
	await remove_player(player)
	imp.queue_free()
	return report(passed, "Behind it, Use: squeals %s, then faces him and chases %s, he took %d (stolen %s)"
			% [squealing, turned, held, _ledger.sources(1) == CoinLedger.STOLEN])


func _behind_one_facing_left_the_use_key_takes_the_bag() -> bool:
	_ledger.reset()
	var imp: Imp = await _add_imp(10.0, IMP_X, true)
	var player: Player = await spawn_on_floor(Vector2(IMP_X + 50.0, FLOOR_Y))
	await _press_use()
	var passed: bool = imp.get_state() == Imp.State.ROBBED and _ledger.man_total() == imp.stats.bag
	await remove_player(player)
	imp.queue_free()
	return report(passed, "Behind one facing left, Use: %s, he holds %d"
			% [Imp.State.keys()[imp.get_state()], _ledger.man_total()])


func _seen_it_keeps_its_bag() -> bool:
	_ledger.reset()
	var imp: Imp = await _add_imp(10.0)
	var player: Player = await spawn_on_floor(Vector2(IMP_X + 100.0, FLOOR_Y))
	await wait_frames(SPARE_FRAMES)
	await _press_use()
	var passed: bool = imp.get_state() == Imp.State.GUARD and _ledger.man_total() == 0
	await remove_player(player)
	imp.queue_free()
	return report(passed, "In front of it, Use: %s, he holds %d"
			% [Imp.State.keys()[imp.get_state()], _ledger.man_total()])


func _too_far_behind_nothing_is_taken() -> bool:
	_ledger.reset()
	var imp: Imp = await _add_imp(10.0)
	var player: Player = await spawn_on_floor(Vector2(IMP_X - 150.0, FLOOR_Y))
	await _press_use()
	var passed: bool = imp.get_state() == Imp.State.COUNT and _ledger.man_total() == 0
	await remove_player(player)
	imp.queue_free()
	return report(passed, "150 px behind it, Use: %s, he holds %d"
			% [Imp.State.keys()[imp.get_state()], _ledger.man_total()])


func _its_squeal_turns_the_imps_near_it() -> bool:
	_ledger.reset()
	var imp: Imp = await _add_imp(10.0)
	var near: Imp = await _add_imp(10.0, IMP_X + 300.0)
	var far: Imp = await _add_imp(10.0, IMP_X + 900.0)
	var player: Player = await spawn_on_floor(Vector2(BEHIND_X, FLOOR_Y))
	await _press_use()
	var passed: bool = near.get_state() == Imp.State.GUARD and near.get_facing() == -1.0 \
			and far.get_state() == Imp.State.COUNT
	await remove_player(player)
	for each: Imp in [imp, near, far]:
		each.queue_free()
	return report(passed, "Robbed beside two imps: the one 300 px off %s facing %+.0f, the one 900 px off %s"
			% [Imp.State.keys()[near.get_state()], near.get_facing(), Imp.State.keys()[far.get_state()]])


func _an_empty_bag_cannot_be_robbed_again() -> bool:
	_ledger.reset()
	var imp: Imp = await _add_imp(10.0)
	var player: Player = await spawn_on_floor(Vector2(BEHIND_X, FLOOR_Y))
	await _press_use()
	# He spends it at once, so it does not chase him; past its sight on the right, it turns right and counts again.
	_ledger.pay(_ledger.man_total(), false)
	var held: int = _ledger.man_total()
	player.global_position.x = IMP_X + 600.0
	await wait_frames(imp.stats.get_robbed_frames() + imp.stats.get_guard_frames() + 2 * SPARE_FRAMES)
	var counting: bool = imp.get_state() == Imp.State.COUNT
	player.global_position.x = BEHIND_X
	await wait_frames(SPARE_FRAMES)
	await _press_use()
	var passed: bool = counting and imp.get_state() == Imp.State.COUNT and _ledger.man_total() == held \
			and not imp.get_node(^"%Bag").visible
	await remove_player(player)
	imp.queue_free()
	return report(passed, "Robbed, counting again %s, Use behind it once more: %s, he holds %d (had %d), bag shown %s"
			% [counting, Imp.State.keys()[imp.get_state()], _ledger.man_total(), held, imp.get_node(^"%Bag").visible])


func _robbing_it_plays_the_steal_sound() -> bool:
	_ledger.reset()
	var imp: Imp = await _add_imp(10.0)
	var sound: AudioStreamPlayer2D = imp.get_node_or_null(^"%StealSound") as AudioStreamPlayer2D
	var player: Player = await spawn_on_floor(Vector2(BEHIND_X, FLOOR_Y))
	var quiet_before: bool = sound != null and not sound.playing
	await _press_use()
	var playing: bool = sound != null and sound.playing
	await remove_player(player)
	imp.queue_free()
	return report(quiet_before and playing, "Robbed: steal sound found %s, quiet before %s, playing after %s"
			% [sound != null, quiet_before, playing])


func _press_use() -> void:
	Input.action_press(&"interact")
	await wait_frames(PRESS_FRAMES)
	Input.action_release(&"interact")
	await physics_frame
