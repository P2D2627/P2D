class_name AsmodeusDirector
extends Node

## When Asmodeus talks in a level, and from which cue; what she says is all in the .dialogue file.

## Before a cue, the GameState event that says its offer was answered.
const ANSWERED_PREFIX: String = "answered_"

## The Asmodeus who talks.
@export var asmodeus: Asmodeus
@export var level: Level
## The cue for the start of each phase, by the phase's number.
@export var phase_cues: Dictionary[int, String] = {2: "asmodeus_offer", 3: "asmodeus_second_offer"}
## The cue for an offer his deaths brought; empty for a demon with none, who never offers for them.
@export var death_cue: String = "asmodeus_deaths"
## The level's last exit, which leads on only after the Ending Cues.
@export var exit: PhaseExit
## The cues at the exit, in this order.
@export var ending_cues: Array[String] = ["asmodeus_gift", "stairs"]
## The offer that, accepted, ends the offers for his deaths.
@export var shortcut: StringName = &"lust_shortcut"
## The count of his deaths her Death Cue follows: each demon with offers of its own keeps one.
@export var offer_track: StringName = GameRunStats.SHORTCUT_TRACK
## The values of that count, its phases included; null keeps the default ones.
@export var death_offer_stats: DeathOfferStats
## The upgrade that, once he has it, sends her away for good; empty for none.
@export var gone_with_upgrade: StringName = &""
## The GameState event that says the level is done, marked after the last of Ending Cues.
@export var done_event: StringName = &"lust_done"
## The ArrivalPoint a Continue brings him to once the level is done.
@export var done_arrival: StringName = &"asmodeus_tent"
## Where she stands between talks, in sight, and says the Ending Cues from: her room.
@export var home: Node2D

## True once the ending started, so walking in again does nothing.
var _ending: bool = false
## A phase's cue he reached and has not answered, said once he stands on the floor; empty for none.
var _due_cue: String = ""
var _run_stats: GameRunStats
var _progress: GameProgress


func _ready() -> void:
	assert(asmodeus != null, "AsmodeusDirector: assign Asmodeus.")
	assert(level != null, "AsmodeusDirector: assign the Level.")
	_run_stats = get_node(^"/root/RunStats") as GameRunStats
	_progress = get_node(^"/root/GameState") as GameProgress
	if _is_gone():
		set_physics_process(false)
		return
	if not gone_with_upgrade.is_empty():
		_progress.upgrade_granted.connect(_on_upgrade_granted)
	if not death_cue.is_empty():
		_run_stats.use_death_offers(offer_track, death_offer_stats)
	if home != null:
		asmodeus.talk_ended.connect(_go_home.unbind(1))
		_go_home()
	if _progress.has_event(done_event):
		_stay_done()
		return
	var offers: GameOffers = get_node_or_null(^"/root/Offers") as GameOffers
	if offers != null:
		offers.accepted.connect(_on_offer_answered.bind(true))
		offers.refused.connect(_on_offer_answered.bind(false))
	var due_phase: int = 0
	for node: Node in get_tree().get_nodes_in_group(SavePoint.GROUP):
		var save_point: SavePoint = node as SavePoint
		if save_point == null or not level.is_ancestor_of(save_point):
			continue
		var phase: int = save_point.starts_phase
		if not phase_cues.has(phase) or is_answered(phase_cues[phase]):
			continue
		if not save_point.is_reached():
			# Said once he stands on the floor, not in the air he may reach it in.
			save_point.reached.connect(_queue_cue.bind(phase_cues[phase]))
		elif phase > due_phase:
			# Reached in the save, and left before the answer: it comes again.
			due_phase = phase
	if due_phase > 0:
		_due_cue = phase_cues[due_phase]
	if exit != null:
		if exit.walk_in_leads_on:
			push_warning("AsmodeusDirector: %s has Walk In Leads On, so it may lead on before the "
					% exit.name + "ending's lines.")
		exit.body_entered.connect(_on_exit_entered)


## Only while a phase's cue is due or an offer for his deaths waits.
func _physics_process(_delta: float) -> void:
	if _due_cue.is_empty() and (death_cue.is_empty() or not _run_stats.has_death_offer(offer_track)):
		return
	if asmodeus.is_talking() or _ending:
		return
	var player: Player = level.player
	if player.is_dead() or not player.is_on_floor():
		return
	var zone: StringName = &""
	if _due_cue.is_empty():
		zone = level.man_zone()
		if not _run_stats.offers_in_phase(_run_stats.get_phase(), offer_track) \
				or not _run_stats.has_death_offer_at(zone, offer_track):
			return
	if not asmodeus.can_appear_next_to(player.global_position):
		return
	if not _due_cue.is_empty():
		var cue: String = _due_cue
		_due_cue = ""
		_say(cue)
	else:
		_run_stats.begin_death_offer(zone)
		_say(death_cue)


## Whether the offer of cue was answered, in GameState.
func is_answered(cue: String) -> bool:
	return _progress.has_event(StringName(ANSWERED_PREFIX + cue))


## She talks from cue: from Home with at_home and a Home set, otherwise next to the man.
func _say(cue: String, at_home: bool = false) -> void:
	if at_home and home != null:
		asmodeus.global_position = home.global_position
	else:
		asmodeus.appear_at(level.player.global_position)
	asmodeus.talk(cue)


## Cue is said on the first physics frame he stands on the floor.
func _queue_cue(cue: String) -> void:
	_due_cue = cue


## Back at Home, in sight, between talks.
func _go_home() -> void:
	asmodeus.global_position = home.global_position
	asmodeus.show()


func _on_exit_entered(_body: Node2D) -> void:
	if _ending:
		return
	_ending = true
	for cue: String in ending_cues:
		if is_answered(cue):
			continue
		if asmodeus.is_talking():
			await asmodeus.talk_ended
		if not is_inside_tree():
			return
		_say(cue, true)
		await asmodeus.talk_ended
		if not is_inside_tree():
			return
	_progress.mark_event(done_event)
	_progress.arrival_point = done_arrival
	exit.lead_on()


## The level is done, for now with no next one: he plays on in it, at Done Arrival.
func _stay_done() -> void:
	_ending = true
	set_physics_process(false)
	for node: Node in asmodeus.stills:
		if is_instance_valid(node):
			node.process_mode = Node.PROCESS_MODE_DISABLED


## He answered an offer in her talk: the talk was had.
func _on_offer_answered(offer: OfferData, accepted: bool) -> void:
	if accepted and offer.id == shortcut:
		_run_stats.close_death_offers(offer_track)
	var cue: String = asmodeus.get_talking_cue()
	if cue.is_empty():
		return
	if cue == death_cue:
		_run_stats.take_death_offer(&"", offer_track)
	else:
		_progress.mark_event(StringName(ANSWERED_PREFIX + cue))


## He has the upgrade that sends her away: she never comes again.
func _is_gone() -> bool:
	return not gone_with_upgrade.is_empty() and _progress.has_upgrade(gone_with_upgrade)


## Given now, in her talk: she ends it and goes.
func _on_upgrade_granted(id: StringName) -> void:
	if id == gone_with_upgrade:
		_due_cue = ""
		set_physics_process(false)
