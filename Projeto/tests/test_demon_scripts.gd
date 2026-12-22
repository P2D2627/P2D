extends "res://tests/support/player_test.gd"

const GLUTTONY: DialogueResource = preload("res://dialogue/gluttony.dialogue")
const GREED: DialogueResource = preload("res://dialogue/greed.dialogue")
const NAME: String = "Anyone"
const MAX_LINES: int = 80
const MAX_ANSWERS: int = 4
const GLUTTONY_CUES: Array[String] = ["beelzebub_offer", "beelzebub_second_offer", "beelzebub_deaths",
		"beelzebub_gift", "stairs"]
const GREED_CUES: Array[String] = ["toll_change", "gate_1", "toll_1_stolen", "toll_1_climbed", "toll_1_paid",
		"gate_2", "toll_2_stolen", "toll_2_climbed", "toll_2_paid", "gate_3", "toll_3_stolen", "toll_3_climbed",
		"toll_3_paid", "mammon_deaths", "mammon_gift", "stairs", "climbing_away", "beelzebub_return"]
const OFFERS: Dictionary[String, Array] = {
	"beelzebub_offer": ["(Refuse his offer)", "(Accept his offer)"],
	"beelzebub_second_offer": ["(Refuse his offer)", "(Accept his offer)"],
	"beelzebub_deaths": ["(Refuse his offer)", "(Accept his offer)"],
	"beelzebub_gift": ["(Refuse the gift)", "(Accept the gift)"],
	"mammon_deaths": ["(Refuse his offer)", "(Accept his offer)"],
	"mammon_gift": ["(Refuse the gift)", "(Accept the gift)"],
	"beelzebub_return": ["(Refuse the gift again)", "(Accept the gift)"],
}
const GIFT_CUES: Array[String] = ["beelzebub_gift", "mammon_gift", "beelzebub_return"]
const TONES: Dictionary[String, StringName] = {
	"(Say you have self-control)": &"arrogant",
	"(Admit you'd probably stay too)": &"humble",
	"(Say you've earned a treat)": &"arrogant",
	"(Admit you're still hungry)": &"humble",
	"(Say you're no thief)": &"arrogant",
	"(Admit you might steal)": &"humble",
	"(Say you can stop anytime)": &"arrogant",
	"(Admit you don't know)": &"humble",
	"(Say it's about time)": &"arrogant",
	"(Say you can't afford it)": &"humble",
}
const SAID_BY_RUN: Dictionary[String, Array] = {
	"beelzebub_gift": ["didn't eat a thing", "One slice, and here are the stairs", "didn't eat a thing"],
	"toll_1_paid": ["Picked up off my floor", "stolen from my own imps", "Picked up off my floor"],
	"toll_2_climbed": ["wasn't worth my neck", "wasn't worth my neck", "I went back for it"],
	"toll_3_paid": ["worked for every coin", "robbed my imps at every one", "Some stolen, some honest"],
	"stairs": ["not a single yes", "every time you said yes", "page after page"],
}
const PRAY: String = "(Pray)"
const PRAYED: StringName = &"prayed"
const HEARD_HIM: String = "I heard you praying"
const NEVER_SAID: String = ("(?i)\\b(sister|wedding|bridesmaids?|grandma|ruth|seventy|gambler|vaults?|purgatory"
		+ "|man|men|woman|sir|mister|madam|boy|girl|lady|(?-i:Job))\\b")
const NAMES_THE_CRUCIFIX: String = "(?i)\\bcross\\b|crucifix"
const HE_KNOWS: String = "He knows very well. He always did."

var _names_the_crucifix: RegEx = RegEx.create_from_string(NAMES_THE_CRUCIFIX)
var _never_said: RegEx = RegEx.create_from_string(NEVER_SAID)


func _initialize() -> void:
	await process_frame
	var runs: Array[Run] = _runs()
	var ways: Array[Way] = []
	for run: Run in runs:
		for cue: String in GLUTTONY_CUES:
			ways.append_array(await _ways(GLUTTONY, cue, run))
		for cue: String in GREED_CUES:
			ways.append_array(await _ways(GREED, cue, run))
	var results: Array[bool] = []
	results.append(_every_way_ends(ways))
	results.append(_every_answer_is_an_intent(ways))
	results.append(_the_offers_are_refuse_or_accept_without_a_tone(ways))
	results.append(_each_answer_records_its_tone(ways))
	results.append(_the_demons_say_what_each_run_did(ways, runs))
	results.append(_only_a_prayer_marks_him_as_heard(ways))
	results.append(_a_gift_names_the_crucifix_only_once_taken(ways))
	results.append(_nobody_speaks_of_a_life_before(ways))
	results.append(_the_last_stairs_always_say_he_knows(ways))
	finish(results)


func _every_way_ends(ways: Array[Way]) -> bool:
	var wrong: Dictionary[String, bool] = {}
	for way: Way in ways:
		if not way.ended or way.said.is_empty():
			wrong[way.cue] = true
	return report(ways.size() > GLUTTONY_CUES.size() + GREED_CUES.size() and wrong.is_empty(),
			"%d ways through %d talks, all with lines and an end (wrong: %s)"
			% [ways.size(), GLUTTONY_CUES.size() + GREED_CUES.size(), wrong.keys()])


func _every_answer_is_an_intent(ways: Array[Way]) -> bool:
	var wrong: Dictionary[String, bool] = {}
	for way: Way in ways:
		for choice: Array in way.choices:
			if choice.size() < 2 or choice.size() > MAX_ANSWERS:
				wrong["%s: %d answers" % [way.cue, choice.size()]] = true
			for answer: String in choice:
				if not DialogueBalloon.is_intent(answer):
					wrong["%s: %s" % [way.cue, answer]] = true
	return report(wrong.is_empty(), "every answer is an intent, two to %d at a time (wrong: %s)"
			% [MAX_ANSWERS, wrong.keys()])


func _the_offers_are_refuse_or_accept_without_a_tone(ways: Array[Way]) -> bool:
	var wrong: Dictionary[String, bool] = {}
	var seen: Dictionary[String, bool] = {}
	for way: Way in ways:
		if not OFFERS.has(way.cue):
			if way.offers.presented > 0:
				wrong["%s offers" % way.cue] = true
			continue
		var refused: bool = way.answers[-1] == OFFERS[way.cue][0]
		var once: bool = (way.offers.presented == 1 and way.offers.refused == int(refused)
				and way.offers.accepted == int(not refused))
		if way.choices[-1] != OFFERS[way.cue] or not once or way.moral.tones_after_offer > 0:
			wrong["%s: %s" % [way.cue, way.answers]] = true
		seen[way.cue] = true
	return report(wrong.is_empty() and seen.size() == OFFERS.size(),
			"%d offers, each refuse then accept, with no tone (wrong: %s)" % [seen.size(), wrong.keys()])


func _each_answer_records_its_tone(ways: Array[Way]) -> bool:
	var wrong: Dictionary[String, bool] = {}
	var seen: Dictionary[String, bool] = {}
	for way: Way in ways:
		var expected: Array[StringName] = []
		for answer: String in way.answers:
			if TONES.has(answer):
				expected.append(TONES[answer])
				seen[answer] = true
		if way.moral.tones != expected:
			wrong["%s %s: %s" % [way.cue, way.answers, way.moral.tones]] = true
	return report(wrong.is_empty() and seen.size() == TONES.size(),
			"%d of %d answers with a tone record theirs, the others none (wrong: %s)"
			% [seen.size(), TONES.size(), wrong.keys()])


func _the_demons_say_what_each_run_did(ways: Array[Way], runs: Array[Run]) -> bool:
	var wrong: Dictionary[String, bool] = {}
	var seen: Dictionary[String, bool] = {}
	for way: Way in ways:
		if not SAID_BY_RUN.has(way.cue) or (way.cue == "stairs" and way.dialogue != GREED):
			continue
		var expected: String = SAID_BY_RUN[way.cue][runs.find(way.run)]
		for text: String in SAID_BY_RUN[way.cue]:
			if way.says(text) != (text == expected):
				wrong["%s, run %d: \"%s\"" % [way.cue, runs.find(way.run) + 1, text]] = true
		seen[way.cue] = true
	return report(wrong.is_empty() and seen.size() == SAID_BY_RUN.size(),
			"%d talks say what each of the %d runs did, and not what another did (wrong: %s)"
			% [seen.size(), runs.size(), wrong.keys()])


func _only_a_prayer_marks_him_as_heard(ways: Array[Way]) -> bool:
	var wrong: Dictionary[String, bool] = {}
	var prayers: int = 0
	for way: Way in ways:
		var prays: bool = PRAY in way.answers
		prayers += int(prays)
		if way.game_state.events.has(PRAYED) != prays:
			wrong["%s: %s" % [way.cue, way.answers]] = true
		if way.dialogue == GREED and way.cue == "stairs" and way.says(HEARD_HIM) != way.run.prayed:
			wrong["Mammon heard him, prayed %s" % way.run.prayed] = true
	return report(prayers > 0 and wrong.is_empty(),
			"%d ways with a prayer, marked in them alone, and Mammon heard only who prayed (wrong: %s)"
			% [prayers, wrong.keys()])


func _a_gift_names_the_crucifix_only_once_taken(ways: Array[Way]) -> bool:
	var wrong: Dictionary[String, bool] = {}
	for way: Way in ways:
		if not way.cue in GIFT_CUES:
			continue
		var taken: bool = way.run.has_crucifix and way.offers.accepted == 1
		var before: bool = _any(way.said.slice(0, way.said_at_the_last_choice), _names_the_crucifix)
		var after: bool = _any(way.said.slice(way.said_at_the_last_choice), _names_the_crucifix)
		if before or after != taken:
			wrong["%s, crucifix %s: before %s, after %s" % [way.cue, way.run.has_crucifix, before, after]] = true
	return report(wrong.is_empty(), "a gift names the crucifix only once it is gone (wrong: %s)" % [wrong.keys()])


func _nobody_speaks_of_a_life_before(ways: Array[Way]) -> bool:
	var wrong: Dictionary[String, bool] = {}
	for way: Way in ways:
		for line: String in way.said:
			if _never_said.search(line) != null:
				wrong["%s: %s" % [way.cue, line]] = true
	return report(wrong.is_empty(), "nobody speaks of the first script's life, nor calls the soul a man or a woman"
			+ " (wrong: %s)" % [wrong.keys()])


func _the_last_stairs_always_say_he_knows(ways: Array[Way]) -> bool:
	var count: int = 0
	var wrong: Array[Array] = []
	for way: Way in ways:
		if way.dialogue != GREED or way.cue != "stairs":
			continue
		count += 1
		if not way.says(HE_KNOWS):
			wrong.append(way.answers)
	return report(count > 0 and wrong.is_empty(),
			"%d ways up the last stairs, all through \"%s\" (wrong: %s)" % [count, HE_KNOWS, wrong])


func _any(lines: Array[String], pattern: RegEx) -> bool:
	return lines.any(func(line: String) -> bool: return pattern.search(line) != null)


func _ways(dialogue: DialogueResource, cue: String, run: Run) -> Array[Way]:
	var ways: Array[Way] = []
	var open: Array[Array] = [[]]
	while not open.is_empty():
		var picks: Array[int] = []
		picks.assign(open.pop_back())
		var way: Way = await _walk(dialogue, cue, run, picks)
		if way.choices.size() > picks.size():
			for answer: int in way.choices[-1].size():
				open.append(picks + [answer])
		else:
			ways.append(way)
	return ways


func _walk(dialogue: DialogueResource, cue: String, run: Run, picks: Array[int]) -> Way:
	var way: Way = Way.new(dialogue, cue, run)
	var states: Array = way.states()
	var line: DialogueLine = await dialogue.get_next_dialogue_line(cue, states)
	for step: int in MAX_LINES:
		if line == null:
			way.ended = true
			break
		if not line.text.is_empty():
			way.said.append(line.text)
		var next_id: String = line.next_id
		if not line.responses.is_empty():
			var allowed: Array = line.responses.filter(func(response: DialogueResponse) -> bool: return response.is_allowed)
			way.choices.append(allowed.map(func(response: DialogueResponse) -> String: return response.text))
			if way.answers.size() == picks.size():
				break
			var picked: DialogueResponse = allowed[picks[way.answers.size()]]
			way.answers.append(picked.text)
			way.said_at_the_last_choice = way.said.size()
			next_id = picked.next_id
		line = await dialogue.get_next_dialogue_line(next_id, states)
	return way


func _runs() -> Array[Run]:
	var clean: Run = Run.new()
	var gave_in: Run = Run.new()
	gave_in.has_crucifix = false
	gave_in.moral_stage = 2
	gave_in.arrogant = true
	gave_in.deaths = 7
	gave_in.toll_phase = 3
	gave_in.taken = [&"lust_shortcut", &"charm", &"gluttony_shortcut", &"stomach", &"greed_toll_1",
			&"greed_toll_2", &"greed_toll_3", &"greed_shortcut", &"claim"]
	var only_coins: Run = Run.new()
	only_coins.deaths = 3
	only_coins.minutes = 6
	only_coins.death_offers = 2
	only_coins.prayed = true
	only_coins.taken = [&"greed_toll_2", &"greed_change_2"]
	return [clean, gave_in, only_coins]


class Run extends RefCounted:
	var has_crucifix: bool = true
	var moral_stage: int = 0
	var arrogant: bool = false
	var prayed: bool = false
	var deaths: int = 0
	var minutes: int = 0
	var death_offers: int = 1
	var toll_phase: int = 1
	var taken: Array[StringName] = []


class Way extends RefCounted:
	var dialogue: DialogueResource
	var cue: String
	var run: Run
	var said: Array[String] = []
	var choices: Array[Array] = []
	var answers: Array[String] = []
	var said_at_the_last_choice: int = 0
	var ended: bool = false
	var game_state: StandInGameState = StandInGameState.new()
	var offers: StandInOffers = StandInOffers.new()
	var moral: StandInMoral = StandInMoral.new()

	func _init(with_dialogue: DialogueResource, at_cue: String, after: Run) -> void:
		dialogue = with_dialogue
		cue = at_cue
		run = after
		game_state.has_crucifix = run.has_crucifix
		game_state.prayed = run.prayed
		offers.game_state = game_state
		moral.offers = offers
		moral.run = run

	func says(text: String) -> bool:
		return said.any(func(line: String) -> bool: return text in line)

	func states() -> Array:
		var stats: StandInRunStats = StandInRunStats.new()
		stats.run = run
		return [{"GameState": game_state, "locals": {}, "RunStats": stats, "Moral": moral, "Offers": offers,
				"phase": run.toll_phase}, StandInToll.new()]


class StandInGameState extends RefCounted:
	var player_name: String = NAME
	var has_crucifix: bool = true
	var prayed: bool = false
	var events: Array[StringName] = []
	var ledger: StandInLedger = StandInLedger.new()

	func mark_event(event: StringName) -> void:
		events.append(event)

	func has_event(event: StringName) -> bool:
		return prayed and event == PRAYED


class StandInLedger extends RefCounted:
	func price_words(phase: int, _opening: bool = false) -> String:
		return "Price %d" % phase


class StandInToll extends RefCounted:
	func price_text() -> String:
		return "Price"

	func change_text() -> String:
		return "change"

	func offer_change() -> void:
		pass

	func keep_the_change() -> void:
		pass

	func give_the_change() -> void:
		pass


class StandInRunStats extends RefCounted:
	var run: Run

	func deaths_in_level() -> int:
		return run.deaths

	func deaths_in_phase(_phase: int = 0) -> int:
		return run.deaths

	func total_deaths() -> int:
		return run.deaths

	func offer_zone_minutes() -> int:
		return run.minutes

	func offer_zone_deaths() -> int:
		return run.deaths

	func death_offers_made(_track: StringName = &"") -> int:
		return run.death_offers

	func opening_words(count: int) -> String:
		return str(count)


class StandInOffers extends RefCounted:
	var game_state: StandInGameState
	var presented: int = 0
	var refused: int = 0
	var accepted: int = 0

	func present(_id: StringName) -> void:
		presented += 1

	func refuse(_id: StringName) -> void:
		refused += 1

	func accept(id: StringName) -> void:
		accepted += 1
		if id in [&"stomach", &"claim"]:
			game_state.has_crucifix = false


class StandInMoral extends RefCounted:
	var offers: StandInOffers
	var run: Run
	var tones: Array[StringName] = []
	var tones_after_offer: int = 0

	func record_tone(tone: StringName) -> void:
		tones.append(tone)
		if offers.presented > 0:
			tones_after_offer += 1

	func has_taken(id: StringName) -> bool:
		return id in run.taken

	func leans_arrogant() -> bool:
		return run.arrogant

	func stage() -> int:
		return run.moral_stage
