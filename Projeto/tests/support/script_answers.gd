# The menu texts of every answer in the levels' lines, read from the .dialogue files as compiled, so a
# test that runs over them follows the script as it changes, and the answers built from them as the
# wheel gets them. A text with {{ }} in it would come here unfilled; none has one today. A script uses
# it with
# const ScriptAnswers = preload("res://tests/support/script_answers.gd")
extends RefCounted

## The levels' lines, in level order.
const LEVELS: Array[DialogueResource] = [preload("res://dialogue/lust.dialogue"),
		preload("res://dialogue/gluttony.dialogue"), preload("res://dialogue/greed.dialogue")]


## Every answer's text in the levels' lines, once each, in the order the files give them.
static func texts() -> Array[String]:
	var found: Array[String] = []
	for level: DialogueResource in LEVELS:
		for line: Dictionary in level.lines.values():
			var text: String = line.get("text", "")
			if line.get("type") == DMConstants.TYPE_RESPONSE and not found.has(text):
				found.append(text)
	return found


## Answers with texts, in their order, that end the talk when chosen.
static func as_responses(texts: Array) -> Array:
	var answers: Array = []
	for text: String in texts:
		var answer: DialogueResponse = DialogueResponse.new()
		answer.text = text
		answer.next_id = DMConstants.ID_END
		answers.append(answer)
	return answers
