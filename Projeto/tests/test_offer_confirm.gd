extends "res://tests/support/player_test.gd"

const BALLOON_SCENE: PackedScene = preload("res://scenes/screens/dialogue_balloon.tscn")
const LINES: String = """~ start
Velvet: Take it?
- (Refuse her offer)
	Velvet: Refused.
- (Accept her offer) [#confirm]
	Velvet: Accepted.
Velvet: A line to keep the balloon open.
=> END
"""
const SCRIPTS_FOLDER: String = "res://dialogue/"
const ACCEPTS: String = "Offers.accept("
const MARK: String = "[#confirm]"
const LINE_FRAMES: int = 120
const QUESTION_FRAMES: int = 10
const NEXT: StringName = &"jump"
const AIM_LEFT: StringName = &"move_left"
const AIM_RIGHT: StringName = &"move_right"

var _dialogue: DialogueResource


func _initialize() -> void:
	await process_frame
	_dialogue = root.get_node(^"DialogueManager").call(&"create_resource_from_text", LINES)
	var results: Array[bool] = []
	results.append(await _accepting_asks_with_no_in_focus_and_no_goes_back())
	results.append(await _yes_goes_on())
	results.append(await _refusing_does_not_ask())
	results.append(await _the_conversation_keys_answer_the_question())
	results.append(await _a_pause_keeps_the_question_for_after())
	results.append(_every_accept_in_the_scripts_is_marked())
	finish(results)


func _accepting_asks_with_no_in_focus_and_no_goes_back() -> bool:
	var balloon: DialogueBalloon = await _at_the_answers()
	var wheel: DialogueWheel = balloon.get_node(^"%Wheel") as DialogueWheel
	var question: ConfirmationDialog = balloon.get_node_or_null(^"%OfferQuestion") as ConfirmationDialog
	_pick(balloon, Vector2.RIGHT)
	await wait_frames(QUESTION_FRAMES)
	var asked: bool = question != null and question.visible and not wheel.visible
	var no_in_focus: bool = question != null and question.get_cancel_button().has_focus()
	_pick(balloon, Vector2.LEFT)
	await wait_frames(QUESTION_FRAMES)
	var stayed: bool = (balloon.dialogue_line != null and balloon.dialogue_line.text == "Take it?"
			and question != null and question.visible)
	await _tap_accept()
	await wait_frames(QUESTION_FRAMES)
	var back: bool = (question != null and not question.visible and wheel.visible and wheel.selected == -1
			and balloon.dialogue_line != null and balloon.dialogue_line.text == "Take it?")
	_free(balloon)
	await wait_frames(2)
	return report(asked and no_in_focus and stayed and back,
			("accept asks %s, with No in focus %s; another answer while it asks changes nothing %s; "
			+ "accept on No goes back to the wheel, nothing pointed at %s")
			% [asked, no_in_focus, stayed, back])


func _yes_goes_on() -> bool:
	var balloon: DialogueBalloon = await _at_the_answers()
	var question: ConfirmationDialog = balloon.get_node_or_null(^"%OfferQuestion") as ConfirmationDialog
	_pick(balloon, Vector2.RIGHT)
	await wait_frames(QUESTION_FRAMES)
	if question != null:
		question.get_ok_button().grab_focus()
	await _tap_accept()
	var went_on: bool = await wait_until(_shows.bind(balloon, "Accepted."), LINE_FRAMES)
	var closed: bool = question != null and not question.visible
	_free(balloon)
	await wait_frames(2)
	return report(went_on and closed, "Yes goes on to the answer's lines %s, the question shut %s" % [went_on, closed])


func _refusing_does_not_ask() -> bool:
	var balloon: DialogueBalloon = await _at_the_answers()
	var question: ConfirmationDialog = balloon.get_node_or_null(^"%OfferQuestion") as ConfirmationDialog
	_pick(balloon, Vector2.LEFT)
	var went_on: bool = await wait_until(_shows.bind(balloon, "Refused."), LINE_FRAMES)
	var not_asked: bool = question == null or not question.visible
	_free(balloon)
	await wait_frames(2)
	return report(went_on and not_asked, "refusing goes on at once %s, without asking %s" % [went_on, not_asked])


func _the_conversation_keys_answer_the_question() -> bool:
	var balloon: DialogueBalloon = await _at_the_answers(NEXT)
	var question: ConfirmationDialog = balloon.get_node_or_null(^"%OfferQuestion") as ConfirmationDialog
	if question == null:
		_free(balloon)
		await wait_frames(2)
		return report(false, "the balloon asks with an OfferQuestion")
	_pick(balloon, Vector2.RIGHT)
	await wait_frames(QUESTION_FRAMES)
	var no: Button = question.get_cancel_button()
	var yes: Button = question.get_ok_button()
	var no_first: bool = no.global_position.x < yes.global_position.x
	var towards_yes: StringName = AIM_RIGHT if no_first else AIM_LEFT
	var towards_no: StringName = AIM_LEFT if no_first else AIM_RIGHT
	await _act(towards_yes)
	var to_yes: bool = yes.has_focus()
	await _act(towards_no)
	var to_no: bool = no.has_focus()
	await _act(towards_yes)
	await _act(NEXT)
	var went_on: bool = await wait_until(_shows.bind(balloon, "Accepted."), LINE_FRAMES)
	_free(balloon)
	await wait_frames(2)
	return report(to_yes and to_no and went_on,
			"%s reaches Yes %s, %s back to No %s; %s on Yes goes on %s"
			% [towards_yes, to_yes, towards_no, to_no, NEXT, went_on])


func _a_pause_keeps_the_question_for_after() -> bool:
	var balloon: DialogueBalloon = await _at_the_answers()
	var wheel: DialogueWheel = balloon.get_node(^"%Wheel") as DialogueWheel
	var question: ConfirmationDialog = balloon.get_node_or_null(^"%OfferQuestion") as ConfirmationDialog
	if question == null:
		_free(balloon)
		await wait_frames(2)
		return report(false, "the balloon asks with an OfferQuestion")
	_pick(balloon, Vector2.RIGHT)
	await wait_frames(QUESTION_FRAMES)
	paused = true
	await wait_frames(QUESTION_FRAMES)
	var out_of_the_way: bool = not question.visible and not wheel.visible and balloon.is_mans_turn()
	paused = false
	await wait_frames(QUESTION_FRAMES)
	var back: bool = question.visible and question.get_cancel_button().has_focus() and not wheel.visible
	question.get_ok_button().grab_focus()
	await _tap_accept()
	var went_on: bool = await wait_until(_shows.bind(balloon, "Accepted."), LINE_FRAMES)
	_free(balloon)
	await wait_frames(2)
	return report(out_of_the_way and back and went_on,
			("while the game pauses, the question hides, his turn still %s; after, it is back with No "
			+ "in focus %s, and Yes goes on %s") % [out_of_the_way, back, went_on])


func _every_accept_in_the_scripts_is_marked() -> bool:
	var wrong: Array[String] = []
	var marked: int = 0
	var scripts: Array[String] = []
	for file: String in DirAccess.get_files_at(SCRIPTS_FOLDER):
		if file.get_extension() == "dialogue":
			scripts.append(SCRIPTS_FOLDER + file)
	for path: String in scripts:
		var lines: PackedStringArray = FileAccess.get_file_as_string(path).split("\n")
		var owners: Dictionary[int, bool] = {}
		for i: int in lines.size():
			if lines[i].contains(ACCEPTS):
				var owner: int = _answer_above(lines, i)
				if owner < 0:
					wrong.append("%s:%d accepts outside an answer" % [path.get_file(), i + 1])
				else:
					owners[owner] = true
		for i: int in lines.size():
			var is_marked: bool = _is_answer(lines[i]) and lines[i].contains(MARK)
			marked += 1 if is_marked else 0
			if is_marked != owners.has(i):
				wrong.append("%s:%d %s" % [path.get_file(), i + 1, lines[i].strip_edges()])
	return report(wrong.is_empty() and marked > 0,
			"in %d scripts, answers marked to ask: %d; answers that accept unmarked, or marked without accepting: %s"
			% [scripts.size(), marked, wrong])


static func _answer_above(lines: PackedStringArray, index: int) -> int:
	var depth: int = _indent(lines[index])
	for i: int in range(index - 1, -1, -1):
		if lines[i].strip_edges().is_empty() or _indent(lines[i]) >= depth:
			continue
		if _is_answer(lines[i]):
			return i
		depth = _indent(lines[i])
		if depth == 0:
			return -1
	return -1


static func _shows(balloon: DialogueBalloon, text: String) -> bool:
	return balloon.dialogue_line != null and balloon.dialogue_line.text == text


static func _free(balloon: DialogueBalloon) -> void:
	if is_instance_valid(balloon):
		balloon.queue_free()


static func _is_answer(line: String) -> bool:
	return line.strip_edges().begins_with("- ")


static func _indent(line: String) -> int:
	return line.length() - line.lstrip("\t").length()


func _at_the_answers(next: StringName = &"ui_accept") -> DialogueBalloon:
	var balloon: DialogueBalloon = BALLOON_SCENE.instantiate()
	balloon.next_action = next
	root.add_child(balloon)
	balloon.start(_dialogue, "start")
	await wait_until(func() -> bool: return balloon.is_at_a_choice() and (balloon.get_node(^"%Wheel") as Control).visible, LINE_FRAMES)
	return balloon


func _pick(balloon: DialogueBalloon, aim: Vector2) -> void:
	var wheel: DialogueWheel = balloon.get_node(^"%Wheel") as DialogueWheel
	wheel.point(aim)
	wheel.confirm()


func _act(action: StringName) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventAction = InputEventAction.new()
		event.action = action
		event.pressed = pressed
		Input.parse_input_event(event)
		await wait_frames(2)


func _tap_accept() -> void:
	for pressed: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.keycode = KEY_ENTER
		event.physical_keycode = KEY_ENTER
		event.pressed = pressed
		Input.parse_input_event(event)
		await wait_frames(2)
