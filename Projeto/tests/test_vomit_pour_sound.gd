# Checks the pour's sound: the splash comes on the frame the stream lands, at what it lands on,
# again as what it lands on changes, and its loops follow the stream and fade out after it is gone.
extends "res://tests/support/player_test.gd"

const POUR_SCENE: PackedScene = preload("res://scenes/characters/demon/glutton/vomit_pour.tscn")
const EMITTER_SCENE: PackedScene = preload("res://scenes/others/ambience/sound_emitter.tscn")
const STATS_PATH: String = "res://scenes/characters/demon/glutton/glutton_stats.tres"
## A low floor and a high one, under the mouth: the higher the fall, the later the splash.
const FLOOR_HEIGHTS: Array[float] = [120.0, 600.0]
const FLOOR_Y: float = 300.0
const WAIT_FRAMES: int = 240
## How far off, in px, the splash may be from the top of what the stream lands on.
const TOLERANCE: float = 0.5
## How far above the floor, in px, the stream must land to be on the man's head.
const HEAD_ABOVE_FLOOR: float = 20.0
## The silent sounds of the test emitters: their rate and lengths, in s.
const SILENT_RATE: int = 22050
const LOOP_LENGTH: float = 1.0
const ONE_SHOT_LENGTH: float = 0.1
## Frames over the fades, for the emitters to answer.
const SPARE_FRAMES: int = 5
## Real seconds for the last playbacks, up to the 0.9 s splash, to end before the test quits.
const PLAYBACK_WAIT: float = 1.2
## Real seconds the test gives a one-shot to finish, over its frames, before it calls the sound leaked.
const REAL_WAIT: float = 1.0


func _initialize() -> void:
	var results: Array[bool] = []
	results.append(await _the_splash_comes_as_the_stream_lands())
	results.append(await _it_splashes_again_as_the_man_steps_in_and_out())
	results.append(await _its_loops_follow_the_stream_and_outlive_it())
	var until: int = Time.get_ticks_msec() + roundi(PLAYBACK_WAIT * 1000.0)
	while Time.get_ticks_msec() < until:
		await physics_frame
	finish(results)


func _the_splash_comes_as_the_stream_lands() -> bool:
	var stats: GluttonStats = _harmless_stats()
	var results: Array[bool] = []
	var notes: Array[String] = []
	for floor_y: float in FLOOR_HEIGHTS:
		var ground: StaticBody2D = make_platform(-1000.0, 1000.0, floor_y)
		var pour: VomitPour = POUR_SCENE.instantiate() as VomitPour
		root.add_child(pour)
		var sound: VomitPourSound = pour.get_node("Sound") as VomitPourSound
		# Whether the front was down after the step before; each hit, and whether it came on the
		# step the front first came down.
		var before: Array[bool] = [false]
		var hits: Array[Dictionary] = []
		sound.splashed.connect(func(at: Vector2, surface: VomitPourSound.Surface) -> void:
			hits.append({"at": at, "surface": surface,
					"first": pour.get_front() >= pour.get_length() and not before[0]}))
		await physics_frame
		pour.start(stats, 1.0)
		var frames: int = 0
		while hits.is_empty() and frames < WAIT_FRAMES:
			await physics_frame
			before[0] = pour.get_front() >= pour.get_length()
			frames += 1
		var ok: bool = hits.size() == 1
		if ok:
			var hit: Dictionary = hits[0]
			var at: Vector2 = hit["at"]
			ok = (hit["first"] as bool) and hit["surface"] == VomitPourSound.Surface.FLOOR \
					and at.distance_to(Vector2(stats.pour_reach, floor_y)) <= TOLERANCE
			notes.append("%.0f px: splash after %.2f s at %s, %s"
					% [floor_y, frames / float(Engine.physics_ticks_per_second), at,
					"on the landing step" if hit["first"] else "NOT on the landing step"])
		else:
			notes.append("%.0f px: %d splashes" % [floor_y, hits.size()])
		results.append(ok)
		pour.queue_free()
		ground.queue_free()
		await wait_frames(SPARE_FRAMES)
	return report(not results.has(false), "Splash as the stream lands: " + "; ".join(notes))


func _it_splashes_again_as_the_man_steps_in_and_out() -> bool:
	var stats: GluttonStats = _harmless_stats()
	var ground: StaticBody2D = make_platform(-1000.0, 1000.0, FLOOR_Y)
	var pour: VomitPour = POUR_SCENE.instantiate() as VomitPour
	root.add_child(pour)
	var sound: VomitPourSound = pour.get_node("Sound") as VomitPourSound
	var hits: Array[Dictionary] = []
	sound.splashed.connect(func(at: Vector2, surface: VomitPourSound.Surface) -> void:
		hits.append({"at": at, "surface": surface}))
	await physics_frame
	pour.start(stats, 1.0)
	await wait_until(func() -> bool: return hits.size() >= 1, WAIT_FRAMES)
	var man: Player = spawn_player(Vector2(stats.pour_reach, FLOOR_Y - 2.0))
	await wait_until(func() -> bool: return hits.size() >= 2, WAIT_FRAMES)
	remove_player(man)
	await wait_until(func() -> bool: return hits.size() >= 3, WAIT_FRAMES)
	pour.queue_free()
	ground.queue_free()
	await wait_frames(SPARE_FRAMES)
	var seen: Array[String] = []
	for hit: Dictionary in hits:
		seen.append("%s at y %.0f" % [VomitPourSound.Surface.keys()[hit["surface"]], (hit["at"] as Vector2).y])
	var ok: bool = hits.size() == 3 \
			and hits[0]["surface"] == VomitPourSound.Surface.FLOOR \
			and hits[1]["surface"] == VomitPourSound.Surface.MAN \
			and (hits[1]["at"] as Vector2).y < FLOOR_Y - HEAD_ABOVE_FLOOR \
			and hits[2]["surface"] == VomitPourSound.Surface.FLOOR \
			and absf((hits[2]["at"] as Vector2).y - FLOOR_Y) <= TOLERANCE
	return report(ok, "Floor, man steps in, man leaves: splashes %s" % ", ".join(seen))


func _its_loops_follow_the_stream_and_outlive_it() -> bool:
	var stats: GluttonStats = _harmless_stats()
	var ground: StaticBody2D = make_platform(-1000.0, 1000.0, FLOOR_Y)
	var pour: VomitPour = POUR_SCENE.instantiate() as VomitPour
	var sound: VomitPourSound = pour.get_node("Sound") as VomitPourSound
	sound.pour_sound = _emitter_scene()
	sound.splash_sound = _emitter_scene()
	root.add_child(pour)
	var mouth: SoundEmitter = sound.get("_pour_emitter") as SoundEmitter
	var splash: SoundEmitter = sound.get("_splash_emitter") as SoundEmitter
	var gushes: Array[int] = [0]
	var hits: Array[int] = [0]
	mouth.one_shot_played.connect(func(_at: Vector2, _side: float) -> void: gushes[0] += 1)
	splash.one_shot_played.connect(func(_at: Vector2, _side: float) -> void: hits[0] += 1)
	var fade_frames: int = ceili(sound.fade_out * Engine.physics_ticks_per_second) + SPARE_FRAMES
	await physics_frame
	var left_it: bool = sound.get_parent() == root
	pour.start(stats, 1.0)
	await physics_frame
	var mouth_on: bool = mouth.enabled and gushes[0] == 1 and not splash.enabled
	var landed: bool = await wait_until(func() -> bool: return hits[0] >= 1, WAIT_FRAMES)
	var splash_on: bool = landed and splash.enabled \
			and splash.global_position.distance_to(Vector2(stats.pour_reach, FLOOR_Y)) <= TOLERANCE
	var pour_gone: Array[bool] = [false]
	var sound_gone: Array[bool] = [false]
	pour.tree_exited.connect(func() -> void: pour_gone[0] = true)
	sound.tree_exited.connect(func() -> void: sound_gone[0] = true)
	pour.stop()
	var mouth_off: bool = await wait_until(func() -> bool: return not mouth.enabled, fade_frames)
	var gone: bool = await _wait_for(pour_gone, WAIT_FRAMES)
	var heard_after: bool = gone and not sound_gone[0] and splash.enabled
	var freed: bool = await _wait_for(sound_gone, fade_frames)
	ground.queue_free()
	await wait_frames(SPARE_FRAMES)
	return report(left_it and mouth_on and splash_on and mouth_off and heard_after and freed,
			"Loops: left the pour %s; mouth on with one gush %s; splash on at the landing %s; mouth off"
			% [left_it, mouth_on, splash_on]
			+ " after stop %s; splash still heard as the pour is gone %s; freed after its fade %s"
			% [mouth_off, heard_after, freed])


## Waits until flag[0] is true, for frames physics frames and Real Wait seconds of real time at least:
## a one-shot's player plays in real time, which runs slower than this test's frames.
func _wait_for(flag: Array[bool], frames: int) -> bool:
	var until: int = Time.get_ticks_msec() + roundi(REAL_WAIT * 1000.0)
	var frame: int = 0
	while not flag[0] and (frame < frames or Time.get_ticks_msec() < until):
		await physics_frame
		frame += 1
	return flag[0]


## The stats, with a stream that takes no SP, so the man lives through every case.
func _harmless_stats() -> GluttonStats:
	var stats: GluttonStats = (load(STATS_PATH) as GluttonStats).duplicate() as GluttonStats
	stats.pour_sp_per_second = 0.0
	return stats


## A SoundEmitter scene with a silent loop and a silent one-shot, as a pour's slot takes.
func _emitter_scene() -> PackedScene:
	var emitter: SoundEmitter = EMITTER_SCENE.instantiate() as SoundEmitter
	emitter.loop = _silence(LOOP_LENGTH)
	emitter.one_shots = _silence(ONE_SHOT_LENGTH)
	var scene: PackedScene = PackedScene.new()
	scene.pack(emitter)
	emitter.free()
	return scene


func _silence(seconds: float) -> AudioStreamWAV:
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SILENT_RATE
	var data: PackedByteArray = PackedByteArray()
	data.resize(roundi(seconds * SILENT_RATE) * 2)
	wav.data = data
	return wav
