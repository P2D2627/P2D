extends "res://tests/support/player_test.gd"

const START_RADIUS: float = 60.0


func _initialize() -> void:
	var results: Array[bool] = []
	results.append(_without_the_charm_a_press_is_refused())
	results.append(_a_blocked_press_is_ignored_and_starts_nothing())
	results.append(_the_wave_spreads_from_the_body_to_the_radius_then_ends())
	results.append(_a_press_while_recharging_is_refused_until_recharge_time_is_over())
	results.append(_the_wave_reaches_only_what_its_front_has_passed())
	finish(results)


func _without_the_charm_a_press_is_refused() -> bool:
	var rules: CharmRules = CharmRules.new(CharmStats.new(), START_RADIUS)
	var press: CharmRules.Press = rules.press(false, false)
	return report(press == CharmRules.Press.REFUSED and not rules.is_spreading()
			and rules.is_ready(),
			"Without the charm a press is %s (REFUSED is %d), spreading %s, ready %s"
			% [press, CharmRules.Press.REFUSED, rules.is_spreading(), rules.is_ready()])


func _a_blocked_press_is_ignored_and_starts_nothing() -> bool:
	var rules: CharmRules = CharmRules.new(CharmStats.new(), START_RADIUS)
	var with_charm: CharmRules.Press = rules.press(true, true)
	var without_charm: CharmRules.Press = rules.press(false, true)
	return report(with_charm == CharmRules.Press.IGNORED
			and without_charm == CharmRules.Press.IGNORED
			and not rules.is_spreading() and rules.is_ready(),
			"Blocked, a press is %s with the charm and %s without (IGNORED is %d), spreading %s, ready %s"
			% [with_charm, without_charm, CharmRules.Press.IGNORED, rules.is_spreading(),
			rules.is_ready()])


func _the_wave_spreads_from_the_body_to_the_radius_then_ends() -> bool:
	var stats: CharmStats = CharmStats.new()
	var rules: CharmRules = CharmRules.new(stats, START_RADIUS)
	var press: CharmRules.Press = rules.press(true, false)
	var first: float = rules.get_wave_radius()
	for frame: int in stats.get_spread_frames():
		rules.advance()
	var last: float = rules.get_wave_radius()
	var spreading_at_last: bool = rules.is_spreading()
	rules.advance()
	return report(press == CharmRules.Press.USED and is_equal_approx(first, START_RADIUS)
			and is_equal_approx(last, stats.radius) and spreading_at_last
			and not rules.is_spreading() and rules.get_wave_radius() == 0.0,
			"Used %s; the wave starts at %.1f px (want %.1f), is %.1f px after %d frames (want %.1f), "
			% [press == CharmRules.Press.USED, first, START_RADIUS, last,
			stats.get_spread_frames(), stats.radius]
			+ "and a frame later spreads %s" % rules.is_spreading())


func _a_press_while_recharging_is_refused_until_recharge_time_is_over() -> bool:
	var stats: CharmStats = CharmStats.new()
	var rules: CharmRules = CharmRules.new(stats, START_RADIUS)
	rules.press(true, false)
	var recharge_at_use: float = rules.get_recharge_left()
	var again: CharmRules.Press = rules.press(true, false)
	var frames: int = 0
	var recharged: bool = false
	while not recharged and frames <= stats.get_recharge_frames():
		recharged = rules.advance()
		frames += 1
	var after: CharmRules.Press = rules.press(true, false)
	return report(again == CharmRules.Press.REFUSED and recharged
			and frames == stats.get_recharge_frames() and after == CharmRules.Press.USED
			and is_equal_approx(recharge_at_use, stats.recharge_time),
			"A press right after the use is %s (REFUSED is %d); ready again after %d frames (want %d), "
			% [again, CharmRules.Press.REFUSED, frames, stats.get_recharge_frames()]
			+ "%.2f s left at the use (want %.2f), and the next press is %s (USED is %d)"
			% [recharge_at_use, stats.recharge_time, after, CharmRules.Press.USED])


func _the_wave_reaches_only_what_its_front_has_passed() -> bool:
	var stats: CharmStats = CharmStats.new()
	var rules: CharmRules = CharmRules.new(stats, START_RADIUS)
	rules.press(true, false)
	var at_start: Array[bool] = [rules.reaches(START_RADIUS), rules.reaches(START_RADIUS + 1.0)]
	var half: int = floori(stats.get_spread_frames() / 2.0)
	for frame: int in half:
		rules.advance()
	var halfway: Array[bool] = [rules.reaches(rules.get_wave_radius()), rules.reaches(stats.radius)]
	for frame: int in stats.get_spread_frames() - half:
		rules.advance()
	var at_end: bool = rules.reaches(stats.radius)
	rules.advance()
	var after: bool = rules.reaches(0.0)
	return report(at_start == [true, false] and halfway == [true, false] and at_end and not after,
			"At the start reaches %s px: %s; halfway its front and the radius: %s; "
			% [[START_RADIUS, START_RADIUS + 1.0], at_start, halfway]
			+ "at the end the radius: %s; once over, 0 px: %s" % [at_end, after])
