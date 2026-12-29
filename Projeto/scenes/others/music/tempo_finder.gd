@tool
extends RefCounted

## Finds the tempo of a song's stems from how often their notes start.

## How much of each stem is listened to, in s.
const LISTEN: float = 40.0
const CHUNK: int = 4096
## Samples in each reading of the loudness.
const HOP: int = 512
const SLOWEST: float = 60.0
const FASTEST: float = 200.0
const STEP: float = 0.25
## Beats ahead a tempo's hits are looked for.
const BEATS_AHEAD: int = 8
## The tempo most music is near, and how many octaves off counts for much less.
const USUAL: float = 120.0
const USUAL_WIDTH: float = 0.9
## How far from the tempo heard, as a share, one that makes whole bars may be to be taken instead.
const SNAP: float = 0.02
## How near a whole number the tempo is taken to be it, in BPM.
const ROUNDING: float = 0.05
## The least regular the hits may be, 0 to 1, for there to be a beat.
const LEAST_REGULAR: float = 0.08


## The tempo in BPM, 0 with no clear beat.
static func find(streams: Array[AudioStream]) -> float:
	var hits := PackedFloat32Array()
	var length: float = 0.0
	for stream: AudioStream in streams:
		length = maxf(length, stream.get_length())
		_add(hits, _hits_in(stream))
	var heard: float = _tempo_of(hits, AudioServer.get_mix_rate() / HOP)
	return _in_whole_bars(heard, length) if heard > 0.0 else 0.0


## How much louder each reading is than the one before: high where a note starts.
static func _hits_in(stream: AudioStream) -> PackedFloat32Array:
	var hits := PackedFloat32Array()
	var playback: AudioStreamPlayback = stream.instantiate_playback()
	if playback == null:
		return hits
	playback.start(0.0)
	var left: int = int(minf(LISTEN, stream.get_length()) * AudioServer.get_mix_rate())
	var energy: float = 0.0
	var counted: int = 0
	var before: float = 0.0
	while left > 0:
		var chunk: PackedVector2Array = playback.mix_audio(1.0, mini(CHUNK, left))
		if chunk.is_empty():
			break
		left -= chunk.size()
		for frame: Vector2 in chunk:
			energy += frame.length_squared()
			counted += 1
			if counted == HOP:
				var loudness: float = log(1.0 + 1000.0 * energy / HOP)
				hits.append(maxf(loudness - before, 0.0))
				before = loudness
				energy = 0.0
				counted = 0
	playback.stop()
	return hits


static func _add(to: PackedFloat32Array, more: PackedFloat32Array) -> void:
	if more.size() > to.size():
		to.resize(more.size())
	for index: int in more.size():
		to[index] += more[index]


## The tempo whose beats fall on the hits most often.
static func _tempo_of(hits: PackedFloat32Array, readings_a_second: float) -> float:
	var alike: PackedFloat32Array = _alike(hits, int(60.0 / SLOWEST * BEATS_AHEAD * readings_a_second) + 2)
	if alike.is_empty():
		return 0.0
	var best: float = 0.0
	var best_score: float = 0.0
	var best_regular: float = 0.0
	var tempo: float = SLOWEST
	while tempo <= FASTEST:
		var regular: float = 0.0
		for beat: int in range(1, BEATS_AHEAD + 1):
			regular += _read(alike, 60.0 / tempo * beat * readings_a_second) / BEATS_AHEAD
		var off: float = log(tempo / USUAL) / log(2.0) / USUAL_WIDTH
		var score: float = regular * exp(-0.5 * off * off)
		if score > best_score:
			best_score = score
			best_regular = regular
			best = tempo
		tempo += STEP
	return best if best_regular >= LEAST_REGULAR else 0.0


## How alike the hits are to themselves so many readings later, 1 being the same.
static func _alike(hits: PackedFloat32Array, most: int) -> PackedFloat32Array:
	var alike := PackedFloat32Array()
	var mean: float = 0.0
	for hit: float in hits:
		mean += hit / hits.size()
	var own: float = 0.0
	for index: int in hits.size():
		hits[index] -= mean
		own += hits[index] * hits[index]
	if own <= 0.0001:
		return alike
	for lag: int in mini(most, hits.size() / 2):
		var sum: float = 0.0
		for index: int in hits.size() - lag:
			sum += hits[index] * hits[index + lag]
		# The mean over the pairs there are, so a long lag does not count for less.
		alike.append(sum / own * hits.size() / (hits.size() - lag))
	return alike


static func _read(values: PackedFloat32Array, at: float) -> float:
	var low: int = floori(at)
	if low + 1 >= values.size():
		return 0.0
	return lerpf(values[low], values[low + 1], at - low)


## The tempo nearest to heard at which the song is a whole number of bars, or else heard itself.
static func _in_whole_bars(heard: float, length: float) -> float:
	var bars: int = roundi(length * heard / 240.0)
	var exact: float = bars * 240.0 / length if length > 0.0 else 0.0
	var tempo: float = exact if absf(exact - heard) <= heard * SNAP else heard
	return roundf(tempo) if absf(tempo - roundf(tempo)) <= ROUNDING else snappedf(tempo, 0.01)
