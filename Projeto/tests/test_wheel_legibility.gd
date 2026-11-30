# Checks that the answers on the wheel read well. Every answer is written in the wheel's Answer Font,
# no smaller on a 1080p screen than the body size the Xbox Accessibility Guidelines (XAG 101) ask of
# a game played from the couch. The answer pointed at keeps its white text and black outline, as the
# others: inverted, black on the level's world, it read at 3.1:1 (measured 2026-11-30, under the
# 4.5:1 the Game Accessibility Guidelines ask). It grows to Pointed Scale about its centre instead,
# and shrinks back once let go. The longest menu texts of level 1 show whole, in at most Max Text
# Lines lines.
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


func _initialize() -> void:
	await process_frame
	var results: Array[bool] = []
	results.append(await _answers_use_the_font_at_a_readable_size())
	results.append(await _the_pointed_answer_grows_and_keeps_its_colours())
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
