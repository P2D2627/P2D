extends "res://tests/support/player_test.gd"

const HUD_SCENE: PackedScene = preload("res://scenes/screens/soul_hud/soul_hud.tscn")
const BarFeedback = preload("res://scenes/screens/soul_hud/soul_bar_feedback.gd")
const SETTLE_FRAMES: int = 3
const RAISE_FRAMES: int = 30
const HIDER: StringName = &"test"
const SP_HIT: float = 40.0
const EXTRA_HIT: float = 5.0
const SLOW_DRAIN: float = 3.0
const DRAWN_UNDER_THE_LIGHT: Array[NodePath] = [^"%BarBack", ^"%BarFill", ^"%RightArrow", ^"%LeftArrow",
		^"%Cross"]
const DRAWN_UNDER_THE_TIP: Array[NodePath] = [^"%ExtraBar"]
const TIP_PARTICLES: Array[NodePath] = [^"%TipSparks", ^"%TipBurst"]


func _initialize() -> void:
	make_platform(-2000.0, 2000.0)
	var player: Player = await spawn_on_floor(Vector2.ZERO)
	if player == null:
		finish([report(false, "The player never landed")])
		return
	var crucifix: Crucifix = player.get_node(^"Crucifix") as Crucifix
	var stand_in: StandInInput = put_a_stand_in(player)
	_progress().reset()
	var results: Array[bool] = []
	var hud: SoulHud = await _make_hud(player, crucifix)
	results.append(_the_light_draws_behind_the_bar_the_arrows_and_the_cross(hud))
	results.append(_the_tip_s_particles_draw_over_the_extra_bar(hud))
	await _drop(hud, crucifix)
	results.append(await _a_hit_only_on_the_extra_leaves_the_bar_s_burn_and_colour(player, crucifix))
	results.append(await _the_ready_light_never_cuts_the_first_raise_s_light_short(player, crucifix, stand_in))
	results.append(await _two_ready_lights_in_a_row_stay_lit_then_go_out(player, crucifix))
	results.append(await _while_the_bar_hides_the_light_waits_for_it(player, crucifix, stand_in))
	results.append(await _with_reduce_motion_the_rays_are_set_still(player, crucifix, stand_in))
	results.append(await _with_the_crucifix_gone_the_powers_never_light_it(player, crucifix, stand_in))
	_progress().reset()
	await remove_player(player)
	finish(results)


func _the_light_draws_behind_the_bar_the_arrows_and_the_cross(hud: SoulHud) -> bool:
	var light: int = hud.get_node(^"%CrossLight").get_index()
	var over: PackedStringArray = []
	for path: NodePath in DRAWN_UNDER_THE_LIGHT:
		if hud.get_node(path).get_index() < light:
			over.append(String(path))
	return report(over.is_empty(), "The cross's light draws before the bar, the arrows with their keys and the cross: %s"
			% ("yes" if over.is_empty() else "no, it draws over " + ", ".join(over)))


func _the_tip_s_particles_draw_over_the_extra_bar(hud: SoulHud) -> bool:
	var under: PackedStringArray = []
	for particles: NodePath in TIP_PARTICLES:
		for path: NodePath in DRAWN_UNDER_THE_TIP:
			if hud.get_node(particles).get_index() < hud.get_node(path).get_index():
				under.append("%s under %s" % [particles, path])
	return report(under.is_empty(), "The tip's sparks and burst draw over the extra SP's bar: %s"
			% ("yes" if under.is_empty() else "no, " + ", ".join(under)))


func _a_hit_only_on_the_extra_leaves_the_bar_s_burn_and_colour(player: Player, crucifix: Crucifix) -> bool:
	var soul_points: SoulPoints = player.soul_points
	soul_points.set_physics_process(false)
	var hud: SoulHud = await _make_hud(player, crucifix)
	var feedback: BarFeedback = hud.get_node(^"%BarFeedback") as BarFeedback
	var trail: ColorRect = hud.get_node(^"%BarTrail") as ColorRect
	var fill: ColorRect = hud.get_node(^"%BarFill") as ColorRect
	feedback.trail_drain = SLOW_DRAIN
	soul_points.take_damage(SP_HIT)
	var burning: bool = await wait_until(func() -> bool: return trail.material != null,
			_frames_of(feedback.trail_hold) + SETTLE_FRAMES)
	await wait_frames(_frames_of(feedback.hit_gap))
	soul_points.feed()
	feedback.burst.emitting = false
	var sp_before: float = soul_points.get_sp()
	soul_points.take_damage(EXTRA_HIT)
	var only_extra: bool = soul_points.get_sp() == sp_before and soul_points.get_extra() > 0.0
	var no_embers: bool = not feedback.burst.emitting
	await process_frame
	var still_burning: bool = trail.material != null
	var unflashed: bool = fill.modulate == Color.WHITE
	var jolted: bool = await wait_until(func() -> bool: return hud.offset.x != 0.0, SETTLE_FRAMES + 2)
	soul_points.take_damage(soul_points.get_extra())
	soul_points.heal(soul_points.get_max_sp())
	soul_points.set_physics_process(true)
	await _drop(hud, crucifix)
	return report(burning and only_extra and still_burning and unflashed and no_embers and jolted,
			("A hit taking only extra SP %s at %.0f SP, while the lost piece burns %s: it keeps burning %s, the bar"
			+ " does not flash %s, no embers rise from the bar %s, the jolt stays %s") % [only_extra, sp_before,
			burning, still_burning, unflashed, no_embers, jolted])


func _the_ready_light_never_cuts_the_first_raise_s_light_short(player: Player, crucifix: Crucifix,
		stand_in: StandInInput) -> bool:
	var hud: SoulHud = await _make_hud(player, crucifix)
	var raised: bool = await _raise(crucifix, stand_in)
	await wait_frames(_frames_of(hud.light_rise_time) + SETTLE_FRAMES)
	var peak: float = _light_parameter(hud, &"strength")
	crucifix.cooldown_finished.emit()
	var lowest: float = peak
	for _frame: int in _frames_of(hud.reveal_light_hold / 2.0):
		await process_frame
		lowest = minf(lowest, _light_parameter(hud, &"strength"))
	var wanted: float = hud.reveal_light_peak
	await _drop(hud, crucifix)
	return report(raised and is_equal_approx(peak, wanted) and is_equal_approx(lowest, peak),
			("His first raise %s lights the cross up to %.2f; the crucifix ready again during its hold keeps it at"
			+ " %.2f") % [raised, peak, lowest])


func _two_ready_lights_in_a_row_stay_lit_then_go_out(player: Player, crucifix: Crucifix) -> bool:
	_progress().mark_event(GameProgress.CRUCIFIX_RAISED)
	var hud: SoulHud = await _make_hud(player, crucifix)
	var light: CanvasItem = hud.get_node(^"%CrossLight") as CanvasItem
	crucifix.cooldown_finished.emit()
	await wait_frames(_frames_of(hud.light_rise_time) + SETTLE_FRAMES)
	crucifix.cooldown_finished.emit()
	var drop: float = 0.0
	var previous: float = _light_parameter(hud, &"strength")
	var peak: float = previous
	var frames: int = _frames_of(hud.light_rise_time + hud.ready_light_hold + hud.light_fall_time) + SETTLE_FRAMES
	var out: bool = false
	for _frame: int in frames:
		await process_frame
		var now: float = _light_parameter(hud, &"strength")
		drop = maxf(drop, previous - now)
		peak = maxf(peak, now)
		previous = now
		if not light.visible:
			out = true
			break
	var wanted: float = hud.ready_light_peak
	var largest_step: float = wanted / _frames_of(hud.light_fall_time) * 2.0
	await _drop(hud, crucifix)
	return report(is_equal_approx(peak, wanted) and drop <= largest_step and out and is_zero_approx(previous),
			("Two ready lights in a row: up to %.2f (%.2f), largest fall in a frame %.3f (under %.3f), then out %s"
			+ " at %.2f") % [peak, wanted, drop, largest_step, out, previous])


func _while_the_bar_hides_the_light_waits_for_it(player: Player, crucifix: Crucifix, stand_in: StandInInput) -> bool:
	var hud: SoulHud = await _make_hud(player, crucifix)
	var light: CanvasItem = hud.get_node(^"%CrossLight") as CanvasItem
	hud.hold_hidden(HIDER)
	var raised: bool = await _raise(crucifix, stand_in)
	await wait_frames(_frames_of(hud.light_rise_time) + SETTLE_FRAMES)
	var dark_while_hidden: bool = not light.visible and is_zero_approx(_light_parameter(hud, &"strength"))
	hud.release_hidden(HIDER)
	await process_frame
	var dark_while_fading: bool = not light.visible
	var lit_once_shown: bool = await wait_until(func() -> bool: return light.visible,
			_frames_of(hud.fade_in_time) + SETTLE_FRAMES)
	await _drop(hud, crucifix)
	return report(raised and dark_while_hidden and dark_while_fading and lit_once_shown, ("His first raise %s while"
			+ " the bar hides: the light off %s, still off as the bar fades in %s, lit once it shows %s")
			% [raised, dark_while_hidden, dark_while_fading, lit_once_shown])


func _with_reduce_motion_the_rays_are_set_still(player: Player, crucifix: Crucifix, stand_in: StandInInput) -> bool:
	var settings: GameSettings = root.get_node(^"Settings") as GameSettings
	var motion_was: bool = settings.is_reduce_motion_on()
	settings.set_reduce_motion(true)
	var hud: SoulHud = await _make_hud(player, crucifix)
	var raised: bool = await _raise(crucifix, stand_in)
	await process_frame
	var motion: Variant = _light_material(hud).get_shader_parameter(&"motion")
	await _drop(hud, crucifix)
	settings.set_reduce_motion(motion_was)
	return report(raised and motion != null and float(motion) == 0.0, ("Reduce motion, his first raise %s: the light's"
			+ " motion set to %s") % [raised, motion])


func _with_the_crucifix_gone_the_powers_never_light_it(player: Player, crucifix: Crucifix,
		stand_in: StandInInput) -> bool:
	_progress().mark_event(GameProgress.CRUCIFIX_RAISED)
	_progress().grant_upgrade(Charm.UPGRADE)
	_progress().grant_upgrade(Stomach.UPGRADE)
	crucifix.lose()
	await process_frame
	var hud: SoulHud = await _make_hud(player, null)
	var light: CanvasItem = hud.get_node(^"%CrossLight") as CanvasItem
	var lit: bool = false
	stand_in.press_power(1)
	for _frame: int in _frames_of(hud.swap_flash_time) + SETTLE_FRAMES:
		await process_frame
		lit = lit or light.visible or _light_parameter(hud, &"strength") > 0.0
	stand_in.crucifix_held = true
	for _frame: int in RAISE_FRAMES:
		await process_frame
		lit = lit or light.visible or _light_parameter(hud, &"strength") > 0.0
	stand_in.crucifix_held = false
	var slot: bool = hud.is_placeholder_shown()
	hud.queue_free()
	await process_frame
	return report(slot and not lit, "No crucifix, the slot shows the powers %s; a swap and a press light the cross %s"
			% [slot, lit])


func _light_material(hud: SoulHud) -> ShaderMaterial:
	return (hud.get_node(^"%CrossLight") as CanvasItem).material as ShaderMaterial


func _light_parameter(hud: SoulHud, parameter: StringName) -> float:
	var value: Variant = _light_material(hud).get_shader_parameter(parameter)
	return 0.0 if value == null else float(value)


func _frames_of(seconds: float) -> int:
	return ceili(seconds * Engine.physics_ticks_per_second)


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


func _progress() -> GameProgress:
	return root.get_node(^"GameState") as GameProgress
