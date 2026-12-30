class_name GrabRules
extends RefCounted

## The rules of the grab (ADR 0021), with no nodes, so they can be tested on their own.

enum State { HELD, FREE, DEAD }

## Most demons in one grab: the art draws the man held by one or by two.
const MAX_DEMONS: int = 2

var _stats: GrabStats
var _state: State = State.HELD
var _demons: int = 1
## Presses and seconds held, less what the drain took back.
var _presses: float = 0.0
var _held_time: float = 0.0
## Seconds since the last press or hold.
var _idle_time: float = 0.0
var _elapsed: float = 0.0


## Starts a grab by one demon, with the values in stats.
func _init(stats: GrabStats) -> void:
	assert(stats != null, "GrabRules: give it the GrabStats to use.")
	_stats = stats


## One physics frame of the grab: pressed on a frame the escape button went down; his time to die
## runs only while sinking.
func advance(delta: float, pressed: bool, holding: bool, sinking: bool = true) -> void:
	assert(delta >= 0.0, "GrabRules: delta can't be negative.")
	if _state != State.HELD:
		return
	if pressed:
		_presses += 1.0
	if holding:
		_held_time += delta
	if pressed or holding:
		_idle_time = 0.0
	else:
		_idle_time += delta
		_drain(minf(delta, _idle_time - _stats.drain_delay) * _stats.drain_per_second)
	if _reached(get_escape_progress(), 1.0):
		_state = State.FREE
		return
	if not sinking:
		return
	_elapsed += delta
	if _reached(_elapsed, _stats.time_to_die):
		_state = State.DEAD


## A second demon joins the grab, which then asks for more presses or more time holding.
func join() -> bool:
	if _state != State.HELD or _demons >= MAX_DEMONS:
		return false
	_demons += 1
	return true


## Whether the man is still held, broke free or died.
func get_state() -> State:
	return _state


## Demons holding the man, 1 or 2.
func get_demons() -> int:
	return _demons


## Presses that break the man free of the demons holding him now.
func get_presses_needed() -> int:
	return _stats.presses_to_escape + _stats.extra_presses_per_demon * (_demons - 1)


## Seconds of holding that break the man free of the demons holding him now.
func get_hold_time_needed() -> float:
	return _stats.hold_time_to_escape + _stats.extra_hold_time_per_demon * (_demons - 1)


## How near the man is to breaking free, from 0 to 1.
func get_escape_progress() -> float:
	return minf(float(_presses) / get_presses_needed() + _held_time / get_hold_time_needed(), 1.0)


## How far the man has sunk, from 0 at the grab to 1 at his death, at the pace of Time To Die.
func get_sink() -> float:
	if _state == State.DEAD:
		return 1.0
	return clampf(_elapsed / _stats.time_to_die, 0.0, 1.0)


## Takes amount off the bar, never below 0.
func _drain(amount: float) -> void:
	var progress: float = get_escape_progress()
	if amount <= 0.0 or progress <= 0.0:
		return
	var kept: float = maxf(progress - amount, 0.0) / progress
	_presses *= kept
	_held_time *= kept


## Whether amount has come to goal, with room for the rounding in adding up frame times.
func _reached(amount: float, goal: float) -> bool:
	return amount > goal or is_equal_approx(amount, goal)
