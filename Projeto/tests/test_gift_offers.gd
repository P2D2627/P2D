# Checks each gift at its offerer's last exit: Asmodeus gives the charm, Beelzebub the demon's stomach, never the other.
extends "res://tests/support/player_test.gd"

## A plain level with a player, a camera and a last exit: level 2's placeholder, used as it is.
const LEVEL_SCENE: PackedScene = preload("res://scenes/levels/gluttony/level2.tscn")
const ASMODEUS_SCENE: PackedScene = preload("res://scenes/characters/demon/asmodeus.tscn")
const DIRECTOR_SCRIPT: GDScript = preload("res://scenes/characters/demon/asmodeus_director.gd")
const BEELZEBUB_SCENE: PackedScene = preload("res://scenes/characters/demon/beelzebub/beelzebub.tscn")
const BEELZEBUB_DIRECTOR: PackedScene = preload("res://scenes/characters/demon/beelzebub/beelzebub_director.tscn")
## The answer that takes the gift: the second, after the one that refuses it.
const ASMODEUS_ACCEPT: int = 1
const BEELZEBUB_ACCEPT: int = 1
## Frames the talks may take, lines skipped, before the case gives up.
const TALK_FRAMES: int = 900
const SETTLE_FRAMES: int = 5

var _progress: GameProgress


func _initialize() -> void:
	await process_frame
	_progress = root.get_node(^"GameState") as GameProgress
	var results: Array[bool] = []
	results.append(await _the_gift_at_the_exit("Asmodeus", ASMODEUS_SCENE.instantiate() as Asmodeus,
			DIRECTOR_SCRIPT.new() as AsmodeusDirector, ASMODEUS_ACCEPT, Charm.UPGRADE, Stomach.UPGRADE))
	results.append(await _the_gift_at_the_exit("Beelzebub", BEELZEBUB_SCENE.instantiate() as Asmodeus,
			BEELZEBUB_DIRECTOR.instantiate() as AsmodeusDirector, BEELZEBUB_ACCEPT, Stomach.UPGRADE,
			Charm.UPGRADE))
	results.append(_beelzebub_s_cues_are_in_his_lines())
	_progress.reset()
	finish(results)


## At the last exit the offerer says the gift and the stairs; accepted, the gift is given and not the other.
func _the_gift_at_the_exit(who: String, offerer: Asmodeus, director: AsmodeusDirector, accept: int,
		given: StringName, other: StringName) -> bool:
	_progress.reset()
	var level: Level = LEVEL_SCENE.instantiate() as Level
	var exit: PhaseExit = level.get_node(^"PhaseExit") as PhaseExit
	exit.walk_in_leads_on = false
	offerer.player = level.get_node(^"Player") as Player
	level.add_child(offerer)
	director.asmodeus = offerer
	director.level = level
	director.exit = exit
	level.add_child(director)
	root.add_child(level)
	await wait_frames(SETTLE_FRAMES)
	var presented: Array[StringName] = []
	var offers: GameOffers = root.get_node(^"Offers") as GameOffers
	var on_presented: Callable = func(offer: OfferData) -> void: presented.append(offer.id)
	offers.presented.connect(on_presented)
	level.player.global_position = exit.global_position
	var done: bool = await _talk_through(offerer, accept, func() -> bool:
		return _progress.has_event(director.done_event))
	offers.presented.disconnect(on_presented)
	var passed: bool = done and presented == [given] and _progress.has_upgrade(given) \
			and not _progress.has_upgrade(other)
	var report_text: String = "%s at the exit: offered %s, accepted; has %s %s, has %s %s, the level done %s" \
			% [who, presented, given, _progress.has_upgrade(given), other, _progress.has_upgrade(other), done]
	level.queue_free()
	await wait_frames(SETTLE_FRAMES)
	return report(passed, report_text)


## Beelzebub's director: his shortcut also for his deaths, on the level's own count, and every cue it says is a cue
## of gluttony.dialogue, his lines.
func _beelzebub_s_cues_are_in_his_lines() -> bool:
	var offerer: Asmodeus = BEELZEBUB_SCENE.instantiate() as Asmodeus
	var director: AsmodeusDirector = BEELZEBUB_DIRECTOR.instantiate() as AsmodeusDirector
	var known: PackedStringArray = offerer.dialogue_resource.get_cues()
	var cues: Array[String] = []
	cues.append_array(director.phase_cues.values())
	cues.append(director.death_cue)
	cues.append_array(director.ending_cues)
	var missing: Array[String] = cues.filter(func(cue: String) -> bool: return not known.has(cue))
	var deaths: bool = (director.death_cue == "beelzebub_deaths"
			and director.offer_track == GameRunStats.SHORTCUT_TRACK)
	var gift: bool = director.ending_cues.has("beelzebub_gift") and director.shortcut == &"gluttony_shortcut"
	offerer.free()
	director.free()
	return report(missing.is_empty() and deaths and gift,
			"Beelzebub's cues %s, missing from his lines %s; his shortcut for his deaths on the level's count %s; "
			% [cues, missing, deaths] + "the gift at the end %s" % gift)


## Skips every line, answers Accept at the offer and the first answer elsewhere, until done says true.
func _talk_through(offerer: Asmodeus, accept: int, done: Callable) -> bool:
	var offers: GameOffers = root.get_node(^"Offers") as GameOffers
	var at_offer: Array[bool] = [false]
	var on_presented: Callable = func(_offer: OfferData) -> void: at_offer[0] = true
	offers.presented.connect(on_presented)
	for frame: int in TALK_FRAMES:
		if done.call():
			break
		var balloon: DialogueBalloon = _balloon_of(offerer)
		if balloon == null or balloon.dialogue_line == null:
			await process_frame
			continue
		if not balloon.is_at_a_choice():
			balloon.skip_to_the_next_choice()
			await process_frame
			continue
		var line: DialogueLine = balloon.dialogue_line
		balloon.next(line.responses[accept if at_offer[0] else 0].next_id)
		at_offer[0] = false
		await wait_until(func() -> bool:
			return not is_instance_valid(balloon) or balloon.dialogue_line != line, TALK_FRAMES)
	offers.presented.disconnect(on_presented)
	return done.call()


func _balloon_of(offerer: Asmodeus) -> DialogueBalloon:
	for child: Node in offerer.get_children():
		if child is DialogueBalloon and not child.is_queued_for_deletion():
			return child as DialogueBalloon
	return null
