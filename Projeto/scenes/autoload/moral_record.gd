class_name MoralRecord
extends RefCounted

## The rules of the man's hidden moral record (#169), with no nodes, so they can be tested on their
## own; the autoload Moral only puts them where the lines and the offers can reach them. Everything
## he does adds to one total of points: each accepted temptation, by the Moral Weight of its offer
## in the catalog, and each arrogant answer and each offer he listened to for too long before
## refusing it, by the values in MoralStats. Two totals in the stats pick the stage, 0 to 2, that
## chooses how badly he speaks. Humble answers take points off, but only what arrogant ones added,
## as a balance and in any order: the points of a temptation or an offer heard never go, so the
## speech they spoiled never mends. A refusal adds none and takes none away: it only counts, for
## the judgment. Only reset() starts over, and a save
## puts back what he had then, since what he did after it counts as not done. Nothing here is ever
## shown on screen.

## The stage changed after something he did: up, or down when a humble answer makes up for enough
## pride (ADR 0081); or as a loaded save puts it, or back to 0 on reset().
signal stage_changed(stage: int)

const HUMBLE: StringName = &"humble"
const ARROGANT: StringName = &"arrogant"
## How far below a threshold a total can be and still reach it: sums such as 0.7 + 0.1 come out a
## hair short of 0.8.
const POINTS_TOLERANCE: float = 0.0001

var _stats: MoralStats
var _catalog: OfferCatalog
## The temptations taken, each once, in the order he took them.
var _taken: Array[StringName] = []
var _humble_answers: int = 0
var _arrogant_answers: int = 0
## The longest he listened to each offer before refusing it, in seconds.
var _listening: Dictionary[StringName, float] = {}
## How many times he refused each offer.
var _refusals: Dictionary[StringName, int] = {}
## The stage after the last thing he did, to say when it changes.
var _stage: int = 0


## Starts an empty record, with the values in stats and the temptations' weights in catalog.
func _init(stats: MoralStats, catalog: OfferCatalog) -> void:
	assert(stats != null, "MoralRecord: give it the MoralStats to use.")
	assert(catalog != null, "MoralRecord: give it the OfferCatalog with the temptations' weights.")
	_stats = stats
	_catalog = catalog


## He accepted the temptation id. One already taken does not count twice. An id missing from the
## catalog counts Unknown Temptation Points, with a warning.
func take_temptation(id: StringName) -> void:
	if id.is_empty():
		push_warning("MoralRecord: a temptation with no id was left out.")
		return
	if _taken.has(id):
		return
	if not _catalog.has(id):
		push_warning("MoralRecord: temptation %s is not in the offer catalog, so it counts %s."
				% [id, _stats.unknown_temptation_points])
	_taken.append(id)
	_update_stage()


## He refused the offer id once more. It adds no points; an empty id changes nothing, with a
## warning.
func record_refusal(id: StringName) -> void:
	if id.is_empty():
		push_warning("MoralRecord: a refusal with no offer id was left out.")
		return
	_refusals[id] = _refusals.get(id, 0) + 1


## How many times he refused the offer id; for the judgment.
func get_refusal_count(id: StringName) -> int:
	return _refusals.get(id, 0)


## He answered in tone, HUMBLE or ARROGANT. Any other tone changes nothing, with a warning.
func record_tone(tone: StringName) -> void:
	match tone:
		HUMBLE:
			_humble_answers += 1
		ARROGANT:
			_arrogant_answers += 1
		_:
			push_warning("MoralRecord: tone %s is neither humble nor arrogant, so it was left out."
					% tone)
			return
	_update_stage()


## He refused offer_id after listening to it for seconds. Heard again, as after a restart, only the
## longest time counts. Negative, infinite or nan seconds change nothing, with a warning.
func record_listening(offer_id: StringName, seconds: float) -> void:
	if offer_id.is_empty() or not is_finite(seconds) or seconds < 0.0:
		push_warning("MoralRecord: listening to %s for %s s was left out." % [offer_id, seconds])
		return
	_listening[offer_id] = maxf(seconds, _listening.get(offer_id, 0.0))
	_update_stage()


## Whether he accepted the temptation id. An id missing from the catalog, likely mistyped in a
## line, says so with a warning.
func has_taken(id: StringName) -> bool:
	if not _catalog.has(id):
		push_warning("MoralRecord: has_taken asks for %s, which is not in the offer catalog." % id)
	return _taken.has(id)


## 0 while his points are below Stage 1 Points, 2 from Stage 2 Points on, and 1 between.
func stage() -> int:
	var points: float = get_points() + POINTS_TOLERANCE
	if points >= maxf(_stats.stage_1_points, _stats.stage_2_points):
		return 2
	if points >= _stats.stage_1_points:
		return 1
	return 0


## The total of points, added up now from the stats, so a value tuned in the Remote tab counts at
## once. Humble answers take points off, and only they do, but only what arrogant answers added
## (ADR 0081): humility makes up for pride, never for a temptation taken nor an offer heard.
func get_points() -> float:
	var points: float = maxf(_arrogant_answers * _stats.arrogant_answer_points
			- _humble_answers * _stats.humble_answer_points, 0.0)
	for id: StringName in _taken:
		var offer: OfferData = _catalog.find(id)
		points += offer.moral_weight if offer != null else _stats.unknown_temptation_points
	for seconds: float in _listening.values():
		points += clampf((seconds - _stats.listening_grace) * _stats.listening_points_per_second,
				0.0, _stats.most_listening_points)
	return maxf(points, 0.0)


## How many answers he gave in tone, HUMBLE or ARROGANT; 0 for any other. The judgment shows him
## the numbers of both.
func get_tone_count(tone: StringName) -> int:
	match tone:
		HUMBLE:
			return _humble_answers
		ARROGANT:
			return _arrogant_answers
	return 0


## Whether he gave more arrogant answers than humble ones. It adds no points: the lines read it
## beside the stage, so a man who answered proudly speaks proudly even before the stage goes up.
func leans_arrogant() -> bool:
	return _arrogant_answers > _humble_answers


## The longest he listened to offer_id before refusing it, or 0 if he never did; for the judgment.
func get_listening_seconds(offer_id: StringName) -> float:
	return _listening.get(offer_id, 0.0)


## Back to an empty record, for a new game. Says stage_changed(0) if the stage was not 0.
func reset() -> void:
	_taken.clear()
	_humble_answers = 0
	_arrogant_answers = 0
	_listening.clear()
	_refusals.clear()
	_update_stage()


## Everything he did, as plain values a save can keep.
func to_save() -> Dictionary:
	var taken: PackedStringArray = []
	for id: StringName in _taken:
		taken.append(String(id))
	var listening: Dictionary = {}
	for id: StringName in _listening:
		listening[String(id)] = _listening[id]
	var refusals: Dictionary = {}
	for id: StringName in _refusals:
		refusals[String(id)] = _refusals[id]
	return {
		"taken": taken,
		"humble": _humble_answers,
		"arrogant": _arrogant_answers,
		"listening": listening,
		"refusals": refusals,
	}


## Puts back what to_save() gave, in place of what he did so far. Says stage_changed if the stage
## changes. Anything missing or of the wrong type counts as nothing done.
func from_save(data: Dictionary) -> void:
	_taken.clear()
	var taken: Variant = data.get("taken")
	if taken is PackedStringArray:
		for id: String in taken:
			_taken.append(StringName(id))
	var humble: Variant = data.get("humble")
	_humble_answers = humble if humble is int else 0
	var arrogant: Variant = data.get("arrogant")
	_arrogant_answers = arrogant if arrogant is int else 0
	_listening.clear()
	var listening: Variant = data.get("listening")
	if listening is Dictionary:
		for id: Variant in listening:
			if id is String and listening[id] is float:
				_listening[StringName(id)] = listening[id]
	_refusals.clear()
	var refusals: Variant = data.get("refusals")
	if refusals is Dictionary:
		for id: Variant in refusals:
			if id is String and refusals[id] is int:
				_refusals[StringName(id)] = refusals[id]
	_update_stage()


func _update_stage() -> void:
	var now: int = stage()
	if now != _stage:
		_stage = now
		stage_changed.emit(now)
