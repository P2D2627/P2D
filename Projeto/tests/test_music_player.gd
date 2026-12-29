# Checks the music as it plays, in real time: the wait for the bar, the fades, the events and the sync.
# --headless --path Projeto --script res://tests/test_music_player.gd
extends "res://tests/support/player_test.gd"

const RATE: int = 44100
## Fast, so a bar is 1 s and the test is short.
const BPM: float = 240.0
const BAR: float = 1.0
const BEAT: float = 0.25
const SONG_LENGTH: float = 4.0
const FRAME_MSEC: int = 16
## How far from the bar a change may land, in s: Early, two frames and the reading's jitter.
const TIME_TOLERANCE: float = 0.07
## Where each area is, and a place with none.
const PIANO: Vector2 = Vector2(50.0, 50.0)
const BOTH: Vector2 = Vector2(150.0, 50.0)
const CUT: Vector2 = Vector2(250.0, 50.0)
const OTHER_SONG: Vector2 = Vector2(350.0, 50.0)
const SMALL: Vector2 = Vector2(20.0, 20.0)
const NOWHERE: Vector2 = Vector2(9000.0, 0.0)
## The most two stems in opposite phase may leave, of the 0.5 each one peaks at.
const MOST_LEFT: float = 0.001

var _scene: Node2D
var _man: Node2D
var _music: MusicPlayer


func _initialize() -> void:
	await process_frame
	var results: Array[bool] = []
	results.append(await _an_area_waits_for_the_bar())
	results.append(await _a_way_back_before_the_bar_changes_nothing())
	results.append(await _no_crossfade_switches_at_once_on_the_bar())
	results.append(await _no_area_is_no_music())
	results.append(await _the_smallest_area_wins())
	results.append(await _another_song_starts_on_the_bar())
	results.append(await _events_come_when_their_rule_says())
	results.append(await _signals_make_events())
	results.append(await _a_pause_is_no_bar())
	results.append(await _the_stems_stay_together())
	await wait_for_the_sounds_to_stop()
	finish(results)


func _an_area_waits_for_the_bar() -> bool:
	await _start(PIANO)
	await _play_to(1.4)
	_man.position = BOTH
	var piano_held: bool = true
	while _level("Bass") <= 0.0 and _at() < 3.0:
		await _frame()
		piano_held = piano_held and _level("Piano") == 1.0
	var came: float = _at()
	await _play_to(came + 0.25)
	var halfway: float = _level("Bass")
	await _play_to(came + 0.7)
	var passed: bool = absf(came - 2.0) < TIME_TOLERANCE and piano_held and halfway > 0.2 and halfway < 0.8 and _level("Bass") == 1.0
	await _stop()
	return report(passed, "Asked at 1.4 s, the bass comes in at %.3f s, a bar being 1 s, with the piano held (%s); halfway through its 0.5 s fade it is at %.2f"
			% [came, piano_held, halfway])


func _a_way_back_before_the_bar_changes_nothing() -> bool:
	await _start(PIANO)
	await _play_to(1.2)
	_man.position = BOTH
	await _play_to(1.6)
	_man.position = PIANO
	await _play_to(2.5)
	var level: float = _level("Bass")
	await _stop()
	return report(level == 0.0, "Out and back within a bar, the bass never comes in (%.2f)" % level)


func _no_crossfade_switches_at_once_on_the_bar() -> bool:
	await _start(PIANO)
	await _play_to(1.4)
	_man.position = CUT
	while _level("Drums") <= 0.0 and _at() < 3.0:
		await _frame()
	var came: float = _at()
	var levels: Array[float] = [_level("Piano"), _level("Drums")]
	await _stop()
	return report(absf(came - 2.0) < TIME_TOLERANCE and levels == ([0.0, 1.0] as Array[float]),
			"With Crossfade off, piano and drums swap in one frame at %.3f s: %s" % [came, levels])


func _no_area_is_no_music() -> bool:
	await _start(PIANO)
	await _play_to(1.4)
	_man.position = NOWHERE
	await _play_to(1.8)
	var still: float = _level("Piano")
	await _wait(1.2)
	var gone: bool = _music.get_deck() == null
	_man.position = PIANO
	await _frame()
	await _frame()
	var again: float = _at()
	await _stop()
	return report(still == 1.0 and gone and again < 0.1,
			"Outside the areas the music goes on to the bar (%.1f), then goes quiet (%s); back in, it starts from the top (%.3f s)"
			% [still, gone, again])


func _the_smallest_area_wins() -> bool:
	await _start(SMALL)
	var area_name: String = _music.get_area().name
	await _stop()
	return report(area_name == "Small", "Where two areas overlap, the smallest plays (%s)" % area_name)


func _another_song_starts_on_the_bar() -> bool:
	await _start(PIANO)
	await _play_to(1.4)
	var old: MusicDeck = _music.get_deck()
	_man.position = OTHER_SONG
	var last: float = 0.0
	while _music.get_deck() == old and last < 3.0:
		last = old.position()
		await _frame()
	var at: float = _at()
	await _wait(0.8)
	var freed: bool = not is_instance_valid(old)
	await _stop()
	return report(absf(last - 2.0) < TIME_TOLERANCE and at < 0.1 and freed,
			"Another song starts from its top (%.3f s) as the old one is at %.3f s, and the old one is let go (%s)" % [at, last, freed])


func _events_come_when_their_rule_says() -> bool:
	var came: Array[float] = []
	var gone: Array[float] = []
	for event: StringName in [&"instant", &"beat", &"bar"]:
		await _start(PIANO)
		await _play_to(1.33)
		_music.start_event(event)
		while _level("Drums") <= 0.0 and _at() < 3.0:
			await _frame()
		came.append(_at())
		await _play_to(2.33)
		_music.stop_event(event)
		while _level("Drums") >= 1.0 and _at() < 3.5:
			await _frame()
		gone.append(_at())
		await _stop()
	var passed: bool = true
	for index: int in 3:
		var due: float = [1.33, 1.5, 2.0][index]
		passed = passed and absf(came[index] - due) < TIME_TOLERANCE and absf(gone[index] - [2.33, 2.5, 3.0][index]) < TIME_TOLERANCE
	return report(passed, "Started at 1.33 s and stopped at 2.33 s, the events come in at once, on the beat and on the bar: %s, and go %s"
			% [came, gone])


func _signals_make_events() -> bool:
	await _start(PIANO, func() -> void:
		var source := Node.new()
		source.name = "Source"
		source.add_user_signal("on", [{"name": "who", "type": TYPE_INT}])
		source.add_user_signal("off")
		_scene.add_child(source)
		for ends: bool in [true, false]:
			var event := MusicSignalEvent.new()
			event.event = &"ended" if ends else &"counted"
			event.source = source
			event.start_signal = &"on"
			event.end_signal = &"off" if ends else &""
			event.bars = 1
			_scene.add_child(event))
	await _play_to(0.5)
	_scene.get_node("Source").emit_signal("on", 7)
	await _play_to(0.6)
	var on: Array[StringName] = _music.get_events()
	await _play_to(1.4)
	var before: bool = _music.get_events().has(&"counted")
	await _play_to(1.7)
	var after: Array[StringName] = _music.get_events()
	_scene.get_node("Source").emit_signal("off")
	await _play_to(1.8)
	var off: Array[StringName] = _music.get_events()
	await _stop()
	return report(on.size() == 2 and before and after == ([&"ended"] as Array[StringName]) and off.is_empty(),
			"A signal with a value starts events: %s; the one of 1 bar ends by itself (left %s), the other on its signal (left %s)" % [on, after, off])


func _a_pause_is_no_bar() -> bool:
	await _start(PIANO)
	await _play_to(1.2)
	_man.position = BOTH
	await _frame()
	paused = true
	await _wait(0.2)
	paused = false
	while _level("Bass") <= 0.0 and _at() < 3.0:
		await _frame()
	var came: float = _at()
	await _stop()
	return report(absf(came - 2.0) < TIME_TOLERANCE, "After a pause a change still waits for the bar (%.3f s)" % came)


## Piano and Bass are the same note in opposite phase, so together they are silence, if in time.
func _the_stems_stay_together() -> bool:
	var capture := AudioEffectCapture.new()
	capture.buffer_length = 2.0
	var bus: int = AudioServer.get_bus_index(&"Music")
	AudioServer.add_bus_effect(bus, capture)
	await _start(PIANO)
	await _wait(0.3)
	var alone: float = await _peak(capture)
	_man.position = BOTH
	await _wait(1.8)
	var together: float = await _peak(capture)
	var worst: float = 0.0
	var moved: float = 0.0
	for time: int in 8:
		var at: float = _at()
		if time % 2 == 0:
			paused = true
			await _wait(0.2 + time * 0.007)
			paused = false
		else:
			_scene.process_mode = Node.PROCESS_MODE_DISABLED
			await _wait(0.2 + time * 0.007)
			_scene.process_mode = Node.PROCESS_MODE_INHERIT
		# Not across the loop, where the place goes back to 0.
		if _at() >= at:
			moved = maxf(moved, _at() - at)
		await _wait(0.1)
		worst = maxf(worst, await _peak(capture))
	await _wait(SONG_LENGTH)
	var looped: float = await _peak(capture)
	AudioServer.remove_bus_effect(bus, AudioServer.get_bus_effect_count(bus) - 1)
	await _stop()
	return report(alone > 0.1 and together < MOST_LEFT and worst < MOST_LEFT and looped < MOST_LEFT and moved < 0.1,
			"Two stems in opposite phase leave %.5f of the %.2f of one, %.5f at worst after 8 pauses and %.5f after the loop; a pause holds the song (%.3f s)"
			% [together, alone, worst, looped, moved])


func _start(at: Vector2, more: Callable = Callable()) -> void:
	_scene = Node2D.new()
	_man = Node2D.new()
	_man.position = at
	_scene.add_child(_man)
	var song: MusicSong = _song()
	_add_area("Piano", Rect2(0, 0, 100, 100), song, ["Piano"], true)
	_add_area("Both", Rect2(100, 0, 100, 100), song, ["Piano", "Bass"], true)
	_add_area("Cut", Rect2(200, 0, 100, 100), song, ["Drums"], false)
	_add_area("Other", Rect2(300, 0, 100, 100), _song(), ["Drums"], true)
	_add_area("Small", Rect2(0, 0, 30, 30), song, ["Bass"], true)
	_music = MusicPlayer.new()
	_music.ear = _man
	_scene.add_child(_music)
	if more.is_valid():
		more.call()
	root.add_child(_scene)
	await _frame()
	await _frame()


func _stop() -> void:
	_scene.queue_free()
	await _wait(0.05)


func _add_area(area_name: String, rect: Rect2, song: MusicSong, stems: Array, crossfade: bool) -> void:
	var area := MusicArea.new()
	area.name = area_name
	area.song = song
	area.playing = PackedStringArray(stems)
	area.crossfade = crossfade
	area.fade_time = 0.5
	area.position = rect.get_center()
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	var collision := CollisionShape2D.new()
	collision.shape = shape
	area.add_child(collision)
	_scene.add_child(area)


func _song() -> MusicSong:
	var song := MusicSong.new()
	song.bpm = BPM
	var stems: Array[MusicStem] = []
	for stem_name: String in ["Piano", "Bass", "Drums"]:
		var stem := MusicStem.new()
		stem.name = stem_name
		stem.stream = _tone(-1.0 if stem_name == "Bass" else 1.0)
		stems.append(stem)
	song.stems = stems
	var rules: Array[MusicEventRule] = []
	for event: StringName in [&"instant", &"beat", &"bar"]:
		var rule := MusicEventRule.new()
		rule.event = event
		rule.timing = rules.size() as MusicEventRule.Timing
		rule.fade_time = 0.2
		rule.adds = PackedStringArray(["Drums"])
		rules.append(rule)
	song.event_rules = rules
	return song


func _tone(side: float) -> AudioStreamWAV:
	var data := PackedByteArray()
	var count: int = int(SONG_LENGTH * RATE)
	# A frame more than the loop, as Godot reads one past it: without it each loop clicks.
	data.resize((count + 1) * 2)
	for index: int in count + 1:
		data.encode_s16(index * 2, int(side * 16000.0 * sin(TAU * 220.0 * index / RATE)))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = data
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_end = count
	return wav


func _level(stem_name: String) -> float:
	return _music.get_deck().level_of(stem_name)


## Where the song is, in s.
func _at() -> float:
	return _music.get_deck().position()


## A frame that takes as long as a real one, also with --fixed-fps: sound plays in real time.
func _frame() -> void:
	var from: int = Time.get_ticks_msec()
	await process_frame
	OS.delay_msec(maxi(FRAME_MSEC - (Time.get_ticks_msec() - from), 0))


func _wait(seconds: float) -> void:
	var until: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < until:
		await _frame()


func _play_to(seconds: float) -> void:
	while _at() < seconds:
		await _frame()


func _peak(capture: AudioEffectCapture) -> float:
	capture.clear_buffer()
	await _wait(0.1)
	var peak: float = 0.0
	for frame: Vector2 in capture.get_buffer(capture.get_frames_available()):
		peak = maxf(peak, absf(frame.x))
	return peak
