# Checks level 2's demons: Asmodeus back in phase 1 for his deaths, with only the charm, while he has not taken it, and
# Beelzebub, whose shortcut comes for his deaths from phase 2, leads to his table, and whose exit gives the stomach.
extends "res://tests/support/player_test.gd"

const SCENE_PATH: String = "res://scenes/levels/gluttony/level2.tscn"
## What the menu and the shortcut open: level 2 with its light.
const LIT_PATH: String = "res://scenes/levels/gluttony/level2_lit.tscn"
const RETURN_DIRECTOR: PackedScene = preload("res://scenes/characters/demon/asmodeus_return_director.tscn")
const SHORTCUT: OfferData = preload("res://scenes/autoload/offers/gluttony_shortcut.tres")
const MAIN_SCENE: PackedScene = preload("res://main.tscn")
const CHARM: StringName = &"charm"
const TABLE: StringName = &"beelzebub_table"
## Frames to wait for a talk or a line, and that he stands with no talk made.
const TALK_FRAMES: int = 180
const QUIET_FRAMES: int = 60
## Choices answered in one talk at most, and the answers: Asmodeus refuses with her first, Beelzebub with his second.
const MAX_CHOICES: int = 8
const ASMODEUS_REFUSES: int = 0
const BEELZEBUB_REFUSES: int = 1
## Deaths recorded at most to bring an offer.
const MAX_DEATHS: int = 60
## Her first offer needs 8 of pressure: in one zone, where each death weighs more, at least 5 deaths.
const LEAST_DEATHS_FOR_HER: int = 5
## Wide floor next to phase 1's start, where she has room; the start's nook has none.
const PHASE_1_FLOOR: Vector2 = Vector2(4248.0, 14208.0)


func _initialize() -> void:
	# The autoloads join the tree on the first frame.
	await process_frame
	var results: Array[bool] = []
	results.append(_the_counts_are_apart())
	results.append(_the_shortcut_leads_to_his_table())
	results.append(await _she_comes_back_in_phase_1_for_the_charm())
	results.append(await _with_the_charm_she_never_comes())
	results.append(await _his_exit_gives_the_stomach_and_ends_the_level())
	finish(results)


## Her count only in phase 1 and his only from phase 2, each with its own deaths.
func _the_counts_are_apart() -> bool:
	_progress().reset()
	_stats().reset()
	var director: AsmodeusDirector = RETURN_DIRECTOR.instantiate() as AsmodeusDirector
	_stats().use_death_offers(CHARM, director.death_offer_stats)
	director.free()
	_stats().enter(&"test_level2_demons", 1)
	var phases: Array[bool] = [_stats().offers_in_phase(1, CHARM), _stats().offers_in_phase(2, CHARM),
			_stats().offers_in_phase(1), _stats().offers_in_phase(2)]
	var deaths: int = 0
	while not _stats().has_death_offer(CHARM) and deaths < MAX_DEATHS:
		_stats().record_death(&"zone_a")
		deaths += 1
	var hers_only: bool = _stats().has_death_offer(CHARM) and not _stats().has_death_offer()
	_stats().take_death_offer(&"zone_a", CHARM)
	_stats().enter(&"test_level2_demons", 2)
	for death: int in MAX_DEATHS:
		_stats().record_death(&"zone_b")
	var his_only: bool = _stats().has_death_offer() and not _stats().has_death_offer(CHARM)
	_stats().reset()
	return report(phases == [true, false, false, true] and deaths >= LEAST_DEATHS_FOR_HER and hers_only and his_only,
			"Counts: hers in phases 1 and 2, his in phases 1 and 2 %s; hers waits after %d deaths in phase 1, his not %s; "
			% [phases, deaths, hers_only] + "in phase 2 only his waits %s" % his_only)


func _the_shortcut_leads_to_his_table() -> bool:
	var effect: GoToSceneEffect = SHORTCUT.effect as GoToSceneEffect
	var level: Node = (load(SCENE_PATH) as PackedScene).instantiate()
	var table: bool = ArrivalPoint.find_in(level, TABLE) != null
	level.free()
	var main: Node = MAIN_SCENE.instantiate()
	var done_event: StringName = &""
	for entry: LevelEntry in main.get("levels"):
		if entry != null and entry.scene != null and entry.scene.resource_path == LIT_PATH:
			done_event = entry.done_event
	main.free()
	var leads: bool = effect != null and effect.scene_path == LIT_PATH and effect.arrival == TABLE
	return report(leads and table and done_event == &"gluttony_done",
			"Shortcut: to level 2 lit at %s %s, the table in the level %s; the menu's level 2 done with %s"
			% [TABLE, leads, table, done_event])


## Deaths in a phase 1 zone bring Asmodeus, who offers only the charm; refused, she leaves.
func _she_comes_back_in_phase_1_for_the_charm() -> bool:
	var level: Level = await _new_level()
	var asmodeus: Asmodeus = level.get_node(^"Asmodeus") as Asmodeus
	var zone: StringName = level.zone_at(PHASE_1_FLOOR)
	var deaths: int = 0
	while not _stats().has_death_offer(CHARM) and deaths < MAX_DEATHS:
		_stats().record_death(zone)
		deaths += 1
	var no_shortcut: bool = not _stats().has_death_offer()
	await _put(level, PHASE_1_FLOOR)
	var offered: Array[StringName] = []
	var on_presented: Callable = func(offer: OfferData) -> void: offered.append(offer.id)
	_offers().presented.connect(on_presented)
	var talked: bool = await _talk(asmodeus, "asmodeus_return")
	var refused: bool = talked and await _answer(asmodeus, ASMODEUS_REFUSES)
	_offers().presented.disconnect(on_presented)
	var taken: bool = not _stats().has_death_offer(CHARM)
	var beelzebub_quiet: bool = not (level.get_node(^"Beelzebub") as Asmodeus).is_talking()
	await _remove(level)
	return report(deaths >= LEAST_DEATHS_FOR_HER and no_shortcut and talked and refused and offered == [CHARM] and taken
			and beelzebub_quiet,
			"Phase 1: her offer waits after %d deaths, no shortcut %s; she talks %s, offers %s, refused %s, "
			% [deaths, no_shortcut, talked, offered, refused] + "the offer taken %s; Beelzebub quiet %s"
			% [taken, beelzebub_quiet])


func _with_the_charm_she_never_comes() -> bool:
	_progress().reset()
	_progress().grant_upgrade(CHARM)
	var level: Level = await _new_level(false)
	var asmodeus: Asmodeus = level.get_node(^"Asmodeus") as Asmodeus
	var director: AsmodeusDirector = level.get_node(^"AsmodeusReturnDirector") as AsmodeusDirector
	for death: int in MAX_DEATHS:
		_stats().record_death(level.zone_at(PHASE_1_FLOOR))
	await _put(level, PHASE_1_FLOOR)
	var talked: bool = await wait_until(asmodeus.is_talking, QUIET_FRAMES)
	var stopped: bool = not director.is_physics_processing()
	await _remove(level)
	return report(not talked and stopped,
			"With the charm: she talks %s, her director stopped %s" % [talked, stopped])


## At the last exit Beelzebub says the gift, then the stairs, from his home, and the level is done.
func _his_exit_gives_the_stomach_and_ends_the_level() -> bool:
	var level: Level = await _new_level()
	var beelzebub: Asmodeus = level.get_node(^"Beelzebub") as Asmodeus
	var home: Node2D = level.get_node(^"BeelzebubHome") as Node2D
	var exit: PhaseExit = level.get_node(^"PhaseExit") as PhaseExit
	await _put(level, exit.global_position)
	var gift: bool = await _talk(beelzebub, "beelzebub_gift")
	var at_home: bool = beelzebub.global_position.distance_to(home.global_position) < 1.0
	var refused: bool = gift and await _answer(beelzebub, BEELZEBUB_REFUSES)
	var stairs: bool = refused and await _talk(beelzebub, "stairs")
	var said: bool = stairs and await _answer(beelzebub, -1)
	var done: bool = await wait_until(func() -> bool: return _progress().has_event(&"gluttony_done"), TALK_FRAMES)
	if is_instance_valid(level):
		await _remove(level)
	return report(gift and at_home and refused and stairs and said and done,
			"Exit: the gift %s from his home %s, refused %s; the stairs %s, said %s; the level done %s"
			% [gift, at_home, refused, stairs, said, done])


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
