# Checks level 1's lines against its script of 2026-12-01. The answers are what the man means, in
# parentheses, and his words come under them, said by the name he was given. Velvet's questions are
# four, and the way out is always the last answer, which the wheel always shows (ADR 0079); with all
# four asked, he asks for the way out himself. Nobody names Asmodeus before he asks who "she" is,
# which he does after any answer to Velvet's argument. The offers are a plain refuse or accept, and
# neither records a tone: the tone is recorded in talk, in Velvet's argument, in the talk about the
# souls before the first offer and in the gift's question. The gift only hints at its price; once he
# takes it, he finds the crucifix gone. The hint that nobody dies twice comes with the first offer
# after his deaths only. The cues of the scenes cut on 2026-11-29 are gone, and the opening and the
# crucifix's lesson have their own; the lines cut on 2026-12-01 are gone too.
# Run from the repository root; the exit code is 0 on pass and 1 on fail:
# godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_lust_script.gd
extends "res://tests/support/player_test.gd"

const LUST: DialogueResource = preload("res://dialogue/lust.dialogue")
const NAME: String = "Anyone"
const MAX_LINES: int = 60
const QUESTION_FLAGS: Array[String] = ["asked_who", "asked_what_happened", "asked_dead", "asked_where"]
## Where "(Ask what happened)" is among the answers, with none asked.
const WHAT_HAPPENED: int = 1
const WAY_OUT: String = "(Skip to the way out)"
const ASKS_THE_WAY_OUT: String = "Please, just tell me how to get out."
const WHO_IS_SHE: String = "She? Who is she?"
const SHE_IS: String = "Velvet: She is Asmodeus"
const TAXES: String = "you don't need to pay taxes anymore..."
## Each offer's answers, refuse first: the shortcut's, then the gift's.
const SHORTCUT_ANSWERS: Array[String] = ["(Refuse her offer)", "(Accept her offer)"]
const GIFT_ANSWERS: Array[String] = ["(Refuse the gift)", "(Accept the gift)"]
const PRICE: String = "everything has a price"
const MY_CRUCIFIX: String = "my crucifix?"
## Lines cut on 2026-12-01, which no cue may say again.
const CUT_LINES: Array[String] = ["Get rid of that right now", "Who do you work for?", "You kept your name",
		"put that little cross away", "it's one or the other"]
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
	results.append(await _what_happened_ends_on_the_taxes())
	results.append(await _nobody_names_her_until_he_asks_who_she_is())
	results.append(await _the_offers_are_refuse_or_accept_without_a_tone())
	results.append(await _the_gift_names_the_crucifix_only_once_taken())
	results.append(await _the_tone_is_recorded_in_talk())
	results.append(await _the_death_hint_comes_once())
	results.append(await _his_lines_carry_his_name())
	results.append(_the_cut_cues_are_gone_and_the_new_ones_are_there())
	results.append(_the_cut_lines_are_gone())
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


func _what_happened_ends_on_the_taxes() -> bool:
	var said: Array[String] = _said(await _walk("velvet_questions", [WHAT_HAPPENED], _states()))
	var passed: bool = said.size() == 2 and said[-1].ends_with(TAXES)
	return report(passed, "what happened to him: his question, then her answer on the taxes, and no more: %s"
			% [said])


## Velvet speaks of "her" only, in her first talk and in every answer to his questions; after any
## answer to her argument he asks who she is, and her next line names Asmodeus.
func _nobody_names_her_until_he_asks_who_she_is() -> bool:
	var passed: bool = true
	var seen: Array[String] = []
	var walks: Array[Array] = [["velvet", []]]
	for question: int in QUESTION_FLAGS.size():
		walks.append(["velvet_questions", [question]])
	for walk: Array in walks:
		var picks: Array[int] = []
		picks.assign(walk[1])
		var said: Array[String] = _said(await _walk(walk[0], picks, _states()))
		var names_her: bool = said.any(func(line: String) -> bool: return "Asmodeus" in line)
		passed = passed and not names_her
		seen.append("%s %s: names her %s" % [walk[0], picks, names_her])
	for pick: int in 3:
		var said: Array[String] = _said(await _walk("velvet_argument", [pick], _states()))
		var at: int = said.find("%s: %s" % [NAME, WHO_IS_SHE])
		var first_named: int = said.find_custom(func(line: String) -> bool: return "Asmodeus" in line)
		var ok: bool = at >= 0 and first_named == at + 1 and said[first_named].begins_with(SHE_IS)
		passed = passed and ok
		seen.append("argument answer %d: asks at %d, first named at %d" % [pick + 1, at, first_named])
	return report(passed, "nobody names Asmodeus until he asks \"%s\": %s" % [WHO_IS_SHE, seen])


func _the_offers_are_refuse_or_accept_without_a_tone() -> bool:
	# The answers before each offer: her talk about the souls, the gift's question.
	var before: Dictionary[String, Array] = {"asmodeus_offer": [0], "asmodeus_second_offer": [],
			"asmodeus_deaths": [], "asmodeus_gift": [0]}
	var passed: bool = true
	var seen: Array[String] = []
	for cue: String in before:
		var answers: Array[String] = GIFT_ANSWERS if cue == "asmodeus_gift" else SHORTCUT_ANSWERS
		for answer: int in answers.size():
			var choices: Array = []
			var picks: Array[int] = []
			picks.assign(before[cue] + [answer])
			await _walk(cue, picks, _states(), choices)
			var last: Array = choices[-1] if not choices.is_empty() else []
			var took: bool = _offers.accepted == answer and _offers.refused == 1 - answer
			var ok: bool = last == answers and _offers.presented and _moral.tones_after_offer == 0 and took
			passed = passed and ok
			seen.append("%s %s: %s, tones after it %d, refused %d, accepted %d"
					% [cue, answers[answer], last, _moral.tones_after_offer, _offers.refused, _offers.accepted])
	return report(passed, "each offer is refuse or accept, with no tone: %s" % [seen])


## Before his answer, she only hints that the gift has a price, and never names the crucifix. Once
## he takes it with the crucifix, it is gone: he asks for it, and she tells him what it cost. With no
## crucifix, or the gift refused, neither.
func _the_gift_names_the_crucifix_only_once_taken() -> bool:
	var names_it: RegEx = RegEx.create_from_string("(?i)\\bcross\\b|crucifix")
	var passed: bool = true
	var seen: Array[String] = []
	for crucifix: bool in [true, false]:
		var before: Array[String] = _said(await _walk("asmodeus_gift", [0], _states([], 1, crucifix)))
		var named: bool = before.any(func(line: String) -> bool: return names_it.search(line) != null)
		var hinted: bool = before.any(func(line: String) -> bool: return PRICE in line.to_lower())
		for answer: int in GIFT_ANSWERS.size():
			var after: Array[String] = _said(await _walk("asmodeus_gift", [0, answer], _states([], 1, crucifix)))
			after = after.slice(before.size())
			var misses_it: bool = after.any(func(line: String) -> bool: return MY_CRUCIFIX in line)
			var told: bool = after.any(func(line: String) -> bool: return PRICE in line.to_lower())
			var taken: bool = crucifix and answer == 1
			var ok: bool = not named and hinted == crucifix and misses_it == taken and told == taken
			passed = passed and ok
			seen.append("crucifix %s, %s: named before %s, price hinted %s, he misses it %s, she tells him %s"
					% [crucifix, GIFT_ANSWERS[answer], named, hinted, misses_it, told])
	return report(passed, "the gift names the crucifix only once taken: %s" % [seen])


func _the_tone_is_recorded_in_talk() -> bool:
	# The answer to the talk, then what comes after it: no to the offer, the first answer elsewhere.
	var talks: Dictionary[String, Array] = {"velvet_argument": [[0], [1], [2]],
			"asmodeus_offer": [[0, 0], [1, 0], [2, 0]], "asmodeus_gift": [[0, 0], [1, 0], [2, 0]]}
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


## Every text the level's dialogue holds, its lines' and its answers', as the game has it imported.
func _the_cut_lines_are_gone() -> bool:
	var texts: Array[String] = []
	for line: Dictionary in LUST.lines.values():
		var text: String = str(line.get(&"text", line.get("text", "")))
		if not text.is_empty():
			texts.append(text)
	var still: Array[String] = []
	for cut: String in CUT_LINES:
		if texts.any(func(text: String) -> bool: return cut in text):
			still.append(cut)
	return report(texts.size() > 50 and still.is_empty(),
			"of %d texts, none says a cut line; still said: %s" % [texts.size(), still])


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


## What the lines read, all stand-ins: the questions asked, how many offers his deaths brought and
## whether he has the crucifix.
func _states(asked: Array[String] = [], death_offers: int = 1, crucifix: bool = true) -> Array:
	var locals: Dictionary = {}
	for flag: String in asked:
		locals[flag] = true
	var game_state: StandInGameState = StandInGameState.new()
	game_state.has_crucifix = crucifix
	_offers = StandInOffers.new()
	_offers.game_state = game_state
	_moral = StandInMoral.new()
	_moral.offers = _offers
	var run: StandInRunStats = StandInRunStats.new()
	run.offers_made = death_offers
	return [{"GameState": game_state, "locals": locals, "RunStats": run, "Moral": _moral,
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
	var game_state: StandInGameState
	var presented: bool = false
	var refused: int = 0
	var accepted: int = 0

	func present(_id: StringName) -> void:
		presented = true

	func refuse(_id: StringName) -> void:
		refused += 1

	## As GameState.grant_upgrade(): the gift costs him the crucifix.
	func accept(id: StringName) -> void:
		accepted += 1
		if id == &"charm":
			game_state.has_crucifix = false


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
