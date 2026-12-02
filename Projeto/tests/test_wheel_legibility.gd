# Checks that the answers on the wheel read well. Every answer is written in the wheel's Answer Font,
# no smaller on a 1080p screen than the body size the Xbox Accessibility Guidelines (XAG 101) ask of
# a game played from the couch. The answer pointed at keeps its white text and black outline, as the
# others: inverted, black on the level's world, it read at 3.1:1 (measured 2026-11-30, under the
# 4.5:1 the Game Accessibility Guidelines ask). It grows to Pointed Scale about its centre instead,
# and shrinks back once let go, on a dark mist with no edge: at least Plate Darkness under the text's
# lines, corners included, and puffs past the plate that drift only with play time, and not at all
# with the Reduce motion option on or the Background motion option off; an answer pointed at
# again then takes the clock's phase, so it runs on with no jump once the option is off. The mist
# takes the
# wheel's plate settings as the answers are laid out, and is a plain dark box with no shader for it.
# The longest menu texts of level 1 show whole, in at most Max Text Lines lines.
# Run from the repository root; the exit code is 0 on pass and 1 on fail:
# godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_wheel_legibility.gd
extends "res://tests/support/player_test.gd"

const BALLOON_SCENE: PackedScene = preload("res://scenes/screens/dialogue_balloon.tscn")
## XAG 101's body text size for a 1080p screen seen from the couch, in pixels.
const MIN_SCREEN_SIZE: float = 26.0
## The longest menu texts of level 1's script, as the wheel shows them.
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
## How far past the core's edge a corner of the text may be, in pixels: at the roundest corner the wheel
## allows, the corners sit on its arc, and floats round either way.
const ON_THE_ARC: float = 0.01
## Frames the mist is watched for, running and then paused.
const DRIFT_FRAMES: int = 30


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
	finish(results)


func _answers_use_the_font_at_a_readable_size() -> bool:
	var balloon: DialogueBalloon = _add_balloon()
	var wheel: DialogueWheel = balloon.get_node(^"%Wheel") as DialogueWheel
	wheel.responses = _answers(LONGEST)
	await wait_frames(2)
	var passed: bool = wheel.answer_font != null
	var seen: Array[String] = []
	for index: int in LONGEST.size():
		var label: Label = wheel.slots[index].get_node(^"Text") as Label
		var on_screen: float = label.get_theme_font_size(&"font_size") * label.get_global_transform_with_canvas().get_scale().y
		var whole: bool = label.get_line_count() <= wheel.max_text_lines
		var ok: bool = label.get_theme_font(&"font") == wheel.answer_font and on_screen >= MIN_SCREEN_SIZE and whole
		passed = passed and ok
		seen.append("\"%s\" %.1f px, %d lines" % [label.text, on_screen, label.get_line_count()])
	balloon.queue_free()
	await wait_frames(2)
	return report(passed, "answers in the Answer Font, at least %.0f px on screen, whole: %s" % [MIN_SCREEN_SIZE, seen])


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


## The pointed answer's plate is a soft shadow with no edge. The plate keeps its rect, the text's lines
## and Plate Padding, and draws no box of its own; its Shadow, a shader, runs Plate Feather past it on
## every side, Plate Darkness over the plate and fading out to its own edge. At rest, none shows.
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


## The mist takes Plate Feather, Darkness, Corner, Grain, Ragged and Drift as they are when the answers
## are laid out, so a value tuned in Remote moves its rect and its look together, and each answer reads
## the noise at its own seed. With no Plate Shader, the plate is a plain box over the plate alone, as dark
## as the mist's core, and never the ColorRect's white.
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


## The mist drifts by the wheel's own clock, which runs only while an answer is pointed at and the game
## runs: paused, it holds, as the rest of the level does. The shader reads no TIME, which runs through
## the pause and goes back to 0 every Time Rollover Secs (3600 s by default), so the mist would jump.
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


## With the Reduce motion option on, or the Background motion option off, the mist holds as it is: turned
## on with an answer pointed at, its clock stops where it was, past 0, so the dark under the text stays
## the same; turned off again, it runs on from there. The option is read at each frame, as a change in the
## pause menu would be. The options go back to their defaults.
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


## Points at the first answer of a new wheel and reads its mist's clock after Drift Frames as it is, after
## as many with less_motion(true), and after as many with less_motion(false).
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


## The clock is one for every answer, and an answer's mist keeps the phase it last had. Pointed at
## again with Reduce motion on, after another answer ran the clock on, its mist takes the clock's
## phase at once, while hidden, and holds it; turned off, it runs on from there by one frame, with
## no jump. The option goes back to its default.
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


## Under the text's lines the mist is at least Plate Darkness: its core, the plate with its corners
## rounded, holds the four corners of the lines, which sit Plate Padding in from the plate's. On two
## lines a corner as round as half the plate would leave them out, on the mist's fade. The core is
## measured as the shader draws it, from what the wheel tells it, since the headless run draws nothing.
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


## How far at is outside a box of half size half_size with corners rounded by radius, as the shader
## counts it; under 0 inside.
func _rounded_box(at: Vector2, half_size: Vector2, radius: float) -> float:
	var q: Vector2 = at.abs() - (half_size - Vector2.ONE * radius)
	return q.max(Vector2.ZERO).length() + minf(maxf(q.x, q.y), 0.0) - radius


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
