class_name MusicDeck
extends Node

## One song being played: every stem runs from start to end, the ones not wanted at no volume.

const SILENT_DB: float = -80.0

var song: MusicSong
var clock: MusicClock

var _players: Array[AudioStreamPlayer] = []
var _names: PackedStringArray = PackedStringArray()
## How far each stem's fade is, 0 silent to 1 in full, and where it goes, at how much a second.
var _levels: PackedFloat32Array = PackedFloat32Array()
var _targets: PackedFloat32Array = PackedFloat32Array()
var _speeds: PackedFloat32Array = PackedFloat32Array()
## The stem the clock is read from, the longest.
var _leader: AudioStreamPlayer


func _init(played: MusicSong, bus: StringName) -> void:
	song = played
	name = "Deck"
	clock = MusicClock.new(song.beat_length(), song.length())
	var longest: float = 0.0
	for stem: MusicStem in song.stems:
		if stem == null or stem.stream == null or stem.name.is_empty() or _names.has(stem.name):
			continue
		var player := AudioStreamPlayer.new()
		player.name = stem.name.validate_node_name()
		player.stream = stem.looping_stream()
		player.volume_db = SILENT_DB
		player.bus = bus
		# The deck holds them in a pause, all at once: each on its own, they could come apart.
		player.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(player)
		_players.append(player)
		_names.append(stem.name)
		if stem.stream.get_length() > longest:
			longest = stem.stream.get_length()
			_leader = player
	_levels.resize(_players.size())
	_targets.resize(_players.size())
	_speeds.resize(_players.size())


## Starts every stem from its first sample, in the same mix.
func start() -> void:
	AudioServer.lock()
	for player: AudioStreamPlayer in _players:
		player.play()
	AudioServer.unlock()


func set_held(held: bool) -> void:
	AudioServer.lock()
	for player: AudioStreamPlayer in _players:
		player.stream_paused = held
	AudioServer.unlock()


## Where the stems are, in s from the start of the song, held in a pause too.
func position() -> float:
	if _leader == null:
		return 0.0
	return _leader.get_playback_position() + AudioServer.get_time_since_last_mix()


## The stems in names come in and the others go out, over fade_time; those already so stay as they are.
func play_only(names: PackedStringArray, fade_time: float) -> void:
	for index: int in _players.size():
		var target: float = 1.0 if names.has(_names[index]) else 0.0
		if _targets[index] == target:
			continue
		_targets[index] = target
		_speeds[index] = 1.0 / fade_time if fade_time > 0.0 else INF


## Moves the fades on by delta.
func fade(delta: float) -> void:
	for index: int in _players.size():
		if _levels[index] == _targets[index]:
			continue
		var by: float = _speeds[index] * delta if _speeds[index] != INF else 1.0
		_levels[index] = move_toward(_levels[index], _targets[index], by)
		# Equal power: two different parts crossing keep the loudness, which a straight line drops.
		var gain: float = sin(_levels[index] * PI / 2.0)
		_players[index].volume_db = (maxf(song_volume(index) + linear_to_db(gain), SILENT_DB)
				if gain > 0.0 else SILENT_DB)


## Whether a stem is heard or about to be.
func is_sounding() -> bool:
	for index: int in _players.size():
		if _levels[index] > 0.0 or _targets[index] > 0.0:
			return true
	return false


## The volume of the stem at index in the song, in dB.
func song_volume(index: int) -> float:
	for stem: MusicStem in song.stems:
		if stem != null and stem.name == _names[index]:
			return stem.volume_db
	return 0.0


## The names of the stems that play or are coming in.
func playing_names() -> PackedStringArray:
	var names := PackedStringArray()
	for index: int in _names.size():
		if _targets[index] > 0.0:
			names.append(_names[index])
	return names


## How far the stem's fade is, 0 to 1; -1 for a stem the song does not have.
func level_of(stem_name: String) -> float:
	var index: int = _names.find(stem_name)
	return _levels[index] if index >= 0 else -1.0
