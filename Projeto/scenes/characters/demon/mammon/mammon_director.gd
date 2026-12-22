class_name MammonDirector
extends AsmodeusDirector

## Mammon's talks in level 3: a cue at each phase's start, phase 1's when he reaches the first toll, and at each paid
## toll how he paid it, all in one visit. His phase cues offer nothing, so each is had once it ends.

## Before a toll's phase: what he says once it is paid, by how he got its coins.
const STOLEN_CUE: String = "toll_%d_stolen"
const CLIMBED_CUE: String = "toll_%d_climbed"
const PAID_CUE: String = "toll_%d_paid"
## The sin of phase N's coins taken from the imps.
const TAKEN_OFFER: String = "greed_toll_%d"

## The phase tolls: each, once paid, has him say how it was paid.
@export var tolls: Array[TollGate] = []

## Cues left of a paid toll's lines; the phase cues wait for them.
var _toll_cues: Array[String] = []


func _ready() -> void:
	super._ready()
	if _ending or _is_gone():
		return
	asmodeus.talk_ended.connect(_on_talk_ended)
	for toll: TollGate in tolls:
		toll.paid.connect(_on_toll_paid.bind(toll.phase))
	var first: int = level.first_phase
	if phase_cues.has(first) and not is_answered(phase_cues[first]) and _reached_phase() == first \
			and not tolls.is_empty():
		# Not as the level starts: he waits at the first toll.
		tolls[0].approached.connect(_queue_cue.bind(phase_cues[first]), CONNECT_ONE_SHOT)


func _physics_process(delta: float) -> void:
	# Had meanwhile, as a save loaded over it: not said again.
	if not _due_cue.is_empty() and is_answered(_due_cue):
		_due_cue = ""
	if _toll_cues.is_empty():
		super._physics_process(delta)
		return
	var player: Player = level.player
	if asmodeus.is_talking() or _ending or player.is_dead() or not player.is_on_floor():
		return
	if not asmodeus.can_appear_next_to(player.global_position):
		return
	_say(_toll_cues.pop_front())


## The lines of phase's toll, paid: stolen or climbed, then paid.
func _on_toll_paid(phase: int) -> void:
	var moral: GameMoral = get_node_or_null(^"/root/Moral") as GameMoral
	var stolen: bool = moral != null and moral.has_taken(StringName(TAKEN_OFFER % phase))
	_toll_cues = [(STOLEN_CUE if stolen else CLIMBED_CUE) % phase, PAID_CUE % phase]


## The phase of the furthest save point he reached, as the level counts it; the level is not ready yet.
func _reached_phase() -> int:
	var phase: int = level.first_phase
	for node: Node in get_tree().get_nodes_in_group(SavePoint.GROUP):
		var save_point: SavePoint = node as SavePoint
		if save_point != null and level.is_ancestor_of(save_point) and save_point.is_reached():
			phase = maxi(phase, save_point.starts_phase)
	return phase


## A phase cue offers nothing to answer: it is had once said.
func _on_talk_ended(cue: String) -> void:
	if cue in phase_cues.values():
		_progress.mark_event(StringName(ANSWERED_PREFIX + cue))
	_go_on_in_one_visit()


## What is still due goes on in the same visit: he does not leave and come back between the lines of a toll.
func _go_on_in_one_visit() -> void:
	if _ending or level.player.is_dead():
		return
	if not _toll_cues.is_empty():
		_say(_toll_cues.pop_front())
	elif not _due_cue.is_empty() and not is_answered(_due_cue):
		var cue: String = _due_cue
		_due_cue = ""
		_say(cue)
