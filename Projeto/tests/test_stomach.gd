# Checks the demon's stomach: off without the upgrade, eats the nearest imp ahead, holds him still, fills him and digests.
extends "res://tests/support/player_test.gd"

const IMP_SCENE: PackedScene = preload("res://scenes/characters/demon/imp/imp.tscn")
const FLOOR_Y: float = 600.0
const MAN_X: float = 400.0
## Within the 110 px reach ahead of him, and past it.
const NEAR: float = 60.0
const NEARER: float = 40.0
const FAR: float = 250.0
## Frames for a press, and past a time, for the stomach to answer.
const SPARE_FRAMES: int = 3
## A short digestion, so the cases do not wait the file's 20 s.
const SHORT_DIGEST: float = 1.0

var _progress: GameProgress


func _initialize() -> void:
	await process_frame
	make_platform(0.0, 1900.0, FLOOR_Y)
	_progress = root.get_node(^"GameState") as GameProgress
	var results: Array[bool] = []
	results.append(await _without_the_upgrade_it_does_nothing())
	results.append(await _it_eats_the_imp_ahead_and_fills_him())
	results.append(await _a_bite_holds_him_still_and_unhurt_then_full())
	results.append(await _it_waits_for_digestion_before_the_next_meal())
	results.append(await _a_bite_at_nothing_costs_no_digestion())
	results.append(await _behind_him_or_past_its_reach_it_misses())
	results.append(await _it_eats_the_nearest_of_two())
	results.append(await _with_the_charm_active_it_keeps_quiet_and_digests_on())
	results.append(await _held_in_a_talk_it_does_not_bite())
	results.append(await _a_bite_and_a_miss_each_play_their_own_sound())
	await wait_for_the_sounds_to_stop()
	finish(results)


## Nothing ahead: the miss alone. An imp ahead: the chomp alone. A press while digesting: neither.
func _a_bite_and_a_miss_each_play_their_own_sound() -> bool:
	_progress.reset()
	var man: Array = await _add_man(true)
	var player: Player = man[0]
	var stomach: Stomach = _stomach(player)
	var chomp: AudioStreamPlayer = stomach.get_node_or_null(^"%ChompSound") as AudioStreamPlayer
	var miss: AudioStreamPlayer = stomach.get_node_or_null(^"%MissSound") as AudioStreamPlayer
	if chomp == null or miss == null or chomp.stream == null or miss.stream == null:
		await _clean(player, [])
		return report(false, "The stomach has no ChompSound and MissSound with sounds to play")
	var quiet: bool = not chomp.playing and not miss.playing
	await _press(man[1])
	var missed: bool = miss.playing and not chomp.playing
	await wait_frames(stomach.stats.get_miss_frames())
	miss.stop()
	await _add_imp(MAN_X + NEAR)
	await _press(man[1])
	var chomped: bool = chomp.playing and not miss.playing
	await wait_frames(stomach.stats.get_bite_frames())
	chomp.stop()
	await _press(man[1])
	var digesting: bool = stomach.get_digest_left() > 0.0 and not chomp.playing and not miss.playing
	var set_up: Array[String] = [chomp.stream.resource_path.get_file(), chomp.bus,
			miss.stream.resource_path.get_file(), miss.bus]
	await _clean(player, [])
	return report(quiet and missed and chomped and digesting
			and set_up == ["stomach_chomp.wav", "PlayerChomp", "stomach_chomp_miss.wav", "PlayerChompMiss"],
			"Bite sounds %s: quiet before %s, miss alone %s, chomp alone %s, neither while digesting %s"
			% [set_up, quiet, missed, chomped, digesting])


## A demon holds him still to talk: the crucifix key bites nothing until the talk ends.
func _held_in_a_talk_it_does_not_bite() -> bool:
	_progress.reset()
	var man: Array = await _add_man(true)
	var player: Player = man[0]
	var imp: Imp = await _add_imp(MAN_X + NEAR)
	player.hold_still()
	await _press(man[1])
	var kept: bool = is_instance_valid(imp)
	player.let_go()
	await _press(man[1])
	var eaten_after: bool = not is_instance_valid(imp)
	await _clean(player, [imp])
	return report(kept and eaten_after, "Held in a talk, imp %d px ahead: kept %s; after the talk eaten %s"
			% [NEAR, kept, eaten_after])


func _without_the_upgrade_it_does_nothing() -> bool:
	_progress.reset()
	var man: Array = await _add_man(false)
	var player: Player = man[0]
	var imp: Imp = await _add_imp(MAN_X + NEAR)
	await _press(man[1])
	var stomach: Stomach = _stomach(player)
	var kept: bool = is_instance_valid(imp)
	var off: bool = not stomach.monitoring and not stomach.is_physics_processing()
	await _clean(player, [imp])
	return report(kept and off, "No upgrade, imp %d px ahead: still there %s, stomach off %s"
			% [NEAR, kept, off])


func _it_eats_the_imp_ahead_and_fills_him() -> bool:
	_progress.reset()
	var man: Array = await _add_man(true)
	var player: Player = man[0]
	var imp: Imp = await _add_imp(MAN_X + NEAR)
	var eaten: Array[Node2D] = []
	_stomach(player).bit.connect(func(target: Node2D) -> void: eaten.append(target))
	await _press(man[1])
	var meals: int = _moral().get_meal_count()
	var passed: bool = eaten.size() == 1 and eaten[0] == imp and not is_instance_valid(imp) \
			and player.soul_points.get_extra() > 0.0 and player.soul_points.get_sp() == 100.0 and meals == 1
	var extra: float = player.soul_points.get_extra()
	await _clean(player, [])
	return report(passed, "Imp %d px ahead: eaten %s, %.1f extra SP, %d meal(s) on his record"
			% [NEAR, eaten.size() == 1, extra, meals])


## 0.45 s still and unhurt, then 0.8 of the speed and 0.85 of the jump until 3 s from the meal.
func _a_bite_holds_him_still_and_unhurt_then_full() -> bool:
	_progress.reset()
	var man: Array = await _add_man(true)
	var player: Player = man[0]
	var stats: StomachStats = _stomach(player).stats
	await _add_imp(MAN_X + NEAR)
	await _press(man[1])
	var biting: bool = player.get_speed_multiplier() == 0.0 and player.is_jump_blocked() \
			and (player.get_node(^"Hurtbox") as Hurtbox).is_invulnerable()
	await wait_frames(stats.get_bite_frames())
	var full: bool = is_equal_approx(player.get_speed_multiplier(), stats.full_speed) \
			and is_equal_approx(player.get_jump_height_multiplier(), stats.full_jump) \
			and not player.is_jump_blocked()
	await wait_frames(stats.get_full_frames() - stats.get_bite_frames())
	var back: bool = player.get_speed_multiplier() == 1.0 and player.get_jump_height_multiplier() == 1.0
	await _clean(player, [])
	return report(biting and full and back,
			"Bite: still and unhurt %s; then full %s; %.1f s after the meal back to normal %s"
			% [biting, full, stats.full_time, back])


func _it_waits_for_digestion_before_the_next_meal() -> bool:
	_progress.reset()
	var man: Array = await _add_man(true)
	var player: Player = man[0]
	var stomach: Stomach = _stomach(player)
	stomach.stats = stomach.stats.duplicate() as StomachStats
	stomach.stats.digest_time = SHORT_DIGEST
	var heard: Array[int] = [0]
	stomach.digested.connect(func() -> void: heard[0] += 1)
	await _add_imp(MAN_X + NEAR)
	await _press(man[1])
	var second: Imp = await _add_imp(MAN_X + NEAR)
	await _press(man[1])
	var kept_while_digesting: bool = is_instance_valid(second)
	await wait_frames(stomach.stats.get_digest_frames())
	var digested: bool = heard[0] == 1 and stomach.get_digest_left() == 0.0
	await _press(man[1])
	var eaten_after: bool = not is_instance_valid(second)
	await _clean(player, [second])
	return report(kept_while_digesting and digested and eaten_after,
			"Second imp while digesting kept %s; digested after %.1f s %s; then eaten %s"
			% [kept_while_digesting, SHORT_DIGEST, digested, eaten_after])


func _a_bite_at_nothing_costs_no_digestion() -> bool:
	_progress.reset()
	var man: Array = await _add_man(true)
	var player: Player = man[0]
	var stomach: Stomach = _stomach(player)
	var miss_time: float = stomach.stats.miss_time
	var heard: Array[int] = [0]
	stomach.missed.connect(func() -> void: heard[0] += 1)
	await _press(man[1])
	var still: bool = player.get_speed_multiplier() == 0.0
	await wait_frames(stomach.stats.get_miss_frames())
	var free_again: bool = player.get_speed_multiplier() == 1.0 and stomach.can_bite() \
			and stomach.get_digest_left() == 0.0
	var meals: int = _moral().get_meal_count()
	await _clean(player, [])
	return report(heard[0] == 1 and still and free_again and meals == 0,
			"Bite at nothing: missed %d, still %s, %.2f s later free to bite again %s, %d meals"
			% [heard[0], still, miss_time, free_again, meals])


func _behind_him_or_past_its_reach_it_misses() -> bool:
	_progress.reset()
	var man: Array = await _add_man(true)
	var player: Player = man[0]
	var behind: Imp = await _add_imp(MAN_X - NEAR)
	var far: Imp = await _add_imp(MAN_X + FAR)
	var heard: Array[int] = [0]
	_stomach(player).missed.connect(func() -> void: heard[0] += 1)
	await _press(man[1])
	var kept: bool = is_instance_valid(behind) and is_instance_valid(far)
	await _clean(player, [behind, far])
	return report(heard[0] == 1 and kept, "Imps %d px behind and %d px ahead: missed %d, both kept %s"
			% [NEAR, FAR, heard[0], kept])


func _it_eats_the_nearest_of_two() -> bool:
	_progress.reset()
	var man: Array = await _add_man(true)
	var player: Player = man[0]
	var farther: Imp = await _add_imp(MAN_X + NEAR)
	var nearer: Imp = await _add_imp(MAN_X + NEARER)
	await _press(man[1])
	var nearer_eaten: bool = not is_instance_valid(nearer)
	var farther_kept: bool = is_instance_valid(farther)
	await _clean(player, [farther])
	return report(nearer_eaten and farther_kept, "Imps %d and %d px ahead: the nearer eaten %s, the other kept %s"
			% [NEARER, NEAR, nearer_eaten, farther_kept])


## With the charm too, only the active power eats; digestion goes on while the charm is active.
func _with_the_charm_active_it_keeps_quiet_and_digests_on() -> bool:
	_progress.reset()
	var man: Array = await _add_man(true)
	var player: Player = man[0]
	# Only the stomach is under test: the charm's own press is test_charm's.
	player.get_node(^"Charm").free()
	var stomach: Stomach = _stomach(player)
	var heard: Array[int] = [0]
	stomach.missed.connect(func() -> void: heard[0] += 1)
	_progress.grant_upgrade(&"charm")
	var imp: Imp = await _add_imp(MAN_X + NEAR)
	await _press(man[1])
	var quiet: bool = is_instance_valid(imp) and heard[0] == 0 and not stomach.is_active()
	_progress.select_power(1)
	await _press(man[1])
	var eaten: bool = not is_instance_valid(imp)
	_progress.select_power(1)
	var left: float = stomach.get_digest_left()
	await wait_frames(SPARE_FRAMES * 10)
	var digesting_on: bool = stomach.get_digest_left() < left
	await _clean(player, [imp])
	return report(quiet and eaten and digesting_on,
			"Charm active: imp kept and no bite %s; stomach active: eaten %s; charm active again, digests on %s"
			% [quiet, eaten, digesting_on])


## The man facing right, driven by a stand-in, with the stomach when given_it: [Player, StandInInput].
func _add_man(given_it: bool) -> Array:
	if given_it:
		_progress.grant_upgrade(Stomach.UPGRADE)
	var player: Player = await spawn_on_floor(Vector2(MAN_X, FLOOR_Y))
	# In a level the first upgrade takes the crucifix, which answers the same key.
	(player.get_node(^"Crucifix") as Crucifix).lose()
	player.face(1.0)
	var stand_in: StandInInput = put_a_stand_in(player)
	await wait_frames(SPARE_FRAMES)
	return [player, stand_in]


func _add_imp(x: float) -> Imp:
	var imp: Imp = IMP_SCENE.instantiate() as Imp
	# Headless nothing is drawn, so its on-screen switch would keep it stopped.
	imp.get_node(^"OnScreen").free()
	imp.stats = imp.stats.duplicate() as ImpStats
	imp.stats.patrol_width = 0.0
	imp.stats.count_time_min = 30.0
	imp.stats.count_time_max = 30.0
	imp.position = Vector2(x, FLOOR_Y)
	root.add_child(imp)
	await wait_frames(SPARE_FRAMES)
	return imp


func _press(stand_in: StandInInput) -> void:
	stand_in.crucifix_held = true
	await wait_frames(SPARE_FRAMES)
	stand_in.crucifix_held = false


func _moral() -> GameMoral:
	return root.get_node(^"Moral") as GameMoral


func _stomach(player: Player) -> Stomach:
	return player.get_node(^"Stomach") as Stomach


## Takes the man, what is left of the imps and the coins they dropped out of the room.
func _clean(player: Player, imps: Array) -> void:
	for imp: Variant in imps:
		if is_instance_valid(imp):
			(imp as Node).queue_free()
	for child: Node in root.get_children():
		if child is Coin:
			child.queue_free()
	await remove_player(player)
	await wait_frames(1)
