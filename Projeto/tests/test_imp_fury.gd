# Checks a robbed greed imp's fury: it hounds the man harder, money or not, further and longer, then calms; the crucifix and the Charm still stop it.
extends "res://tests/test_imp_steal.gd"

## Ahead of the imp once it turns to him: out of its sight, and past its calm Leash but within its fury's.
const AHEAD_X: float = IMP_X + 300.0
const PAST_CALM_LEASH_X: float = IMP_X + 900.0
## Behind the furious imp running right: out of its sight ahead, within its Fury Sight Radius, and past it.
const BEHIND_NEAR_GAP: float = 250.0
const BEHIND_FAR_GAP: float = 700.0
## A short fury, so the case does not wait the file's 8 s.
const SHORT_FURY: float = 1.0
const SHORT_CHARM: float = 0.5


func _initialize() -> void:
	_fury = true
	_ledger = (root.get_node(^"GameState") as GameProgress).ledger
	make_platform(0.0, 1900.0, FLOOR_Y)
	var results: Array[bool] = []
	results.append(await _robbed_it_turns_furious_and_snatches_harder())
	results.append(await _a_man_with_no_money_is_still_hounded())
	results.append(await _it_runs_faster_past_its_calm_leash_and_keeps_on())
	results.append(await _after_fury_time_it_calms_to_the_chase())
	results.append(await _furious_it_sees_him_all_around_within_its_radius())
	results.append(await _the_crucifix_and_the_charm_still_stop_it())
	finish(results)


func _robbed_it_turns_furious_and_snatches_harder() -> bool:
	_ledger.reset()
	var imp: Imp = await _add_imp(10.0)
	var player: Player = await spawn_on_floor(Vector2(BEHIND_X, FLOOR_Y))
	var sp_before: float = player.soul_points.get_sp()
	await _press_use()
	var furious: bool = await wait_until(func() -> bool: return imp.get_state() == Imp.State.FURIOUS)
	var snatched: bool = await wait_until(func() -> bool: return imp.get_state() == Imp.State.SNATCH)
	var sp_lost: float = sp_before - player.soul_points.get_sp()
	await wait_frames(imp.stats.get_fury_snatch_frames() + 1)
	var back_at_it: bool = imp.get_state() == Imp.State.FURIOUS
	var expected: float = imp.stats.fury_snatch_damage
	await remove_player(player)
	imp.queue_free()
	return report(furious and snatched and is_equal_approx(sp_lost, expected) and back_at_it,
			"Robbed: furious %s, snatches %s, he lost %.0f SP (%.0f expected); %.1f s later furious again %s"
			% [furious, snatched, sp_lost, expected, imp.stats.fury_snatch_time, back_at_it])


func _a_man_with_no_money_is_still_hounded() -> bool:
	_ledger.reset()
	var imp: Imp = await _add_imp(10.0)
	var player: Player = await spawn_on_floor(Vector2(BEHIND_X, FLOOR_Y))
	var sp_before: float = player.soul_points.get_sp()
	await _press_use()
	_ledger.pay(_ledger.man_total(), false)
	var snatched: bool = await wait_until(func() -> bool: return imp.get_state() == Imp.State.SNATCH)
	var sp_lost: float = sp_before - player.soul_points.get_sp()
	var held: int = _ledger.man_total()
	await remove_player(player)
	imp.queue_free()
	return report(snatched and sp_lost > 0.0 and held == 0,
			"Robbed, then he spends it all: still snatched at %s, %.0f SP lost, he holds %d"
			% [snatched, sp_lost, held])


## Out of its sight, 900 px off its post: calm it gives up after 1.5 s at 700 px; furious it runs on at 560 px/s.
func _it_runs_faster_past_its_calm_leash_and_keeps_on() -> bool:
	_ledger.reset()
	var imp: Imp = await _add_imp(10.0)
	var post_x: float = imp.global_position.x
	var player: Player = await spawn_on_floor(Vector2(BEHIND_X, FLOOR_Y))
	await _press_use()
	player.global_position.x = PAST_CALM_LEASH_X
	var top_speed: Array[float] = [0.0]
	var past_leash: bool = await wait_until(func() -> bool:
		top_speed[0] = maxf(top_speed[0], absf(imp.velocity.x))
		return absf(imp.global_position.x - post_x) > imp.stats.leash)
	var state: Imp.State = imp.get_state()
	var expected_speed: float = imp.stats.fury_chase_speed
	await remove_player(player)
	imp.queue_free()
	return report(past_leash and state != Imp.State.RETURN and is_equal_approx(top_speed[0], expected_speed),
			"Him 900 px off: past its calm Leash %s, %s, at %.0f px/s (%.0f expected)"
			% [past_leash, Imp.State.keys()[state], top_speed[0], expected_speed])


func _after_fury_time_it_calms_to_the_chase() -> bool:
	_ledger.reset()
	var imp: Imp = await _add_imp(10.0)
	imp.stats.fury_time = SHORT_FURY
	var player: Player = await spawn_on_floor(Vector2(BEHIND_X, FLOOR_Y))
	await _press_use()
	player.global_position.x = AHEAD_X
	await wait_frames(imp.stats.get_fury_frames() + SPARE_FRAMES)
	var state: Imp.State = imp.get_state()
	var calm: bool = not imp.is_furious() and state != Imp.State.FURIOUS
	var damage: float = (imp.get_node(^"%Hand") as Hitbox).damage
	var expected: float = imp.stats.snatch_damage
	await remove_player(player)
	imp.queue_free()
	return report(calm and is_equal_approx(damage, expected),
			"%.1f s of fury: calm %s, %s, its hand at %.0f SP (%.0f expected)"
			% [SHORT_FURY, calm, Imp.State.keys()[state], damage, expected])


## He slips behind it: within the circle it turns to him; past it, it runs on to where it last saw him.
func _furious_it_sees_him_all_around_within_its_radius() -> bool:
	var near: bool = await _turns_to_him_behind(BEHIND_NEAR_GAP)
	var far: bool = await _turns_to_him_behind(BEHIND_FAR_GAP)
	return report(near and not far, "Behind it furious: %.0f px off it turns to him %s; %.0f px off %s"
			% [BEHIND_NEAR_GAP, near, BEHIND_FAR_GAP, far])


func _turns_to_him_behind(gap: float) -> bool:
	_ledger.reset()
	var imp: Imp = await _add_imp(10.0)
	var player: Player = await spawn_on_floor(Vector2(BEHIND_X, FLOOR_Y))
	await _press_use()
	player.global_position.x = AHEAD_X
	await wait_until(func() -> bool: return imp.get_state() == Imp.State.FURIOUS and imp.get_facing() == 1.0)
	# Out of its sight first, for its area to see him go, as he could never jump behind it at once.
	var behind: Vector2 = Vector2(imp.global_position.x - gap, FLOOR_Y)
	player.global_position.y -= 3000.0
	await wait_frames(2)
	player.global_position = behind
	player.velocity = Vector2.ZERO
	var turned: bool = await wait_until(func() -> bool: return imp.get_facing() == -1.0, SPARE_FRAMES * 4)
	await remove_player(player)
	imp.queue_free()
	return turned


func _the_crucifix_and_the_charm_still_stop_it() -> bool:
	_ledger.reset()
	var imp: Imp = await _add_imp(10.0)
	var player: Player = await spawn_on_floor(Vector2(BEHIND_X, FLOOR_Y))
	await _press_use()
	player.global_position.x = AHEAD_X
	var furious: bool = await wait_until(func() -> bool: return imp.get_state() == Imp.State.FURIOUS)
	imp.charm(SHORT_CHARM, player)
	await wait_frames(SPARE_FRAMES)
	var charmed: bool = imp.get_state() == Imp.State.CHARMED \
			and not (imp.get_node(^"%Hand") as Hitbox).is_active()
	await remove_player(player)
	imp.queue_free()
	var thrown: bool = await _thrown_while_furious()
	return report(furious and charmed and thrown,
			"Furious %s; charmed, its hand off %s; the crucifix throws it %s" % [furious, charmed, thrown])


func _thrown_while_furious() -> bool:
	_ledger.reset()
	var imp: Imp = await _add_imp(10.0)
	var player: Player = await spawn_on_floor(Vector2(BEHIND_X, FLOOR_Y))
	await _press_use()
	player.global_position.x = AHEAD_X
	await wait_until(func() -> bool: return imp.get_state() == Imp.State.FURIOUS)
	(imp.get_node(^"%Repellable") as Repellable).repelled.emit(player.global_position)
	await wait_frames(1)
	var thrown: bool = imp.get_state() == Imp.State.THROWN
	await remove_player(player)
	imp.queue_free()
	return thrown
