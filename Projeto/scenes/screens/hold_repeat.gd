extends RefCounted

var delay: float
var start_rate: float
var acceleration: float
var _held_for: float = 0.0
var _given: int = 0
var _holding: bool = false


func _init(repeat_delay: float, rate_at_start: float, sweep_time: float, sweep_steps: int) -> void:
	delay = repeat_delay
	start_rate = rate_at_start
	var ramp: float = maxf(sweep_time - repeat_delay, 0.001)
	var after_first_repeat: float = float(sweep_steps - 2) - rate_at_start * ramp
	acceleration = maxf(2.0 * after_first_repeat / (ramp * ramp), 0.0)


func press() -> void:
	_holding = true
	_held_for = 0.0
	_given = 0


func release() -> void:
	_holding = false


func is_holding() -> bool:
	return _holding


func advance(delta: float) -> int:
	if not _holding:
		return 0
	_held_for += delta
	var owed: int = steps_until(_held_for) - _given
	_given += owed
	return owed


func steps_until(held_for: float) -> int:
	if held_for < delay:
		return 0
	var repeating: float = held_for - delay
	return 1 + floori(start_rate * repeating + 0.5 * acceleration * repeating * repeating)
