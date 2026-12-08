# Checks the extra SP that eating a demon gives, apart from the SP, and how they fade.
extends "res://tests/support/base_test.gd"

const STATS: SoulPointsStats = preload("res://scenes/characters/player/soul_points_stats.tres")
## How far a faded value may be from the expected one.
const TOLERANCE: float = 0.05


func _initialize() -> void:
	await process_frame
	var results: Array[bool] = []
	results.append(_the_stats_file_gives_25_for_10_s_then_fade_1_per_second())
	results.append(_eating_gives_25_extra_and_leaves_the_sp())
	results.append(_eating_again_refills_and_never_stacks())
	results.append(_hits_take_the_extra_first())
	results.append(_a_hit_inside_the_extra_still_says_damaged())
	results.append(_healing_never_touches_the_extra())
	results.append(_once_run_out_eating_does_nothing())
	results.append(await _the_extra_fades_to_none_and_stops())
	results.append(await _the_extra_fades_during_the_pause_after_a_hit())
	results.append(await _the_extra_holds_whole_before_it_fades())
	quit(1 if results.has(false) else 0)


func _the_stats_file_gives_25_for_10_s_then_fade_1_per_second() -> bool:
	return _report(STATS.extra_max == 25.0 and STATS.extra_hold == 10.0 and STATS.extra_decay == 1.0,
			"Stats file: extra max %.1f, hold %.1f s, decay %.1f" % [STATS.extra_max, STATS.extra_hold, STATS.extra_decay])


func _eating_gives_25_extra_and_leaves_the_sp() -> bool:
	var soul_points: SoulPoints = _new_soul_points(_test_stats())
	soul_points.take_damage(40.0)
	soul_points.feed()
	return _report_both(soul_points, 60.0, 25.0, "Ate at 60 SP")


func _eating_again_refills_and_never_stacks() -> bool:
	var soul_points: SoulPoints = _new_soul_points(_test_stats())
	soul_points.feed()
	soul_points.take_damage(10.0)
	soul_points.feed()
	soul_points.feed()
	return _report_both(soul_points, 100.0, 25.0, "Ate, hit for 10, ate twice")


func _hits_take_the_extra_first() -> bool:
	var soul_points: SoulPoints = _new_soul_points(_test_stats())
	soul_points.feed()
	soul_points.take_damage(30.0)
	return _report_both(soul_points, 95.0, 0.0, "Hit for 30 with 100 SP and 25 extra")


func _a_hit_inside_the_extra_still_says_damaged() -> bool:
	var soul_points: SoulPoints = _new_soul_points(_test_stats())
	soul_points.feed()
	var heard: Array[float] = []
	soul_points.damaged.connect(func(amount: float) -> void: heard.append(amount))
	soul_points.take_damage(10.0)
	var sp: float = soul_points.get_sp()
	var extra: float = soul_points.get_extra()
	soul_points.queue_free()
	return _report(heard == [10.0] and sp == 100.0 and extra == 15.0,
			"Hit for 10 inside the extra: damaged %s, %.1f SP, %.1f extra" % [heard, sp, extra])


func _healing_never_touches_the_extra() -> bool:
	var soul_points: SoulPoints = _new_soul_points(_test_stats())
	soul_points.feed()
	soul_points.take_damage(35.0)
	soul_points.heal(50.0)
	return _report_both(soul_points, 100.0, 0.0, "Healed 50 after a hit for 35 with 25 extra")


func _once_run_out_eating_does_nothing() -> bool:
	var soul_points: SoulPoints = _new_soul_points(_test_stats())
	soul_points.take_damage(100.0)
	soul_points.feed()
	return _report_both(soul_points, 0.0, 0.0, "Ate once run out")


## 25 SP/s takes the 25 extra to none in 1 s; one more second must leave them there.
func _the_extra_fades_to_none_and_stops() -> bool:
	var stats: SoulPointsStats = _test_stats()
	stats.extra_decay = 25.0
	var soul_points: SoulPoints = _new_soul_points(stats)
	await physics_frame
	soul_points.feed()
	await _wait_physics_frames(Engine.physics_ticks_per_second / 2)
	var half: float = soul_points.get_extra()
	await _wait_physics_frames(Engine.physics_ticks_per_second * 3 / 2)
	return _report_both(soul_points, 100.0, 0.0,
			"Fading 25 SP/s (%.2f extra after 0.5 s)" % half, absf(half - 12.5) <= TOLERANCE)


## A hit pauses regeneration, never the fade: 25 - 5 = 20, then 1 s at 10 SP/s gives 10.
func _the_extra_fades_during_the_pause_after_a_hit() -> bool:
	var stats: SoulPointsStats = _test_stats()
	stats.extra_decay = 10.0
	var soul_points: SoulPoints = _new_soul_points(stats)
	await physics_frame
	soul_points.feed()
	soul_points.take_damage(5.0)
	await _wait_physics_frames(Engine.physics_ticks_per_second)
	return _report_both(soul_points, 100.0, 10.0, "Fading 10 SP/s for 1 s after a hit to 20 extra")


## A 1 s hold at 25 SP/s: whole after 1 s, half after 1.5 s; eating again holds it whole again.
func _the_extra_holds_whole_before_it_fades() -> bool:
	var stats: SoulPointsStats = _test_stats()
	stats.extra_hold = 1.0
	stats.extra_decay = 25.0
	var soul_points: SoulPoints = _new_soul_points(stats)
	await physics_frame
	soul_points.feed()
	await _wait_physics_frames(Engine.physics_ticks_per_second)
	var held: float = soul_points.get_extra()
	await _wait_physics_frames(Engine.physics_ticks_per_second / 2)
	var faded: float = soul_points.get_extra()
	soul_points.feed()
	await _wait_physics_frames(Engine.physics_ticks_per_second / 2)
	return _report_both(soul_points, 100.0, 25.0,
			"Held 1 s (%.2f), faded 0.5 s (%.2f), ate and waited 0.5 s" % [held, faded],
			held == 25.0 and absf(faded - 12.5) <= TOLERANCE)


func _wait_physics_frames(count: int) -> void:
	for i: int in count:
		await physics_frame


## 100 Max SP, 25 extra fading 1 SP/s at once and no regeneration, so only the fade moves anything.
func _test_stats() -> SoulPointsStats:
	var stats: SoulPointsStats = SoulPointsStats.new()
	stats.max_sp = 100.0
	stats.low_threshold = 25.0
	stats.regen_delay = 3.0
	stats.regen_start_per_second = 0.0
	stats.regen_top_per_second = 0.0
	stats.extra_max = 25.0
	stats.extra_hold = 0.0
	stats.extra_decay = 1.0
	return stats


func _new_soul_points(stats: SoulPointsStats) -> SoulPoints:
	var soul_points: SoulPoints = SoulPoints.new()
	soul_points.stats = stats
	root.add_child(soul_points)
	return soul_points


func _report_both(soul_points: SoulPoints, sp: float, extra: float, what: String,
		also_passed: bool = true) -> bool:
	var got_sp: float = soul_points.get_sp()
	var got_extra: float = soul_points.get_extra()
	soul_points.queue_free()
	return _report(also_passed and absf(got_sp - sp) <= TOLERANCE and absf(got_extra - extra) <= TOLERANCE,
			"%s: %.2f SP and %.2f extra, expected %.2f and %.2f" % [what, got_sp, got_extra, sp, extra])


func _report(passed: bool, what: String) -> bool:
	print("%s  %s" % ["PASS" if passed else "FAIL", what])
	return passed
