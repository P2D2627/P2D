# Checks how the balloon goes on from an answer. An answer wholly in parentheses, as "(Ask who she
# is)", is what the man means or does, not his words: it is not written in the box, and the lines
# under it go on at once, the first his own words, said by the name he was given, on the left. An
# answer in words, as in levels 2 and 3, is still written in the box as his line first.
# Run from the repository root; the exit code is 0 on pass and 1 on fail:
# godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_dialogue_intents.gd
extends "res://tests/support/player_test.gd"

const BALLOON_SCENE: PackedScene = preload("res://scenes/screens/dialogue_balloon.tscn")
const LINES: String = """~ start
Velvet: Ask me.
- (Ask who she is)
	{{GameState.player_name}}: Who are you?
	Velvet: Velvet.
- Who are you?
	Velvet: Still Velvet.
=> END
"""
const NAME: String = "Tester"
const LINE_FRAMES: int = 120


func _initialize() -> void:
	await process_frame
	var progress: GameProgress = root.get_node(^"GameState") as GameProgress
	var name_before: String = progress.player_name
	progress.player_name = NAME
	var dialogue: DialogueResource = root.get_node(^"DialogueManager").call(&"create_resource_from_text", LINES)
	var results: Array[bool] = []
	results.append(await _an_intent_goes_on_to_his_words(dialogue))
	results.append(await _words_are_written_as_his_line(dialogue))
	progress.player_name = name_before
	finish(results)


func _an_intent_goes_on_to_his_words(dialogue: DialogueResource) -> bool:
	var balloon: DialogueBalloon = await _at_the_answers(dialogue)
	_pick(balloon, Vector2.LEFT)
	await wait_until(func() -> bool: return balloon.dialogue_line != null and balloon.dialogue_line.text != "Ask me.", LINE_FRAMES)
	var line: DialogueLine = balloon.dialogue_line
	var left: bool = balloon.is_on_left()
	var passed: bool = line != null and line.text == "Who are you?" and line.character == NAME and left
	var seen: String = "%s: %s" % [line.character, line.text] if line != null else "nothing"
	balloon.queue_free()
	await wait_frames(2)
	return report(passed, "(Ask who she is) goes on to his words: %s, on the left %s" % [seen, left])


func _words_are_written_as_his_line(dialogue: DialogueResource) -> bool:
	var balloon: DialogueBalloon = await _at_the_answers(dialogue)
	_pick(balloon, Vector2.RIGHT)
	await wait_until(func() -> bool: return balloon.dialogue_line != null and balloon.dialogue_line.text != "Ask me.", LINE_FRAMES)
	var line: DialogueLine = balloon.dialogue_line
	var passed: bool = line != null and line.text == "Who are you?" and line.character == NAME and balloon.is_on_left()
	var seen: String = "%s: %s" % [line.character, line.text] if line != null else "nothing"
	balloon.queue_free()
	await wait_frames(2)
	return report(passed, "an answer in words is written as his line first: %s" % seen)


func _at_the_answers(dialogue: DialogueResource) -> DialogueBalloon:
	var balloon: DialogueBalloon = BALLOON_SCENE.instantiate()
	root.add_child(balloon)
	balloon.start(dialogue, "start")
	await wait_until(func() -> bool: return balloon.is_at_a_choice() and (balloon.get_node(^"%Wheel") as Control).visible, LINE_FRAMES)
	return balloon


func _pick(balloon: DialogueBalloon, aim: Vector2) -> void:
	var wheel: DialogueWheel = balloon.get_node(^"%Wheel") as DialogueWheel
	wheel.point(aim)
	wheel.confirm()
