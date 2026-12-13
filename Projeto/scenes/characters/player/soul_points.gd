class_name SoulPoints
extends Node

## The man's Soul Points (SP), the game's health.

## The SP or Max SP changed.
signal sp_changed(current: float, maximum: float)
## The man lost amount SP to damage: what he lost, never more than he had.
signal damaged(amount: float)
## The SP reached Low Threshold or went under it (is_low true), or went back above it (false).
signal low_changed(is_low: bool)
## The SP ran out.
signal depleted
## The extra SP from eating a demon changed: shown as SP, kept apart from them.
signal extra_changed(current: float, maximum: float)

## Max SP, Low Threshold and regeneration.
@export var stats: SoulPointsStats:
	set(value):
		if stats != null and stats.changed.is_connected(_apply_stats):
			stats.changed.disconnect(_apply_stats)
		stats = value
		if stats != null:
			stats.changed.connect(_apply_stats)
		_apply_stats()

var _sp: float = 0.0
## Extra SP on top of the SP, that hits take first and that fade on their own.
var _extra: float = 0.0
## Physics frames left before the extra SP start to fade.
var _extra_hold_frames: int = 0
var _is_low: bool = false
## Physics frames left before regeneration starts again, after a hit.
var _regen_wait_frames: int = 0
## Physics frames regeneration has run since it last started again: how far up the ramp it is.
var _regen_frames: int = 0


func _ready() -> void:
	assert(stats != null, "SoulPoints: assign a SoulPointsStats resource to Stats.")
	_sp = stats.max_sp
	_is_low = _sp <= stats.low_threshold


## Holds and then fades the extra, counts the pause after a hit down, one physics frame at a time, and then regenerates.
func _physics_process(delta: float) -> void:
	if _extra_hold_frames > 0:
		_extra_hold_frames -= 1
	elif _extra > 0.0:
		_set_extra(_extra - stats.extra_decay * delta)
	if _regen_wait_frames > 0:
		_regen_wait_frames -= 1
		return
	heal(stats.get_regen_rate(_regen_frames) * delta)
	_regen_frames += 1


func get_sp() -> float:
	return _sp


func get_max_sp() -> float:
	return stats.max_sp


func get_extra() -> float:
	return _extra


## True at or below Low Threshold, and so also once the SP has run out.
func is_low() -> bool:
	return _is_low


func is_depleted() -> bool:
	return _sp <= 0.0


## SP per second regeneration gives on the next physics frame: nothing when full.
func get_regen_rate() -> float:
	if _regen_wait_frames > 0 or _sp >= stats.max_sp or is_depleted():
		return 0.0
	return stats.get_regen_rate(_regen_frames)


## Takes amount SP away, the extra SP first, down to 0.
func take_damage(amount: float) -> void:
	if not _is_valid_amount(amount) or amount == 0.0 or is_depleted():
		return
	var from_extra: float = minf(amount, _extra)
	if from_extra > 0.0:
		_set_extra(_extra - from_extra)
	var lost: float = minf(amount - from_extra, _sp)
	_sp -= lost
	_regen_wait_frames = stats.get_regen_delay_frames()
	_regen_frames = 0
	damaged.emit(from_extra + lost)
	if lost <= 0.0:
		return
	sp_changed.emit(_sp, stats.max_sp)
	_update_low()
	if is_depleted():
		depleted.emit()


## Gives amount SP back, up to Max SP.
func heal(amount: float) -> void:
	if not _is_valid_amount(amount) or is_depleted():
		return
	var before: float = _sp
	_sp = minf(_sp + amount, stats.max_sp)
	if _sp == before:
		return
	sp_changed.emit(_sp, stats.max_sp)
	_update_low()


## Eating a demon fills the extra SP up to Extra Max for Extra Hold; the SP stay as they are.
func feed() -> void:
	if is_depleted():
		return
	_extra_hold_frames = stats.get_extra_hold_frames()
	_set_extra(stats.extra_max)


## Brings the SP down to a lower Max SP and says what changed.
func _apply_stats() -> void:
	if not is_node_ready():
		return
	_sp = minf(_sp, stats.max_sp)
	sp_changed.emit(_sp, stats.max_sp)
	_update_low()


## Sets the extra SP, between 0 and Extra Max, and says so.
func _set_extra(value: float) -> void:
	_extra = clampf(value, 0.0, stats.extra_max)
	extra_changed.emit(_extra, stats.extra_max)


## Says low_changed only when the SP crosses Low Threshold, not on every change.
func _update_low() -> void:
	var is_low_now: bool = _sp <= stats.low_threshold
	if is_low_now == _is_low:
		return
	_is_low = is_low_now
	low_changed.emit(_is_low)


## 0 is valid: a heal of 0 SP per second gives 0 every frame.
func _is_valid_amount(amount: float) -> bool:
	if is_finite(amount) and amount >= 0.0:
		return true
	push_error("SoulPoints: %s is not a valid amount of SP." % amount)
	return false
