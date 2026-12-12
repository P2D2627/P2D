# Checks the stomach's look: quiet with no meal, shards and a full vortex at a bite, the vortex fading with the extra SP and with a hit, still with Reduce motion, and on beside the Charm's wave.
extends "res://tests/test_stomach.gd"

## A short hold and a fast fade, so the cases do not wait the file's 14.5 s.
const SHORT_HOLD: float = 0.5
const FAST_DECAY: float = 25.0
const HIT: float = 10.0

var _settings: GameSettings


func _initialize() -> void:
	await process_frame
	make_platform(0.0, 1900.0, FLOOR_Y)
	_progress = root.get_node(^"GameState") as GameProgress
	_settings = root.get_node(^"Settings") as GameSettings
	var was_reduced: bool = _settings.is_reduce_motion_on()
	_settings.set_reduce_motion(false)
	var results: Array[bool] = []
	results.append(await _with_no_meal_it_stays_quiet())
	results.append(await _a_bite_bursts_shards_and_fills_the_vortex())
	results.append(await _the_vortex_fades_with_the_extra_sp())
	results.append(await _a_hit_shrinks_the_vortex())
	results.append(await _with_reduce_motion_no_shards_and_a_still_vortex())
	results.append(await _the_charm_wave_and_the_vortex_show_together())
	_settings.set_reduce_motion(was_reduced)
	finish(results)


func _with_no_meal_it_stays_quiet() -> bool:
	_progress.reset()
	var man: Array = await _add_man(true)
	var player: Player = man[0]
	var look: StomachLook = _look(player)
	var quiet: bool = not look.is_processing() and not look.is_vortex_shown() and look.count_shards_out() == 0
	await _clean(player, [])
	return report(quiet, "No meal: not processing, no vortex, no shards %s" % quiet)


func _a_bite_bursts_shards_and_fills_the_vortex() -> bool:
	_progress.reset()
	var man: Array = await _add_man(true)
	var player: Player = man[0]
	var look: StomachLook = _look(player)
	await _add_imp(MAN_X + NEAR)
	await _press(man[1])
	var shards: int = look.count_shards_out()
	var amount: float = look.get_vortex_amount()
	var spin: float = look.get_vortex_spin()
	await wait_frames(ceili(look.shard_lifetime * Engine.physics_ticks_per_second) + SPARE_FRAMES)
	var shards_after: int = look.count_shards_out()
	var stopped: bool = not look.is_processing()
	var still_shown: bool = look.is_vortex_shown()
	var expected: int = look.shard_amount
	var expected_spin: float = look.spin_speed
	await _clean(player, [])
	return report(shards == expected and amount == 1.0 and spin == expected_spin and shards_after == 0
			and stopped and still_shown,
			"Bite: %d of %d shards out, vortex %.2f spinning %.2f turns/s; later %d shards, processing stopped %s, vortex on %s"
			% [shards, expected, amount, spin, shards_after, stopped, still_shown])


func _the_vortex_fades_with_the_extra_sp() -> bool:
	_progress.reset()
	var man: Array = await _add_man(true)
	var player: Player = man[0]
	var soul_points: SoulPoints = player.soul_points
	soul_points.stats = soul_points.stats.duplicate() as SoulPointsStats
	soul_points.stats.extra_hold = SHORT_HOLD
	soul_points.stats.extra_decay = FAST_DECAY
	var look: StomachLook = _look(player)
	await _add_imp(MAN_X + NEAR)
	await _press(man[1])
	var fade_frames: int = ceili(soul_points.stats.extra_max / FAST_DECAY * Engine.physics_ticks_per_second)
	await wait_frames(soul_points.stats.get_extra_hold_frames() + fade_frames / 2)
	var half: float = look.get_vortex_amount()
	var matches: bool = is_equal_approx(half, soul_points.get_extra() / soul_points.stats.extra_max)
	await wait_frames(fade_frames / 2 + SPARE_FRAMES)
	var gone: bool = not look.is_vortex_shown() and soul_points.get_extra() == 0.0
	await _clean(player, [])
	return report(half > 0.0 and half < 1.0 and matches and gone,
			"Half way through the fade the vortex is at %.2f, the extra SP's share %s; gone with them %s"
			% [half, matches, gone])


func _a_hit_shrinks_the_vortex() -> bool:
	_progress.reset()
	var man: Array = await _add_man(true)
	var player: Player = man[0]
	var look: StomachLook = _look(player)
	await _add_imp(MAN_X + NEAR)
	await _press(man[1])
	var maximum: float = player.soul_points.stats.extra_max
	player.soul_points.take_damage(HIT)
	var amount: float = look.get_vortex_amount()
	var expected: float = (maximum - HIT) / maximum
	await _clean(player, [])
	return report(is_equal_approx(amount, expected),
			"A %.0f SP hit takes the extra first: vortex at %.2f, %.2f expected" % [HIT, amount, expected])


func _with_reduce_motion_no_shards_and_a_still_vortex() -> bool:
	_progress.reset()
	_settings.set_reduce_motion(true)
	var man: Array = await _add_man(true)
	var player: Player = man[0]
	var look: StomachLook = _look(player)
	await _add_imp(MAN_X + NEAR)
	await _press(man[1])
	var shards: int = look.count_shards_out()
	var shown: bool = look.is_vortex_shown()
	var spin: float = look.get_vortex_spin()
	_settings.set_reduce_motion(false)
	await _clean(player, [])
	return report(shards == 0 and shown and spin == 0.0,
			"Reduce motion: %d shards out, vortex on %s, spinning %.2f turns/s" % [shards, shown, spin])


## Eat, swap to the Charm and use it: its wave goes out and the vortex stays on, as it was.
func _the_charm_wave_and_the_vortex_show_together() -> bool:
	_progress.reset()
	var man: Array = await _add_man(true)
	var player: Player = man[0]
	var look: StomachLook = _look(player)
	await _add_imp(MAN_X + NEAR)
	await _press(man[1])
	_progress.grant_upgrade(Charm.UPGRADE)
	var charm: Charm = player.get_node(^"Charm") as Charm
	var used: Array[int] = [0]
	charm.used.connect(func() -> void: used[0] += 1)
	var before: float = look.get_vortex_amount()
	await _press(man[1])
	var ring_on: bool = (player.get_node(^"Charm/Wave/Ring") as CanvasItem).visible
	var after: float = look.get_vortex_amount()
	await _clean(player, [])
	return report(used[0] == 1 and ring_on and _look_kept(before, after),
			"Stomach then Charm: charm used %d time(s), its ring on %s, vortex %.2f before and %.2f after"
			% [used[0], ring_on, before, after])


## Only the extra SP move it: still held whole a moment after the meal.
func _look_kept(before: float, after: float) -> bool:
	return before == 1.0 and after == before


func _look(player: Player) -> StomachLook:
	return player.get_node(^"Stomach/StomachLook") as StomachLook
