# Checks what the music decides, with no sound playing: the clock, the areas' stems, the events' rules and Find BPM.
# --headless --path Projeto --script res://tests/test_music_rules.gd
extends "res://tests/support/player_test.gd"

const ROOM_SONG_PATH: String = "res://scenes/others/music/music_room_song.tres"
const ROOM_SONG_BPM: float = 100.0
const RATE: int = 22050


func _initialize() -> void:
	await process_frame
	var results: Array[bool] = []
	results.append(_the_clock_counts_in_four())
	results.append(_the_clock_follows_the_loop())
	results.append(_the_clock_ignores_jitter())
	results.append(_the_first_rule_wins())
	results.append(_the_area_goes_before_the_song())
	results.append(_the_boxes_are_kept_in_a_file())
	results.append(_bad_songs_are_told())
	results.append(_finds_the_tempo_of_the_room())
	results.append(_finds_the_tempo_of_clicks())
	results.append(_finds_no_tempo_in_silence())
	finish(results)


func _the_clock_counts_in_four() -> bool:
	var clock := MusicClock.new(0.5, 8.0)
	var bars: Array[float] = []
	var beats: int = 0
	for index: int in 799:
		clock.step(index * 0.01)
		beats += int(clock.new_beat)
		if clock.new_bar:
			bars.append(index * 0.01)
	clock.step(2.6)
	return report(beats == 16 and bars == ([0.0, 2.0, 4.0, 6.0] as Array[float]),
			"16 beats in 8 s at 120 BPM (%d), a bar every 4 (%s)" % [beats, bars])


func _the_clock_follows_the_loop() -> bool:
	# A few samples over 4 bars, as a compressed file may be, never make a fifth bar.
	var clock := MusicClock.new(0.5, 8.004)
	var bars: int = 0
	for index: int in 1602:
		clock.step(fmod(index * 0.01, 8.004))
		bars += int(clock.new_bar)
	clock.step(7.5)
	var left: float = clock.time_to_bar()
	return report(bars == 9 and is_equal_approx(left, 0.504), "Two loops and a frame are 9 bar starts (%d), the next in %.3f s"
			% [bars, left])


func _the_clock_ignores_jitter() -> bool:
	var clock := MusicClock.new(0.5, 8.0)
	var beats: int = 0
	for at: float in [0.0, 0.49, 0.505, 0.495, 0.51]:
		clock.step(at)
		beats += int(clock.new_beat)
	return report(beats == 2, "A reading that steps back over a beat counts it once (%d)" % (beats - 1))


func _the_first_rule_wins() -> bool:
	var area: MusicArea = _area(["Piano", "Bass"])
	area.event_rules = [_rule(&"a", ["Drums"], ["Piano"]), _rule(&"b", ["Piano"], ["Drums", "Bass"])] as Array[MusicEventRule]
	var both: PackedStringArray = area.stems_with([&"b", &"a"] as Array[StringName])
	var none: PackedStringArray = area.stems_with([] as Array[StringName])
	area.free()
	return report(both == PackedStringArray(["Drums"]) and none == PackedStringArray(["Piano", "Bass"]),
			"With both events the first rule wins (%s), with none the area's own play (%s)" % [both, none])


func _the_area_goes_before_the_song() -> bool:
	var area: MusicArea = _area(["Piano"])
	area.song.event_rules = [_rule(&"a", ["Bass"], [])] as Array[MusicEventRule]
	var by_song: PackedStringArray = area.stems_with([&"a"] as Array[StringName])
	area.event_rules = [_rule(&"a", ["Drums"], [])] as Array[MusicEventRule]
	var by_area: PackedStringArray = area.stems_with([&"a"] as Array[StringName])
	area.free()
	return report(by_song == PackedStringArray(["Piano", "Bass"]) and by_area == PackedStringArray(["Piano", "Drums"]),
			"The song's rule plays (%s) until the area has its own (%s)" % [by_song, by_area])


func _the_boxes_are_kept_in_a_file() -> bool:
	var area: MusicArea = _area([])
	area.set("stems/Bass", true)
	var rule := MusicEventRule.new()
	rule.set("stems/Drums", MusicEventRule.Change.ADD)
	area.event_rules = [rule] as Array[MusicEventRule]
	var packed := PackedScene.new()
	packed.pack(area)
	area.free()
	var path: String = "user://test_music_area.tscn"
	ResourceSaver.save(packed, path)
	var back: MusicArea = (ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene).instantiate()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var kept: bool = back.playing == PackedStringArray(["Bass"]) and back.event_rules[0].adds == PackedStringArray(["Drums"])
	back.free()
	return report(kept, "The stems ticked in an area and in its rule are saved with the scene")


func _bad_songs_are_told() -> bool:
	var room: MusicSong = load(ROOM_SONG_PATH) as MusicSong
	var off: MusicSong = room.duplicate() as MusicSong
	off.bpm = 90.0
	var wav: MusicSong = _song(4.0)
	wav.stems[0].stream = _clicks(120.0, 3.0)
	return report(room.problems().is_empty() and off.problems().size() == 1 and wav.problems().size() == 4,
			"The room's song has no problems (%s); a wrong BPM (%s), three WAVs and a short stem (%s) are told"
			% [room.problems(), off.problems(), wav.problems()])


func _finds_the_tempo_of_the_room() -> bool:
	var song: MusicSong = load(ROOM_SONG_PATH) as MusicSong
	var started: int = Time.get_ticks_msec()
	var found: float = song.find_bpm()
	return report(is_equal_approx(found, ROOM_SONG_BPM), "Find BPM hears %.2f in the room's song at %.0f, in %d ms"
			% [found, ROOM_SONG_BPM, Time.get_ticks_msec() - started])


func _finds_the_tempo_of_clicks() -> bool:
	var wrong: PackedStringArray = []
	for bpm: float in [70.0, 85.0, 96.0, 120.0, 128.5, 140.0, 174.0]:
		var found: float = MusicSong.TempoFinder.find([_clicks(bpm, 240.0 / bpm * 8.0)] as Array[AudioStream])
		if absf(found - bpm) > 0.05:
			wrong.append("%.1f heard as %.2f" % [bpm, found])
	return report(wrong.is_empty(), "Find BPM hears seven tempos from 70 to 174 in clicks; wrong: %s" % [wrong])


func _finds_no_tempo_in_silence() -> bool:
	var silent := AudioStreamWAV.new()
	silent.format = AudioStreamWAV.FORMAT_16_BITS
	silent.mix_rate = RATE
	var data := PackedByteArray()
	data.resize(RATE * 2 * 8)
	silent.data = data
	return report(MusicSong.TempoFinder.find([silent] as Array[AudioStream]) == 0.0, "Find BPM hears no tempo in silence")


func _area(stems: Array) -> MusicArea:
	var area := MusicArea.new()
	area.song = _song(4.0)
	area.playing = PackedStringArray(stems)
	return area


func _song(length: float) -> MusicSong:
	var song := MusicSong.new()
	var stems: Array[MusicStem] = []
	for stem_name: String in ["Piano", "Bass", "Drums"]:
		var stem := MusicStem.new()
		stem.name = stem_name
		stem.stream = _clicks(120.0, length)
		stems.append(stem)
	song.stems = stems
	return song


func _rule(event: StringName, adds: Array, removes: Array) -> MusicEventRule:
	var rule := MusicEventRule.new()
	rule.event = event
	rule.adds = PackedStringArray(adds)
	rule.removes = PackedStringArray(removes)
	return rule


func _clicks(bpm: float, length: float) -> AudioStreamWAV:
	var data := PackedByteArray()
	var count: int = roundi(length * RATE)
	data.resize(count * 2)
	var beat: float = 60.0 / bpm
	for index: int in count:
		var into: float = fmod(float(index) / RATE, beat)
		if into < 0.05:
			data.encode_s16(index * 2, int(16000.0 * exp(-80.0 * into) * sin(TAU * 900.0 * into)))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = data
	return wav
