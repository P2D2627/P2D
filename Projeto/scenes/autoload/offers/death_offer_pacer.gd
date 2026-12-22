class_name DeathOfferPacer
extends RefCounted

## The rules of when a level's demon offers the shortcut again after the man keeps dying.

## How far below the threshold the pressure can be and still reach it.
const PRESSURE_TOLERANCE: float = 0.0001

var _stats: DeathOfferStats
var _rng: RandomNumberGenerator
## Pressure since the last offer.
var _pressure: float = 0.0
## The pressure the next offer needs.
var _threshold: float = 0.0
## The next threshold's value before the jitter; it shrinks after each offer.
var _base: float = 0.0
## The zones an offer waits at, each once, in the order they were marked.
var _pending_zones: Array[StringName] = []
var _offers_made: int = 0
var _closed: bool = false


## Starts with no pressure, drawing the first threshold with rng.
func _init(stats: DeathOfferStats, rng: RandomNumberGenerator) -> void:
	assert(stats != null, "DeathOfferPacer: give it the DeathOfferStats to use.")
	assert(rng != null, "DeathOfferPacer: give it a RandomNumberGenerator.")
	_stats = stats
	_rng = rng
	reset()


## He died in phase, inside zone, where he had already died deaths_before times.
func record_death(phase: int, zone: StringName, deaths_before: int) -> bool:
	if _closed or not offers_in(phase) or zone.is_empty():
		return false
	_pressure += 1.0 + _stats.same_spot_bonus * maxi(deaths_before, 0)
	# A zone already waiting is not marked again: the pressure waits for another zone.
	if _pending_zones.has(zone) or _pressure + PRESSURE_TOLERANCE < _threshold:
		return false
	_pending_zones.append(zone)
	_pressure = 0.0
	_offers_made += 1
	_base = maxf(_base * _stats.gap_shrink, _stats.min_gap)
	_threshold = _draw(_base)
	return true


## Whether deaths in phase can bring an offer.
func offers_in(phase: int) -> bool:
	return phase >= _stats.first_phase_with_offers and phase <= _stats.last_phase_with_offers


## Its values from now on, with what it counted kept.
func set_stats(stats: DeathOfferStats) -> void:
	assert(stats != null, "DeathOfferPacer: give it the DeathOfferStats to use.")
	_stats = stats


## Whether an offer waits at any zone.
func has_pending() -> bool:
	return not _pending_zones.is_empty()


## Whether an offer waits at zone.
func has_pending_at(zone: StringName) -> bool:
	return _pending_zones.has(zone)


## The first zone marked that still waits; empty when none waits.
func get_pending_zone() -> StringName:
	return _pending_zones[0] if not _pending_zones.is_empty() else &""


## Every zone that waits, in the order they were marked.
func get_pending_zones() -> Array[StringName]:
	return _pending_zones.duplicate()


## The offer at zone was made: it no longer waits.
func take_pending(zone: StringName = &"") -> StringName:
	if zone.is_empty():
		zone = get_pending_zone()
	if not _pending_zones.has(zone):
		return &""
	_pending_zones.erase(zone)
	return zone


## He accepted: no offer comes again, and none waits.
func close() -> void:
	_closed = true
	_pending_zones.clear()


func is_closed() -> bool:
	return _closed


func get_pressure() -> float:
	return _pressure


func get_threshold() -> float:
	return _threshold


## How many times his deaths reached the threshold, in this level.
func get_offers_made() -> int:
	return _offers_made


## Back to the start of a level: no pressure, nothing pending, open, a new first threshold.
func reset() -> void:
	_pressure = 0.0
	_pending_zones.clear()
	_offers_made = 0
	_closed = false
	_base = _rng.randf_range(minf(_stats.first_offer_min, _stats.first_offer_max),
			maxf(_stats.first_offer_min, _stats.first_offer_max))
	_threshold = _base


## A new phase: no pressure and nothing pending, a new first threshold; a shortcut taken stays taken.
func start_phase() -> void:
	var closed: bool = _closed
	var made: int = _offers_made
	reset()
	_closed = closed
	_offers_made = made


## Everything it holds, as plain values a save can keep.
func to_save() -> Dictionary:
	var zones: PackedStringArray = []
	for zone: StringName in _pending_zones:
		zones.append(String(zone))
	return {
		"pressure": _pressure,
		"threshold": _threshold,
		"base": _base,
		"pending_zones": zones,
		"offers_made": _offers_made,
		"closed": _closed,
	}


## Puts back what to_save() gave.
func from_save(data: Dictionary) -> void:
	reset()
	var pressure: Variant = data.get("pressure")
	_pressure = pressure if pressure is float else 0.0
	var threshold: Variant = data.get("threshold")
	if threshold is float and threshold > 0.0:
		_threshold = threshold
	var base: Variant = data.get("base")
	if base is float and base > 0.0:
		_base = base
	var zones: Variant = data.get("pending_zones")
	if zones is PackedStringArray:
		for zone: String in zones:
			if not zone.is_empty() and not _pending_zones.has(StringName(zone)):
				_pending_zones.append(StringName(zone))
	var old_zone: Variant = data.get("pending_zone")
	if old_zone is String and not old_zone.is_empty() and _pending_zones.is_empty():
		_pending_zones.append(StringName(old_zone))
	var made: Variant = data.get("offers_made")
	_offers_made = made if made is int else 0
	var closed: Variant = data.get("closed")
	_closed = closed if closed is bool else false


func _draw(base: float) -> float:
	var jitter: float = base * _stats.gap_jitter
	return maxf(_rng.randf_range(base - jitter, base + jitter), _stats.min_gap)
