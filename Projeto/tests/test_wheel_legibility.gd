# Checks that the answers on the wheel read well. Every answer is written in the wheel's Answer Font,
# no smaller on a 1080p screen than the body size the Xbox Accessibility Guidelines (XAG 101) ask of
# a game played from the couch. The answer pointed at keeps its white text and black outline, as the
# others: inverted, black on the level's world, it read at 3.1:1 (measured 2026-11-30, under the
# 4.5:1 the Game Accessibility Guidelines ask). It grows to Pointed Scale about its centre instead,
# and shrinks back once let go, on a soft shadow with no edge. The shadow takes the wheel's plate
# settings as the answers are laid out, and is a plain dark box when the wheel has no shader for it.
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


func _initialize() -> void:
	await process_frame
	var results: Array[bool] = []
	results.append(await _answers_use_the_font_at_a_readable_size())
	results.append(await _the_pointed_answer_grows_and_keeps_its_colours())
	results.append(await _the_pointed_answer_sits_on_a_soft_shadow())
	results.append(await _the_shadow_takes_its_settings_and_has_a_plain_fallback())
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


## The shadow takes Plate Feather, Plate Darkness and Plate Corner as they are when the answers are laid
## out, so a value tuned in Remote moves its rect and its fade together. With no Plate Shader, the plate
## is a plain box over the plate alone, as dark as the shadow's core, and never the ColorRect's white.
func _the_shadow_takes_its_settings_and_has_a_plain_fallback() -> bool:
	var balloon: DialogueBalloon = _add_balloon()
	var wheel: DialogueWheel = balloon.get_node(^"%Wheel") as DialogueWheel
	wheel.plate_feather = TUNED_FEATHER
	wheel.plate_darkness = TUNED_DARKNESS
	wheel.plate_corner = TUNED_CORNER
	wheel.responses = _answers(["Answer 1", "Answer 2", "Answer 3"])
	await wait_frames(2)
	var shadow: ColorRect = wheel.slots[0].get_node(^"Plate/Shadow") as ColorRect
	var material: ShaderMaterial = shadow.material as ShaderMaterial
	var tuned: bool = (material != null and shadow.position.is_equal_approx(-Vector2.ONE * TUNED_FEATHER)
			and is_equal_approx(material.get_shader_parameter(&"feather"), TUNED_FEATHER)
			and is_equal_approx(material.get_shader_parameter(&"darkness"), TUNED_DARKNESS)
			and is_equal_approx(material.get_shader_parameter(&"corner"), TUNED_CORNER))
	var told: String = ("%s, %s, %s" % [material.get_shader_parameter(&"feather"),
			material.get_shader_parameter(&"darkness"), material.get_shader_parameter(&"corner")]
			if material != null else "no material")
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
	return report(tuned and plain, ("shadow settings at lay-out: rect %.0f px past the plate, shader told"
			+ " feather, darkness, corner %s (%.0f, %.2f, %.0f); with no shader, a plain box %s (colour %s)")
			% [TUNED_FEATHER, told, TUNED_FEATHER, TUNED_DARKNESS, TUNED_CORNER, plain, colour])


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
