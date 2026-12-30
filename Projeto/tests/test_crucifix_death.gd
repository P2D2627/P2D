extends "res://tests/support/menu_test.gd"

const FLOOR_LEFT: float = -2000.0
const FLOOR_RIGHT: float = 2000.0
const START: Vector2 = Vector2(0.0, -2.0)
const SETTLE_FRAMES: int = 3
const HOLD_FRAMES: int = 30
const RESTART_MARGIN: int = 120
const SHORT_USE_TIME: float = 0.2
const SHORT_COOLDOWN_TIME: float = 0.4
const SOUNDS_PATH: NodePath = ^"CrucifixSounds"


func _initialize() -> void:
	await process_frame
	var results: Array[bool] = []
	results.append(await _the_level_starts_over_with_it_down_and_ready())
	make_platform(FLOOR_LEFT, FLOOR_RIGHT)
	results.append(await _dying_lowers_it(false))
	results.append(await _dying_lowers_it(true))
	results.append(await _dying_stops_its_sound())
	results.append(await _dead_a_press_raises_nothing_and_says_nothing())
	results.append(await _dead_its_cooldown_never_ends())
	await wait_for_the_sounds_to_stop()
	finish(results)


func _the_level_starts_over_with_it_down_and_ready() -> bool:
	var main: Node = await new_main_in_a_level()
	var level: Level = level_in(main) as Level
	var crucifix: Crucifix = await crucifix_on_the_floor(main)
	if level == null or crucifix == null:
		await remove_main(main)
		return report(false, "The level starts over: there was no level with a crucifix in it")
	await _raise(level.player)
	var up_before: bool = crucifix.is_raised()
	var level_id: int = level.get_instance_id()
	var frames: int = ceili(level.restart_delay * Engine.physics_ticks_per_second) + RESTART_MARGIN
	level.player.die()
	var up_dead: bool = crucifix.is_raised()
	var restarted: bool = await wait_until(func() -> bool:
		var now: Node = level_in(main)
		return now != null and now.get_instance_id() != level_id, frames)
	var next: Crucifix = await crucifix_on_the_floor(main) if restarted else null
	if next == null:
		await remove_main(main)
		return report(false, "The level starts over: restarted %s, with no crucifix" % restarted)
	var ready: bool = next.get_phase() == Crucifix.Phase.READY
	var charge: float = next.get_charge()
	var full: float = next.stats.max_use_time
	await _raise(next.player)
	var goes_up: bool = next.is_raised()
	await remove_main(main)
	return report(up_before and not up_dead and ready and is_equal_approx(charge, full) and goes_up,
			("The level starts over: up before %s, up once dead %s; then ready %s, with %.2f s of "
			+ "charge out of %.2f, and a press raises it %s")
			% [up_before, up_dead, ready, charge, full, goes_up])


func _dying_lowers_it(toggles: bool) -> bool:
	var what: String = "Dying with it up, set to %s" % ["toggle" if toggles else "hold"]
	settings.set_crucifix_toggle(toggles)
	var player: Player = await spawn_on_floor(START)
	if player == null:
		return report(false, "%s: the player never landed" % what)
	var crucifix: Crucifix = _crucifix_of(player)
	await _raise(player)
	var up_before: bool = crucifix.is_raised()
	player.die()
	var up_at_once: bool = crucifix.is_raised()
	var up_later: bool = await wait_until(crucifix.is_raised, HOLD_FRAMES)
	await remove_player(player)
	settings.set_crucifix_toggle(GameSettings.DEFAULT_CRUCIFIX_TOGGLE)
	return report(up_before and not up_at_once and not up_later,
			"%s: up before %s, up as he dies %s, up in the %d frames after %s"
			% [what, up_before, up_at_once, HOLD_FRAMES, up_later])


func _dying_stops_its_sound() -> bool:
	var player: Player = await spawn_on_floor(START)
	if player == null:
		return report(false, "Its sound: the player never landed")
	var sounds: CrucifixSounds = _crucifix_of(player).get_node(SOUNDS_PATH) as CrucifixSounds
	sounds.raise_sound = null
	await _raise(player)
	var before: bool = sounds.hold.playing
	player.die()
	await wait_frames(SETTLE_FRAMES)
	var after: bool = sounds.hold.playing
	await remove_player(player)
	return report(before and not after,
			"Its sound plays while it is up %s, and once he is dead %s" % [before, after])


func _dead_a_press_raises_nothing_and_says_nothing() -> bool:
	var player: Player = await spawn_on_floor(START)
	if player == null:
		return report(false, "Pressed once dead: the player never landed")
	var crucifix: Crucifix = _crucifix_of(player)
	var heard: Array[StringName] = []
	crucifix.raised.connect(func() -> void: heard.append(&"raised"))
	crucifix.refused.connect(func() -> void: heard.append(&"refused"))
	player.die()
	var shown_as_blocked: bool = crucifix.is_blocked()
	await _raise(player)
	await wait_frames(HOLD_FRAMES)
	await remove_player(player)
	return report(heard.is_empty() and not shown_as_blocked,
			"Pressed once he is dead: signals %s; the HUD shows it as blocked %s"
			% [heard, shown_as_blocked])


func _dead_its_cooldown_never_ends() -> bool:
	var player: Player = await spawn_on_floor(START)
	if player == null:
		return report(false, "Its cooldown: the player never landed")
	var crucifix: Crucifix = _crucifix_of(player)
	var short: CrucifixStats = crucifix.stats.duplicate() as CrucifixStats
	short.max_use_time = SHORT_USE_TIME
	short.cooldown_time = SHORT_COOLDOWN_TIME
	crucifix.stats = short
	var ends: Array[int] = [0]
	crucifix.cooldown_finished.connect(func() -> void: ends[0] += 1)
	await _raise(player)
	var ran_out: bool = await wait_until(func() -> bool:
		return crucifix.get_phase() == Crucifix.Phase.COOLDOWN)
	player.die()
	await wait_frames(2 * ceili(SHORT_COOLDOWN_TIME * Engine.physics_ticks_per_second))
	await remove_player(player)
	return report(ran_out and ends[0] == 0,
			"Dying in its cooldown: it ran out %s, and the cooldown ended %d time(s) once he was dead"
			% [ran_out, ends[0]])


func _raise(player: Player) -> void:
	put_a_stand_in(player).crucifix_held = true
	await wait_frames(SETTLE_FRAMES)


func _crucifix_of(player: Player) -> Crucifix:
	return player.get_node(^"Crucifix") as Crucifix
