# Checks the active power: the newest upgrade is active, the keys swap it round only with two, and saves keep it.
extends "res://tests/support/player_test.gd"

const FLOOR_Y: float = 600.0
const SPARE_FRAMES: int = 3
const CHARM: StringName = &"charm"
const STOMACH: StringName = &"stomach"

var _progress: GameProgress


func _initialize() -> void:
	await process_frame
	make_platform(0.0, 1900.0, FLOOR_Y)
	_progress = root.get_node(^"GameState") as GameProgress
	var results: Array[bool] = []
	results.append(_the_newest_upgrade_is_active())
	results.append(_the_wheel_goes_round_both_ways())
	results.append(await _with_one_power_the_keys_do_nothing())
	results.append(await _with_two_the_keys_swap())
	results.append(await _the_second_upgrade_turns_the_keys_on())
	results.append(await _held_in_a_talk_the_keys_do_nothing())
	results.append(_a_save_keeps_the_active_power())
	_progress.reset()
	finish(results)


func _the_newest_upgrade_is_active() -> bool:
	_progress.reset()
	var none: bool = _progress.active_power == &""
	var selected: Array[StringName] = []
	var listen: Callable = func(id: StringName) -> void: selected.append(id)
	_progress.power_selected.connect(listen)
	_progress.grant_upgrade(CHARM)
	var first: StringName = _progress.active_power
	_progress.grant_upgrade(STOMACH)
	var second: StringName = _progress.active_power
	_progress.power_selected.disconnect(listen)
	return report(none and first == CHARM and second == STOMACH and selected == [CHARM, STOMACH],
			"None at first %s; after the charm %s, after the stomach %s; told %s"
			% [none, first, second, selected])


func _the_wheel_goes_round_both_ways() -> bool:
	_progress.reset()
	_progress.grant_upgrade(CHARM)
	_progress.grant_upgrade(STOMACH)
	var seen: Array[StringName] = []
	for step: int in [1, 1, -1, -1]:
		_progress.select_power(step)
		seen.append(_progress.active_power)
	return report(seen == [CHARM, STOMACH, CHARM, STOMACH],
			"From the stomach: next, next, previous, previous gives %s" % [seen])


func _with_one_power_the_keys_do_nothing() -> bool:
	_progress.reset()
	_progress.grant_upgrade(CHARM)
	var man: Array = await _add_man()
	var swap: PowerSwap = _swap(man[0])
	var off: bool = not swap.is_physics_processing()
	var swaps: Array[int] = []
	swap.swapped.connect(func(step: int) -> void: swaps.append(step))
	await _press(man[1], 1)
	var kept: bool = _progress.active_power == CHARM and swaps.is_empty()
	await remove_player(man[0])
	return report(off and kept, "One power: the swap off %s; Next Power keeps the charm %s" % [off, kept])


func _with_two_the_keys_swap() -> bool:
	_progress.reset()
	_progress.grant_upgrade(CHARM)
	_progress.grant_upgrade(STOMACH)
	var man: Array = await _add_man()
	var swaps: Array[int] = []
	_swap(man[0]).swapped.connect(func(step: int) -> void: swaps.append(step))
	await _press(man[1], 1)
	var after_next: StringName = _progress.active_power
	await _press(man[1], -1)
	var after_previous: StringName = _progress.active_power
	await remove_player(man[0])
	return report(after_next == CHARM and after_previous == STOMACH and swaps == [1, -1],
			"Two powers, the stomach active: Next Power gives %s, Previous Power %s; swapped %s"
			% [after_next, after_previous, swaps])


func _the_second_upgrade_turns_the_keys_on() -> bool:
	_progress.reset()
	_progress.grant_upgrade(CHARM)
	var man: Array = await _add_man()
	var swap: PowerSwap = _swap(man[0])
	var before: bool = swap.is_physics_processing()
	_progress.grant_upgrade(STOMACH)
	var after: bool = swap.is_physics_processing()
	await remove_player(man[0])
	return report(not before and after, "The swap on with one power %s, with the second %s" % [before, after])


## A demon holds him still to talk: the keys wait for the talk to end, as the crucifix key does.
func _held_in_a_talk_the_keys_do_nothing() -> bool:
	_progress.reset()
	_progress.grant_upgrade(CHARM)
	_progress.grant_upgrade(STOMACH)
	var man: Array = await _add_man()
	var player: Player = man[0]
	var swaps: Array[int] = []
	_swap(player).swapped.connect(func(step: int) -> void: swaps.append(step))
	player.hold_still()
	await _press(man[1], 1)
	var in_talk: StringName = _progress.active_power
	player.let_go()
	await _press(man[1], 1)
	var after_talk: StringName = _progress.active_power
	await remove_player(player)
	return report(in_talk == STOMACH and after_talk == CHARM and swaps == [1],
			"Held in a talk, Next Power leaves %s; after it, gives %s; swapped %s" % [in_talk, after_talk, swaps])


func _a_save_keeps_the_active_power() -> bool:
	_progress.reset()
	_progress.grant_upgrade(CHARM)
	_progress.grant_upgrade(STOMACH)
	_progress.select_power(1)
	var data: Dictionary = _progress.to_save()
	_progress.from_save(data)
	var kept: StringName = _progress.active_power
	data.erase("active_power")
	_progress.from_save(data)
	var old_save: StringName = _progress.active_power
	return report(kept == CHARM and old_save == STOMACH,
			"Saved with the charm active, back with %s; a save from before the swap gives %s" % [kept, old_save])


## The man on the floor with no crucifix, driven by a stand-in: [Player, StandInInput].
func _add_man() -> Array:
	var player: Player = await spawn_on_floor(Vector2(400.0, FLOOR_Y))
	(player.get_node(^"Crucifix") as Crucifix).lose()
	var stand_in: StandInInput = put_a_stand_in(player)
	await wait_frames(SPARE_FRAMES)
	return [player, stand_in]


func _press(stand_in: StandInInput, step: int) -> void:
	stand_in.press_power(step)
	await wait_frames(SPARE_FRAMES)


func _swap(player: Player) -> PowerSwap:
	return player.get_node(^"PowerSwap") as PowerSwap
