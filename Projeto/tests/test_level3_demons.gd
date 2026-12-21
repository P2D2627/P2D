# Checks level 3's demons: Mammon at the first toll once, the tolls' prices in his lines, his words at a paid toll and the
# gift at the exit; Beelzebub back in phase 1 for his deaths, with only the stomach, while he has not taken it; Mammon
# for his deaths from phase 2, with the shortcut to the stairs.
extends "res://tests/support/player_test.gd"

const SCENE_PATH: String = "res://scenes/levels/greed/level3.tscn"
## What the menu opens: level 3 with its light.
const LIT_PATH: String = "res://scenes/levels/greed/level3_lit.tscn"
const RETURN_DIRECTOR: PackedScene = preload("res://scenes/characters/demon/beelzebub/beelzebub_return_director.tscn")
const MAIN_SCENE: PackedScene = preload("res://main.tscn")
const STOMACH: StringName = &"stomach"
const SHORTCUT_PATH: String = "res://scenes/autoload/offers/greed_shortcut.tres"
const MAMMON_DIRECTOR: PackedScene = preload("res://scenes/characters/demon/mammon/mammon_director.tscn")
## Where the shortcut leaves him: past the last toll, short of the exit.
const STAIRS: StringName = &"mammon_stairs"
## Frames to wait for a talk or a line, and that he stands with no talk made.
const TALK_FRAMES: int = 180
const QUIET_FRAMES: int = 60
## Choices answered in one talk at most; Beelzebub and Mammon's gift refuse with the first.
const MAX_CHOICES: int = 8
const BEELZEBUB_REFUSES: int = 0
const MAMMON_REFUSES: int = 0
## Deaths recorded at most to bring an offer.
const MAX_DEATHS: int = 60
## Wide floor right of the start, where a demon has room.
const PHASE_1_FLOOR: Vector2 = Vector2(4344.0, 8784.0)


func _initialize() -> void:
	# The autoloads join the tree on the first frame.
	await process_frame
	var results: Array[bool] = []
	results.append(_his_count_is_only_in_phase_1())
	results.append(_the_menu_ends_the_level_with_greed_done())
	results.append(await _the_lines_say_the_level_s_prices())
	results.append(await _mammon_greets_him_once_at_the_first_toll())
	results.append(await _a_paid_toll_has_him_say_how_it_was_paid())
	results.append(await _beelzebub_comes_back_in_phase_1_for_the_stomach())
	results.append(await _with_the_stomach_he_never_comes())
	results.append(await _the_exit_gives_the_claim_and_ends_the_level())
	results.append(_the_shortcut_leads_to_the_stairs())
	results.append(await _mammon_comes_for_his_deaths_from_phase_2())
	finish(results)


func _his_count_is_only_in_phase_1() -> bool:
	_progress().reset()
	_stats().reset()
	var director: AsmodeusDirector = RETURN_DIRECTOR.instantiate() as AsmodeusDirector
	_stats().use_death_offers(STOMACH, director.death_offer_stats)
	var gone_with: StringName = director.gone_with_upgrade
	director.free()
	var phases: Array[bool] = [_stats().offers_in_phase(1, STOMACH), _stats().offers_in_phase(2, STOMACH)]
	_stats().reset()
	return report(phases == [true, false] and gone_with == STOMACH,
			"Beelzebub's count: in phases 1 and 2 %s, gone with %s" % [phases, gone_with])


func _the_menu_ends_the_level_with_greed_done() -> bool:
	var main: Node = MAIN_SCENE.instantiate()
	var done_event: StringName = &"(no entry)"
	for entry: LevelEntry in main.get("levels"):
		if entry != null and entry.scene != null and entry.scene.resource_path == LIT_PATH:
			done_event = entry.done_event
	main.free()
	return report(done_event == &"greed_done", "The menu's level 3 is the lit one, done with %s" % done_event)


## The ledger has the level's prices, and says them in words, as the lines read them.
func _the_lines_say_the_level_s_prices() -> bool:
	var level: GreedLevel = await _new_level() as GreedLevel
	var ledger: CoinLedger = _progress().ledger
	var prices: Array[int] = [level.toll_1_price, level.toll_2_price, level.toll_3_price]
	var words: Array[String] = []
	var expected: Array[String] = []
	for phase: int in prices.size():
		words.append(ledger.price_words(phase + 1))
		expected.append(NumberWords.spell(prices[phase] / 1000) + " thousand")
	var opening: String = ledger.price_words(1, true)
	await _remove(level)
	var opening_expected: String = expected[0].left(1).to_upper() + expected[0].substr(1)
	return report(ledger.toll_prices == prices and words == expected and opening == opening_expected,
			"Prices %s in the ledger %s; in words %s (%s expected), opening '%s'"
			% [prices, ledger.toll_prices, words, expected, opening])


## Mammon is not there as the level starts: he says gate_1 at the first toll, once; the talk had, a new start has none.
func _mammon_greets_him_once_at_the_first_toll() -> bool:
	var level: Level = await _new_level()
	var mammon: Asmodeus = level.get_node(^"Mammon") as Asmodeus
	await wait_until_on_floor(level.player)
	var early: bool = await wait_until(mammon.is_talking, QUIET_FRAMES)
	(level.get_node(^"Tolls/Toll1") as TollGate).approached.emit()
	var talked: bool = await _talk(mammon, "gate_1")
	var answered: bool = talked and await _answer(mammon, 0)
	var marked: bool = _progress().has_event(&"answered_gate_1")
	await _remove(level)
	level = await _new_level(false)
	mammon = level.get_node(^"Mammon") as Asmodeus
	await wait_until_on_floor(level.player)
	(level.get_node(^"Tolls/Toll1") as TollGate).approached.emit()
	var again: bool = await wait_until(mammon.is_talking, QUIET_FRAMES)
	await _remove(level)
	return report(not early and talked and answered and marked and not again,
			"Start: Mammon there before the toll %s; gate_1 said %s, answered %s, had %s; said again %s"
			% [early, talked, answered, marked, again])


## Toll 1 paid with coins off the floor: he says he climbed, then Mammon that it is paid.
func _a_paid_toll_has_him_say_how_it_was_paid() -> bool:
	_progress().reset()
	_progress().mark_event(&"answered_gate_1")
	var level: Level = await _new_level(false)
	var mammon: Asmodeus = level.get_node(^"Mammon") as Asmodeus
	await _put(level, PHASE_1_FLOOR)
	(level.get_node(^"Tolls/Toll1") as TollGate).paid.emit()
	var climbed: bool = await _talk(mammon, "toll_1_climbed")
	var said: bool = climbed and await _answer(mammon, -1)
	# The same visit: 'paid' begins as 'climbed' ends, he does not leave between them.
	var at_once: bool = said and mammon.get_talking_cue() == "toll_1_paid"
	var paid: bool = said and await _talk(mammon, "toll_1_paid")
	await _remove(level)
	return report(climbed and said and at_once and paid,
			"Toll 1 paid: 'climbed' %s and said %s, then 'paid' at once %s, shown %s"
			% [climbed, said, at_once, paid])


## Deaths in a phase 1 zone bring Beelzebub, who offers only the stomach; refused, he leaves.
func _beelzebub_comes_back_in_phase_1_for_the_stomach() -> bool:
	_progress().reset()
	_progress().mark_event(&"answered_gate_1")
	var level: Level = await _new_level(false)
	var beelzebub: Asmodeus = level.get_node(^"Beelzebub") as Asmodeus
	var zone: StringName = level.zone_at(PHASE_1_FLOOR)
	var deaths: int = 0
	while not _stats().has_death_offer(STOMACH) and deaths < MAX_DEATHS:
		_stats().record_death(zone)
		deaths += 1
	await _put(level, PHASE_1_FLOOR)
	var offered: Array[StringName] = []
	var on_presented: Callable = func(offer: OfferData) -> void: offered.append(offer.id)
	_offers().presented.connect(on_presented)
	var talked: bool = await _talk(beelzebub, "beelzebub_return")
	var refused: bool = talked and await _answer(beelzebub, BEELZEBUB_REFUSES)
	_offers().presented.disconnect(on_presented)
	var taken: bool = not _stats().has_death_offer(STOMACH)
	await _remove(level)
	return report(deaths < MAX_DEATHS and talked and refused and offered == [STOMACH] and taken,
			"Phase 1: his offer waits after %d deaths; he talks %s, offers %s, refused %s, the offer taken %s"
			% [deaths, talked, offered, refused, taken])


func _with_the_stomach_he_never_comes() -> bool:
	_progress().reset()
	_progress().mark_event(&"answered_gate_1")
	_progress().grant_upgrade(STOMACH)
	var level: Level = await _new_level(false)
	var beelzebub: Asmodeus = level.get_node(^"Beelzebub") as Asmodeus
	var director: AsmodeusDirector = level.get_node(^"BeelzebubReturnDirector") as AsmodeusDirector
	for death: int in MAX_DEATHS:
		_stats().record_death(level.zone_at(PHASE_1_FLOOR))
	await _put(level, PHASE_1_FLOOR)
	var talked: bool = await wait_until(beelzebub.is_talking, QUIET_FRAMES)
	var stopped: bool = not director.is_physics_processing()
	await _remove(level)
	return report(not talked and stopped,
			"With the stomach: he talks %s, his director stopped %s" % [talked, stopped])


## At the last exit Mammon says the gift, then the stairs, from his home, he climbs away and the level is done.
func _the_exit_gives_the_claim_and_ends_the_level() -> bool:
	_progress().reset()
	_progress().mark_event(&"answered_gate_1")
	var level: Level = await _new_level(false)
	var mammon: Asmodeus = level.get_node(^"Mammon") as Asmodeus
	var home: Node2D = level.get_node(^"MammonHome") as Node2D
	var exit: PhaseExit = level.get_node(^"PhaseExit") as PhaseExit
	await _put(level, exit.global_position)
	var gift: bool = await _talk(mammon, "mammon_gift")
	var at_home: bool = mammon.global_position.distance_to(home.global_position) < 1.0
	var refused: bool = gift and await _answer(mammon, MAMMON_REFUSES)
	var stairs: bool = refused and await _talk(mammon, "stairs")
	var said: bool = stairs and await _answer(mammon, -1)
	var away: bool = said and await _talk(mammon, "climbing_away")
	var gone: bool = away and await _answer(mammon, -1)
	var done: bool = await wait_until(func() -> bool: return _progress().has_event(&"greed_done"), TALK_FRAMES)
	if is_instance_valid(level):
		await _remove(level)
	return report(gift and at_home and refused and stairs and said and away and gone and done,
			"Exit: the gift %s from his home %s, refused %s; the stairs %s, said %s; climbing away %s, said %s; "
			% [gift, at_home, refused, stairs, said, away, gone] + "the level done %s" % done)


## The shortcut takes him to the lit level 3, at a point past the last toll and short of the exit; it is Mammon's.
func _the_shortcut_leads_to_the_stairs() -> bool:
	var shortcut: OfferData = load(SHORTCUT_PATH) as OfferData if ResourceLoader.exists(SHORTCUT_PATH) else null
	var effect: GoToSceneEffect = shortcut.effect as GoToSceneEffect if shortcut != null else null
	var level: Node = (load(SCENE_PATH) as PackedScene).instantiate()
	var stairs: ArrivalPoint = ArrivalPoint.find_in(level, STAIRS)
	var toll: float = (level.get_node(^"Tolls/Toll3") as Node2D).position.x
	var exit: float = (level.get_node(^"PhaseExit") as Node2D).position.x
	var between: bool = stairs != null and stairs.position.x > toll and stairs.position.x < exit - 96.0
	level.free()
	var leads: bool = effect != null and effect.scene_path == LIT_PATH and effect.arrival == STAIRS
	var mammon: AsmodeusDirector = MAMMON_DIRECTOR.instantiate() as AsmodeusDirector
	var his: bool = shortcut != null and mammon.shortcut == shortcut.id and mammon.death_cue == "mammon_deaths"
	mammon.free()
	return report(leads and between and his,
			"Shortcut: to level 3 lit at %s %s, past the last toll and short of the exit %s; Mammon's %s"
			% [STAIRS, leads, between, his])


## Deaths in phase 2 bring Mammon with the shortcut; refused, the offer is taken. Phase 1 has none of his.
func _mammon_comes_for_his_deaths_from_phase_2() -> bool:
	_progress().reset()
	_progress().mark_event(&"answered_gate_1")
	_progress().mark_event(&"answered_gate_2")
	var level: Level = await _new_level(false)
	var mammon: Asmodeus = level.get_node(^"Mammon") as Asmodeus
	var not_in_1: bool = not _stats().offers_in_phase(1)
	await _put(level, (level.get_node(^"SavePoints/Checkpoint1") as Node2D).global_position)
	var in_2: bool = _stats().get_phase() == 2 and _stats().offers_in_phase(2)
	var zone: StringName = level.man_zone()
	var deaths: int = 0
	while not _stats().has_death_offer() and deaths < MAX_DEATHS:
		_stats().record_death(zone)
		deaths += 1
	var offered: Array[StringName] = []
	var on_presented: Callable = func(offer: OfferData) -> void: offered.append(offer.id)
	_offers().presented.connect(on_presented)
	var talked: bool = await _talk(mammon, "mammon_deaths")
	var refused: bool = talked and await _answer(mammon, MAMMON_REFUSES)
	_offers().presented.disconnect(on_presented)
	var taken: bool = not _stats().has_death_offer()
	await _remove(level)
	return report(not_in_1 and in_2 and deaths < MAX_DEATHS and talked and refused and offered == [&"greed_shortcut"]
			and taken,
			"Mammon's count: none in phase 1 %s, in phase 2 %s; his offer waits after %d deaths in %s; "
			% [not_in_1, in_2, deaths, zone] + "he talks %s, offers %s, refused %s, the offer taken %s"
			% [talked, offered, refused, taken])


## Whether demon starts talking from cue.
func _talk(demon: Asmodeus, cue: String) -> bool:
	return await wait_until(func() -> bool:
		if not is_instance_valid(demon) or demon.get_talking_cue() != cue:
			return false
		for child: Node in demon.get_children():
			if child is DialogueBalloon and (child as DialogueBalloon).dialogue_line != null:
				return true
		return false, TALK_FRAMES)


## Skips the lines and answers each choice with index (the first for any other) until the talk ends; with index -1 a
## talk with no choice.
func _answer(demon: Asmodeus, index: int) -> bool:
	var ended: Array[bool] = [false]
	demon.talk_ended.connect(func(_cue: String) -> void: ended[0] = true, CONNECT_ONE_SHOT)
	var answered: bool = false
	for i: int in MAX_CHOICES:
		var balloon: DialogueBalloon = _balloon_of(demon)
		if ended[0] or balloon == null:
			break
		balloon.skip_to_the_next_choice()
		await wait_until(func() -> bool:
			var open: DialogueBalloon = _balloon_of(demon)
			return ended[0] or open == null or open.is_at_a_choice(), TALK_FRAMES)
		balloon = _balloon_of(demon)
		if ended[0] or balloon == null or not balloon.is_at_a_choice():
			break
		var line: DialogueLine = balloon.dialogue_line
		balloon.next(line.responses[index if index >= 0 and not answered else 0].next_id)
		answered = true
		await wait_until(func() -> bool:
			var open: DialogueBalloon = _balloon_of(demon)
			return ended[0] or open == null or open.dialogue_line != line, TALK_FRAMES)
	if index >= 0 and not answered:
		return false
	return await wait_until(func() -> bool: return ended[0], TALK_FRAMES)


func _balloon_of(demon: Asmodeus) -> DialogueBalloon:
	if not is_instance_valid(demon):
		return null
	for child: Node in demon.get_children():
		if child is DialogueBalloon and not child.is_queued_for_deletion():
			return child as DialogueBalloon
	return null


## A new copy of the level as the current scene, as F6 plays it; in a new game unless fresh is false.
func _new_level(fresh: bool = true) -> Level:
	if fresh:
		_progress().reset()
	_stats().reset()
	var level: Level = (load(SCENE_PATH) as PackedScene).instantiate() as Level
	root.add_child(level)
	current_scene = level
	await physics_frame
	return level


func _remove(level: Level) -> void:
	level.queue_free()
	await physics_frame
	await physics_frame


func _put(level: Level, point: Vector2) -> void:
	level.player.global_position = point
	level.player.reset_physics_interpolation()
	await wait_until_on_floor(level.player)


func _progress() -> GameProgress:
	return root.get_node(^"/root/GameState") as GameProgress


func _stats() -> GameRunStats:
	return root.get_node(^"/root/RunStats") as GameRunStats


func _offers() -> GameOffers:
	return root.get_node(^"/root/Offers") as GameOffers
