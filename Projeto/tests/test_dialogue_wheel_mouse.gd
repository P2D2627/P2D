extends "res://tests/support/player_test.gd"

const BALLOON_SCENE: PackedScene = preload("res://scenes/screens/dialogue_balloon.tscn")
const LUST: DialogueResource = preload("res://dialogue/lust.dialogue")
const CONFIRM_ACTION: StringName = &"jump"
const GUARD_FRAMES: int = 30
const KEY_RIGHT: StringName = &"move_right"


func _initialize() -> void:
	await process_frame
	var results: Array[bool] = []
	results.append(await _hovering_points_and_leaving_lets_go())
	results.append(await _a_click_confirms_the_answer_under_it())
	results.append(await _a_click_as_the_wheel_appears_does_nothing())
	results.append(await _a_click_as_the_wheel_comes_back_does_nothing())
	results.append(await _keys_win_over_a_resting_mouse())
	finish(results)


func _hovering_points_and_leaving_lets_go() -> bool:
	var balloon: DialogueBalloon = _add_balloon()
	var wheel: DialogueWheel = await _show_wheel(balloon, 3)
	var pointed: Array[int] = []
	wheel.pointed.connect(func(index: int) -> void: pointed.append(index))
	_move_mouse(_centre_of(wheel, 1))
	await wait_frames(2)
	var over_second: int = wheel.selected
	_move_mouse(_centre_of(wheel, 2))
	await wait_frames(2)
	var over_third: int = wheel.selected
	_move_mouse(Vector2(4.0, 4.0))
	await wait_frames(2)
	var away: int = wheel.selected
	balloon.queue_free()
	await wait_frames(2)
	return report(over_second == 1 and over_third == 2 and away == -1 and pointed == [1, 2],
			"Mouse over the second answer points at %d, over the third at %d, away at %d; told %s"
			% [over_second, over_third, away, pointed])


func _a_click_confirms_the_answer_under_it() -> bool:
	var balloon: DialogueBalloon = _add_balloon()
	var wheel: DialogueWheel = await _show_wheel(balloon, 2)
	await wait_frames(GUARD_FRAMES)
	var said: Array[String] = []
	wheel.response_selected.connect(func(response: DialogueResponse) -> void: said.append(response.text))
	_click(Vector2(4.0, 4.0))
	var nothing_off_the_answers: bool = said.is_empty()
	_click(_centre_of(wheel, 0))
	balloon.queue_free()
	await wait_frames(2)
	return report(nothing_off_the_answers and said == ["Answer 1"],
			"A click off the answers says nothing %s; on the first it says %s" % [nothing_off_the_answers, said])


func _a_click_as_the_wheel_appears_does_nothing() -> bool:
	var balloon: DialogueBalloon = _add_balloon()
	var wheel: DialogueWheel = await _show_wheel(balloon, 2)
	var said: Array[String] = []
	wheel.response_selected.connect(func(response: DialogueResponse) -> void: said.append(response.text))
	_click(_centre_of(wheel, 0))
	var early: bool = said.is_empty()
	await wait_frames(GUARD_FRAMES)
	_click(_centre_of(wheel, 0))
	balloon.queue_free()
	await wait_frames(2)
	return report(early and said == ["Answer 1"],
			"A click as the wheel appears says nothing %s; after %d frames it says %s"
			% [early, GUARD_FRAMES, said])


func _a_click_as_the_wheel_comes_back_does_nothing() -> bool:
	var balloon: DialogueBalloon = _add_balloon()
	var wheel: DialogueWheel = await _show_wheel(balloon, 2)
	var said: Array[String] = []
	wheel.response_selected.connect(func(response: DialogueResponse) -> void: said.append(response.text))
	await wait_frames(GUARD_FRAMES)
	wheel.hide()
	await wait_frames(2)
	wheel.show()
	_click(_centre_of(wheel, 0))
	var after_shown: bool = said.is_empty()
	if after_shown:
		await wait_frames(GUARD_FRAMES)
		wheel.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
		_click(_centre_of(wheel, 0))
	var after_focus: bool = after_shown and said.is_empty()
	if after_focus:
		await wait_frames(GUARD_FRAMES)
		_click(_centre_of(wheel, 0))
	balloon.queue_free()
	await wait_frames(2)
	return report(after_shown and after_focus and said == ["Answer 1"],
			"A click as the wheel shows again says nothing %s; as the window gets focus back %s; after %d frames it says %s"
			% [after_shown, after_focus, GUARD_FRAMES, said])


func _keys_win_over_a_resting_mouse() -> bool:
	var balloon: DialogueBalloon = _add_balloon()
	var wheel: DialogueWheel = await _show_wheel(balloon, 2)
	_move_mouse(_centre_of(wheel, 0))
	await wait_frames(2)
	var by_mouse: int = wheel.selected
	Input.action_press(KEY_RIGHT)
	await wait_frames(2)
	var by_key: int = wheel.selected
	Input.action_release(KEY_RIGHT)
	await wait_frames(2)
	var after_key: int = wheel.selected
	_move_mouse(_centre_of(wheel, 0) + Vector2(2.0, 0.0))
	await wait_frames(2)
	var mouse_again: int = wheel.selected
	balloon.queue_free()
	await wait_frames(2)
	return report(by_mouse == 0 and by_key == 1 and after_key == -1 and mouse_again == 0,
			"Mouse points at %d, the key held at %d, let go %d (the resting mouse does not take it back), the mouse moved again %d"
			% [by_mouse, by_key, after_key, mouse_again])


func _add_balloon() -> DialogueBalloon:
	var balloon: DialogueBalloon = BALLOON_SCENE.instantiate()
	balloon.dialogue_resource = LUST
	balloon.next_action = CONFIRM_ACTION
	balloon.skip_action = CONFIRM_ACTION
	root.add_child(balloon)
	return balloon


func _show_wheel(balloon: DialogueBalloon, count: int) -> DialogueWheel:
	await process_frame
	root.size = Vector2i(1920, 1080)
	await process_frame
	var wheel: DialogueWheel = balloon.get_node(^"%Wheel") as DialogueWheel
	wheel.responses = _answers(count)
	(balloon.get_node(^"%Balloon") as Control).show()
	wheel.show()
	await process_frame
	return wheel


func _answers(count: int) -> Array:
	var answers: Array = []
	for i: int in count:
		var answer: DialogueResponse = DialogueResponse.new()
		answer.text = "Answer %d" % (i + 1)
		answer.next_id = DMConstants.ID_END
		answers.append(answer)
	return answers


func _centre_of(wheel: DialogueWheel, index: int) -> Vector2:
	return wheel.slots[index].get_global_rect().get_center()


func _move_mouse(at: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = at
	motion.global_position = at
	root.push_input(motion, true)


func _click(at: Vector2) -> void:
	for pressed: bool in [true, false]:
		var button := InputEventMouseButton.new()
		button.button_index = MOUSE_BUTTON_LEFT
		button.pressed = pressed
		button.position = at
		button.global_position = at
		root.push_input(button, true)
