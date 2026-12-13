extends "res://tests/support/player_test.gd"

const HUD_SCENE: PackedScene = preload("res://scenes/screens/soul_hud/soul_hud.tscn")
const BarInk = preload("res://scenes/screens/soul_hud/soul_bar_ink.gd")
const BarFeedback = preload("res://scenes/screens/soul_hud/soul_bar_feedback.gd")
const INK_SHADER_PATH: String = "res://scenes/others/shaders/soul_bar_ink.gdshader"
const BURN_SHADER_PATH: String = "res://scenes/others/shaders/soul_bar_burn.gdshader"
const PARTICLES: Array[NodePath] = [^"%BarBurst", ^"%TipSparks", ^"%TipBurst"]
const TIME_ROLLOVER_SETTING: String = "rendering/limits/time/time_rollover_secs"
const FLOOR_START: Vector2 = Vector2(0.0, 0.0)
const HIT: float = 40.0
const SMALL_HIT: float = 5.0
const RAMP_FRAMES: int = 120
const REGEN_WAIT_MARGIN: int = 30
const SETTLE_FRAMES: int = 3
const POSITION_TOLERANCE: float = 0.5
const GLOW_TOLERANCE: float = 0.01
const TICK_SLACK: int = 2
const PAUSE_FRAMES: int = 30
const EDGE_CONTRAST: float = 3.0
const RIM: StringName = &"rim_color"
const CORE: StringName = &"core_color"
const FILL_EDGE: StringName = &"fill_edge"
const STRAIGHT_ANGLE: float = 180.0


func _initialize() -> void:
	make_platform(-2000.0, 2000.0)
	var player: Player = await spawn_on_floor(FLOOR_START)
	if player == null:
		finish([report(false, "The player never landed")])
		return
	put_a_stand_in(player)
	var settings: GameSettings = root.get_node(^"Settings") as GameSettings
	var motion_was: bool = settings.is_reduce_motion_on()
	var fewer_was: bool = settings.is_reduced_particles_on()
	settings.set_reduce_motion(false)
	settings.set_reduced_particles(false)
	var hud: SoulHud = HUD_SCENE.instantiate() as SoulHud
	hud.player = player
	root.add_child(hud)
	var soul_points: SoulPoints = player.soul_points
	var results: Array[bool] = []
	results.append(_every_particle_is_a_disc_moved_every_frame(hud))
	results.append(_the_burn_edge_stands_out_from_the_fill_and_the_piece(hud))
	results.append(_the_sweep_passes_whole_before_time_rolls_over(hud))
	results.append(await _at_rest_only_the_shader_moves(hud))
	results.append(await _regenerating_the_tip_glows_with_the_rate_and_sparks(hud, soul_points))
	results.append(await _the_stretch_gained_lately_is_lighter(hud, soul_points))
	results.append(await _a_hit_puts_the_light_out(hud, soul_points))
	results.append(await _full_again_the_tip_bursts_and_the_light_settles(hud, soul_points))
	results.append(await _a_hit_burns_the_lost_piece_and_embers_rise(hud, soul_points))
	results.append(await _the_burn_gets_the_fill_edge_after_a_hit_and_a_heal(hud, soul_points))
	results.append(await _a_hit_mid_descent_holds_the_piece_flat_then_burns_again(hud, soul_points))
	results.append(await _a_pause_mid_descent_holds_the_piece_and_its_burn(hud, soul_points))
	results.append(await _reduce_motion_mid_descent_puts_the_burn_out_at_once(hud, soul_points, settings))
	results.append(await _the_sparks_take_the_fill_colour_across_low(hud, soul_points))
	results.append(await _a_new_gained_time_resizes_the_ring(hud, soul_points))
	results.append(await _the_sweep_fades_out_while_the_tip_glows(hud, soul_points))
	settings.set_reduce_motion(true)
	results.append(await _with_reduce_motion_the_ink_and_the_tip_keep_still(hud, soul_points))
	settings.set_reduce_motion(false)
	settings.set_reduced_particles(true)
	results.append(await _fewer_particles_halves_the_sparks_and_the_burst(hud, soul_points, settings))
	settings.set_reduce_motion(motion_was)
	settings.set_reduced_particles(fewer_was)
	hud.queue_free()
	await remove_player(player)
	finish(results)


func _at_rest_only_the_shader_moves(hud: SoulHud) -> bool:
	var ink: BarInk = _ink_of(hud)
	var fill: ColorRect = hud.get_node(^"%BarFill") as ColorRect
	var material: ShaderMaterial = fill.material as ShaderMaterial
	var shader_path: String = material.shader.resource_path if material != null and material.shader != null else ""
	await wait_frames(_ring_frames(ink) + SETTLE_FRAMES)
	var own: bool = material != null and material.resource_local_to_scene
	var dark: bool = ink.get_tip_glow() == 0.0 and ink.get_gain_from() >= fill.size.x
	var sparks: bool = _sparks_of(hud).emitting
	var asleep: bool = not ink.is_physics_processing()
	return report(shader_path == INK_SHADER_PATH and own and not ink.is_frozen() and dark and not sparks
			and asleep, ("At rest: the fill's shader is %s, its own copy %s, flowing %s, tip and gained stretch"
			+ " dark %s, sparks %s, the ink's script asleep %s") % [shader_path, own, not ink.is_frozen(), dark,
			sparks, asleep])


func _regenerating_the_tip_glows_with_the_rate_and_sparks(hud: SoulHud, soul_points: SoulPoints) -> bool:
	var ink: BarInk = _ink_of(hud)
	var sparks: CPUParticles2D = _sparks_of(hud)
	soul_points.take_damage(HIT)
	var dark_in_the_pause: bool = ink.get_tip_glow() == 0.0 and not sparks.emitting
	if not await _wait_for_regeneration(soul_points):
		return report(false, "Regenerating: it never started")
	await physics_frame
	var first_rate: float = soul_points.get_regen_rate()
	var first_glow: float = ink.get_tip_glow()
	await wait_frames(RAMP_FRAMES)
	var rate: float = soul_points.get_regen_rate()
	var glow: float = ink.get_tip_glow()
	var top: float = soul_points.stats.regen_top_per_second
	var per_rate: float = ink.tip_glow_at_top_rate / top
	var proportional: bool = absf(first_glow - first_rate * per_rate) < GLOW_TOLERANCE \
			and absf(glow - rate * per_rate) < GLOW_TOLERANCE and glow > first_glow
	var tip_x: float = _back_of(hud).position.x + _fill_of(hud).size.x
	var at_tip: bool = absf(sparks.position.x - tip_x) <= POSITION_TOLERANCE
	return report(dark_in_the_pause and proportional and sparks.emitting and sparks.amount == ink.spark_amount
			and at_tip, ("Regenerating: dark in the pause %s; glow %.3f at %.2f SP/s and %.3f at %.2f SP/s, in"
			+ " step with the rate %s; %d sparks %s at x %.1f (tip %.1f)") % [dark_in_the_pause, first_glow,
			first_rate, glow, rate, proportional, sparks.amount, sparks.emitting, sparks.position.x, tip_x])


func _the_stretch_gained_lately_is_lighter(hud: SoulHud, soul_points: SoulPoints) -> bool:
	var ink: BarInk = _ink_of(hud)
	var fill: ColorRect = _fill_of(hud)
	var widths: Array[float] = []
	for _frame: int in _ring_frames(ink) + TICK_SLACK:
		await physics_frame
		widths.push_front(fill.size.x)
	var gained: float = fill.size.x - ink.get_gain_from()
	var span: int = _ring_frames(ink) - 1
	var least: float = widths[0] - widths[span - 1]
	var most: float = widths[0] - widths[span + 1]
	var lighter: bool = gained > 0.0 and gained >= least - POSITION_TOLERANCE \
			and gained <= most + POSITION_TOLERANCE
	return report(soul_points.get_regen_rate() > 0.0 and lighter, ("Gained stretch: %.2f px behind the tip"
			+ " are lighter, what the last %.2f s gave (%.2f to %.2f px)") % [gained, ink.gained_time, least,
			most])


func _a_hit_puts_the_light_out(hud: SoulHud, soul_points: SoulPoints) -> bool:
	var ink: BarInk = _ink_of(hud)
	var sparks: CPUParticles2D = _sparks_of(hud)
	var fill: ColorRect = _fill_of(hud)
	var lit_before: bool = ink.get_tip_glow() > 0.0 and sparks.emitting
	soul_points.take_damage(SMALL_HIT)
	var out_at_once: bool = ink.get_tip_glow() == 0.0 and not sparks.emitting
	await wait_frames(SETTLE_FRAMES)
	var no_stretch: bool = ink.get_gain_from() >= fill.size.x
	return report(lit_before and out_at_once and no_stretch, ("A hit: lit before %s, glow and sparks out in"
			+ " the same frame %s, no lighter stretch after it %s") % [lit_before, out_at_once, no_stretch])


func _full_again_the_tip_bursts_and_the_light_settles(hud: SoulHud, soul_points: SoulPoints) -> bool:
	var ink: BarInk = _ink_of(hud)
	var feedback: BarFeedback = _feedback_of(hud)
	var burst: CPUParticles2D = _tip_burst_of(hud)
	var fill: ColorRect = _fill_of(hud)
	var back: ColorRect = _back_of(hud)
	soul_points.heal(soul_points.get_max_sp())
	var end_x: float = back.position.x + back.size.x
	var bursting: bool = burst.emitting and burst.amount == feedback.tip_burst_amount \
			and absf(burst.position.x - end_x) <= POSITION_TOLERANCE
	var up_angle: float = rad_to_deg(atan2(-burst.direction.y, burst.direction.x))
	var all_rise: bool = burst.gravity.y < 0.0 and up_angle - burst.spread > 0.0 \
			and up_angle + burst.spread < STRAIGHT_ANGLE
	var lighter_at_once: bool = ink.get_gain_from() < fill.size.x
	var dark_tip: bool = ink.get_tip_glow() == 0.0 and not _sparks_of(hud).emitting
	await wait_frames(_ring_frames(ink) + SETTLE_FRAMES)
	var settled: bool = ink.get_gain_from() >= fill.size.x and not ink.is_physics_processing()
	return report(bursting and all_rise and lighter_at_once and dark_tip and settled, ("Full again: %d sparks"
			+ " burst at x %.1f (end %.1f) %s, all rising (%.0f° ± %.0f°) %s; the stretch just gained lighter %s;"
			+ " tip dark %s; after %.2f s settled and the script asleep %s") % [burst.amount, burst.position.x,
			end_x, bursting, up_angle, burst.spread, all_rise, lighter_at_once, dark_tip, ink.gained_time, settled])


func _with_reduce_motion_the_ink_and_the_tip_keep_still(hud: SoulHud, soul_points: SoulPoints) -> bool:
	var ink: BarInk = _ink_of(hud)
	var sparks: CPUParticles2D = _sparks_of(hud)
	var fill: ColorRect = _fill_of(hud)
	await physics_frame
	var frozen: bool = ink.is_frozen()
	soul_points.take_damage(HIT)
	await wait_frames(_frames_of(_feedback_of(hud).trail_hold) + SETTLE_FRAMES)
	var no_burn: bool = _trail_of(hud).material == null
	if not await _wait_for_regeneration(soul_points):
		return report(false, "Reduce motion: regeneration never started")
	await physics_frame
	var first_glow: float = ink.get_tip_glow()
	await wait_frames(RAMP_FRAMES)
	var glow: float = ink.get_tip_glow()
	var fixed: bool = first_glow == ink.still_tip_glow and glow == ink.still_tip_glow
	var no_stretch: bool = ink.get_gain_from() >= fill.size.x
	var no_sparks: bool = not sparks.emitting
	soul_points.heal(soul_points.get_max_sp())
	var no_burst: bool = not _tip_burst_of(hud).emitting
	await wait_frames(_ring_frames(ink) + SETTLE_FRAMES)
	return report(frozen and no_burn and fixed and no_stretch and no_sparks and no_burst, ("Reduce motion: the"
			+ " ink frozen %s; the lost piece drains without burning %s; the tip at %.2f and %.2f, fixed %s; no"
			+ " lighter stretch %s, no sparks %s, no burst when full %s") % [frozen, no_burn, first_glow, glow,
			fixed, no_stretch, no_sparks, no_burst])


func _every_particle_is_a_disc_moved_every_frame(hud: SoulHud) -> bool:
	var wrong: PackedStringArray = []
	for node_path: NodePath in PARTICLES:
		var particles: CPUParticles2D = hud.get_node(node_path) as CPUParticles2D
		var disc: GradientTexture2D = particles.texture as GradientTexture2D
		var hard: bool = disc != null and disc.fill == GradientTexture2D.FILL_RADIAL and disc.gradient != null \
				and disc.gradient.interpolation_mode == Gradient.GRADIENT_INTERPOLATE_CONSTANT
		if not hard or particles.fixed_fps != 0:
			wrong.append(String(node_path))
	return report(wrong.is_empty(), "Every particle of the bar is a hard-edged disc moved every frame: %s"
			% ("yes" if wrong.is_empty() else "not " + ", ".join(wrong)))


func _the_sweep_passes_whole_before_time_rolls_over(hud: SoulHud) -> bool:
	var period: float = _sweep_value(hud, "sweep_period")
	var travel: float = _sweep_value(hud, "sweep_travel")
	var rollover: float = ProjectSettings.get_setting(TIME_ROLLOVER_SETTING)
	var passes: float = rollover / period
	var whole: bool = is_equal_approx(passes, roundf(passes))
	return report(whole and travel < period, ("The sweep: every %.2f s, %.2f s across; %.1f passes in the %.0f s"
			+ " before the shaders' time rolls over, a whole number %s") % [period, travel, passes, rollover, whole])


func _the_sweep_fades_out_while_the_tip_glows(hud: SoulHud, soul_points: SoulPoints) -> bool:
	var ink: BarInk = _ink_of(hud)
	var fill: ColorRect = _fill_of(hud)
	var open_at_rest: bool = is_equal_approx(ink.get_sweep_gate(), 1.0)
	soul_points.take_damage(HIT)
	await physics_frame
	var hit_width: bool = is_equal_approx(_fill_parameter(hud, &"fill_width"), fill.size.x)
	if not await _wait_for_regeneration(soul_points):
		return report(false, "Sweep: the regeneration never started")
	var between: bool = false
	for _frame: int in _frames_of(ink.sweep_fade_time) + SETTLE_FRAMES:
		await process_frame
		between = between or (ink.get_sweep_gate() > 0.0 and ink.get_sweep_gate() < 1.0)
	var shut: bool = is_zero_approx(ink.get_sweep_gate()) and is_zero_approx(_fill_parameter(hud, &"sweep_gate"))
	await _back_to_full(hud, soul_points)
	var reopened: bool = await wait_until(func() -> bool: return is_equal_approx(ink.get_sweep_gate(), 1.0),
			_frames_of(ink.sweep_fade_time) + SETTLE_FRAMES)
	var full_width: bool = is_equal_approx(_fill_parameter(hud, &"fill_width"), fill.size.x)
	return report(open_at_rest and hit_width and between and shut and reopened and full_width, ("Sweep: on at rest"
			+ " %s; its end at the fill's after a hit %s and when full %s; with the tip glowing it fades %s to off %s,"
			+ " and comes back when it stops %s") % [open_at_rest, hit_width, full_width, between, shut, reopened])


func _a_hit_burns_the_lost_piece_and_embers_rise(hud: SoulHud, soul_points: SoulPoints) -> bool:
	var feedback: BarFeedback = _feedback_of(hud)
	var trail: ColorRect = _trail_of(hud)
	var embers: CPUParticles2D = hud.get_node(^"%BarBurst") as CPUParticles2D
	await wait_frames(_frames_of(feedback.hit_gap))
	soul_points.take_damage(HIT)
	var rising: bool = embers.emitting and embers.amount == feedback.burst_amount and embers.direction.y < 0.0 \
			and embers.gravity.y < 0.0
	await wait_frames(SETTLE_FRAMES)
	var flat_while_held: bool = trail.material == null
	await wait_frames(_frames_of(feedback.trail_hold))
	var burn: ShaderMaterial = trail.material as ShaderMaterial
	var burn_path: String = burn.shader.resource_path if burn != null and burn.shader != null else ""
	var burning: bool = burn != null and burn == feedback.trail_burn and burn_path == BURN_SHADER_PATH
	await wait_frames(_frames_of(feedback.trail_drain) + SETTLE_FRAMES)
	var out_after: bool = trail.material == null and trail.size.x <= _fill_of(hud).size.x + POSITION_TOLERANCE
	soul_points.heal(soul_points.get_max_sp())
	await wait_frames(_ring_frames(_ink_of(hud)) + SETTLE_FRAMES)
	return report(rising and flat_while_held and burning and out_after, ("A hit: %d embers rise from the lost"
			+ " piece %s; the piece flat while held %s, burning (%s) while it drains %s, flat again at the"
			+ " bar's end after %s") % [embers.amount, rising, flat_while_held, burn_path, burning, out_after])


func _the_burn_edge_stands_out_from_the_fill_and_the_piece(hud: SoulHud) -> bool:
	var feedback: BarFeedback = _feedback_of(hud)
	var burn: ShaderMaterial = feedback.trail_burn
	var rim_value: Variant = burn.get_shader_parameter(RIM) if burn != null else null
	var core_value: Variant = burn.get_shader_parameter(CORE) if burn != null else null
	if not rim_value is Color or not core_value is Color:
		return report(false, "The burn edge: its material sets no Rim Color or Core Color to check")
	var rim: Color = rim_value
	var core: Color = core_value
	var pairs: Array[Array] = [
		["rim", rim, "cyan fill", hud.fill_color],
		["rim", rim, "low fill", feedback.low_color],
		["rim", rim, "low fill at the pulse's dip", feedback.low_color.darkened(feedback.low_dip)],
		["rim", rim, "lost piece", _trail_of(hud).color],
		["rim", rim, "core", core],
		["core", core, "empty bar", hud.empty_color],
	]
	var lines: PackedStringArray = []
	var weakest: float = INF
	for pair: Array in pairs:
		var ratio: float = _contrast(pair[1], pair[3])
		weakest = minf(weakest, ratio)
		lines.append("%s on %s %.2f:1" % [pair[0], pair[2], ratio])
	return report(weakest >= EDGE_CONTRAST, ("The burn edge: the dark band stands %.0f:1 or more from the fill,"
			+ " the lost piece and the light border, and the border from the empty bar: %s")
			% [EDGE_CONTRAST, ", ".join(lines)])


func _the_burn_gets_the_fill_edge_after_a_hit_and_a_heal(hud: SoulHud, soul_points: SoulPoints) -> bool:
	var feedback: BarFeedback = _feedback_of(hud)
	var burn: ShaderMaterial = feedback.trail_burn
	var declared: bool = burn != null and burn.shader != null and burn.shader.get_shader_uniform_list().any(
			func(uniform: Dictionary) -> bool: return uniform["name"] == String(FILL_EDGE))
	await wait_frames(_frames_of(feedback.hit_gap))
	soul_points.take_damage(HIT)
	await wait_frames(_frames_of(feedback.trail_hold) + SETTLE_FRAMES)
	var after_hit: float = _fill_edge_error(hud, burn)
	soul_points.heal(SMALL_HIT)
	await wait_frames(SETTLE_FRAMES)
	var after_heal: float = _fill_edge_error(hud, burn)
	await wait_frames(_frames_of(feedback.trail_drain) + SETTLE_FRAMES)
	soul_points.heal(soul_points.get_max_sp())
	await wait_frames(_ring_frames(_ink_of(hud)) + SETTLE_FRAMES)
	return report(declared and after_hit <= POSITION_TOLERANCE and after_heal <= POSITION_TOLERANCE, ("The burn"
			+ " gets the fill's end: the shader takes Fill Edge %s; the edge it gets is %.2f px"
			+ " off the fill's end after a hit and %.2f px after a heal mid-descent")
			% [declared, after_hit, after_heal])


func _fill_edge_error(hud: SoulHud, burn: ShaderMaterial) -> float:
	var value: Variant = burn.get_shader_parameter(FILL_EDGE) if burn != null else null
	if not value is float:
		return INF
	var fill: ColorRect = _fill_of(hud)
	return absf(value - (fill.position.x + fill.size.x - _trail_of(hud).position.x))


func _a_hit_mid_descent_holds_the_piece_flat_then_burns_again(hud: SoulHud, soul_points: SoulPoints) -> bool:
	var feedback: BarFeedback = _feedback_of(hud)
	var trail: ColorRect = _trail_of(hud)
	await wait_frames(_frames_of(feedback.hit_gap))
	soul_points.take_damage(HIT)
	await wait_frames(_frames_of(feedback.trail_hold) + SETTLE_FRAMES)
	var burning: bool = trail.material == feedback.trail_burn
	soul_points.take_damage(SMALL_HIT)
	var flat_at_once: bool = trail.material == null
	await wait_frames(_frames_of(feedback.trail_hold) + SETTLE_FRAMES)
	var burning_again: bool = trail.material == feedback.trail_burn
	await wait_frames(_frames_of(feedback.trail_drain) + SETTLE_FRAMES)
	var out_after: bool = trail.material == null and trail.size.x <= _fill_of(hud).size.x + POSITION_TOLERANCE
	await _back_to_full(hud, soul_points)
	return report(burning and flat_at_once and burning_again and out_after, ("A hit mid-descent: burning before"
			+ " %s, flat in the same frame %s, burning again after the hold %s, flat at the bar's end %s")
			% [burning, flat_at_once, burning_again, out_after])


func _a_pause_mid_descent_holds_the_piece_and_its_burn(hud: SoulHud, soul_points: SoulPoints) -> bool:
	var feedback: BarFeedback = _feedback_of(hud)
	var trail: ColorRect = _trail_of(hud)
	await wait_frames(_frames_of(feedback.hit_gap))
	soul_points.take_damage(HIT)
	await wait_frames(_frames_of(feedback.trail_hold + feedback.trail_drain / 2.0))
	paused = true
	var width: float = trail.size.x
	await wait_frames(PAUSE_FRAMES)
	var held: bool = trail.size.x == width and width > _fill_of(hud).size.x
	var still_burning: bool = trail.material == feedback.trail_burn
	paused = false
	await wait_frames(_frames_of(feedback.trail_drain) + SETTLE_FRAMES)
	var out_after: bool = trail.material == null and trail.size.x <= _fill_of(hud).size.x + POSITION_TOLERANCE
	await _back_to_full(hud, soul_points)
	return report(held and still_burning and out_after, ("A pause mid-descent: the piece held at %.1f px %s,"
			+ " still burning %s; after it, flat at the bar's end %s") % [width, held, still_burning, out_after])


func _reduce_motion_mid_descent_puts_the_burn_out_at_once(hud: SoulHud, soul_points: SoulPoints,
		settings: GameSettings) -> bool:
	var feedback: BarFeedback = _feedback_of(hud)
	var trail: ColorRect = _trail_of(hud)
	await wait_frames(_frames_of(feedback.hit_gap))
	soul_points.take_damage(HIT)
	await wait_frames(_frames_of(feedback.trail_hold) + SETTLE_FRAMES)
	var burning: bool = trail.material == feedback.trail_burn
	settings.set_reduce_motion(true)
	var out_at_once: bool = trail.material == null
	settings.set_reduce_motion(false)
	var back_on: bool = trail.material == feedback.trail_burn
	paused = true
	await wait_frames(SETTLE_FRAMES)
	settings.set_reduce_motion(true)
	var out_in_the_pause: bool = trail.material == null
	paused = false
	await wait_frames(_frames_of(feedback.trail_drain) + SETTLE_FRAMES)
	var stays_out: bool = trail.material == null
	settings.set_reduce_motion(false)
	var out_after: bool = trail.material == null
	await _back_to_full(hud, soul_points)
	return report(burning and out_at_once and back_on and out_in_the_pause and stays_out and out_after,
			("Reduce motion mid-descent: burning %s; switched on, out in the same frame %s; off again, back"
			+ " %s; on in a pause, out %s and still out to the end %s; off after the end, no burn %s")
			% [burning, out_at_once, back_on, out_in_the_pause, stays_out, out_after])


func _the_sparks_take_the_fill_colour_across_low(hud: SoulHud, soul_points: SoulPoints) -> bool:
	var ink: BarInk = _ink_of(hud)
	var sparks: CPUParticles2D = _sparks_of(hud)
	var fill: ColorRect = _fill_of(hud)
	var low_at: float = soul_points.stats.low_threshold
	soul_points.take_damage(soul_points.get_sp() - low_at + SMALL_HIT)
	if not await _wait_for_regeneration(soul_points):
		return report(false, "Sparks across Low: regeneration never started")
	await physics_frame
	var low_tint: bool = soul_points.is_low() and sparks.emitting \
			and sparks.color == fill.color.lightened(ink.spark_lightening)
	soul_points.heal(SMALL_HIT * 2.0)
	await physics_frame
	var normal_tint: bool = not soul_points.is_low() and sparks.emitting \
			and sparks.color == fill.color.lightened(ink.spark_lightening)
	await _back_to_full(hud, soul_points)
	return report(low_tint and normal_tint, ("Sparks across Low: the low fill's tint while low %s, the cyan"
			+ " fill's tint one frame after the SP rises past Low %s") % [low_tint, normal_tint])


func _a_new_gained_time_resizes_the_ring(hud: SoulHud, soul_points: SoulPoints) -> bool:
	var ink: BarInk = _ink_of(hud)
	var gained_was: float = ink.gained_time
	soul_points.take_damage(HIT)
	if not await _wait_for_regeneration(soul_points):
		return report(false, "A new Gained Time: regeneration never started")
	ink.gained_time = gained_was * 2.0
	var lighter: bool = await _the_stretch_gained_lately_is_lighter(hud, soul_points)
	ink.gained_time = gained_was
	await _back_to_full(hud, soul_points)
	return lighter


func _fewer_particles_halves_the_sparks_and_the_burst(hud: SoulHud, soul_points: SoulPoints,
		settings: GameSettings) -> bool:
	var ink: BarInk = _ink_of(hud)
	var feedback: BarFeedback = _feedback_of(hud)
	var sparks: CPUParticles2D = _sparks_of(hud)
	soul_points.take_damage(HIT)
	if not await _wait_for_regeneration(soul_points):
		return report(false, "Fewer particles: regeneration never started")
	await physics_frame
	var spark_count: int = sparks.amount
	var sparking: bool = sparks.emitting
	soul_points.heal(soul_points.get_max_sp())
	var burst_count: int = _tip_burst_of(hud).amount
	await wait_frames(_ring_frames(ink) + SETTLE_FRAMES)
	var sparks_wanted: int = settings.particle_amount(ink.spark_amount)
	var burst_wanted: int = settings.particle_amount(feedback.tip_burst_amount)
	return report(sparking and spark_count == sparks_wanted and spark_count < ink.spark_amount
			and burst_count == burst_wanted and burst_count < feedback.tip_burst_amount, ("Fewer particles: %d"
			+ " sparks (want %d of %d) %s, %d in the burst (want %d of %d)") % [spark_count, sparks_wanted,
			ink.spark_amount, sparking, burst_count, burst_wanted, feedback.tip_burst_amount])


func _wait_for_regeneration(soul_points: SoulPoints) -> bool:
	var frames: int = soul_points.stats.get_regen_delay_frames() + REGEN_WAIT_MARGIN
	return await wait_until(func() -> bool: return soul_points.get_regen_rate() > 0.0, frames)


func _back_to_full(hud: SoulHud, soul_points: SoulPoints) -> void:
	soul_points.heal(soul_points.get_max_sp())
	await wait_frames(_ring_frames(_ink_of(hud)) + SETTLE_FRAMES)


func _contrast(a: Color, b: Color) -> float:
	var la: float = a.srgb_to_linear().get_luminance()
	var lb: float = b.srgb_to_linear().get_luminance()
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)


func _frames_of(seconds: float) -> int:
	return ceili(seconds * Engine.physics_ticks_per_second)


func _fill_parameter(hud: SoulHud, parameter: StringName) -> float:
	var value: Variant = (_fill_of(hud).material as ShaderMaterial).get_shader_parameter(parameter)
	return NAN if value == null else float(value)


func _sweep_value(hud: SoulHud, uniform: String) -> float:
	var set_in_scene: float = _fill_parameter(hud, StringName(uniform))
	if not is_nan(set_in_scene):
		return set_in_scene
	return _uniform_default((_fill_of(hud).material as ShaderMaterial).shader, uniform)


func _uniform_default(shader: Shader, uniform: String) -> float:
	var pattern: RegEx = RegEx.create_from_string("uniform float " + uniform + "\\b[^=;]*=\\s*([-0-9.]+)\\s*;")
	var found: RegExMatch = pattern.search(shader.code)
	return found.get_string(1).to_float() if found != null else NAN


func _trail_of(hud: SoulHud) -> ColorRect:
	return hud.get_node(^"%BarTrail") as ColorRect


func _ring_frames(ink: BarInk) -> int:
	return ceili(ink.gained_time * Engine.physics_ticks_per_second) + 1


func _ink_of(hud: SoulHud) -> BarInk:
	return hud.get_node(^"%BarInk") as BarInk


func _feedback_of(hud: SoulHud) -> BarFeedback:
	return hud.get_node(^"%BarFeedback") as BarFeedback


func _sparks_of(hud: SoulHud) -> CPUParticles2D:
	return hud.get_node(^"%TipSparks") as CPUParticles2D


func _tip_burst_of(hud: SoulHud) -> CPUParticles2D:
	return hud.get_node(^"%TipBurst") as CPUParticles2D


func _fill_of(hud: SoulHud) -> ColorRect:
	return hud.get_node(^"%BarFill") as ColorRect


func _back_of(hud: SoulHud) -> ColorRect:
	return hud.get_node(^"%BarBack") as ColorRect
