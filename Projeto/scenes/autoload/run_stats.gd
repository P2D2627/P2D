class_name GameRunStats
extends Node

## The run's numbers, as the autoload RunStats.

## He died; zone is where, as RunRecord names it.
signal death_recorded(phase: int, zone: StringName)
## He moved on to phase, in the level he is in.
signal phase_changed(phase: int)
## His deaths made a shortcut offer wait for him at zone.
signal death_offer_due(zone: StringName)

const DEATH_OFFER_STATS: DeathOfferStats = preload("res://scenes/autoload/offers/death_offer_stats.tres")
## The count of the level's own shortcut offers, the one used when no other is named.
const SHORTCUT_TRACK: StringName = &"shortcut"
const LOG_HEADER: String = "time,level,phase,zone,cause,spot,x,y,spot_deaths,offer_due"
const EVENTS_HEADER: String = "time,level,phase,event,detail"

## The log every new RunStats writes the deaths to, for playtests; empty keeps none.
static var default_log_path: String = "user://deaths_log.csv"
static var default_events_path: String = "user://events_log.csv"

var _record: RunRecord = RunRecord.new()
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _pacer: DeathOfferPacer = DeathOfferPacer.new(DEATH_OFFER_STATS, _rng)
## The other demons' counts of his deaths, by track, each with its own stats.
var _tracks: Dictionary[StringName, DeathOfferPacer] = {}
## The level he is in, as its Level names itself; empty outside a level.
var _level: StringName = &""
## The phase of that level he is in, from 1.
var _phase: int = 1
var _log_path: String = default_log_path
var _events_path: String = default_events_path
## The zone of the offer for his deaths being made, which the lines ask about; empty before one.
var _offer_zone: StringName = &""
## The statue that last opened its gates, by its path, until a death shows him they shut again.
var _opened_gate: String = ""
## His deaths when it opened them: the lesson waits for one more.
var _deaths_at_opening: int = 0


func _init() -> void:
	_rng.randomize()
	_pacer.reset()


## He is now in phase of level.
func enter(level: StringName, phase: int) -> void:
	var changed: bool = level != _level or phase != _phase
	if not _level.is_empty() and level != _level:
		for pacer: DeathOfferPacer in _all_pacers():
			pacer.reset()
	elif changed and not _level.is_empty():
		for pacer: DeathOfferPacer in _all_pacers():
			pacer.start_phase()
	_level = level
	_phase = maxi(phase, 1)
	if changed:
		record_event(&"phase_started")
		phase_changed.emit(_phase)


func get_level() -> StringName:
	return _level


func get_phase() -> int:
	return _phase


## A statue at path opened its gates: the next death shows him they shut again.
func note_gate_opened(path: String) -> void:
	_opened_gate = path
	_deaths_at_opening = total_deaths()


## The path of the statue whose gates a death since shut, until it is shown; empty when none.
func get_opened_gate() -> String:
	return _opened_gate if total_deaths() > _deaths_at_opening else ""


func forget_opened_gate() -> void:
	_opened_gate = ""


## He died at point, inside zone of the level and phase he is in, of cause.
func record_death(zone: StringName, point: Vector2 = Vector2.ZERO,
		cause: StringName = Player.UNKNOWN_CAUSE, source: StringName = &"") -> void:
	if cause.is_empty():
		cause = Player.UNKNOWN_CAUSE
	# The same spot (the same zone, and the same strip of spikes or kind of dog) weighs more.
	var spot: StringName = RunRecord.spot_of(cause, source)
	var deaths_before: int = _record.deaths_in_spot(_level, zone, spot)
	_record.record_death(_level, _phase, zone, cause, source)
	death_recorded.emit(_phase, zone)
	var offer_due: bool = _pacer.record_death(_phase, zone, deaths_before)
	for pacer: DeathOfferPacer in _tracks.values():
		offer_due = pacer.record_death(_phase, zone, deaths_before) or offer_due
	CsvLog.append(_log_path, LOG_HEADER, "%s,%s,%d,%s,%s,%s,%.0f,%.0f,%d,%s" % [
			Time.get_datetime_string_from_system(), _level, _phase, zone, cause, spot, point.x,
			point.y, _record.deaths_in_spot(_level, zone, spot), offer_due])
	if offer_due:
		death_offer_due.emit(zone)


## Where the deaths are logged, as CSV; empty keeps none.
func set_log_path(path: String) -> void:
	_log_path = path


func record_event(event: StringName, detail: String = "") -> void:
	CsvLog.append(_events_path, EVENTS_HEADER, "%s,%s,%d,%s,%s" % [
			Time.get_datetime_string_from_system(), _level, _phase, event, detail.replace(",", ";")])


func set_events_path(path: String) -> void:
	_events_path = path


## The deaths in track count with stats from now on (null: the default ones); a new track starts empty.
func use_death_offers(track: StringName, stats: DeathOfferStats = null) -> void:
	var values: DeathOfferStats = stats if stats != null else DEATH_OFFER_STATS
	if track == SHORTCUT_TRACK:
		_pacer.set_stats(values)
	elif _tracks.has(track):
		_tracks[track].set_stats(values)
	else:
		_tracks[track] = DeathOfferPacer.new(values, _rng)


## Whether an offer of track waits for him at any zone, after his deaths.
func has_death_offer(track: StringName = SHORTCUT_TRACK) -> bool:
	var pacer: DeathOfferPacer = _pacer_of(track)
	return pacer != null and pacer.has_pending()


## Whether an offer of track waits for him at zone.
func has_death_offer_at(zone: StringName, track: StringName = SHORTCUT_TRACK) -> bool:
	var pacer: DeathOfferPacer = _pacer_of(track)
	return pacer != null and pacer.has_pending_at(zone)


## Whether his deaths in phase can bring an offer of track.
func offers_in_phase(phase: int, track: StringName = SHORTCUT_TRACK) -> bool:
	var pacer: DeathOfferPacer = _pacer_of(track)
	return pacer != null and pacer.offers_in(phase)


## The first zone marked that waits for an offer of track; empty when none waits.
func get_death_offer_zone(track: StringName = SHORTCUT_TRACK) -> StringName:
	var pacer: DeathOfferPacer = _pacer_of(track)
	return pacer.get_pending_zone() if pacer != null else &""


## The offer is being made at zone: from now on the lines ask about that zone.
func begin_death_offer(zone: StringName) -> void:
	_offer_zone = zone


## He answered the offer of track at zone (empty: the one begun): it no longer waits.
func take_death_offer(zone: StringName = &"", track: StringName = SHORTCUT_TRACK) -> StringName:
	var pacer: DeathOfferPacer = _pacer_of(track)
	return pacer.take_pending(zone if not zone.is_empty() else _offer_zone) if pacer != null else &""


## Deaths in the zone of the offer being made, as "you died here 3 times".
func offer_zone_deaths() -> int:
	return _record.deaths_in_zone(_level, _offer_zone)


## Whole minutes spent in the zone of the offer being made, trying to get past it.
func offer_zone_minutes() -> int:
	return floori(_record.zone_seconds(_level, _offer_zone) / 60.0)


## How many times his deaths brought him an offer of track in this level, this one included.
func death_offers_made(track: StringName = SHORTCUT_TRACK) -> int:
	var pacer: DeathOfferPacer = _pacer_of(track)
	return pacer.get_offers_made() if pacer != null else 0


## He took what track offered: no offer of it comes again in this level.
func close_death_offers(track: StringName = SHORTCUT_TRACK) -> void:
	var pacer: DeathOfferPacer = _pacer_of(track)
	if pacer != null:
		pacer.close()


## The pacer of track itself, for the debug overlay; null for a track never used.
func get_death_offer_pacer(track: StringName = SHORTCUT_TRACK) -> DeathOfferPacer:
	return _pacer_of(track)


## He spent seconds more in the phase he is in, and in zone when one is given.
func add_time(seconds: float, zone: StringName = &"") -> void:
	_record.add_time(_level, _phase, seconds)
	_record.add_zone_time(_level, zone, seconds)


## Seconds he spent in zone of the level he is in.
func zone_seconds(zone: StringName) -> float:
	return _record.zone_seconds(_level, zone)


## He skipped count lines by holding the key.
func record_skip(count: int) -> void:
	_record.record_skip(count)


## Deaths in phase of the level he is in; in the phase he is in when phase is 0.
func deaths_in_phase(phase: int = 0) -> int:
	return _record.deaths_in_phase(_level, phase if phase > 0 else _phase)


## Deaths in all the phases of the level he is in.
func deaths_in_level() -> int:
	return _record.deaths_in_level(_level)


## count in words with a capital, to open a line.
func opening_words(count: int) -> String:
	return NumberWords.opening(count)


func total_deaths() -> int:
	return _record.total_deaths()


## How many times he died at the spot of his last death, that one included: the same zone.
func same_spot_deaths() -> int:
	return _record.same_spot_deaths()


## What killed him last, as spikes, or the demon that held him (demon, big_demon...).
func last_cause() -> StringName:
	return _record.last_cause()


## Deaths of cause in the level he is in.
func deaths_of_cause(cause: StringName) -> int:
	return _record.deaths_of_cause(_level, cause)


func last_zone() -> StringName:
	return _record.last_zone()


## The zone of the level he is in where he died most.
func deadliest_zone() -> StringName:
	return _record.deadliest_zone(_level)


func deaths_in_zone(zone: StringName) -> int:
	return _record.deaths_in_zone(_level, zone)


## Seconds in phase of the level he is in; in the phase he is in when phase is 0.
func phase_seconds(phase: int = 0) -> float:
	return _record.phase_seconds(_level, phase if phase > 0 else _phase)


## Whole minutes in the phase he is in, for the lines.
func phase_minutes() -> int:
	return floori(phase_seconds() / 60.0)


func get_skipped_lines() -> int:
	return _record.get_skipped_lines()


## Back to an empty run, for a new game.
func reset() -> void:
	_record.reset()
	_pacer.reset()
	_tracks.clear()
	_level = &""
	_phase = 1
	_offer_zone = &""
	_opened_gate = ""


## Everything counted, as plain values a save can keep.
func to_save() -> Dictionary:
	var data: Dictionary = _record.to_save()
	data["death_offers"] = _pacer.to_save()
	var tracks: Dictionary = {}
	for track: StringName in _tracks:
		tracks[String(track)] = _tracks[track].to_save()
	data["death_offer_tracks"] = tracks
	data["level"] = String(_level)
	data["phase"] = _phase
	return data


## Puts back what to_save() gave.
func from_save(data: Dictionary) -> void:
	_record.from_save(data)
	var death_offers: Variant = data.get("death_offers")
	_pacer.from_save(death_offers if death_offers is Dictionary else {})
	_tracks.clear()
	var tracks: Variant = data.get("death_offer_tracks")
	if tracks is Dictionary:
		for track: Variant in tracks:
			if track is String and tracks[track] is Dictionary:
				# The default stats until the track's demon says its own, on its level's start.
				var pacer: DeathOfferPacer = DeathOfferPacer.new(DEATH_OFFER_STATS, _rng)
				pacer.from_save(tracks[track])
				_tracks[StringName(track)] = pacer
	var level: Variant = data.get("level")
	_level = StringName(level) if level is String else &""
	var phase: Variant = data.get("phase")
	_phase = maxi(int(phase), 1) if phase is int or phase is float else 1


func _pacer_of(track: StringName) -> DeathOfferPacer:
	return _pacer if track == SHORTCUT_TRACK else _tracks.get(track) as DeathOfferPacer


func _all_pacers() -> Array[DeathOfferPacer]:
	var pacers: Array[DeathOfferPacer] = [_pacer]
	pacers.append_array(_tracks.values())
	return pacers
