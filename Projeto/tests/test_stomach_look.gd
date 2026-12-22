# Checks the stomach's look: quiet with no meal, a still copy of the eaten imp until his mouth shuts on eat's frame 4,
# its coins and shards then, the shards stopping once they are out, none with Reduce motion, and no vortex on his belly
# (taken out on 15/12).
extends "res://tests/test_stomach.gd"

## The eat frame where his mouth shuts on the meal.
const MOUTH_SHUT_FRAME: int = 4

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
	results.append(await _the_meal_stays_until_his_mouth_shuts())
	results.append(await _its_coins_show_once_it_goes())
	results.append(await _a_bite_bursts_shards_and_no_vortex())
	results.append(await _with_reduce_motion_no_shards())
	_settings.set_reduce_motion(was_reduced)
	finish(results)


func _with_no_meal_it_stays_quiet() -> bool:
	_progress.reset()
	var man: Array = await _add_man(true)
	var player: Player = man[0]
	var look: StomachLook = _look(player)
	var quiet: bool = (not look.is_processing() and look.count_shards_out() == 0
			and look.get_meal_copy() == null)
	await _clean(player, [])
	return report(quiet, "No meal: not processing, no shards, no copy %s" % quiet)


func _the_meal_stays_until_his_mouth_shuts() -> bool:
	_progress.reset()
	var man: Array = await _add_man(true)
	var player: Player = man[0]
	var look: StomachLook = _look(player)
	var sprite: AnimatedSprite2D = player.get_node(^"Sprite") as AnimatedSprite2D
	var imp: Imp = await _add_imp(MAN_X + NEAR)
	var art_at: Vector2 = (imp.get_node(^"%Art") as Node2D).global_position
	await _press(man[1])
	var copy: Node2D = look.get_meal_copy()
	var stays_put: bool = copy != null and copy.visible and copy.global_position.is_equal_approx(art_at)
	var open_frames_kept: bool = true
	var shut_frame: int = -1
	for frame: int in ceili(_stomach(player).stats.bite_time * Engine.physics_ticks_per_second) + SPARE_FRAMES:
		await process_frame
		var there: bool = look.get_meal_copy() != null
		if sprite.frame < MOUTH_SHUT_FRAME and not there:
			open_frames_kept = false
		if not there:
			shut_frame = sprite.frame
			break
	await _clean(player, [])
	return report(stays_put and open_frames_kept and shut_frame == MOUTH_SHUT_FRAME,
			"Meal: a still copy where the imp was %s; kept while the mouth is open %s; gone on eat frame %d (wants %d)"
			% [stays_put, open_frames_kept, shut_frame, MOUTH_SHUT_FRAME])


func _a_bite_bursts_shards_and_no_vortex() -> bool:
	_progress.reset()
	var man: Array = await _add_man(true)
	var player: Player = man[0]
	var look: StomachLook = _look(player)
	await _add_imp(MAN_X + NEAR)
	await _press(man[1])
	var shards_at_bite: int = look.count_shards_out()
	while look.get_meal_copy() != null:
		await process_frame
	var shards: int = look.count_shards_out()
	var no_vortex: bool = look.get_node_or_null(^"Vortex") == null
	await wait_frames(ceili(look.shard_lifetime * Engine.physics_ticks_per_second) + SPARE_FRAMES)
	var shards_after: int = look.count_shards_out()
	var stopped: bool = not look.is_processing()
	var expected: int = look.shard_amount
	await _clean(player, [])
	return report(shards_at_bite == 0 and shards == expected and shards_after == 0 and stopped and no_vortex,
			"Bite: %d shards while the mouth is open, %d of %d once it shuts; later %d, processing stopped %s; no vortex %s"
			% [shards_at_bite, shards, expected, shards_after, stopped, no_vortex])


func _with_reduce_motion_no_shards() -> bool:
	_progress.reset()
	_settings.set_reduce_motion(true)
	var man: Array = await _add_man(true)
	var player: Player = man[0]
	var look: StomachLook = _look(player)
	await _add_imp(MAN_X + NEAR)
	await _press(man[1])
	var shards: int = 0
	while look.get_meal_copy() != null:
		await process_frame
		shards = maxi(shards, look.count_shards_out())
	_settings.set_reduce_motion(false)
	await _clean(player, [])
	return report(shards == 0, "Reduce motion: %d shards out" % shards)


func _look(player: Player) -> StomachLook:
	return player.get_node(^"Stomach/StomachLook") as StomachLook


func _its_coins_show_once_it_goes() -> bool:
	_progress.reset()
	var man: Array = await _add_man(true)
	var player: Player = man[0]
	var look: StomachLook = _look(player)
	await _add_imp(MAN_X + NEAR)
	await _press(man[1])
	var hidden_while_open: bool = true
	var dropped: int = 0
	while look.get_meal_copy() != null:
		var coins: Array[Coin] = _coins()
		dropped = maxi(dropped, coins.size())
		for coin: Coin in coins:
			hidden_while_open = (hidden_while_open and not coin.is_visible_in_tree()
					and not coin.can_process())
		await process_frame
	await physics_frame
	var coins_after: Array[Coin] = _coins()
	var shown_after: bool = not coins_after.is_empty()
	for coin: Coin in coins_after:
		shown_after = shown_after and coin.is_visible_in_tree() and coin.can_process()
	await _clean(player, [])
	return report(dropped > 0 and hidden_while_open and shown_after,
			"Its coins: %d dropped, hidden and not to be picked while the mouth is open %s; shown once it shuts %s"
			% [dropped, hidden_while_open, shown_after])


func _coins() -> Array[Coin]:
	var coins: Array[Coin] = []
	for child: Node in root.get_children():
		if child is Coin and not child.is_queued_for_deletion():
			coins.append(child as Coin)
	return coins
