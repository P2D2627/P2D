# Checks that the answers on the wheel read well.
extends "res://tests/support/player_test.gd"

const BALLOON_SCENE: PackedScene = preload("res://scenes/screens/dialogue_balloon.tscn")
## XAG 101's body text size for a 1080p screen seen from the couch, in pixels.
const MIN_SCREEN_SIZE: float = 26.0
## The longest menu texts of level 1's script, as the script writes them.
const LONGEST: Array[String] = ["(Say you're not weak like them)", "(Admit you might be like them)",
		"(Say you've earned a reward)", "(Ask what happened to them)"]
## Frames for a grow or a shrink to end.
const GROW_FRAMES: int = 30
## How far the pointed answer's centre may move as it grows, in pixels.
const CENTRE_TOLERANCE: float = 0.5
## Plate settings other than the scene's, as if tuned in Remote.
const TUNED_FEATHER: float = 10.0
const TUNED_DARKNESS: float = 0.5
const TUNED_CORNER: float = 6.0
const TUNED_GRAIN: float = 20.0
const TUNED_RAGGED: float = 0.3
const TUNED_DRIFT: float = 3.0
## How far past the core's edge a corner of the text may be, in pixels.
const ON_THE_ARC: float = 0.01
## Frames the mist is watched for, running and then paused.
const DRIFT_FRAMES: int = 30
const TEXT_SIZES_IN_TURN: Array[float] = [1.0, 1.25, 1.4, 1.0]
const NOT_ON_SHOW: float = -1.0
const LEAST_CONTRAST: float = 4.5
const LEAST_INK_ON_SCREEN: float = 0.92
const LUMINANCE_FLARE: float = 0.05
const LARGER_TEXT: float = 1.25


func _initialize() -> void:
	await process_frame
	var results: Array[bool] = []
	results.append(await _answers_use_the_font_at_a_readable_size())
	results.append(await _the_pointed_answer_grows_and_keeps_its_colours())
	results.append(await _the_pointed_answer_sits_on_a_soft_shadow())
	results.append(await _the_shadow_takes_its_settings_and_has_a_plain_fallback())
	results.append(await _the_mist_drifts_only_while_the_game_runs())
	results.append(await _the_mist_holds_still_with_the_motion_options())
	results.append(await _a_mist_pointed_at_again_with_less_motion_runs_on_without_a_jump())
	results.append(await _the_core_holds_the_corners_of_the_text())
	results.append(await _with_larger_text_every_answer_sits_on_a_mist())
	results.append(await _larger_text_chosen_in_the_pause_shows_every_mist_on_the_clock())
	results.append(await _with_larger_text_the_motion_options_hold_every_mist())
	finish(results)


func _answers_use_the_font_at_a_readable_size() -> bool:
	var balloon: DialogueBalloon = _add_balloon()
	var wheel: DialogueWheel = balloon.get_node(^"%Wheel") as DialogueWheel
	wheel.responses = _answers(LONGEST)
	await wait_frames(2)
	var passed: bool = wheel.answer_font != null and wheel.intent_font != null
	var seen: Array[String] = []
	for index: int in LONGEST.size():
		var label: Label = wheel.slots[index].get_node(^"Text") as Label
		var on_screen: float = label.get_theme_font_size(&"font_size") * label.get_global_transform_with_canvas().get_scale().y
		var whole: bool = label.get_line_count() <= wheel.max_text_lines
		var font: Font = wheel.intent_font if DialogueBalloon.is_intent(LONGEST[index]) else wheel.answer_font
		var ok: bool = label.get_theme_font(&"font") == font and on_screen >= MIN_SCREEN_SIZE and whole
		passed = passed and ok
		seen.append("\"%s\" %.1f px, %d lines" % [label.text, on_screen, label.get_line_count()])
	balloon.queue_free()
	await wait_frames(2)
	return report(passed, "answers in the Answer Font, intents in the Intent Font, at least %.0f px on screen, whole: %s"
			% [MIN_SCREEN_SIZE, seen])


func _the_pointed_answer_grows_and_keeps_its_colours() -> bool:
	var balloon: DialogueBalloon = _add_balloon()
	var wheel: DialogueWheel = balloon.get_node(^"%Wheel") as DialogueWheel
	wheel.responses = _answers(["Answer 1", "Answer 2", "Answer 3"])
	(balloon.get_node(^"%Balloon") as Control).show()
	wheel.show()
	await wait_frames(2)
	var centre_before: Vector2 = _centre(wheel.slots[0])
	Input.action_press(wheel.aim_left)
	await wait_frames(GROW_FRAMES)
	var pointed: int = wheel.selected
	var grown: float = wheel.slots[0].scale.x
	var others: bool = is_equal_approx(wheel.slots[1].scale.x, 1.0) and is_equal_approx(wheel.slots[2].scale.x, 1.0)
	var moved: float = _centre(wheel.slots[0]).distance_to(centre_before)
	var colours: bool = true
	for slot: Control in wheel.slots.slice(0, 3):
		var label: Label = slot.get_node(^"Text") as Label
		colours = (colours and label.get_theme_color(&"font_color") == Color.WHITE
				and label.get_theme_color(&"font_outline_color") == Color.BLACK)
	Input.action_release(wheel.aim_left)
	await wait_frames(GROW_FRAMES)
	var back: float = wheel.slots[0].scale.x
	var wanted: float = wheel.pointed_scale
	var passed: bool = (pointed == 0 and is_equal_approx(grown, wanted) and others and moved <= CENTRE_TOLERANCE
			and colours and is_equal_approx(back, 1.0) and wanted > 1.0)
	balloon.queue_free()
	await wait_frames(2)
	return report(passed, ("pointed %d grows to %.2f (Pointed Scale %.2f), its centre moved %.2f px, the "
			+ "others stay %s; all white with a black outline %s; let go, back to %.2f")
			% [pointed, grown, wanted, moved, others, colours, back])


## The pointed answer's plate is a soft shadow with no edge.
func _the_pointed_answer_sits_on_a_soft_shadow() -> bool:
	var balloon: DialogueBalloon = _add_balloon()
	var wheel: DialogueWheel = balloon.get_node(^"%Wheel") as DialogueWheel
	wheel.responses = _answers(["Answer 1", "Answer 2", "Answer 3"])
	(balloon.get_node(^"%Balloon") as Control).show()
	wheel.show()
	await wait_frames(2)
	var plate: Control = wheel.slots[0].get_node(^"Plate") as Control
	var shadow: Control = plate.get_node_or_null(^"Shadow") as Control
	var none_at_rest: bool = shadow == null or not shadow.is_visible_in_tree()
	Input.action_press(wheel.aim_left)
	await wait_frames(GROW_FRAMES)
	var feather: float = wheel.plate_feather
	var darkness: float = wheel.plate_darkness
	var plate_class: String = plate.get_class()
	var no_box: bool = plate_class == "Control"
	var shows: bool = shadow != null and shadow.is_visible_in_tree()
	var around: bool = (shadow != null and shadow.position.is_equal_approx(-Vector2.ONE * feather)
			and shadow.size.is_equal_approx(plate.size + Vector2.ONE * feather * 2.0))
	var material: ShaderMaterial = shadow.material as ShaderMaterial if shadow != null else null
	var told: bool = (material != null and material.get_shader_parameter(&"size") == shadow.size
			and is_equal_approx(material.get_shader_parameter(&"feather"), feather)
			and is_equal_approx(material.get_shader_parameter(&"darkness"), darkness))
	Input.action_release(wheel.aim_left)
	await wait_frames(GROW_FRAMES)
	var passed: bool = (none_at_rest and no_box and shows and around and told and feather > 0.0
			and darkness > 0.0)
	balloon.queue_free()
	await wait_frames(2)
	return report(passed, ("soft shadow: none at rest %s; pointed, the plate draws no box %s (%s), the shadow"
			+ " shows %s, %.0f px past the plate on every side %s, its shader told its size, feather and"
			+ " darkness %s (%.2f)") % [none_at_rest, no_box, plate_class, shows, feather, around, told,
			darkness])


## The mist takes Plate Feather, Darkness, Corner, Grain.
func _the_shadow_takes_its_settings_and_has_a_plain_fallback() -> bool:
	var balloon: DialogueBalloon = _add_balloon()
	var wheel: DialogueWheel = balloon.get_node(^"%Wheel") as DialogueWheel
	wheel.plate_feather = TUNED_FEATHER
	wheel.plate_darkness = TUNED_DARKNESS
	wheel.plate_corner = TUNED_CORNER
	wheel.plate_grain = TUNED_GRAIN
	wheel.plate_ragged = TUNED_RAGGED
	wheel.plate_drift = TUNED_DRIFT
	wheel.responses = _answers(["Answer 1", "Answer 2", "Answer 3"])
	await wait_frames(2)
	var shadow: ColorRect = wheel.slots[0].get_node(^"Plate/Shadow") as ColorRect
	var material: ShaderMaterial = shadow.material as ShaderMaterial
	var tuned: bool = (material != null and shadow.position.is_equal_approx(-Vector2.ONE * TUNED_FEATHER)
			and is_equal_approx(material.get_shader_parameter(&"feather"), TUNED_FEATHER)
			and is_equal_approx(material.get_shader_parameter(&"darkness"), TUNED_DARKNESS)
			and is_equal_approx(material.get_shader_parameter(&"corner"), TUNED_CORNER)
			and material.get_shader_parameter(&"grain") == TUNED_GRAIN
			and material.get_shader_parameter(&"ragged") == TUNED_RAGGED
			and material.get_shader_parameter(&"drift") == TUNED_DRIFT)
	var told: String = ("%s, %s, %s, %s, %s, %s" % [material.get_shader_parameter(&"feather"),
			material.get_shader_parameter(&"darkness"), material.get_shader_parameter(&"corner"),
			material.get_shader_parameter(&"grain"), material.get_shader_parameter(&"ragged"),
			material.get_shader_parameter(&"drift")] if material != null else "no material")
	# Each answer's mist reads the noise at its own place, so no two look alike.
	var seeds: Array = []
	for slot: Control in wheel.slots.slice(0, 3):
		var mist: ShaderMaterial = (slot.get_node(^"Plate/Shadow") as ColorRect).material as ShaderMaterial
		seeds.append(mist.get_shader_parameter(&"seed") if mist != null else null)
	var own: bool = (seeds[0] != null and seeds[0] != seeds[1] and seeds[1] != seeds[2]
			and seeds[0] != seeds[2])
	balloon.queue_free()
	await wait_frames(2)
	var bare: DialogueBalloon = BALLOON_SCENE.instantiate() as DialogueBalloon
	var bare_wheel: DialogueWheel = bare.get_node(^"%Wheel") as DialogueWheel
	bare_wheel.plate_shader = null
	root.add_child(bare)
	bare_wheel.responses = _answers(["Answer 1", "Answer 2", "Answer 3"])
	await wait_frames(2)
	var plate: Control = bare_wheel.slots[0].get_node(^"Plate") as Control
	var box: ColorRect = plate.get_node(^"Shadow") as ColorRect
	var dark: Color = Color(Color.BLACK, bare_wheel.plate_darkness)
	var plain: bool = (box.material == null and box.color.is_equal_approx(dark)
			and box.position.is_equal_approx(Vector2.ZERO) and box.size.is_equal_approx(plate.size))
	var colour: Color = box.color
	bare.queue_free()
	await wait_frames(2)
	return report(tuned and own and plain, ("shadow settings at lay-out: rect %.0f px past the plate,"
			+ " shader told feather, darkness, corner, grain, ragged, drift %s (%.0f, %.2f, %.0f, %.0f, %.2f,"
			+ " %.0f); each answer's own seed %s %s; with no shader, a plain box %s (colour %s)")
			% [TUNED_FEATHER, told, TUNED_FEATHER, TUNED_DARKNESS, TUNED_CORNER, TUNED_GRAIN, TUNED_RAGGED,
			TUNED_DRIFT, own, seeds, plain, colour])


## The mist drifts by the wheel's own clock.
func _the_mist_drifts_only_while_the_game_runs() -> bool:
	var balloon: DialogueBalloon = _add_balloon()
	var wheel: DialogueWheel = balloon.get_node(^"%Wheel") as DialogueWheel
	wheel.responses = _answers(["Answer 1", "Answer 2", "Answer 3"])
	(balloon.get_node(^"%Balloon") as Control).show()
	wheel.show()
	await wait_frames(2)
	var material: ShaderMaterial = (wheel.slots[0].get_node(^"Plate/Shadow") as ColorRect).material as ShaderMaterial
	var at_rest: Variant = material.get_shader_parameter(&"phase")
	Input.action_press(wheel.aim_left)
	await wait_frames(DRIFT_FRAMES)
	var running: Variant = material.get_shader_parameter(&"phase")
	paused = true
	await wait_frames(DRIFT_FRAMES)
	var held: Variant = material.get_shader_parameter(&"phase")
	paused = false
	Input.action_release(wheel.aim_left)
	var no_time: bool = not wheel.plate_shader.code.contains("TIME")
	balloon.queue_free()
	await wait_frames(2)
	var most: float = DRIFT_FRAMES / float(Engine.physics_ticks_per_second)
	var still_at_rest: bool = at_rest is float and is_zero_approx(at_rest)
	var drifts: bool = running is float and running > 0.0 and running <= most + 0.001
	var holds: bool = held is float and running is float and is_equal_approx(held, running)
	return report(still_at_rest and drifts and holds and no_time, ("mist's clock: %s at rest %s; %s after"
			+ " %d frames pointed at (0 to %.2f s) %s; %s after as many paused %s; the shader reads no TIME %s")
			% [at_rest, still_at_rest, running, DRIFT_FRAMES, most, drifts, held, holds, no_time])


## With the Reduce motion option on, or the Background motion option off, the mist holds as it is.
func _the_mist_holds_still_with_the_motion_options() -> bool:
	var settings: GameSettings = root.get_node_or_null(^"Settings") as GameSettings
	if settings == null:
		return report(false, "Mist and the motion options: the autoload Settings is missing")
	var reduce_motion: Array[float] = await _mist_clocks_around(func(less: bool) -> void:
			settings.set_reduce_motion(less))
	var background_motion: Array[float] = await _mist_clocks_around(func(less: bool) -> void:
			settings.set_background_motion(not less))
	settings.set_reduce_motion(GameSettings.DEFAULT_REDUCE_MOTION)
	settings.set_background_motion(GameSettings.DEFAULT_BACKGROUND_MOTION)
	return report(_held_and_ran_on(reduce_motion) and _held_and_ran_on(background_motion),
			("Mist's clock, pointed at, after %d frames as it is, with the option, after it: Reduce motion"
			+ " %s, Background motion off %s (past 0, the same, past that)")
			% [DRIFT_FRAMES, reduce_motion, background_motion])


## Points at the first answer of a new wheel and reads its mist's clock after Drift Frames as it.
func _mist_clocks_around(less_motion: Callable) -> Array[float]:
	var balloon: DialogueBalloon = _add_balloon()
	var wheel: DialogueWheel = balloon.get_node(^"%Wheel") as DialogueWheel
	wheel.responses = _answers(["Answer 1", "Answer 2", "Answer 3"])
	(balloon.get_node(^"%Balloon") as Control).show()
	wheel.show()
	await wait_frames(2)
	var material: ShaderMaterial = (wheel.slots[0].get_node(^"Plate/Shadow") as ColorRect).material as ShaderMaterial
	var clocks: Array[float] = []
	Input.action_press(wheel.aim_left)
	await wait_frames(DRIFT_FRAMES)
	clocks.append(float(material.get_shader_parameter(&"phase")))
	less_motion.call(true)
	await wait_frames(DRIFT_FRAMES)
	clocks.append(float(material.get_shader_parameter(&"phase")))
	less_motion.call(false)
	await wait_frames(DRIFT_FRAMES)
	clocks.append(float(material.get_shader_parameter(&"phase")))
	Input.action_release(wheel.aim_left)
	balloon.queue_free()
	await wait_frames(2)
	return clocks


## The clock is one for every answer, and an answer's mist keeps the phase it last had.
func _a_mist_pointed_at_again_with_less_motion_runs_on_without_a_jump() -> bool:
	var settings: GameSettings = root.get_node_or_null(^"Settings") as GameSettings
	if settings == null:
		return report(false, "Mist pointed at again: the autoload Settings is missing")
	var balloon: DialogueBalloon = _add_balloon()
	var wheel: DialogueWheel = balloon.get_node(^"%Wheel") as DialogueWheel
	wheel.responses = _answers(["Answer 1", "Answer 2", "Answer 3"])
	(balloon.get_node(^"%Balloon") as Control).show()
	wheel.show()
	await wait_frames(2)
	var shadow: ColorRect = wheel.slots[0].get_node(^"Plate/Shadow") as ColorRect
	var first: ShaderMaterial = shadow.material as ShaderMaterial
	Input.action_press(wheel.aim_left)
	await wait_frames(DRIFT_FRAMES)
	var left_behind: float = float(first.get_shader_parameter(&"phase"))
	Input.action_release(wheel.aim_left)
	Input.action_press(wheel.aim_right)
	await wait_frames(DRIFT_FRAMES)
	Input.action_release(wheel.aim_right)
	settings.set_reduce_motion(true)
	Input.action_press(wheel.aim_left)
	await wait_frames(2)
	var pointed_again: float = float(first.get_shader_parameter(&"phase"))
	await wait_frames(DRIFT_FRAMES)
	var held: float = float(first.get_shader_parameter(&"phase"))
	settings.set_reduce_motion(false)
	await wait_frames(1)
	var ran_on: float = float(first.get_shader_parameter(&"phase"))
	Input.action_release(wheel.aim_left)
	settings.set_reduce_motion(GameSettings.DEFAULT_REDUCE_MOTION)
	balloon.queue_free()
	await wait_frames(2)
	var frame: float = 1.0 / Engine.physics_ticks_per_second
	var took_the_clock: bool = pointed_again > left_behind and is_equal_approx(held, pointed_again)
	var one_frame_on: bool = ran_on > held and ran_on - held <= frame + 0.0001
	return report(took_the_clock and one_frame_on, ("Mist pointed at again with Reduce motion: %.3f s"
			+ " when left, %.3f s pointed at again, %.3f s held (the clock's, held %s); turned off, %.3f s a"
			+ " frame later (one frame on, %.3f s at most: %s)")
			% [left_behind, pointed_again, held, took_the_clock, ran_on, frame, one_frame_on])


## True if the clocks drifted, then held where they were, then ran on from there.
func _held_and_ran_on(clocks: Array[float]) -> bool:
	return clocks[0] > 0.0 and is_equal_approx(clocks[1], clocks[0]) and clocks[2] > clocks[1]


## Under the text's lines the mist is at least Plate Darkness: its core.
func _the_core_holds_the_corners_of_the_text() -> bool:
	var balloon: DialogueBalloon = _add_balloon()
	var wheel: DialogueWheel = balloon.get_node(^"%Wheel") as DialogueWheel
	wheel.responses = _answers(LONGEST)
	await wait_frames(2)
	var passed: bool = true
	var seen: Array[String] = []
	for index: int in LONGEST.size():
		var material: ShaderMaterial = (wheel.slots[index].get_node(^"Plate/Shadow") as ColorRect).material as ShaderMaterial
		var feather: float = material.get_shader_parameter(&"feather")
		var half_core: Vector2 = ((material.get_shader_parameter(&"size") as Vector2) / 2.0
				- Vector2.ONE * feather).max(Vector2.ZERO)
		var radius: float = minf(material.get_shader_parameter(&"corner"), minf(half_core.x, half_core.y))
		var outside: float = _rounded_box(half_core - wheel.plate_padding, half_core, radius)
		passed = passed and outside <= ON_THE_ARC
		seen.append("%.0f x %.0f, corner %.1f: %.1f" % [half_core.x * 2.0, half_core.y * 2.0, radius, outside])
	balloon.queue_free()
	await wait_frames(2)
	return report(passed, "the core holds the text's corners (px outside it, at most 0): %s" % [seen])


## How far at is outside a box of half size half_size with corners rounded by radius.
func _rounded_box(at: Vector2, half_size: Vector2, radius: float) -> float:
	var q: Vector2 = at.abs() - (half_size - Vector2.ONE * radius)
	return q.max(Vector2.ZERO).length() + minf(maxf(q.x, q.y), 0.0) - radius


func _with_larger_text_every_answer_sits_on_a_mist() -> bool:
	var settings: GameSettings = root.get_node_or_null(^"Settings") as GameSettings
	if settings == null:
		return report(false, "Mist under every answer with larger text: the autoload Settings is missing")
	var balloon: DialogueBalloon = _add_balloon()
	var wheel: DialogueWheel = balloon.get_node(^"%Wheel") as DialogueWheel
	wheel.responses = _answers(["Answer 1", "Answer 2", "Answer 3"])
	(balloon.get_node(^"%Balloon") as Control).show()
	wheel.show()
	await wait_frames(2)
	var lighter: float = wheel.unpointed_plate_darkness
	var darker: float = wheel.plate_darkness
	var white_under_it: float = Color.WHITE.darkened(lighter).srgb_to_linear().get_luminance()
	var over_white: float = (LEAST_INK_ON_SCREEN + LUMINANCE_FLARE) / (white_under_it + LUMINANCE_FLARE)
	var passed: bool = lighter > 0.0 and lighter < darker and over_white >= LEAST_CONTRAST
	var seen: Array[String] = []
	for size: float in TEXT_SIZES_IN_TURN:
		settings.set_text_size(size)
		await wait_frames(2)
		var others: float = lighter if size > GameSettings.DEFAULT_TEXT_SIZE else NOT_ON_SHOW
		var at_rest: Array[float] = _darkness_on_show(wheel, 3)
		var clocks_before: Array[float] = _clocks(wheel, 3)
		await wait_frames(DRIFT_FRAMES)
		var clocks: Array[float] = _clocks(wheel, 3)
		var drifts: bool = clocks[0] > clocks_before[0] and clocks.min() == clocks.max()
		Input.action_press(wheel.aim_left)
		await wait_frames(GROW_FRAMES)
		var pointed: Array[float] = _darkness_on_show(wheel, 3)
		Input.action_release(wheel.aim_left)
		await wait_frames(GROW_FRAMES)
		passed = (passed and _alike(at_rest, [others, others, others]) and _alike(pointed, [darker, others, others])
				and drifts == (size > GameSettings.DEFAULT_TEXT_SIZE))
		seen.append("at %.2f at rest %s, their clocks from %s to %s, the first pointed at %s" % [size, at_rest,
				clocks_before, clocks, pointed])
	settings.set_text_size(GameSettings.DEFAULT_TEXT_SIZE)
	balloon.queue_free()
	await wait_frames(2)
	return report(passed, ("with larger text every answer sits on a mist, %.2f dark not pointed at and %.2f pointed"
			+ " at (%.0f is none), all on one clock, the option changed with the wheel open; over white the ink"
			+ " keeps %.2f:1 (at least %.1f:1): %s") % [lighter, darker, NOT_ON_SHOW, over_white, LEAST_CONTRAST, seen])


func _larger_text_chosen_in_the_pause_shows_every_mist_on_the_clock() -> bool:
	var settings: GameSettings = root.get_node_or_null(^"Settings") as GameSettings
	if settings == null:
		return report(false, "Larger text chosen in the pause: the autoload Settings is missing")
	var balloon: DialogueBalloon = _add_balloon()
	var wheel: DialogueWheel = balloon.get_node(^"%Wheel") as DialogueWheel
	wheel.responses = _answers(["Answer 1", "Answer 2", "Answer 3"])
	(balloon.get_node(^"%Balloon") as Control).show()
	wheel.show()
	await wait_frames(2)
	var lighter: float = wheel.unpointed_plate_darkness
	var darker: float = wheel.plate_darkness
	Input.action_press(wheel.aim_left)
	await wait_frames(DRIFT_FRAMES)
	paused = true
	await wait_frames(2)
	var pointed_at: float = _clocks(wheel, 3)[0]
	settings.set_text_size(LARGER_TEXT)
	var darkness: Array[float] = _darkness_on_show(wheel, 3)
	var chosen: Array[float] = _clocks(wheel, 3)
	await wait_frames(DRIFT_FRAMES)
	var held: Array[float] = _clocks(wheel, 3)
	paused = false
	await wait_frames(1)
	var a_frame_on: Array[float] = _clocks(wheel, 3)
	Input.action_release(wheel.aim_left)
	settings.set_text_size(GameSettings.DEFAULT_TEXT_SIZE)
	balloon.queue_free()
	await wait_frames(2)
	var frame: float = 1.0 / Engine.physics_ticks_per_second
	var at_once: bool = (pointed_at > 0.0 and _alike(darkness, [darker, lighter, lighter])
			and _alike(chosen, [pointed_at, pointed_at, pointed_at]))
	var no_jump: bool = (_alike(held, chosen) and a_frame_on.min() == a_frame_on.max()
			and a_frame_on[0] > held[0] and a_frame_on[0] - held[0] <= frame + 0.0001)
	return report(at_once and no_jump, ("larger text chosen in the pause, the first answer pointed at with its"
			+ " clock at %.3f s: at once the mists are %s dark with their clocks at %s (%s); after %d frames"
			+ " paused %s, a frame after the pause %s (held, then one frame on, %.3f s at most: %s)")
			% [pointed_at, darkness, chosen, at_once, DRIFT_FRAMES, held, a_frame_on, frame, no_jump])


func _with_larger_text_the_motion_options_hold_every_mist() -> bool:
	var settings: GameSettings = root.get_node_or_null(^"Settings") as GameSettings
	if settings == null:
		return report(false, "Every mist and the motion options: the autoload Settings is missing")
	settings.set_text_size(LARGER_TEXT)
	var reduce_motion: Array[float] = await _every_mist_clock_around(func(less: bool) -> void:
			settings.set_reduce_motion(less))
	var background_motion: Array[float] = await _every_mist_clock_around(func(less: bool) -> void:
			settings.set_background_motion(not less))
	settings.set_reduce_motion(GameSettings.DEFAULT_REDUCE_MOTION)
	settings.set_background_motion(GameSettings.DEFAULT_BACKGROUND_MOTION)
	settings.set_text_size(GameSettings.DEFAULT_TEXT_SIZE)
	return report(_held_and_ran_on(reduce_motion) and _held_and_ran_on(background_motion),
			("With larger text, the one clock of every mist, none pointed at, after %d frames as it is, with"
			+ " the option, after it: Reduce motion %s, Background motion off %s (past 0, the same, past that;"
			+ " nan is mists apart)") % [DRIFT_FRAMES, reduce_motion, background_motion])


func _every_mist_clock_around(less_motion: Callable) -> Array[float]:
	var balloon: DialogueBalloon = _add_balloon()
	var wheel: DialogueWheel = balloon.get_node(^"%Wheel") as DialogueWheel
	wheel.responses = _answers(["Answer 1", "Answer 2", "Answer 3"])
	(balloon.get_node(^"%Balloon") as Control).show()
	wheel.show()
	await wait_frames(2)
	var moments: Array[float] = []
	await wait_frames(DRIFT_FRAMES)
	moments.append(_one_clock(wheel))
	less_motion.call(true)
	await wait_frames(DRIFT_FRAMES)
	moments.append(_one_clock(wheel))
	less_motion.call(false)
	await wait_frames(DRIFT_FRAMES)
	moments.append(_one_clock(wheel))
	balloon.queue_free()
	await wait_frames(2)
	return moments


func _one_clock(wheel: DialogueWheel) -> float:
	var clocks: Array[float] = _clocks(wheel, 3)
	return clocks[0] if clocks.min() == clocks.max() else NAN


func _darkness_on_show(wheel: DialogueWheel, count: int) -> Array[float]:
	var seen: Array[float] = []
	for slot: Control in wheel.slots.slice(0, count):
		var shadow: ColorRect = slot.get_node(^"Plate/Shadow") as ColorRect
		var material: ShaderMaterial = shadow.material as ShaderMaterial
		var told: float = float(material.get_shader_parameter(&"darkness")) if material != null else shadow.color.a
		if not shadow.is_visible_in_tree():
			seen.append(NOT_ON_SHOW)
		else:
			seen.append(told if is_equal_approx(shadow.color.a, told) else NAN)
	return seen


func _clocks(wheel: DialogueWheel, count: int) -> Array[float]:
	var seen: Array[float] = []
	for slot: Control in wheel.slots.slice(0, count):
		var material: ShaderMaterial = (slot.get_node(^"Plate/Shadow") as ColorRect).material as ShaderMaterial
		seen.append(float(material.get_shader_parameter(&"phase")))
	return seen


func _alike(seen: Array[float], expected: Array[float]) -> bool:
	if seen.size() != expected.size():
		return false
	for index: int in seen.size():
		if not is_equal_approx(seen[index], expected[index]):
			return false
	return true


func _centre(control: Control) -> Vector2:
	return (control.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, control.size)).get_center()


func _add_balloon() -> DialogueBalloon:
	var balloon: DialogueBalloon = BALLOON_SCENE.instantiate()
	root.add_child(balloon)
	return balloon


func _answers(texts: Array[String]) -> Array:
	var answers: Array = []
	for text: String in texts:
		var answer: DialogueResponse = DialogueResponse.new()
		answer.text = text
		answer.next_id = DMConstants.ID_END
		answers.append(answer)
	return answers
