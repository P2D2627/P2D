extends "res://tests/support/player_test.gd"

const HUD_SCENE: PackedScene = preload("res://scenes/screens/soul_hud/soul_hud.tscn")
const BarFeedback = preload("res://scenes/screens/soul_hud/soul_bar_feedback.gd")
const FLOOR_START: Vector2 = Vector2(0.0, 0.0)
const SETTLE_FRAMES: int = 3
const HIT: float = 20.0
const WATCH_FRAMES: int = 70
const USE_MARGIN_FRAMES: int = 60
const CENTRE_TOLERANCE: float = 1.0
const SCALE_TOLERANCE: float = 0.03
const DRAIN_FRAMES: int = 60
const DRAIN_PER_FRAME: float = 0.5
const MOST_FLASHES_PER_SECOND: int = 3
const FEWEST_FLASHES_IN_A_DRAIN: int = 2


func _initialize() -> void:
	make_platform(-2000.0, 2000.0)
	var player: Player = await spawn_on_floor(FLOOR_START)
	if player == null:
		finish([report(false, "The player never landed")])
		return
	var crucifix: Crucifix = player.get_node(^"Crucifix") as Crucifix
	var stand_in: StandInInput = put_a_stand_in(player)
	player.soul_points.set_physics_process(false)
	_progress().reset()
	_progress().mark_event(GameProgress.CRUCIFIX_RAISED)
	var settings: GameSettings = root.get_node(^"Settings") as GameSettings
	var motion_was: bool = settings.is_reduce_motion_on()
	var fewer_was: bool = settings.is_reduced_particles_on()
	settings.set_reduce_motion(false)
	settings.set_reduced_particles(false)
	var hud: SoulHud = HUD_SCENE.instantiate() as SoulHud
	hud.player = player
	hud.crucifix = crucifix
	root.add_child(hud)
	await process_frame
	var results: Array[bool] = []
	results.append(await _a_hit_flashes_jolts_bursts_and_leaves_a_trail(hud, player.soul_points))
	results.append(await _the_pause_holds_the_trail(hud, player.soul_points))
	results.append(await _low_sp_tints_and_pulses_the_bar(hud, player.soul_points))
	results.append(await _full_again_the_bar_glints(hud, player.soul_points))
	results.append(await _a_steady_drain_reacts_at_most_three_times_a_second(hud, player.soul_points))
	results.append(await _the_spent_cross_is_grey_with_its_seconds_centred_and_ticking(hud, crucifix, stand_in))
	settings.set_reduce_motion(true)
	await process_frame
	await process_frame
	results.append(await _with_reduce_motion_the_bar_keeps_still(hud, player.soul_points))
	results.append(await _with_reduce_motion_the_cross_keeps_still(hud, crucifix, stand_in))
	settings.set_reduce_motion(false)
	settings.set_reduced_particles(true)
	results.append(await _fewer_particles_halves_the_burst(hud, player.soul_points))
	settings.set_reduce_motion(motion_was)
	settings.set_reduced_particles(fewer_was)
	hud.queue_free()
	_progress().reset()
	await remove_player(player)
	finish(results)


func _a_hit_flashes_jolts_bursts_and_leaves_a_trail(hud: SoulHud, soul_points: SoulPoints) -> bool:
	var feedback: BarFeedback = _feedback_of(hud)
	var trail: ColorRect = hud.get_node(^"%BarTrail") as ColorRect
	var fill: ColorRect = hud.get_node(^"%BarFill") as ColorRect
	var burst: CPUParticles2D = hud.get_node(^"%BarBurst") as CPUParticles2D
	var before: float = fill.size.x
	soul_points.take_damage(HIT)
	var bursting: bool = burst.emitting and burst.amount == feedback.burst_amount
	await process_frame
	var flashed: bool = fill.modulate.v > 1.0
	var jolted: float = 0.0
	var held_frames: int = roundi(feedback.trail_hold * Engine.physics_ticks_per_second) - SETTLE_FRAMES
	for _frame: int in held_frames:
		jolted = maxf(jolted, absf(hud.offset.x))
		await process_frame
	var held: bool = is_equal_approx(trail.size.x, before)
	var drain_frames: int = roundi(feedback.trail_drain * Engine.physics_ticks_per_second)
	var drained: bool = await wait_until(func() -> bool: return is_equal_approx(trail.size.x, fill.size.x),
			drain_frames + SETTLE_FRAMES * 3)
	var still: bool = hud.offset == Vector2.ZERO and fill.modulate == Color.WHITE
	return report(bursting and flashed and jolted > 0.0 and held and drained and still,
			("Hit: burst %s, flash %s, jolt %.1f px, the trail held at %.0f (%.0f) %s and drained %s, all back"
			+ " %s") % [bursting, flashed, jolted, trail.size.x, before, held, drained, still])


func _the_pause_holds_the_trail(hud: SoulHud, soul_points: SoulPoints) -> bool:
	var feedback: BarFeedback = _feedback_of(hud)
	var trail: ColorRect = hud.get_node(^"%BarTrail") as ColorRect
	var fill: ColorRect = hud.get_node(^"%BarFill") as ColorRect
	soul_points.take_damage(HIT)
	await process_frame
	var hit_width: float = trail.size.x
	paused = true
	await wait_frames(roundi((feedback.trail_hold + feedback.trail_drain) * Engine.physics_ticks_per_second)
			+ SETTLE_FRAMES)
	var kept: bool = is_equal_approx(trail.size.x, hit_width)
	paused = false
	var drained: bool = await wait_until(func() -> bool: return is_equal_approx(trail.size.x, fill.size.x),
			roundi((feedback.trail_hold + feedback.trail_drain) * Engine.physics_ticks_per_second) + SETTLE_FRAMES * 3)
	soul_points.heal(soul_points.get_max_sp())
	await wait_frames(SETTLE_FRAMES)
	return report(kept and drained, "Paused after a hit: the trail kept %s, drained once let go %s"
			% [kept, drained])


func _low_sp_tints_and_pulses_the_bar(hud: SoulHud, soul_points: SoulPoints) -> bool:
	var feedback: BarFeedback = _feedback_of(hud)
	var fill: ColorRect = hud.get_node(^"%BarFill") as ColorRect
	soul_points.take_damage(soul_points.get_sp() - soul_points.stats.low_threshold + 1.0)
	await wait_frames(SETTLE_FRAMES)
	var tinted: bool = fill.color == feedback.low_color
	var lowest: float = 1.0
	var highest: float = 0.0
	for _frame: int in WATCH_FRAMES:
		await process_frame
		lowest = minf(lowest, fill.self_modulate.v)
		highest = maxf(highest, fill.self_modulate.v)
	var pulsed: bool = lowest < 1.0 - feedback.low_dip / 2.0 and lowest >= 1.0 - feedback.low_dip - 0.01
	var settings: GameSettings = root.get_node(^"Settings") as GameSettings
	settings.set_reduce_motion(true)
	var stopped: bool = true
	for _frame: int in roundi(WATCH_FRAMES / 2.0):
		await process_frame
		stopped = stopped and fill.self_modulate == Color.WHITE
	settings.set_reduce_motion(false)
	soul_points.heal(soul_points.get_max_sp() / 2.0)
	await wait_frames(SETTLE_FRAMES)
	var back: bool = fill.color == hud.fill_color and fill.self_modulate == Color.WHITE
	await wait_frames(roundi((feedback.trail_hold + feedback.trail_drain) * Engine.physics_ticks_per_second))
	return report(tinted and pulsed and highest <= 1.0 and stopped and back,
			("Low SP: tinted %s, pulsing from %.3f to %.3f (dip %.2f) %s; Reduce motion on mid-pulse, still %s;"
			+ " above it again, back %s") % [tinted, lowest, highest, feedback.low_dip, pulsed, stopped, back])


func _full_again_the_bar_glints(hud: SoulHud, soul_points: SoulPoints) -> bool:
	var glint: ColorRect = hud.get_node(^"%BarGlint") as ColorRect
	var hidden_before: bool = not glint.visible
	soul_points.heal(soul_points.get_max_sp())
	await process_frame
	var start_x: float = glint.position.x
	var shown: bool = glint.visible
	await wait_frames(SETTLE_FRAMES * 2)
	var moved: bool = glint.position.x > start_x
	var gone: bool = await wait_until(func() -> bool: return not glint.visible,
			roundi(_feedback_of(hud).glint_time * Engine.physics_ticks_per_second) + SETTLE_FRAMES * 2)
	return report(hidden_before and shown and moved and gone,
			"Full again: hidden before %s, a glint %s, sweeping %s, gone after %s"
			% [hidden_before, shown, moved, gone])


func _a_steady_drain_reacts_at_most_three_times_a_second(hud: SoulHud, soul_points: SoulPoints) -> bool:
	var feedback: BarFeedback = _feedback_of(hud)
	var fill: ColorRect = hud.get_node(^"%BarFill") as ColorRect
	var trail: ColorRect = hud.get_node(^"%BarTrail") as ColorRect
	var flashes: int = 0
	var lit: bool = false
	var jolted: bool = false
	var back_between: bool = false
	for _frame: int in DRAIN_FRAMES:
		soul_points.take_damage(DRAIN_PER_FRAME)
		await process_frame
		var bright: bool = fill.modulate.v > 1.0
		if bright and not lit:
			flashes += 1
		lit = bright
		jolted = jolted or hud.offset != Vector2.ZERO
		back_between = back_between or (jolted and hud.offset == Vector2.ZERO)
	await wait_frames(roundi(feedback.jolt_time * Engine.physics_ticks_per_second) + SETTLE_FRAMES)
	await process_frame
	var still: bool = hud.offset == Vector2.ZERO and fill.modulate == Color.WHITE
	var most: int = ceili(MOST_FLASHES_PER_SECOND * DRAIN_FRAMES / Engine.physics_ticks_per_second)
	soul_points.heal(soul_points.get_max_sp())
	await wait_until(func() -> bool: return is_equal_approx(trail.size.x, fill.size.x),
			roundi((feedback.trail_hold + feedback.trail_drain) * Engine.physics_ticks_per_second) + SETTLE_FRAMES * 3)
	await wait_frames(roundi(feedback.glint_time * Engine.physics_ticks_per_second) + SETTLE_FRAMES)
	return report(flashes >= FEWEST_FLASHES_IN_A_DRAIN and flashes <= most and back_between and still,
			"Steady drain for %d frames: %d flashes (%d to %d), back at rest between jolts %s, all still after %s"
			% [DRAIN_FRAMES, flashes, FEWEST_FLASHES_IN_A_DRAIN, most, back_between, still])


func _the_spent_cross_is_grey_with_its_seconds_centred_and_ticking(hud: SoulHud, crucifix: Crucifix,
		stand_in: StandInInput) -> bool:
	var cross: TextureRect = hud.get_node(^"%Cross") as TextureRect
	var label: Label = hud.get_node(^"%Cooldown") as Label
	var rest: Vector2 = hud.get_cross_rest_scale()
	if not await _spend(crucifix, stand_in):
		return report(false, "Spent cross: the crucifix never cooled down")
	await process_frame
	var grey: bool = is_zero_approx(_saturation_of(cross))
	var off_centre: float = _label_centre(label).distance_to(_drawn_centre_of(cross, rest))
	crucifix.refused.emit()
	var refused_largest: float = 1.0
	for _frame: int in ceili(hud.refuse_pulse_time * Engine.physics_ticks_per_second) + SETTLE_FRAMES:
		await process_frame
		refused_largest = maxf(refused_largest, cross.scale.x / rest.x)
	var early_tick: float = 1.0
	var late_tick: float = 1.0
	var ready_largest: float = 1.0
	var light_peak: float = 0.0
	while crucifix.get_phase() == Crucifix.Phase.COOLDOWN:
		await process_frame
		var seconds: int = ceili(crucifix.get_cooldown_left())
		if seconds > hud.tick_from_seconds:
			early_tick = maxf(early_tick, label.scale.x)
		else:
			late_tick = maxf(late_tick, label.scale.x)
	for _frame: int in roundi((hud.light_rise_time + hud.ready_light_hold) * Engine.physics_ticks_per_second) \
			+ SETTLE_FRAMES:
		await process_frame
		ready_largest = maxf(ready_largest, cross.scale.x / rest.x)
		light_peak = maxf(light_peak, _light_strength(hud))
	var coloured: bool = await wait_until(func() -> bool: return is_equal_approx(_saturation_of(cross), 1.0),
			roundi(hud.colour_back_time * Engine.physics_ticks_per_second) + SETTLE_FRAMES)
	var back: bool = cross.scale == rest
	return report(grey and off_centre <= CENTRE_TOLERANCE
			and absf(refused_largest - hud.refuse_pulse_scale) <= SCALE_TOLERANCE
			and is_equal_approx(early_tick, 1.0) and late_tick > 1.0 + SCALE_TOLERANCE
			and absf(ready_largest - hud.ready_pop_scale) <= SCALE_TOLERANCE
			and is_equal_approx(light_peak, hud.ready_light_peak) and coloured and back,
			("Spent cross: grey %s, its seconds %.2f px off its drawn centre, a refusal grows it %.2f times"
			+ " (%.2f); the seconds tick %.2f before the last %d and %.2f in them; ready, it pops %.2f times"
			+ " (%.2f), its light up to %.2f (%.2f), the colour back %s, its size back %s") % [grey, off_centre,
			refused_largest, hud.refuse_pulse_scale, early_tick, hud.tick_from_seconds, late_tick, ready_largest,
			hud.ready_pop_scale, light_peak, hud.ready_light_peak, coloured, back])


func _with_reduce_motion_the_bar_keeps_still(hud: SoulHud, soul_points: SoulPoints) -> bool:
	var feedback: BarFeedback = _feedback_of(hud)
	var trail: ColorRect = hud.get_node(^"%BarTrail") as ColorRect
	var fill: ColorRect = hud.get_node(^"%BarFill") as ColorRect
	var burst: CPUParticles2D = hud.get_node(^"%BarBurst") as CPUParticles2D
	var aura: TextureRect = hud.get_node(^"%Aura") as TextureRect
	var before: float = fill.size.x
	soul_points.take_damage(soul_points.get_sp() - soul_points.stats.low_threshold + 1.0)
	var bursting: bool = burst.emitting
	var flashed: bool = fill.modulate.v > 1.0
	var jolted: float = 0.0
	var pulse_low: float = 1.0
	var aura_changes: int = 0
	var last_aura: Texture2D = aura.texture
	for _frame: int in WATCH_FRAMES:
		await process_frame
		jolted = maxf(jolted, absf(hud.offset.x))
		pulse_low = minf(pulse_low, fill.self_modulate.v)
		if aura.texture != last_aura:
			aura_changes += 1
			last_aura = aura.texture
	var tinted: bool = fill.color == feedback.low_color
	var trailed: bool = trail.size.x < before and is_equal_approx(trail.size.x, fill.size.x)
	soul_points.heal(soul_points.get_max_sp())
	var flashed_full: bool = fill.modulate.v > 1.0
	var glint_shown: bool = false
	for _frame: int in SETTLE_FRAMES * 2:
		await process_frame
		glint_shown = glint_shown or (hud.get_node(^"%BarGlint") as CanvasItem).visible
	return report(not bursting and jolted == 0.0 and is_equal_approx(pulse_low, 1.0) and aura_changes == 0
			and aura.texture == hud.aura_frames[0] and flashed and tinted and trailed and not glint_shown
			and flashed_full,
			("Reduce motion on the bar: burst %s, jolt %.1f px, pulse down to %.3f, aura changes %d on its"
			+ " first drawing %s; the hit flashed %s, still tinted %s, the trail drained %s; full again, no glint"
			+ " %s and a flash %s") % [bursting, jolted, pulse_low, aura_changes,
			aura.texture == hud.aura_frames[0], flashed, tinted, trailed, not glint_shown, flashed_full])


func _with_reduce_motion_the_cross_keeps_still(hud: SoulHud, crucifix: Crucifix, stand_in: StandInInput) -> bool:
	var cross: TextureRect = hud.get_node(^"%Cross") as TextureRect
	var label: Label = hud.get_node(^"%Cooldown") as Label
	var light: CanvasItem = hud.get_node(^"%CrossLight") as CanvasItem
	var rest: Vector2 = hud.get_cross_rest_scale()
	if not await _spend(crucifix, stand_in):
		return report(false, "Reduce motion on the cross: the crucifix never cooled down")
	crucifix.refused.emit()
	var largest: float = 1.0
	var label_largest: float = 1.0
	var lit: bool = false
	var flashed: bool = false
	while crucifix.get_phase() == Crucifix.Phase.COOLDOWN:
		await process_frame
		largest = maxf(largest, cross.scale.x / rest.x)
		label_largest = maxf(label_largest, label.scale.x)
		flashed = flashed or cross.self_modulate.v > 1.0
	for _frame: int in roundi(hud.ready_pop_time * Engine.physics_ticks_per_second) + SETTLE_FRAMES:
		lit = lit or (light.visible and _light_strength(hud) > 0.0)
		await process_frame
		largest = maxf(largest, cross.scale.x / rest.x)
	var shader: ShaderMaterial = light.material as ShaderMaterial
	var rays_held: bool = shader.get_shader_parameter(&"motion") == 0.0
	var coloured: bool = await wait_until(func() -> bool: return is_equal_approx(_saturation_of(cross), 1.0),
			roundi(hud.colour_back_time * Engine.physics_ticks_per_second) + SETTLE_FRAMES)
	return report(is_equal_approx(largest, 1.0) and is_equal_approx(label_largest, 1.0) and lit and rays_held
			and flashed and coloured,
			("Reduce motion on the cross: grows %.2f times, its seconds %.2f, its light shown %s with the rays held"
			+ " %s; the refusal flashes %s and the colour comes back %s") % [largest, label_largest, lit, rays_held,
			flashed, coloured])


func _light_strength(hud: SoulHud) -> float:
	var shader: ShaderMaterial = (hud.get_node(^"%CrossLight") as CanvasItem).material as ShaderMaterial
	var value: Variant = shader.get_shader_parameter(&"strength")
	return 0.0 if value == null else float(value)


func _fewer_particles_halves_the_burst(hud: SoulHud, soul_points: SoulPoints) -> bool:
	var feedback: BarFeedback = _feedback_of(hud)
	var burst: CPUParticles2D = hud.get_node(^"%BarBurst") as CPUParticles2D
	soul_points.take_damage(HIT)
	var amount: int = burst.amount
	var expected: int = floori(feedback.burst_amount / 2.0)
	return report(burst.emitting and amount == expected, "Fewer particles: the burst %s with %d (%d)"
			% [burst.emitting, amount, expected])


func _spend(crucifix: Crucifix, stand_in: StandInInput) -> bool:
	await physics_frame
	stand_in.crucifix_held = true
	var cooling: bool = await wait_until(func() -> bool: return crucifix.get_phase() == Crucifix.Phase.COOLDOWN,
			crucifix.stats.get_max_use_frames() + USE_MARGIN_FRAMES)
	stand_in.crucifix_held = false
	return cooling


func _feedback_of(hud: SoulHud) -> BarFeedback:
	return hud.get_node(^"%BarFeedback") as BarFeedback


func _saturation_of(cross: TextureRect) -> float:
	return (cross.material as ShaderMaterial).get_shader_parameter(&"saturation")


func _label_centre(label: Label) -> Vector2:
	return label.position + label.size / 2.0


func _drawn_centre_of(cross: TextureRect, rest: Vector2) -> Vector2:
	var image: Image = Image.load_from_file(ProjectSettings.globalize_path(cross.texture.resource_path))
	var drawn: Vector2 = Rect2(image.get_used_rect()).get_center() * cross.size / Vector2(image.get_size())
	return cross.position + cross.pivot_offset + (drawn - cross.pivot_offset) * rest


func _progress() -> GameProgress:
	return root.get_node(^"GameState") as GameProgress
