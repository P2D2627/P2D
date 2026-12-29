class_name MusicClock
extends RefCounted

## Counts the beats and bars of a song in 4/4 from where its stems are, so it never drifts from them.

const BEATS_PER_BAR: int = 4
## A step back shorter than this, in s, is the reading's jitter; a longer one is the loop.
const JITTER: float = 0.1
## How near a whole number of beats the loop has to be, in beats, to count as that number.
const LOOP_TOLERANCE: float = 0.1

## Whether a beat, and a bar, began on the last step.
var new_beat: bool = false
var new_bar: bool = false

var _beat_length: float = 0.5
## The song's length, in s and in beats; 0 beats when it is not a whole number of them.
var _length: float = 0.0
var _beats_in_loop: int = 0
var _position: float = 0.0
## The beat since the start of the loop, from 0; -1 before the first step.
var _beat: int = -1


func _init(beat_length: float, length: float) -> void:
	_beat_length = beat_length
	_length = length
	var beats: float = length / beat_length
	if absf(beats - roundf(beats)) <= LOOP_TOLERANCE:
		_beats_in_loop = roundi(beats)


## Moves it to position, in s from the start of the song.
func step(position: float) -> void:
	var at: float = fposmod(position, _length) if _length > 0.0 else position
	var back: float = _position - at
	var looped: bool = _beat >= 0 and back > JITTER
	if back > 0.0 and not looped:
		at = _position
	_position = at
	var beat: int = floori(at / _beat_length)
	if _beats_in_loop > 0:
		beat = mini(beat, _beats_in_loop - 1)
	new_beat = beat != _beat or looped
	new_bar = new_beat and (floori(float(beat) / BEATS_PER_BAR)
			!= floori(float(_beat) / BEATS_PER_BAR) or _beat < 0 or looped)
	_beat = beat


## The bar and the beat it is in, from 1, as a musician counts.
func bar() -> int:
	return maxi(_beat, 0) / BEATS_PER_BAR + 1


func beat_in_bar() -> int:
	return maxi(_beat, 0) % BEATS_PER_BAR + 1


func bar_length() -> float:
	return _beat_length * BEATS_PER_BAR


## Seconds until the next beat, or the next bar, begins; the loop's start is always one.
func time_to_beat() -> float:
	return _time_to(1)


func time_to_bar() -> float:
	return _time_to(BEATS_PER_BAR)


func _time_to(beats: int) -> float:
	var next: int = (maxi(_beat, 0) / beats + 1) * beats
	var at: float = next * _beat_length
	if _length > 0.0 and (at > _length or (_beats_in_loop > 0 and next >= _beats_in_loop)):
		at = _length
	return maxf(at - _position, 0.0)
