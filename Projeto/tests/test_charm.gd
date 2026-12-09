extends "res://tests/support/player_test.gd"

const DOG_SCENE: PackedScene = preload("res://scenes/characters/demon/demon.tscn")
const GLUTTON_SCENE: PackedScene = preload("res://scenes/characters/demon/glutton/glutton.tscn")
const UNAVAILABLE_SOUND: String = "res://assets/audio/sfx/upgrade_unavail.wav"
const CHARM_NODE: NodePath = ^"Charm"
const CRUCIFIX_NODE: NodePath = ^"Crucifix"
const GRAB_ESCAPE_NODE: NodePath = ^"GrabEscape"
const AIR_Y: float = -400.0
const AIR_SPEED: float = 300.0
const DROP_HEIGHT: float = 40.0
const SHORT_CHARM_TIME: float = 1.0
const RAISE_FRAMES: int = 3
const FLOOR_HALF_WIDTH: float = 2000.0
const SPAWN_Y: float = -2.0
const NEAR_X: float = 200.0
const SECOND_X: float = 450.0
const FAR_X: float = 1000.0
const CHASE_X: float = 300.0
const GRAB_X: float = 150.0
const LOW_SP: float = 1.0
const WAIT_FRAMES: int = 600
const SPREAD_MARGIN_FRAMES: int = 2
const CHARM_TIME_TOLERANCE_FRAMES: int = 2
const STILL_TOLERANCE: float = 1.0
const RECHARGE_CHECK_FRAMES: int = 30

var _progress: GameProgress


func _initialize() -> void:
	await process_frame
	_progress = root.get_node_or_null(^"GameState") as GameProgress
	var results: Array[bool] = []
	results.append(await _without_the_charm_a_press_is_refused_and_charms_nobody())
	results.append(await _with_the_crucifix_the_press_raises_it_and_the_charm_stays_quiet())
	results.append(await _a_chasing_dog_in_reach_stops_and_stares_until_charm_time_ends())
	results.append(await _the_wave_charms_the_near_dog_first_and_never_the_far_one())
	results.append(await _a_pouring_glutton_stops_pouring_and_walks_on_after())
	results.append(await _a_grabbed_man_is_freed_and_the_dog_stays_charmed())
	results.append(await _a_man_grabbed_by_a_dog_the_wave_reaches_later_goes_free())
	results.append(await _a_charmed_dog_holds_back_its_back_bite_until_the_charm_ends())
	results.append(await _a_dog_charmed_in_the_air_keeps_going_until_it_lands())
	results.append(await _a_press_while_recharging_is_refused())
	results.append(await _it_recharges_on_time_and_stops_drawing_after())
	results.append(await _held_still_in_a_talk_a_press_is_ignored())
	results.append(await _a_dead_man_s_press_is_ignored())
	results.append(await _with_the_stomach_active_the_charm_keeps_quiet_and_recharges())
	_progress.reset()
	finish(results)


func _without_the_charm_a_press_is_refused_and_charms_nobody() -> bool:
	var ground: StaticBody2D = make_platform(-FLOOR_HALF_WIDTH, FLOOR_HALF_WIDTH)
	var man: Player = await _spawn_man(false)
	var stand_in: StandInInput = put_a_stand_in(man)
	var charm: Charm = man.get_node(CHARM_NODE) as Charm
	var dog: Demon = await _spawn_dog(NEAR_X)
	var counts: Dictionary[StringName, int] = _count_presses(charm)
	var sound: AudioStreamPlayer = charm.get_node(^"%UnavailableSound") as AudioStreamPlayer
	await _press(stand_in)
	await physics_frame
	var playing: bool = sound.playing
	await wait_frames(charm.stats.get_spread_frames() + SPREAD_MARGIN_FRAMES)
	var sound_path: String = sound.stream.resource_path if sound.stream != null else ""
	var charmed: bool = dog.is_charmed()
	var passed: bool = counts[&"refused"] == 1 and counts[&"used"] == 0 and not charmed \
			and playing and sound_path == UNAVAILABLE_SOUND
	await _clear([ground, dog], man)
	return report(passed,
			"Without the charm: refused %d, used %d, the dog charmed %s, the refusal plays %s (%s)"
			% [counts[&"refused"], counts[&"used"], charmed, playing, sound_path])


func _with_the_crucifix_the_press_raises_it_and_the_charm_stays_quiet() -> bool:
	var ground: StaticBody2D = make_platform(-FLOOR_HALF_WIDTH, FLOOR_HALF_WIDTH)
	var man: Player = await _spawn_man(false, true)
	var stand_in: StandInInput = put_a_stand_in(man)
	var charm: Charm = man.get_node(CHARM_NODE) as Charm
	var crucifix: Crucifix = man.get_node(CRUCIFIX_NODE) as Crucifix
	var counts: Dictionary[StringName, int] = _count_presses(charm)
	await _press(stand_in)
	await wait_frames(RAISE_FRAMES)
	var raised: bool = crucifix.get_phase() == Crucifix.Phase.RAISED
	stand_in.crucifix_held = false
	await _clear([ground], man)
	return report(raised and counts[&"used"] == 0 and counts[&"refused"] == 0,
			"With the crucifix: raised %s; the charm used %d, refused %d"
			% [raised, counts[&"used"], counts[&"refused"]])


func _a_chasing_dog_in_reach_stops_and_stares_until_charm_time_ends() -> bool:
	var ground: StaticBody2D = make_platform(-FLOOR_HALF_WIDTH, FLOOR_HALF_WIDTH)
	var man: Player = await _spawn_man(true)
	var stand_in: StandInInput = put_a_stand_in(man)
	var charm: Charm = man.get_node(CHARM_NODE) as Charm
	var dog: Demon = await _spawn_dog(CHASE_X)
	var chasing: bool = await wait_until(
			func() -> bool: return dog.get_state() == Demon.State.CHASE, WAIT_FRAMES)
	var sp: float = man.soul_points.get_sp()
	await _press(stand_in)
	var charmed: bool = await wait_until(
			func() -> bool: return dog.get_state() == Demon.State.CHARMED,
			charm.stats.get_spread_frames() + SPREAD_MARGIN_FRAMES)
	var x: float = dog.global_position.x
	var frames: int = 0
	var moved: float = 0.0
	var faced_him: bool = true
	while dog.get_state() == Demon.State.CHARMED and frames <= WAIT_FRAMES:
		await physics_frame
		frames += 1
		moved = maxf(moved, absf(dog.global_position.x - x))
		if dog.get_state() == Demon.State.CHARMED:
			faced_him = faced_him \
					and dog.get_facing() == signf(man.global_position.x - dog.global_position.x)
	var after: Demon.State = dog.get_state()
	var want: int = roundi(charm.stats.charm_time * Engine.physics_ticks_per_second)
	var unhurt: bool = man.soul_points.get_sp() >= sp and not man.is_grabbed()
	var hunts_again: bool = after in [Demon.State.CHASE, Demon.State.RETREAT]
	await _clear([ground, dog], man)
	return report(chasing and charmed and moved <= STILL_TOLERANCE and faced_him and unhurt
			and absi(frames - want) <= CHARM_TIME_TOLERANCE_FRAMES and hunts_again,
			"Chasing %s, charmed %s; still within %.1f px (%.1f), facing him %s, man unhurt %s; "
			% [chasing, charmed, STILL_TOLERANCE, moved, faced_him, unhurt]
			+ "charmed %d frames (want %d), then %s"
			% [frames, want, Demon.State.keys()[after]])


func _the_wave_charms_the_near_dog_first_and_never_the_far_one() -> bool:
	var ground: StaticBody2D = make_platform(-FLOOR_HALF_WIDTH, FLOOR_HALF_WIDTH)
	var man: Player = await _spawn_man(true)
	var stand_in: StandInInput = put_a_stand_in(man)
	var charm: Charm = man.get_node(CHARM_NODE) as Charm
	var near: Demon = await _spawn_dog(NEAR_X)
	var second: Demon = await _spawn_dog(SECOND_X)
	var far: Demon = await _spawn_dog(FAR_X)
	var charmed_on: Dictionary[Demon, int] = {}
	for dog: Demon in [near, second, far]:
		dog.state_changed.connect(func(_previous: Demon.State, current: Demon.State) -> void:
			if current == Demon.State.CHARMED and not charmed_on.has(dog):
				charmed_on[dog] = Engine.get_physics_frames())
	var pressed_on: int = await _press(stand_in)
	await wait_frames(charm.stats.get_spread_frames() + SPREAD_MARGIN_FRAMES)
	var last: int = pressed_on + charm.stats.get_spread_frames()
	var near_on: int = charmed_on.get(near, -1)
	var second_on: int = charmed_on.get(second, -1)
	var far_charmed: bool = charmed_on.has(far) or far.is_charmed()
	var passed: bool = near_on >= pressed_on and second_on > near_on and second_on <= last \
			and not far_charmed
	await _clear([ground, near, second, far], man)
	return report(passed,
			"Pressed on frame %d: the dog %.0f px away charmed on %d, the one %.0f px away on %d "
			% [pressed_on, NEAR_X, near_on, SECOND_X, second_on]
			+ "(the wave ends on %d), the one %.0f px away charmed %s"
			% [last, FAR_X, far_charmed])


func _a_pouring_glutton_stops_pouring_and_walks_on_after() -> bool:
	var ground: StaticBody2D = make_platform(-FLOOR_HALF_WIDTH, FLOOR_HALF_WIDTH)
	var man: Player = await _spawn_man(true)
	var stand_in: StandInInput = put_a_stand_in(man)
	var charm: Charm = man.get_node(CHARM_NODE) as Charm
	var glutton: Glutton = await _spawn_glutton(NEAR_X)
	glutton.change_state(Glutton.State.POUR)
	await physics_frame
	var stream: VomitPour = _first_stream()
	var poured: bool = stream != null and not stream.is_stopped()
	await _press(stand_in)
	var charmed: bool = await wait_until(
			func() -> bool: return glutton.get_state() == Glutton.State.CHARMED,
			charm.stats.get_spread_frames() + SPREAD_MARGIN_FRAMES)
	var stopped: bool = not is_instance_valid(stream) or stream.is_stopped()
	var frames: int = roundi(charm.stats.charm_time * Engine.physics_ticks_per_second)
	var held: bool = true
	for frame: int in frames - CHARM_TIME_TOLERANCE_FRAMES:
		await physics_frame
		held = held and glutton.get_state() == Glutton.State.CHARMED
	var walked_on: bool = await wait_until(
			func() -> bool: return glutton.get_state() in [Glutton.State.PATROL, Glutton.State.IDLE],
			CHARM_TIME_TOLERANCE_FRAMES * 2)
	var nodes: Array[Node] = [ground, glutton]
	nodes.append_array(_vomit_left())
	await _clear(nodes, man)
	return report(poured and charmed and stopped and held and walked_on,
			"Pouring %s; charmed %s, the stream stopped %s, held for the charm %s, then walks on %s"
			% [poured, charmed, stopped, held, walked_on])


func _a_grabbed_man_is_freed_and_the_dog_stays_charmed() -> bool:
	var ground: StaticBody2D = make_platform(-FLOOR_HALF_WIDTH, FLOOR_HALF_WIDTH)
	var man: Player = await _spawn_man(true)
	var stand_in: StandInInput = put_a_stand_in(man)
	var escape: GrabEscape = man.get_node(GRAB_ESCAPE_NODE) as GrabEscape
	man.lose_sp(man.soul_points.get_sp() - LOW_SP)
	var dog: Demon = await _spawn_dog(GRAB_X)
	var grabbed: bool = await wait_until(escape.is_held, WAIT_FRAMES)
	var thrown: Array[bool] = _watch_for_throw(dog)
	var x: float = dog.global_position.x
	await _press(stand_in)
	await physics_frame
	var freed: bool = not escape.is_held() and not man.is_grabbed()
	var safe: bool = escape.hurtbox.is_invulnerable()
	var moved: float = absf(dog.global_position.x - x)
	var state: Demon.State = dog.get_state()
	await _clear([ground, dog], man)
	return report(grabbed and freed and safe and state == Demon.State.CHARMED and not thrown[0]
			and moved <= STILL_TOLERANCE,
			"Grabbed %s; after the press freed %s, invulnerable %s, the dog %s (want CHARMED), "
			% [grabbed, freed, safe, Demon.State.keys()[state]]
			+ "thrown %s, moved %.1f px" % [thrown[0], moved])


func _a_man_grabbed_by_a_dog_the_wave_reaches_later_goes_free() -> bool:
	var ground: StaticBody2D = make_platform(-FLOOR_HALF_WIDTH, FLOOR_HALF_WIDTH)
	var man: Player = await _spawn_man(true)
	put_a_stand_in(man)
	var charm: Charm = man.get_node(CHARM_NODE) as Charm
	var escape: GrabEscape = man.get_node(GRAB_ESCAPE_NODE) as GrabEscape
	man.lose_sp(man.soul_points.get_sp() - LOW_SP)
	var dog: Demon = await _spawn_dog(GRAB_X)
	var grabbed: bool = await wait_until(escape.is_held, WAIT_FRAMES)
	var thrown: Array[bool] = _watch_for_throw(dog)
	dog.charm(charm.stats.charm_time, man)
	await physics_frame
	var freed: bool = not escape.is_held() and not man.is_grabbed()
	var state: Demon.State = dog.get_state()
	await _clear([ground, dog], man)
	return report(grabbed and freed and state == Demon.State.CHARMED and not thrown[0],
			"Grabbed %s; its dog charmed, freed %s, the dog %s (want CHARMED), thrown %s"
			% [grabbed, freed, Demon.State.keys()[state], thrown[0]])


func _a_charmed_dog_holds_back_its_back_bite_until_the_charm_ends() -> bool:
	var ground: StaticBody2D = make_platform(-FLOOR_HALF_WIDTH, FLOOR_HALF_WIDTH)
	var dog: Demon = await _spawn_dog(0.0)
	dog.charm(SHORT_CHARM_TIME, null)
	var top: float = dog.get_box_center().y - dog.get_half_size().y
	var man: Player = spawn_player(Vector2(0.0, top - DROP_HEIGHT))
	var on_back: bool = await wait_until(man.is_on_floor, WAIT_FRAMES)
	var sp: float = man.soul_points.get_sp()
	var spared: bool = true
	while dog.is_charmed():
		await physics_frame
		spared = spared and man.soul_points.get_sp() >= sp
	var bitten: bool = await wait_until(
			func() -> bool: return man.soul_points.get_sp() < sp, WAIT_FRAMES)
	await _clear([ground, dog], man)
	return report(on_back and spared and bitten,
			"On its back %s; spared while charmed %s, bitten after %s" % [on_back, spared, bitten])


func _a_dog_charmed_in_the_air_keeps_going_until_it_lands() -> bool:
	var ground: StaticBody2D = make_platform(-FLOOR_HALF_WIDTH, FLOOR_HALF_WIDTH)
	var man: Player = await _spawn_man(true)
	var dog: Demon = DOG_SCENE.instantiate() as Demon
	dog.stats = dog.stats.duplicate() as DemonStats
	dog.position = Vector2(NEAR_X, AIR_Y)
	root.add_child(dog)
	await physics_frame
	dog.velocity.x = AIR_SPEED
	dog.charm(SHORT_CHARM_TIME, man)
	var x: float = dog.global_position.x
	await physics_frame
	await physics_frame
	var flew: bool = not dog.is_on_floor() and dog.global_position.x > x
	var landed: bool = await wait_until(dog.is_on_floor, WAIT_FRAMES)
	await physics_frame
	var landed_x: float = dog.global_position.x
	await wait_frames(RAISE_FRAMES)
	var stopped: bool = absf(dog.global_position.x - landed_x) <= STILL_TOLERANCE and dog.is_charmed()
	await _clear([ground, dog], man)
	return report(flew and landed and stopped,
			"Charmed in the air: kept going %s, landed %s, then still and charmed %s"
			% [flew, landed, stopped])


func _a_press_while_recharging_is_refused() -> bool:
	var ground: StaticBody2D = make_platform(-FLOOR_HALF_WIDTH, FLOOR_HALF_WIDTH)
	var man: Player = await _spawn_man(true)
	var stand_in: StandInInput = put_a_stand_in(man)
	var charm: Charm = man.get_node(CHARM_NODE) as Charm
	var counts: Dictionary[StringName, int] = _count_presses(charm)
	var used_on: int = await _press(stand_in)
	await wait_frames(RECHARGE_CHECK_FRAMES)
	var refused_on: int = await _press(stand_in)
	await physics_frame
	var left: float = charm.get_recharge_left()
	var want: float = charm.stats.recharge_time \
			- float(refused_on - used_on) / Engine.physics_ticks_per_second
	await _clear([ground], man)
	return report(counts[&"used"] == 1 and counts[&"refused"] == 1 and is_equal_approx(left, want),
			"Two presses %d frames apart: used %d, refused %d; %.3f s of recharge left (want %.3f)"
			% [RECHARGE_CHECK_FRAMES, counts[&"used"], counts[&"refused"], left, want])


func _it_recharges_on_time_and_stops_drawing_after() -> bool:
	var ground: StaticBody2D = make_platform(-FLOOR_HALF_WIDTH, FLOOR_HALF_WIDTH)
	var man: Player = await _spawn_man(true)
	var stand_in: StandInInput = put_a_stand_in(man)
	var charm: Charm = man.get_node(CHARM_NODE) as Charm
	var dog: Demon = await _spawn_dog(NEAR_X)
	var recharged_on: Array[int] = []
	charm.recharged.connect(func() -> void: recharged_on.append(Engine.get_physics_frames()))
	var used_on: int = await _press(stand_in)
	var drawing: bool = await wait_until(dog.is_charmed,
			charm.stats.get_spread_frames() + SPREAD_MARGIN_FRAMES) and charm.is_processing()
	await wait_until(func() -> bool: return not recharged_on.is_empty(),
			charm.stats.get_recharge_frames() + SPREAD_MARGIN_FRAMES)
	var took: int = recharged_on[0] - used_on if not recharged_on.is_empty() else -1
	var want: int = charm.stats.get_recharge_frames()
	var ready_again: bool = charm.is_ready()
	var idle: bool = not charm.is_processing()
	await _clear([ground, dog], man)
	return report(drawing and took == want and ready_again and idle,
			"Drawing while charmed %s; recharged after %d frames (want %d), ready %s; drawing after %s"
			% [drawing, took, want, ready_again, not idle])


func _held_still_in_a_talk_a_press_is_ignored() -> bool:
	var ground: StaticBody2D = make_platform(-FLOOR_HALF_WIDTH, FLOOR_HALF_WIDTH)
	var man: Player = await _spawn_man(true)
	var stand_in: StandInInput = put_a_stand_in(man)
	var charm: Charm = man.get_node(CHARM_NODE) as Charm
	var dog: Demon = await _spawn_dog(NEAR_X)
	var counts: Dictionary[StringName, int] = _count_presses(charm)
	man.hold_still()
	await _press(stand_in)
	await wait_frames(charm.stats.get_spread_frames() + SPREAD_MARGIN_FRAMES)
	var charmed: bool = dog.is_charmed()
	var still_ready: bool = charm.is_ready()
	var passed: bool = counts[&"used"] == 0 and counts[&"refused"] == 0 and not charmed \
			and still_ready
	man.let_go()
	await _clear([ground, dog], man)
	return report(passed,
			"Held still: used %d, refused %d, the dog charmed %s, the charm still ready %s"
			% [counts[&"used"], counts[&"refused"], charmed, still_ready])


func _a_dead_man_s_press_is_ignored() -> bool:
	var ground: StaticBody2D = make_platform(-FLOOR_HALF_WIDTH, FLOOR_HALF_WIDTH)
	var man: Player = await _spawn_man(true)
	var stand_in: StandInInput = put_a_stand_in(man)
	var charm: Charm = man.get_node(CHARM_NODE) as Charm
	var counts: Dictionary[StringName, int] = _count_presses(charm)
	man.die()
	await _press(stand_in)
	await physics_frame
	var still_ready: bool = charm.is_ready()
	await _clear([ground], man)
	return report(counts[&"used"] == 0 and counts[&"refused"] == 0 and still_ready,
			"Dead: used %d, refused %d, the charm still ready %s"
			% [counts[&"used"], counts[&"refused"], still_ready])


## With the stomach too, only the active power answers the key; the charm recharges while the stomach is active.
func _with_the_stomach_active_the_charm_keeps_quiet_and_recharges() -> bool:
	var ground: StaticBody2D = make_platform(-FLOOR_HALF_WIDTH, FLOOR_HALF_WIDTH)
	var man: Player = await _spawn_man(true)
	_progress.grant_upgrade(&"stomach")
	var stand_in: StandInInput = put_a_stand_in(man)
	var charm: Charm = man.get_node(CHARM_NODE) as Charm
	var counts: Dictionary[StringName, int] = _count_presses(charm)
	var dog: Demon = await _spawn_dog(NEAR_X)
	await _press(stand_in)
	await wait_frames(RECHARGE_CHECK_FRAMES)
	var quiet_counts: Array[int] = [counts[&"used"], counts[&"refused"]]
	var quiet: bool = quiet_counts == [0, 0] and not dog.is_charmed() and not charm.is_active()
	_progress.select_power(1)
	await _press(stand_in)
	await wait_until(dog.is_charmed)
	var used: bool = counts[&"used"] == 1 and dog.is_charmed()
	_progress.select_power(1)
	var left: float = charm.get_recharge_left()
	await wait_frames(RECHARGE_CHECK_FRAMES)
	var recharging_on: bool = charm.get_recharge_left() < left
	await _clear([ground, dog], man)
	return report(quiet and used and recharging_on,
			"Stomach active: the charm used and refused %s, quiet %s; charm active: used %s; "
			% [quiet_counts, quiet, used] + "stomach active again, recharges on %s" % recharging_on)


func _spawn_man(has_charm: bool, keeps_crucifix: bool = false) -> Player:
	_progress.reset()
	if has_charm:
		_progress.grant_upgrade(Charm.UPGRADE)
	elif not keeps_crucifix:
		_progress.lose_crucifix()
	var man: Player = await spawn_on_floor(Vector2(0.0, SPAWN_Y))
	if not _progress.has_crucifix:
		(man.get_node(CRUCIFIX_NODE) as Crucifix).lose()
	return man


func _spawn_dog(x: float) -> Demon:
	var dog: Demon = DOG_SCENE.instantiate() as Demon
	dog.stats = dog.stats.duplicate() as DemonStats
	dog.faces_left = x > 0.0
	dog.position = Vector2(x, SPAWN_Y)
	root.add_child(dog)
	await wait_until(dog.is_on_floor)
	return dog


func _spawn_glutton(x: float) -> Glutton:
	var glutton: Glutton = GLUTTON_SCENE.instantiate() as Glutton
	glutton.attacks = 0
	glutton.faces_left = x > 0.0
	glutton.position = Vector2(x, SPAWN_Y)
	root.add_child(glutton)
	await wait_until(glutton.is_on_floor)
	return glutton


func _press(stand_in: StandInInput) -> int:
	await physics_frame
	stand_in.crucifix_held = false
	stand_in.crucifix_held = true
	return Engine.get_physics_frames()


func _watch_for_throw(dog: Demon) -> Array[bool]:
	var thrown: Array[bool] = [false]
	dog.state_changed.connect(func(_previous: Demon.State, current: Demon.State) -> void:
		if current == Demon.State.THROWN:
			thrown[0] = true)
	return thrown


func _count_presses(charm: Charm) -> Dictionary[StringName, int]:
	var counts: Dictionary[StringName, int] = {&"used": 0, &"refused": 0}
	charm.used.connect(func() -> void: counts[&"used"] += 1)
	charm.refused.connect(func() -> void: counts[&"refused"] += 1)
	return counts


func _first_stream() -> VomitPour:
	for child: Node in root.get_children():
		if child is VomitPour and not child.is_queued_for_deletion():
			return child as VomitPour
	return null


func _vomit_left() -> Array[Node]:
	var found: Array[Node] = []
	for child: Node in root.get_children():
		if child is VomitSpit or child is VomitPuddle or child is VomitPour:
			found.append(child)
	return found


func _clear(nodes: Array, man: Player) -> void:
	for node: Variant in nodes:
		if is_instance_valid(node):
			(node as Node).queue_free()
	await remove_player(man)
