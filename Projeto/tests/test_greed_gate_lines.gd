# Checks Mammon's gate lines: only the tolls judge the man, and Mammon answers what he did at the last one.
extends "res://tests/support/player_test.gd"

const GREED: DialogueResource = preload("res://dialogue/greed.dialogue")
const GREED_PATH: String = "res://dialogue/greed.dialogue"
## A line that weighs the toll offers, which only the paid tolls may do.
const TOLL_OFFER_CALL: String = "Offers\\.\\w+\\(&\"greed_(toll|both|change)_"
const AGAIN: String = "Again?"
const CHANGING: String = "Changing strategy!"

var _moral: GameMoral


func _initialize() -> void:
	# The DialogueManager autoload joins the tree on the first frame.
	await process_frame
	_moral = root.get_node(^"Moral") as GameMoral
	var results: Array[bool] = []
	var calls: Array[RegExMatch] = RegEx.create_from_string(TOLL_OFFER_CALL).search_all(
			FileAccess.get_file_as_string(GREED_PATH))
	results.append(report(calls.is_empty(), "greed.dialogue weighs the toll offers %d times" % calls.size()))
	results.append(await _mammon_answers("Stole at toll 1, says he steals again", true, "gate_2_steal", AGAIN))
	results.append(await _mammon_answers("Stole at toll 1, says he climbs", true, "gate_2_climb", CHANGING))
	results.append(await _mammon_answers("Climbed at toll 1, says he steals", false, "gate_2_steal", CHANGING))
	results.append(await _mammon_answers("Climbed at toll 1, says he climbs again", false, "gate_2_climb", AGAIN))
	finish(results)


func _mammon_answers(what: String, stole: bool, cue: String, expected: String) -> bool:
	_moral.reset()
	if stole:
		_moral.take_temptation(&"greed_toll_1")
	var line: DialogueLine = await GREED.get_next_dialogue_line(cue)
	var text: String = line.text if line != null else ""
	return report(text.begins_with(expected) and not _moral.has_taken(&"greed_toll_2"),
			"%s: Mammon says '%s'" % [what, text])
