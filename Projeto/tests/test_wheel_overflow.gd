# Checks that the wheel never cuts an answer of level 1's lines for good (ADR 0079). The wheel has
# room for four answers; with more, it shows the first three and the last, and the ones between
# only come in as the ones before are asked and hidden. So each block of lust.dialogue with more
# answers than the wheel has room for must bring the player back: each answer on show while others
# hide, once confirmed on the game's wheel, leads back to the same block with itself gone. Every
# answer of the block shows at some point, and the block's last answer, the way out, shows in the
# last place every time. Every block of lust.dialogue with more than four answers must be one this
# test walks, so a new one fails here until it is added to Overflowing Cues. The lines are
# compiled from the file's text as it is now; test_dialogue_imported checks that the game's import
# says the same.
# Run from the repository root; the exit code is 0 on pass and 1 on fail:
# godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_wheel_overflow.gd
extends "res://tests/support/player_test.gd"

const CompiledDialogue = preload("res://tests/support/compiled_dialogue.gd")
const LUST_PATH: String = "res://dialogue/lust.dialogue"
const BALLOON_SCENE: PackedScene = preload("res://scenes/screens/dialogue_balloon.tscn")
## The cues that lead to a block with more answers than the wheel has room for.
const OVERFLOWING_CUES: Array[String] = ["velvet_questions"]
const PLAYER_NAME: String = "Anyone"
## Lines read from a cue or an answer to the next answers before giving up, in case a jump loops.
const MAX_LINES: int = 50
## Where the stick points at each place: top left, top right, bottom left, bottom right.
const PLACE_AIMS: Array[Vector2] = [Vector2(-1.0, 0.0), Vector2(1.0, 0.0), Vector2(-0.7, 0.7),
		Vector2(0.7, 0.7)]


## Stands in for GameState, with only what these lines read.
class StandInGameState extends RefCounted:
	var player_name: String = PLAYER_NAME


var _lust: DialogueResource


func _initialize() -> void:
	# The DialogueManager autoload joins the tree on the first frame.
	await process_frame
	_lust = CompiledDialogue.compile(LUST_PATH)
	if _lust == null:
		finish([report(false, "%s does not compile (test_dialogue_compiles says where)"
				% LUST_PATH)])
		return
	var results: Array[bool] = []
	var walked: Array[String] = []
	for cue: String in OVERFLOWING_CUES:
		results.append(await _no_answer_is_cut_from(cue, walked))
	results.append(_every_overflowing_block_is_walked(walked))
	finish(results)


## From the block cue leads to, with nothing asked: in each view that hides answers, each answer on
## show but the last, confirmed on the wheel, comes back to the block without itself. Adds the
## block's id to walked.
func _no_answer_is_cut_from(cue: String, walked: Array[String]) -> bool:
	var balloon: DialogueBalloon = BALLOON_SCENE.instantiate()
	root.add_child(balloon)
	var wheel: DialogueWheel = balloon.get_node(^"%Wheel") as DialogueWheel
	# The balloon would go on from each answer with lines of its own, and put them on the wheel
	# while the walk reads it; the walk follows the lines itself, so the balloon only hosts the
	# wheel.
	var goes_on: Callable = Callable(balloon, &"_on_responses_menu_response_selected")
	if not wheel.response_selected.is_connected(goes_on):
		balloon.queue_free()
		await process_frame
		return report(false, "the balloon no longer goes on by %s: update this test"
				% goes_on.get_method())
	wheel.response_selected.disconnect(goes_on)
	var chosen: Array[DialogueResponse] = []
	wheel.response_selected.connect(
			func(response: DialogueResponse) -> void: chosen.append(response))
	var start: Dictionary = {}
	var first: DialogueLine = await _next_answers(cue, start)
	if first == null:
		balloon.queue_free()
		await process_frame
		return report(false, "%s leads to no answers" % cue)
	var block: String = _block_of(first)
	walked.append(block)
	var answers: Array[String] = _texts(first.responses)
	var seen: Dictionary[String, bool] = {}
	var problems: Array[String] = []
	# Each view: the locals it was reached with, and the line with its answers.
	var views: Array = [[start, first]]
	while not views.is_empty():
		var view: Array = views.pop_back()
		var locals: Dictionary = view[0]
		var line: DialogueLine = view[1]
		wheel.responses = line.responses
		var shown: Array[String] = _shown_on(wheel)
		for text: String in shown:
			seen[text] = true
		if shown.is_empty() or shown.back() != answers.back():
			problems.append("with %s asked, the last place says %s" % [locals.keys(), shown])
		var allowed: int = wheel.responses.size()
		if allowed <= DialogueWheel.SLOTS:
			continue
		for place: int in shown.size() - 1:
			var asked: Dictionary = locals.duplicate()
			chosen.clear()
			wheel.point(PLACE_AIMS[place])
			wheel.confirm()
			if chosen.is_empty():
				problems.append("place %d of %s confirms nothing" % [place + 1, shown])
				continue
			var answer: DialogueResponse = chosen.back()
			if answer.text != shown[place]:
				problems.append("place %d shows %s but confirms %s" % [place + 1, shown[place],
						answer.text])
				continue
			var back: DialogueLine = await _next_answers(answer.next_id, asked)
			var left: Array[String] = []
			if back != null:
				left = _allowed_texts(back)
			var gone: bool = back != null and _block_of(back) == block \
					and not left.has(answer.text) and left.size() < allowed
			if not gone:
				problems.append("%s does not lead back to %s without itself (got %s)"
						% [answer.text, cue, left])
				continue
			views.append([asked, back])
			# The wheel shows this view's answers again for the next place.
			wheel.responses = line.responses
	var unseen: Array[String] = []
	for text: String in answers:
		if not seen.has(text):
			unseen.append(text)
	balloon.queue_free()
	await process_frame
	return report(problems.is_empty() and unseen.is_empty(),
			"%s: %d answers, never shown %s; problems %s" % [cue, answers.size(), unseen, problems])


## Every block of lust.dialogue with more answers than the wheel has room for is one of those
## walked.
func _every_overflowing_block_is_walked(walked: Array[String]) -> bool:
	var overflowing: Array[String] = []
	var not_walked: Array[String] = []
	for id: Variant in _lust.lines:
		var data: Dictionary = _lust.lines[id]
		if data.get("type") == DMConstants.TYPE_RESPONSE \
				and (data.get("responses", []) as Array).size() > DialogueWheel.SLOTS:
			overflowing.append(str(id))
			if not walked.has(str(id)):
				# The compiler's ids count lines from 0.
				not_walked.append(str(str(id).to_int() + 1))
	return report(not overflowing.is_empty() and not_walked.is_empty(),
			("lust.dialogue has %d blocks with more than %d answers, all walked here (not "
			+ "walked: the blocks from lines %s)")
			% [overflowing.size(), DialogueWheel.SLOTS, not_walked])


## The first line with answers from next_id on, with the lines' mutations applied to locals, or null
## if the lines end or loop first.
func _next_answers(next_id: String, locals: Dictionary) -> DialogueLine:
	var states: Array = [{"GameState": StandInGameState.new(), "locals": locals}]
	var line: DialogueLine = await _lust.get_next_dialogue_line(next_id, states)
	for read: int in MAX_LINES:
		if line == null or not line.responses.is_empty():
			return line
		line = await _lust.get_next_dialogue_line(line.next_id, states)
	return null


## The id the compiler gives a block of answers: its first answer's.
func _block_of(line: DialogueLine) -> String:
	return (line.responses[0] as DialogueResponse).id


func _texts(responses: Array) -> Array[String]:
	var texts: Array[String] = []
	for response: DialogueResponse in responses:
		texts.append(response.text)
	return texts


func _allowed_texts(line: DialogueLine) -> Array[String]:
	var texts: Array[String] = []
	for response: DialogueResponse in line.responses:
		if response.is_allowed:
			texts.append(response.text)
	return texts


## The texts on the wheel's places on show, in their order.
func _shown_on(wheel: DialogueWheel) -> Array[String]:
	var shown: Array[String] = []
	for slot: Control in wheel.slots:
		if slot.visible:
			shown.append((slot.get_node(^"Text") as Label).text)
	return shown
