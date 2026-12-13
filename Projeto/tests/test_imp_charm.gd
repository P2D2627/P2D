# Checks a charmed greed imp: still, staring at the man, its bag out to be taken from any side, then counting again.
extends "res://tests/test_imp_steal.gd"

## Ahead of the imp facing right: in its sight, past Steal Reach, and within it.
const AHEAD_FAR_X: float = IMP_X + 150.0
const AHEAD_NEAR_X: float = IMP_X + 60.0
## Behind the imp facing right, past Steal Reach, inside the sight it gets when it turns to him.
const BEHIND_FAR_X: float = IMP_X - 300.0
## A short charm, so the cases do not wait the Charm's 8 s.
const SHORT_CHARM: float = 0.5


func _initialize() -> void:
	_ledger = (root.get_node(^"GameState") as GameProgress).ledger
	make_platform(0.0, 1900.0, FLOOR_Y)
	var results: Array[bool] = []
	results.append(await _a_guarding_imp_charmed_shows_its_bag_and_is_robbed_from_the_front())
	results.append(await _it_stares_still_at_him_then_counts_and_sees_him())
	results.append(await _charmed_mid_chase_it_stops_and_snatches_nothing())
	results.append(await _the_man_s_charm_reaches_it())
	finish(results)


## The man ahead makes it hide its bag; charmed, it shows it, and Use within Steal Reach takes it, not from further.
func _a_guarding_imp_charmed_shows_its_bag_and_is_robbed_from_the_front() -> bool:
	_ledger.reset()
	var imp: Imp = await _add_imp(10.0)
	var player: Player = await spawn_on_floor(Vector2(AHEAD_FAR_X, FLOOR_Y))
	await wait_frames(SPARE_FRAMES)
	var hidden: bool = imp.get_state() == Imp.State.GUARD and not _bag_shown(imp)
	imp.charm(SHORT_CHARM * 4.0, player)
	await physics_frame
	var shown: bool = imp.get_state() == Imp.State.CHARMED and _bag_shown(imp) \
			and (imp.get_node(^"%Art") as CanvasItem).modulate == imp.charmed_tint
	await _press_use()
	var kept_far: bool = _ledger.man_total() == 0 and imp.get_state() == Imp.State.CHARMED
	player.global_position.x = AHEAD_NEAR_X
	await wait_frames(SPARE_FRAMES)
	await _press_use()
	var taken: bool = imp.get_state() == Imp.State.ROBBED and _ledger.man_total() == imp.stats.bag \
			and (imp.get_node(^"%Art") as CanvasItem).modulate == Color.WHITE
	await remove_player(player)
	imp.queue_free()
	return report(hidden and shown and kept_far and taken,
			("Guarding, bag hidden %s; charmed, bag out and tinted %s; Use %d px ahead takes nothing %s; "
			+ "%d px ahead takes the bag %s") % [hidden, shown, AHEAD_FAR_X - IMP_X, kept_far,
			AHEAD_NEAR_X - IMP_X, taken])


## Charmed with the man behind it: turns to him and stays put; when it ends it counts, sees him and guards.
func _it_stares_still_at_him_then_counts_and_sees_him() -> bool:
	_ledger.reset()
	var imp: Imp = await _add_imp(10.0)
	var player: Player = await spawn_on_floor(Vector2(BEHIND_FAR_X, FLOOR_Y))
	await wait_frames(SPARE_FRAMES)
	var states: Array[String] = []
	imp.state_changed.connect(func(_from: Imp.State, to: Imp.State) -> void:
		states.append(Imp.State.keys()[to]))
	var x: float = imp.global_position.x
	imp.charm(SHORT_CHARM, player)
	await wait_frames(SPARE_FRAMES)
	var staring: bool = imp.get_facing() == -1.0 and imp.is_charmed()
	await wait_frames(roundi(SHORT_CHARM * Engine.physics_ticks_per_second))
	var still: bool = absf(imp.global_position.x - x) < 1.0
	var passed: bool = staring and still and states == ["CHARMED", "COUNT", "GUARD"] and not imp.is_charmed()
	await remove_player(player)
	imp.queue_free()
	return report(passed, "Charmed with him %d px behind: turned to him %s, kept its place %s, then %s"
			% [IMP_X - BEHIND_FAR_X, staring, still, states])


## Robbed from behind, it chases; charmed, it stops with its hand off, and he keeps his money.
func _charmed_mid_chase_it_stops_and_snatches_nothing() -> bool:
	_ledger.reset()
	var imp: Imp = await _add_imp(10.0)
	var player: Player = await spawn_on_floor(Vector2(BEHIND_X, FLOOR_Y))
	await _press_use()
	# Away from its hand, so it runs after him instead of snatching at once.
	player.global_position.x = BEHIND_FAR_X
	await wait_frames(imp.stats.get_robbed_frames() + SPARE_FRAMES)
	var chasing: bool = imp.get_state() == Imp.State.CHASE and imp.velocity.x != 0.0
	var held: int = _ledger.man_total()
	imp.charm(SHORT_CHARM * 2.0, player)
	await wait_frames(SPARE_FRAMES)
	var hand: Hitbox = imp.get_node(^"%Hand") as Hitbox
	var stopped: bool = imp.get_state() == Imp.State.CHARMED and not hand.is_active() and imp.velocity.x == 0.0
	await wait_frames(roundi(SHORT_CHARM * Engine.physics_ticks_per_second))
	var kept: bool = _ledger.man_total() == held
	await remove_player(player)
	imp.queue_free()
	return report(chasing and stopped and kept,
			"Chasing %s; charmed, stopped with its hand off %s; he keeps his %d %s"
			% [chasing, stopped, held, kept])


## His own Charm, used with the crucifix key: its wave reaches the imp, which takes the charm instead of ignoring it.
func _the_man_s_charm_reaches_it() -> bool:
	_ledger.reset()
	var progress: GameProgress = root.get_node(^"GameState") as GameProgress
	progress.reset()
	progress.grant_upgrade(Charm.UPGRADE)
	var imp: Imp = await _add_imp(10.0)
	var player: Player = await spawn_on_floor(Vector2(BEHIND_FAR_X, FLOOR_Y))
	(player.get_node(^"Crucifix") as Crucifix).lose()
	var stand_in: StandInInput = put_a_stand_in(player)
	await wait_frames(SPARE_FRAMES)
	stand_in.crucifix_held = true
	await wait_frames(SPARE_FRAMES)
	stand_in.crucifix_held = false
	var charmed: bool = await wait_until(func() -> bool: return imp.get_state() == Imp.State.CHARMED)
	await remove_player(player)
	imp.queue_free()
	progress.reset()
	return report(charmed, "His charm %d px away: the imp charmed %s" % [IMP_X - BEHIND_FAR_X, charmed])


func _bag_shown(imp: Imp) -> bool:
	return (imp.get_node(^"%Bag") as CanvasItem).visible
