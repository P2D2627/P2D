# Checks level 1's lines against its script of 2026-11-30. The answers are what the man means, in
# parentheses, and his words come under them, said by the name he was given. Velvet's questions are
# five, and the way out is always the last answer, which the wheel always shows (ADR 0079); with all
# five asked, he asks for the way out himself. He asks who "she" is only if he has not asked whom Velvet works for.
# The offers are a plain no or yes, and neither records a tone: the tone is recorded in talk, in
# Velvet's argument, in the talk about the souls before the first offer and in the gift's question.
# The hint that nobody dies twice comes with the first offer after his deaths only. The cues of the
# scenes cut on 2026-11-29 are gone, and the opening and the crucifix's lesson have their own.
# Run from the repository root; the exit code is 0 on pass and 1 on fail:
# godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_lust_script.gd
extends "res://tests/support/player_test.gd"

const LUST: DialogueResource = preload("res://dialogue/lust.dialogue")
const NAME: String = "Anyone"
const MAX_LINES: int = 60
const QUESTION_FLAGS: Array[String] = ["asked_who", "asked_master", "asked_what_happened", "asked_dead",
		"asked_where"]
const WAY_OUT: String = "(Skip to the way out)"
const ASKS_THE_WAY_OUT: String = "Please, just tell me how to get out."
const WHO_IS_SHE: String = "She? Who is she?"
const NO_AND_YES: Array[String] = ["(No.)", "(Yes.)"]
const DEATH_HINT: String = "You can't really die down here"
const ASKED_BEFORE: String = "I asked you before"
const CUT_CUES: Array[String] = ["velvet_advance", "velvet_burned"]
const NEW_CUES: Array[String] = ["opening", "dog_blocking", "dog_cleared"]

var _moral: StandInMoral
var _offers: StandInOffers


func _initialize() -> void:
	await process_frame
	var results: Array[bool] = []
	results.append(await _the_way_out_is_always_on_the_wheel())
	results.append(await _with_every_question_asked_he_asks_the_way_out())
	results.append(await _he_asks_who_she_is_only_when_he_does_not_know())
	results.append(await _the_offers_are_no_or_yes_without_a_tone())
	results.append(await _the_tone_is_recorded_in_talk())
	results.append(await _the_death_hint_comes_once())
	results.append(await _his_lines_carry_his_name())
	results.append(_the_cut_cues_are_gone_and_the_new_ones_are_there())
	finish(results)


func _the_way_out_is_always_on_the_wheel() -> bool:
	var passed: bool = true
	var wrong: Array[String] = []
	for mask: int in range((1 << QUESTION_FLAGS.size()) - 1):
		var asked: Array[String] = []
		for bit: int in QUESTION_FLAGS.size():
			if mask & (1 << bit):
				asked.append(QUESTION_FLAGS[bit])
		var choices: Array = []
		await _walk("velvet_questions", [], _states(asked), choices)
		var shown: Array = choices[0] if not choices.is_empty() else []
		var at: int = shown.find(WAY_OUT)
		var ok: bool = at >= 0 and at == shown.size() - 1 and shown.size() == QUESTION_FLAGS.size() - asked.size() + 1
		passed = passed and ok
		if not ok:
			wrong.append("%s: %s" % [asked, shown])
	return report(passed, "with any questions asked, the way out is the last answer (wrong: %s)" % [wrong])


func _with_every_question_asked_he_asks_the_way_out() -> bool:
	var lines: Array[DialogueLine] = await _walk("velvet_questions", [], _states(QUESTION_FLAGS))
	var said: Array[String] = _said(lines)
	var passed: bool = (lines.size() >= 2 and lines[0].character == NAME and lines[0].text == ASKS_THE_WAY_OUT
			and lines[1].character == "Velvet" and lines[1].text.begins_with("Out?"))
	return report(passed, "every question asked: %s" % [said.slice(0, 2)])


func _he_asks_who_she_is_only_when_he_does_not_know() -> bool:
	var passed: bool = true
	var seen: Array[String] = []
	for knows: bool in [false, true]:
		for pick: int in 3:
			var asked: Array[String] = []
			if knows:
				asked.append("asked_master")
			var said: Array[String] = _said(await _walk("velvet_argument", [pick], _states(asked)))
			var asks: bool = said.has("%s: %s" % [NAME, WHO_IS_SHE])
			passed = passed and asks == not knows
			seen.append("knows %s, answer %d: asks %s" % [knows, pick + 1, asks])
	return report(passed, "\"%s\" only when he has not asked whom Velvet works for: %s" % [WHO_IS_SHE, seen])


func _the_offers_are_no_or_yes_without_a_tone() -> bool:
	# The answers before each offer: Asmodeus's cross and her talk, the gift's question.
	var before: Dictionary[String, Array] = {"asmodeus_offer": [0, 0], "asmodeus_second_offer": [],
			"asmodeus_deaths": [], "asmodeus_gift": [0]}
	var passed: bool = true
	var seen: Array[String] = []
	for cue: String in before:
		for answer: int in NO_AND_YES.size():
			var choices: Array = []
			var picks: Array[int] = []
			picks.assign(before[cue] + [answer])
			await _walk(cue, picks, _states(), choices)
			var last: Array = choices[-1] if not choices.is_empty() else []
			var took: bool = _offers.accepted == answer and _offers.refused == 1 - answer
			var ok: bool = last == NO_AND_YES and _offers.presented and _moral.tones_after_offer == 0 and took
			passed = passed and ok
			seen.append("%s %s: %s, tones after it %d, refused %d, accepted %d"
					% [cue, NO_AND_YES[answer], last, _moral.tones_after_offer, _offers.refused, _offers.accepted])
	return report(passed, "each offer is (No.) or (Yes.), with no tone: %s" % [seen])


func _the_tone_is_recorded_in_talk() -> bool:
	# The answer to the talk, then what comes after it: no to the offer, the first answer elsewhere.
	var talks: Dictionary[String, Array] = {"velvet_argument": [[0], [1], [2]],
			"asmodeus_offer": [[0, 0, 0], [0, 1, 0], [0, 2, 0]], "asmodeus_gift": [[0, 0], [1, 0], [2, 0]]}
	var expected: Dictionary[String, Array] = {"velvet_argument": [[&"arrogant"], [&"humble"], []],
			"asmodeus_offer": [[&"humble"], [&"arrogant"], []], "asmodeus_gift": [[], [&"arrogant"], [&"humble"]]}
	var passed: bool = true
	var seen: Array[String] = []
	for cue: String in talks:
		for index: int in talks[cue].size():
			var picks: Array[int] = []
			picks.assign(talks[cue][index])
			await _walk(cue, picks, _states())
			var ok: bool = _moral.tones == expected[cue][index]
			passed = passed and ok
			seen.append("%s answer %d: %s" % [cue, picks[-1 if cue == "velvet_argument" else -2] + 1, _moral.tones])
	return report(passed, "the tone each talk records: %s" % [seen])


func _the_death_hint_comes_once() -> bool:
	var first: Array[String] = _said(await _walk("asmodeus_deaths", [], _states([], 1)))
	var again: Array[String] = _said(await _walk("asmodeus_deaths", [], _states([], 2)))
	var hint_first: bool = first.any(func(line: String) -> bool: return DEATH_HINT in line)
	var hint_again: bool = again.any(func(line: String) -> bool: return DEATH_HINT in line)
	var asked_before: bool = again.any(func(line: String) -> bool: return ASKED_BEFORE in line)
	return report(hint_first and not hint_again and asked_before,
			"the hint with the first offer %s, not with the second %s, which says she asked before %s"
			% [hint_first, not hint_again, asked_before])


## The opening is his three lines, by his name, and no more; Velvet's first talk begins with her.
func _his_lines_carry_his_name() -> bool:
	var lines: Array[DialogueLine] = await _walk("opening", [], _states())
	var his: bool = lines.size() == 3
	for line: DialogueLine in lines:
		his = his and line.character == NAME
	var first: DialogueLine = await LUST.get_next_dialogue_line("velvet_first", _states())
	var hers: bool = first != null and first.character == "Velvet"
	var first_said: String = "%s: %s" % [first.character, first.text] if first != null else "no line"
	return report(his and hers, ("the opening: three lines of his, by his name, and no more: %s; her first"
			+ " talk begins with her: %s") % [_said(lines), first_said])


func _the_cut_cues_are_gone_and_the_new_ones_are_there() -> bool:
	var cues: PackedStringArray = LUST.get_cues()
	var gone: bool = CUT_CUES.all(func(cue: String) -> bool: return not cues.has(cue))
	var there: bool = NEW_CUES.all(func(cue: String) -> bool: return cues.has(cue))
	return report(gone and there, "cut %s gone %s; %s there %s" % [CUT_CUES, gone, NEW_CUES, there])


## Every line of cue, as the balloon shows them, answering each choice with the next of picks, an
## index among the answers allowed, and stopping at the first choice past them. Each choice's allowed
## texts go to choices.
func _walk(cue: String, picks: Array[int], states: Array, choices: Array = []) -> Array[DialogueLine]:
	var lines: Array[DialogueLine] = []
	var line: DialogueLine = await LUST.get_next_dialogue_line(cue, states)
	var pick: int = 0
	while line != null and lines.size() < MAX_LINES:
		lines.append(line)
		var next_id: String = line.next_id
		if not line.responses.is_empty():
			var allowed: Array = line.responses.filter(func(response: DialogueResponse) -> bool: return response.is_allowed)
			choices.append(allowed.map(func(response: DialogueResponse) -> String: return response.text))
			if pick >= picks.size():
				break
			next_id = (allowed[picks[pick]] as DialogueResponse).next_id
			pick += 1
		line = await LUST.get_next_dialogue_line(next_id, states)
	return lines


func _said(lines: Array[DialogueLine]) -> Array[String]:
	var said: Array[String] = []
	for line: DialogueLine in lines:
		if not line.text.is_empty():
			said.append("%s: %s" % [line.character, line.text])
	return said


## What the lines read, all stand-ins: the questions asked, and how many offers his deaths brought.
func _states(asked: Array[String] = [], death_offers: int = 1) -> Array:
	var locals: Dictionary = {}
	for flag: String in asked:
		locals[flag] = true
	_offers = StandInOffers.new()
	_moral = StandInMoral.new()
	_moral.offers = _offers
	var run: StandInRunStats = StandInRunStats.new()
	run.offers_made = death_offers
	return [{"GameState": StandInGameState.new(), "locals": locals, "RunStats": run, "Moral": _moral,
			"Offers": _offers}]


class StandInGameState extends RefCounted:
	var player_name: String = NAME
	var has_crucifix: bool = true
	var events: Array[StringName] = []

	func mark_event(event: StringName) -> void:
		events.append(event)


class StandInRunStats extends RefCounted:
	var offers_made: int = 1

	func deaths_in_level() -> int:
		return 0

	func deaths_in_phase(_phase: int = 0) -> int:
		return 0

	func offer_zone_minutes() -> int:
		return 0

	func offer_zone_deaths() -> int:
		return 0

	func death_offers_made() -> int:
		return offers_made

	func opening_words(count: int) -> String:
		return str(count)


class StandInOffers extends RefCounted:
	var presented: bool = false
	var refused: int = 0
	var accepted: int = 0

	func present(_id: StringName) -> void:
		presented = true

	func refuse(_id: StringName) -> void:
		refused += 1

	func accept(_id: StringName) -> void:
		accepted += 1


class StandInMoral extends RefCounted:
	var offers: StandInOffers
	var tones: Array[StringName] = []
	var tones_after_offer: int = 0

	func record_tone(tone: StringName) -> void:
		tones.append(tone)
		if offers.presented:
			tones_after_offer += 1

	func has_taken(_id: StringName) -> bool:
		return false

	func leans_arrogant() -> bool:
		return false

	func stage() -> int:
		return 0
