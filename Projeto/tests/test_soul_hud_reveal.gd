extends "res://tests/support/player_test.gd"

const HUD_SCENE: PackedScene = preload("res://scenes/screens/soul_hud/soul_hud.tscn")
const FLOOR_START: Vector2 = Vector2(0.0, 0.0)
const SETTLE_FRAMES: int = 3
const RAISE_FRAMES: int = 30
const TINY_SCALE: float = 0.01
const OTHER_ART_SIZE: Vector2 = Vector2(300.0, 300.0)
const HIDER: StringName = &"test"
const UPGRADES: Array[StringName] = [&"first_test_upgrade", &"second_test_upgrade"]


func _initialize() -> void:
	make_platform(-2000.0, 2000.0)
	var player: Player = await spawn_on_floor(FLOOR_START)
	if player == null:
		finish([report(false, "The player never landed")])
		return
	var crucifix: Crucifix = player.get_node(^"Crucifix") as Crucifix
	var stand_in: StandInInput = put_a_stand_in(player)
	_progress().reset()
	var results: Array[bool] = []
	results.append(await _only_the_bar_until_his_first_raise(player, crucifix, stand_in))
	results.append(await _a_raise_from_before_shows_the_cross_at_once(player, crucifix))
	results.append(await _a_raise_while_hidden_waits_for_the_bar_to_show(player, crucifix, stand_in))
	results.append(await _a_save_from_after_the_lesson_shows_the_cross_at_once(player, crucifix))
	results.append(await _the_cross_draws_the_art_set_in_the_inspector(player, crucifix))
	results.append(await _with_reduce_motion_the_cross_fades_in_at_its_size(player, crucifix, stand_in))
	results.append(await _the_arrows_show_only_with_two_powers(player, crucifix))
	results.append(await _the_first_raise_lights_the_cross_then_puts_it_out(player, crucifix, stand_in))
	results.append(await _with_reduce_motion_the_light_shows_with_its_rays_held(player, crucifix, stand_in))
	results.append(await _the_flashes_option_scales_the_light(player, crucifix, stand_in, 0.5))
	results.append(await _the_flashes_option_scales_the_light(player, crucifix, stand_in, 0.0))
	_progress().reset()
	await remove_player(player)
	finish(results)


func _only_the_bar_until_his_first_raise(player: Player, crucifix: Crucifix, stand_in: StandInInput) -> bool:
	var hud: SoulHud = await _make_hud(player, crucifix)
	var cross: TextureRect = hud.get_node(^"%Cross") as TextureRect
	var bar_shown: bool = hud.get_opacity() >= 0.99
	var cross_before: bool = cross.visible
	var placeholder_before: bool = hud.is_placeholder_shown()
	var arrows_before: bool = _arrows_shown(hud)
	var raised: bool = await _raise(crucifix, stand_in)
	var cross_after: bool = cross.visible
	var grown: bool = await wait_until(func() -> bool: return cross.scale.x > hud.get_cross_rest_scale().x,
			roundi(hud.reveal_time * Engine.physics_ticks_per_second) + SETTLE_FRAMES)
	var settled: bool = await wait_until(func() -> bool: return cross.scale == hud.get_cross_rest_scale(),
			roundi(hud.reveal_time * Engine.physics_ticks_per_second) + SETTLE_FRAMES)
	await _drop(hud, crucifix)
	return report(bar_shown and not cross_before and not placeholder_before and not arrows_before and raised
			and cross_after and grown and settled,
			("Before his first raise: the bar %s, the cross %s, the placeholder %s, the arrows %s; raised %s,"
			+ " the cross shown %s, popping past its size %s and back %s") % [bar_shown, cross_before,
			placeholder_before, arrows_before, raised, cross_after, grown, settled])


func _a_raise_from_before_shows_the_cross_at_once(player: Player, crucifix: Crucifix) -> bool:
	_progress().mark_event(GameProgress.CRUCIFIX_RAISED)
	var hud: SoulHud = await _make_hud(player, crucifix)
	var cross: TextureRect = hud.get_node(^"%Cross") as TextureRect
	var shown: bool = cross.visible and cross.scale == hud.get_cross_rest_scale()
	await wait_frames(SETTLE_FRAMES)
	var still: bool = cross.scale == hud.get_cross_rest_scale()
	await _drop(hud, crucifix)
	return report(shown and still, "Raised in a past life of the run: the cross shown at its size %s, no pop %s"
			% [shown, still])


func _a_raise_while_hidden_waits_for_the_bar_to_show(player: Player, crucifix: Crucifix,
		stand_in: StandInInput) -> bool:
	var hud: SoulHud = await _make_hud(player, crucifix)
	var cross: TextureRect = hud.get_node(^"%Cross") as TextureRect
	hud.hold_hidden(HIDER)
	var raised: bool = await _raise(crucifix, stand_in)
	await wait_frames(SETTLE_FRAMES)
	var held_back: bool = cross.scale.x < TINY_SCALE
	hud.release_hidden(HIDER)
	var fade_frames: int = roundi(hud.fade_in_time * Engine.physics_ticks_per_second)
	await wait_frames(floori(fade_frames / 2.0))
	var small_in_the_fade: bool = cross.scale.x < TINY_SCALE
	var popped: bool = await wait_until(func() -> bool: return cross.scale.x > hud.get_cross_rest_scale().x,
			fade_frames + roundi(hud.reveal_time * Engine.physics_ticks_per_second) + SETTLE_FRAMES)
	var settled: bool = await wait_until(func() -> bool: return cross.scale == hud.get_cross_rest_scale(),
			roundi(hud.reveal_time * Engine.physics_ticks_per_second) + SETTLE_FRAMES)
	await _drop(hud, crucifix)
	return report(raised and held_back and small_in_the_fade and popped and settled,
			("Raised while hidden %s: the cross held back %s, still in the fade %s, popping after it %s,"
			+ " at its size %s") % [raised, held_back, small_in_the_fade, popped, settled])


func _the_arrows_show_only_with_two_powers(player: Player, crucifix: Crucifix) -> bool:
	_progress().mark_event(GameProgress.CRUCIFIX_RAISED)
	var hud: SoulHud = await _make_hud(player, crucifix)
	var with_the_crucifix: bool = _arrows_shown(hud)
	_progress().grant_upgrade(UPGRADES[0])
	await process_frame
	var with_one_upgrade: bool = _arrows_shown(hud)
	_progress().grant_upgrade(UPGRADES[1])
	await process_frame
	var with_two_upgrades: bool = _arrows_shown(hud)
	var powers: int = _progress().count_powers()
	hud.queue_free()
	var later: SoulHud = await _make_hud(player, crucifix)
	var at_once: bool = _arrows_shown(later)
	later.queue_free()
	await process_frame
	_progress().reset()
	return report(not with_the_crucifix and not with_one_upgrade and with_two_upgrades and powers == 2 and at_once,
			"Arrows: with the crucifix %s, one upgrade %s, two upgrades %s (%d powers), on a new bar at once %s"
			% [with_the_crucifix, with_one_upgrade, with_two_upgrades, powers, at_once])


func _a_save_from_after_the_lesson_shows_the_cross_at_once(player: Player, crucifix: Crucifix) -> bool:
	var shown: Array[bool] = []
	for event: StringName in [CrucifixLesson.EVENT, CrucifixLesson.PASSED_EVENT]:
		_progress().mark_event(event)
		var hud: SoulHud = await _make_hud(player, crucifix)
		shown.append((hud.get_node(^"%Cross") as CanvasItem).visible)
		await _drop(hud, crucifix)
	return report(not shown.has(false), "A save from after the lesson, with no raise in it: the cross shown %s"
			% [shown])


func _the_cross_draws_the_art_set_in_the_inspector(player: Player, crucifix: Crucifix) -> bool:
	_progress().mark_event(GameProgress.CRUCIFIX_RAISED)
	var art: PlaceholderTexture2D = PlaceholderTexture2D.new()
	art.size = OTHER_ART_SIZE
	var hud: SoulHud = HUD_SCENE.instantiate() as SoulHud
	hud.player = player
	hud.crucifix = crucifix
	hud.cross_ready = art
	root.add_child(hud)
	await process_frame
	var drawn: bool = (hud.get_node(^"%Cross") as TextureRect).texture == art
	await _drop(hud, crucifix)
	return report(drawn, "Other art in Cross Ready: the cross draws it %s" % drawn)


func _with_reduce_motion_the_cross_fades_in_at_its_size(player: Player, crucifix: Crucifix,
		stand_in: StandInInput) -> bool:
	var settings: GameSettings = root.get_node(^"Settings") as GameSettings
	var motion_was: bool = settings.is_reduce_motion_on()
	settings.set_reduce_motion(true)
	var hud: SoulHud = await _make_hud(player, crucifix)
	var cross: TextureRect = hud.get_node(^"%Cross") as TextureRect
	var raised: bool = await _raise(crucifix, stand_in)
	await process_frame
	var faint: bool = cross.self_modulate.a < 1.0
	var at_its_size: bool = true
	for _frame: int in roundi(hud.reveal_time * Engine.physics_ticks_per_second) + SETTLE_FRAMES:
		at_its_size = at_its_size and cross.scale == hud.get_cross_rest_scale()
		await process_frame
	var opaque: bool = is_equal_approx(cross.self_modulate.a, 1.0)
	await _drop(hud, crucifix)
	settings.set_reduce_motion(motion_was)
	return report(raised and faint and at_its_size and opaque,
			"Reduce motion, his first raise %s: the cross faint at first %s, always at its size %s, then opaque %s"
			% [raised, faint, at_its_size, opaque])


func _the_first_raise_lights_the_cross_then_puts_it_out(player: Player, crucifix: Crucifix,
		stand_in: StandInInput) -> bool:
	var hud: SoulHud = await _make_hud(player, crucifix)
	var light: CanvasItem = hud.get_node(^"%CrossLight") as CanvasItem
	var dark_at_rest: bool = not light.visible
	var raised: bool = await _raise(crucifix, stand_in)
	await process_frame
	var lit: bool = light.visible
	var swaying: bool = is_equal_approx(_light_parameter(hud, &"motion"), 1.0)
	var peak: Array[float] = [0.0]
	var watch: Callable = func() -> bool:
		peak[0] = maxf(peak[0], _light_parameter(hud, &"strength"))
		return not light.visible
	var out: bool = await wait_until(watch, _light_frames(hud))
	var faded: bool = is_zero_approx(_light_parameter(hud, &"strength"))
	var wanted: float = hud.reveal_light_peak
	await _drop(hud, crucifix)
	return report(dark_at_rest and raised and lit and swaying and is_equal_approx(peak[0], wanted)
			and out and faded, ("His first raise: the light off at rest %s; raised %s, it lights %s with its rays"
			+ " swaying %s, up to %.2f (%.2f), then goes out %s at 0 %s") % [dark_at_rest, raised, lit, swaying,
			peak[0], wanted, out, faded])


func _with_reduce_motion_the_light_shows_with_its_rays_held(player: Player, crucifix: Crucifix,
		stand_in: StandInInput) -> bool:
	var settings: GameSettings = root.get_node(^"Settings") as GameSettings
	var motion_was: bool = settings.is_reduce_motion_on()
	settings.set_reduce_motion(true)
	var hud: SoulHud = await _make_hud(player, crucifix)
	var light: CanvasItem = hud.get_node(^"%CrossLight") as CanvasItem
	var raised: bool = await _raise(crucifix, stand_in)
	await process_frame
	var lit: bool = light.visible
	var held: bool = is_zero_approx(_light_parameter(hud, &"motion"))
	var out: bool = await wait_until(func() -> bool: return not light.visible, _light_frames(hud))
	await _drop(hud, crucifix)
	settings.set_reduce_motion(motion_was)
	return report(raised and lit and held and out, ("Reduce motion, his first raise %s: the light shows %s with"
			+ " its rays held %s, then goes out %s") % [raised, lit, held, out])


func _the_flashes_option_scales_the_light(player: Player, crucifix: Crucifix, stand_in: StandInInput,
		flashes: float) -> bool:
	var settings: GameSettings = root.get_node(^"Settings") as GameSettings
	var flashes_were: float = settings.get_flashes()
	settings.set_flashes(flashes)
	var hud: SoulHud = await _make_hud(player, crucifix)
	var light: CanvasItem = hud.get_node(^"%CrossLight") as CanvasItem
	var raised: bool = await _raise(crucifix, stand_in)
	var peak: float = 0.0
	var shown: bool = false
	for _frame: int in _light_frames(hud):
		await process_frame
		shown = shown or light.visible
		peak = maxf(peak, _light_parameter(hud, &"strength"))
	var wanted: float = hud.reveal_light_peak * flashes
	await _drop(hud, crucifix)
	settings.set_flashes(flashes_were)
	return report(raised and is_equal_approx(peak, wanted) and shown == (wanted > 0.0), ("Flashes at %.1f, his first"
			+ " raise %s: the light up to %.2f (%.2f), shown %s") % [flashes, raised, peak, wanted, shown])


func _light_parameter(hud: SoulHud, parameter: StringName) -> float:
	var shader: ShaderMaterial = (hud.get_node(^"%CrossLight") as CanvasItem).material as ShaderMaterial
	var value: Variant = shader.get_shader_parameter(parameter)
	return 0.0 if value == null else float(value)


func _light_frames(hud: SoulHud) -> int:
	return roundi((hud.light_rise_time + hud.reveal_light_hold + hud.light_fall_time)
			* Engine.physics_ticks_per_second) + SETTLE_FRAMES


func _make_hud(player: Player, crucifix: Crucifix) -> SoulHud:
	var hud: SoulHud = HUD_SCENE.instantiate() as SoulHud
	hud.player = player
	hud.crucifix = crucifix
	root.add_child(hud)
	await process_frame
	return hud


func _raise(crucifix: Crucifix, stand_in: StandInInput) -> bool:
	await physics_frame
	stand_in.crucifix_held = true
	var raised: bool = await wait_until(crucifix.is_raised, RAISE_FRAMES)
	stand_in.crucifix_held = false
	return raised


func _drop(hud: SoulHud, crucifix: Crucifix) -> void:
	hud.queue_free()
	await wait_until(func() -> bool: return crucifix.get_phase() == Crucifix.Phase.READY,
			crucifix.stats.get_max_use_frames() + crucifix.stats.get_cooldown_frames() + RAISE_FRAMES)
	await process_frame
	_progress().reset()


func _arrows_shown(hud: SoulHud) -> bool:
	return (hud.get_node(^"%LeftArrow") as CanvasItem).visible and (hud.get_node(^"%RightArrow") as CanvasItem).visible


func _progress() -> GameProgress:
	return root.get_node(^"GameState") as GameProgress
