# Checks the lines the Dialogue Manager hands out at run time (ADR 0030): who speaks, the text, the
# curly quotes and the "…" kept as written, and the questions of velvet_questions. Velvet asks the
# name in the dark, says it back once it is typed, and speaks alone until the first choice. The
# questions start with a condition, so they come on a line of their own with no speaker or text,
# after Velvet's last line, with the way out last among them (ADR 0079); the balloon keeps that
# line on screen above them and hides the ones already asked, which come marked as not allowed.
# On the game's wheel, with none asked, the first three questions and the way out show, and the
# fourth place takes him out. With every question asked, the man asks the way out himself and the
# argument starts. A stand-in
# game state holds the player's name and the balloon's locals, since GameState does not exist yet.
# Read as text, every spoken line of Lust is Velvet's, Asmodeus's or the man's, by the name the
# player gave him, and no answer has BBCode, which the balloon's plain answer buttons would show as
# written. The last case opens dialogue/lust_waking_preview.tscn, the game's balloon on the first
# line of Velvet.
# Run from the repository root; the exit code is 0 on pass and 1 on fail:
# godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_dialogue_lines.gd
extends "res://tests/support/player_test.gd"

const LUST: DialogueResource = preload("res://dialogue/lust.dialogue")
const LUST_PATH: String = "res://dialogue/lust.dialogue"
const GREED: DialogueResource = preload("res://dialogue/greed.dialogue")
## Who speaks in Lust: its demons, and the man by the name the player gave him (ADR 0079).
const LUST_SPEAKERS: Array[String] = ["Velvet", "Asmodeus", "{{GameState.player_name}}"]
## How a line of a .dialogue file starts when it is not a spoken line.
const NOT_SPOKEN: Array[String] = ["#", "~ ", "- ", "=> ", "=>< ", "$> ", "if ", "elif ", "else"]
const PREVIEW_SCENE: PackedScene = preload("res://dialogue/lust_waking_preview.tscn")
const PLAYER_NAME: String = "Anyone"
## Lines read from one cue before giving up, in case a jump loops.
const MAX_LINES: int = 50
const VELVET_QUESTIONS: Array[String] = [
	"(Ask who she is)", "(Ask who she works for)", "(Ask what happened)", "(Ask if you're dead)",
	"(Ask where you are)",
]
## The flag each question sets once asked, in the same order.
const ASKED_FLAGS: Array[String] = [
	"asked_who", "asked_master", "asked_what_happened", "asked_dead", "asked_where",
]
## Offered after the questions, always, to go on to velvet_argument without asking them; last, so
## the wheel always shows it.
const WAY_OUT: String = "(Skip to the way out)"
const BALLOON_SCENE: PackedScene = preload("res://scenes/screens/dialogue_balloon.tscn")
## What the man says to go on when every question was asked.
const ASKS_THE_WAY_OUT: String = "Please, just tell me how to get out."
const SPEAKER: String = "Velvet"


## Stands in for GameState, with only what these lines read.
class StandInGameState extends RefCounted:
	var player_name: String = PLAYER_NAME


func _initialize() -> void:
	# The DialogueManager autoload joins the tree on the first frame.
	await process_frame
	var results: Array[bool] = []
	results.append(await _velvet_asks_the_name_in_the_dark())
	results.append(await _velvet_says_the_typed_name())
	results.append(await _velvet_speaks_alone_until_the_questions())
	results.append(await _the_questions_come_on_their_own_line_after_velvet())
	results.append(await _an_asked_question_is_not_offered_again())
	results.append(await _the_wheel_shows_three_questions_and_the_way_out())
	results.append(await _with_every_question_asked_the_argument_starts())
	results.append(await _curly_quotes_and_the_ellipsis_are_kept())
	results.append(_lust_is_spoken_by_its_demons_and_its_answers_are_plain())
	results.append(await _the_preview_shows_the_first_line_of_waking())
	finish(results)


func _velvet_asks_the_name_in_the_dark() -> bool:
	var lines: Array[DialogueLine] = await _lines(LUST, "waking", _states())
	var speakers: Array[String] = []
	for line: DialogueLine in lines:
		speakers.append(line.character)
	return report(lines.size() == 3 and speakers.all(func(name: String) -> bool: return name == SPEAKER)
			and lines[0].text == "Mm... A new one... Still warm..."
			and lines[-1].text.begins_with("But first, your name..."),
			"waking has 3 lines, all Velvet's, from \"Still warm...\" to \"your name...\" (got %d, speakers %s)"
			% [lines.size(), speakers])


func _velvet_says_the_typed_name() -> bool:
	var lines: Array[DialogueLine] = await _lines(LUST, "named", _states())
	var text: String = lines[0].text if not lines.is_empty() else "none"
	return report(lines.size() == 1 and lines[0].character == SPEAKER
			and text.begins_with("[i](sniffing you)[/i] %s..." % PLAYER_NAME),
			"named: Velvet says back the name the player typed (got %d lines: \"%s\")"
			% [lines.size(), text])


func _velvet_speaks_alone_until_the_questions() -> bool:
	var lines: Array[DialogueLine] = await _lines(LUST, "velvet", _states())
	var speakers: Array[String] = []
	for line: DialogueLine in lines:
		if line.type != DMConstants.TYPE_RESPONSE:
			speakers.append(line.character)
	var passed: bool = not speakers.is_empty() \
			and lines[0].text.begins_with("[i](sniffing the air)[/i] So, %s," % PLAYER_NAME) \
			and speakers.all(func(name: String) -> bool: return name == SPEAKER)
	return report(passed, "velvet: every line before the questions is Velvet's (speakers %s)"
			% [speakers])


func _the_questions_come_on_their_own_line_after_velvet() -> bool:
	var lines: Array[DialogueLine] = await _lines(LUST, "velvet", _states())
	var offered: Array[String] = _allowed_texts(lines[-1])
	var passed: bool = lines.size() == 4 and lines[2].character == SPEAKER \
			and lines[2].responses.is_empty() and lines[3].type == DMConstants.TYPE_RESPONSE \
			and lines[3].character.is_empty() and lines[3].text.is_empty() \
			and offered == _every_answer()
	return report(passed,
			"after Velvet's 3rd line, a line with only the %d questions and the way out, last (got %d lines, %s)"
			% [VELVET_QUESTIONS.size(), lines.size(), offered])


func _an_asked_question_is_not_offered_again() -> bool:
	var lines: Array[DialogueLine] = await _lines(LUST, "velvet", _states(["asked_who"]))
	var offered: Array[String] = _allowed_texts(lines[-1])
	var expected: Array[String] = _every_answer()
	expected.erase(VELVET_QUESTIONS[0])
	return report(lines[-1].responses.size() == VELVET_QUESTIONS.size() + 1 and offered == expected,
			"with \"%s\" asked, it comes not allowed and the other %d and the way out allowed (got %s)"
			% [VELVET_QUESTIONS[0], VELVET_QUESTIONS.size() - 1, offered])


## The questions' own line, none asked, on the game's wheel: the first three questions and the way
## out show, and the fourth place, pointed at and confirmed, is the way out.
func _the_wheel_shows_three_questions_and_the_way_out() -> bool:
	var lines: Array[DialogueLine] = await _lines(LUST, "velvet", _states())
	var balloon: DialogueBalloon = BALLOON_SCENE.instantiate()
	# The balloon goes on from the answer confirmed, in this resource.
	balloon.dialogue_resource = LUST
	root.add_child(balloon)
	var wheel: DialogueWheel = balloon.get_node(^"%Wheel") as DialogueWheel
	wheel.responses = lines[-1].responses
	var shown: Array[String] = []
	for slot: Control in wheel.slots:
		if slot.visible:
			shown.append((slot.get_node(^"Text") as Label).text)
	var chosen: Array[String] = []
	wheel.response_selected.connect(func(response: DialogueResponse) -> void: chosen.append(response.text))
	wheel.point(Vector2(0.7, 0.7))
	wheel.confirm()
	var expected: Array[String] = VELVET_QUESTIONS.slice(0, 3)
	expected.append(WAY_OUT)
	balloon.queue_free()
	await process_frame
	return report(shown == expected and chosen == [WAY_OUT],
			"on the wheel, none asked: %s; the fourth place says %s" % [shown, chosen])


func _with_every_question_asked_the_argument_starts() -> bool:
	var lines: Array[DialogueLine] = await _lines(LUST, "velvet", _states(ASKED_FLAGS))
	var answers: Array[String] = []
	if not lines.is_empty():
		answers = _allowed_texts(lines[-1])
	var passed: bool = lines.size() == 5 and lines[2].responses.is_empty() \
			and lines[3].character == PLAYER_NAME and lines[3].text == ASKS_THE_WAY_OUT \
			and lines[4].character == SPEAKER and lines[4].text.begins_with("Out? [i](laughing)[/i] Already?") \
			and answers.has("(Insist you don't belong)")
	return report(passed, "with every question asked, he asks the way out and velvet_argument starts "
			+ "(got %d lines, %s)" % [lines.size(), answers])


func _curly_quotes_and_the_ellipsis_are_kept() -> bool:
	var lines: Array[DialogueLine] = await _lines(GREED, "ledger", _states())
	var passed: bool = lines.size() >= 6 and lines[3].character == "Chip" \
			and lines[3].text == "Seventy thousand! You cried! And you said: “That's it. I'm stopping.”" \
			and lines[5].character == "Tally" \
			and lines[5].text == "At three in the morning you were at seventy-one. By breakfast… Nothing."
	return report(passed, "the ledger keeps the curly quotes, the colon inside the text and the \"…\"")


## Read as text, every spoken line of lust.dialogue is Velvet's or Asmodeus's, and no answer has
## BBCode: the balloon's answer is a plain Button, so "[i]" would show as written.
func _lust_is_spoken_by_its_demons_and_its_answers_are_plain() -> bool:
	var file: FileAccess = FileAccess.open(LUST_PATH, FileAccess.READ)
	if file == null:
		return report(false, "%s opens as text" % LUST_PATH)
	var other_speakers: Array[String] = []
	var marked_answers: Array[String] = []
	for raw: String in file.get_as_text().split("\n"):
		var line: String = raw.strip_edges()
		if line.is_empty():
			continue
		if line.begins_with("- "):
			var answer: String = line.get_slice("[if ", 0)
			if answer.contains("["):
				marked_answers.append(answer)
			continue
		if NOT_SPOKEN.any(func(start: String) -> bool: return line.begins_with(start)):
			continue
		var speaker: String = line.get_slice(":", 0) if line.contains(":") else ""
		if not LUST_SPEAKERS.has(speaker):
			other_speakers.append(line)
	return report(other_speakers.is_empty() and marked_answers.is_empty(),
			"lust.dialogue: lines not by %s %s; answers with BBCode %s"
			% [LUST_SPEAKERS, other_speakers, marked_answers])


func _the_preview_shows_the_first_line_of_waking() -> bool:
	var preview: DialogueBalloon = PREVIEW_SCENE.instantiate()
	root.add_child(preview)
	var shown: bool = await wait_until(func() -> bool:
		return preview.dialogue_line != null and preview.dialogue_line.text.ends_with("Still warm..."))
	var passed: bool = shown and preview.is_speaker_shown()
	preview.queue_free()
	await process_frame
	return report(passed, "the preview opens on Velvet's \"Still warm...\" with her name shown")


## The lines of a cue in order, up to the first one that offers responses or the end.
func _lines(resource: DialogueResource, cue: String, states: Array) -> Array[DialogueLine]:
	var lines: Array[DialogueLine] = []
	var line: DialogueLine = await resource.get_next_dialogue_line(cue, states)
	while line != null and lines.size() < MAX_LINES:
		lines.append(line)
		if not line.responses.is_empty():
			break
		line = await resource.get_next_dialogue_line(line.next_id, states)
	return lines


## The game states the lines read: GameState, and the balloon's locals with the given flags set.
func _states(asked: Array[String] = []) -> Array:
	var locals: Dictionary = {}
	for flag: String in asked:
		locals[flag] = true
	return [{"GameState": StandInGameState.new(), "locals": locals}]


## Velvet's answers in the order the lines give them, none asked: the questions, then the way out.
func _every_answer() -> Array[String]:
	var answers: Array[String] = VELVET_QUESTIONS.duplicate()
	answers.append(WAY_OUT)
	return answers


## The responses the balloon shows: the ones not allowed are hidden.
func _allowed_texts(line: DialogueLine) -> Array[String]:
	var texts: Array[String] = []
	for response: DialogueResponse in line.responses:
		if response.is_allowed:
			texts.append(response.text)
	return texts
