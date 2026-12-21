# Checks the glutton's sounds: the pour's sound starts Pour Lead before the stream, a charm cuts it,
# the spit is heard at the mouth and its splash where it lands, the bounce as the man is thrown, and
# each sound has its file and its bus.
extends "res://tests/support/player_test.gd"

const GLUTTON_SCENE: PackedScene = preload("res://scenes/characters/demon/glutton/glutton.tscn")
const POUR_SCENE: PackedScene = preload("res://scenes/characters/demon/glutton/vomit_pour.tscn")
const STATS_PATH: String = "res://scenes/characters/demon/glutton/glutton_stats.tres"
const SOUNDS: NodePath = ^"GluttonSounds"
const SOUND_FOLDER: String = "res://assets/audio/sfx/demons/glutton/"
const SPAWN_Y: float = -2.0
const FLOOR_HALF_WIDTH: float = 1000.0
const WAIT_FRAMES: int = 300
## Quick waits, so it vomits soon.
const QUICK_WAIT: float = 0.1
## The warning times the pour's lead is tried with: as the level has it, longer, and shorter than it.
const WARNING_TIMES: Array[float] = [0.5, 1.0, 0.25]
## How far off, in s, the skipped start of a short warning's sound may be.
const FROM_TOLERANCE: float = 0.05
## A pour long enough to charm it in, and one that ends by itself.
const LONG_POUR: float = 5.0
const SHORT_POUR: float = 0.3
## The charm, and the frame of a long warning it comes on, before the pour's sound is due.
const CHARM_TIME: float = 1.0
const CHARM_IN_WARNING_FRAME: int = 5
## Frames over a fade or a wait, for the sounds to answer.
const SPARE_FRAMES: int = 5
## A ledge whose top is at y = 0 and whose right end is just past a glutton's front at x = 0.
const LEDGE_RIGHT: float = 40.5
const LOWER_Y: float = 200.0
## Where the man stands, in the glutton's sight, for its spit to hit him.
const MAN_X: float = 300.0
## How far off, in px, a sound may be from where it should play.
const AT_TOLERANCE: float = 4.0
## How far off the man's body, in px, the splash of a spit that hits him may be: the spit's radius and
## a frame of its flight.
const ON_MAN_TOLERANCE: float = 32.0
## How high over the glutton the man is dropped, and the frames his bounces are counted over.
const DROP_Y: float = -500.0
const BOUNCE_FRAMES: int = 240
## The pour that lands for the splash, and the floor it lands on.
const POUR_FLOOR_Y: float = 120.0
## Each sound of the glutton: its emitter under GluttonSounds, its file and its bus.
const EMITTERS: Dictionary = {
	"Bounce": ["glutton_bounce.wav", &"GluttonBounce"],
	"Pour": ["glutton_puke_pour.wav", &"GluttonPour"],
	"Spit": ["glutton_spit.wav", &"GluttonSpit"],
	"SpitSplash": ["glutton_spit_splash.wav", &"GluttonSpitSplash"],
}
## The glutton's buses and where each sends.
const BUSES: Dictionary = {
	&"Glutton": &"Demon",
	&"GluttonBounce": &"Glutton",
	&"GluttonPour": &"Glutton",
	&"GluttonSplash": &"Glutton",
	&"GluttonSpit": &"Glutton",
	&"GluttonSpitSplash": &"Glutton",
}
## Real seconds for the last playbacks to end before the test quits, and for the pour's splash to
## ring out, over its 0.9 s.
const PLAYBACK_WAIT: float = 0.2
const RING_OUT_WAIT: float = 2.0


func _initialize() -> void:
	var results: Array[bool] = []
	results.append(await _the_pour_sound_starts_pour_lead_before_the_stream())
	results.append(await _a_charm_cuts_the_pour_sound_and_its_own_end_does_not())
	results.append(await _the_spit_is_heard_at_the_mouth_and_its_splash_where_it_lands())
	results.append(await _bouncing_on_it_is_heard_each_time())
	results.append(await _the_pour_splash_plays_where_the_stream_lands())
	results.append(_each_sound_has_its_file_and_its_bus())
	var until: int = Time.get_ticks_msec() + roundi(PLAYBACK_WAIT * 1000.0)
	while Time.get_ticks_msec() < until:
		await physics_frame
	finish(results)


## With the level's warning, a longer one and a shorter one, the sound starts Pour Lead before the
## stream; with the shorter, it starts with the warning, its first part skipped.
func _the_pour_sound_starts_pour_lead_before_the_stream() -> bool:
	var results: Array[bool] = []
	var notes: Array[String] = []
	for warning: float in WARNING_TIMES:
		var floors: Array[Node] = _make_ledge()
		var glutton: Glutton = await _spawn_glutton(_pouring_stats(warning, SHORT_POUR), 0)
		var sounds: GluttonSounds = glutton.get_node(SOUNDS) as GluttonSounds
		var lead: int = roundi(sounds.pour_lead * Engine.physics_ticks_per_second)
		var frame: Array[int] = [0]
		# The frames of the warning, the sound and the stream, and how far into it the sound started.
		var seen: Dictionary = {"warned": -1, "sound": -1, "poured": -1, "from": -1.0}
		glutton.state_changed.connect(func(_previous: Glutton.State, current: Glutton.State) -> void:
			if current == Glutton.State.WARNING and seen["warned"] < 0:
				seen["warned"] = frame[0]
			elif current == Glutton.State.POUR and seen["poured"] < 0:
				seen["poured"] = frame[0])
		sounds.pour.one_shot_played.connect(func(_at: Vector2, _side: float) -> void:
			if seen["sound"] < 0:
				seen["sound"] = frame[0]
				seen["from"] = sounds.pour.one_shot_player.get_playback_position())
		glutton.attacks = Glutton.ATTACK_POUR
		while (seen["poured"] as int) < 0 and frame[0] < WAIT_FRAMES:
			await physics_frame
			frame[0] += 1
		var warned: int = seen["warned"]
		var sound: int = seen["sound"]
		var poured: int = seen["poured"]
		var from: float = seen["from"]
		var due_from: float = maxf(lead - (glutton.stats.get_warning_frames() + 1), 0) \
				/ float(Engine.physics_ticks_per_second)
		# Where in the file the stream starts: Pour Lead, whatever the warning.
		var stream_at: float = from + (poured - sound) / float(Engine.physics_ticks_per_second)
		var ok: bool = warned >= 0 and sound >= warned and poured > sound \
				and absf(stream_at - sounds.pour_lead) <= FROM_TOLERANCE \
				and absf(from - due_from) <= FROM_TOLERANCE
		if due_from > 0.0:
			ok = ok and sound == warned
		results.append(ok)
		notes.append("warning %.2f s: sound %d frames after it, from %.2f s in; the stream starts %.2f s into the sound (Pour Lead %.2f)"
				% [warning, sound - warned, from, stream_at, sounds.pour_lead])
		floors.append(glutton)
		await _clear(floors)
	return report(not results.has(false), "Pour sound lead: " + "; ".join(notes))


## Charmed mid-pour, the sound fades out within Cut Fade and its volume comes back; charmed in a long
## warning, the coming sound never starts; a pour that ends by itself rings on.
func _a_charm_cuts_the_pour_sound_and_its_own_end_does_not() -> bool:
	# Mid-pour.
	var floors: Array[Node] = _make_ledge()
	var glutton: Glutton = await _spawn_glutton(_pouring_stats(0.5, LONG_POUR), 0)
	var sounds: GluttonSounds = glutton.get_node(SOUNDS) as GluttonSounds
	var player: AudioStreamPlayer2D = sounds.pour.one_shot_player
	var volume_db: float = sounds.pour.one_shot_volume_db
	glutton.attacks = Glutton.ATTACK_POUR
	await wait_until(func() -> bool: return glutton.get_state() == Glutton.State.POUR, WAIT_FRAMES)
	var playing_before: bool = player.playing
	glutton.charm(CHARM_TIME, glutton)
	await wait_frames(roundi(sounds.cut_fade * Engine.physics_ticks_per_second) + SPARE_FRAMES)
	var cut: bool = playing_before and not player.playing \
			and is_equal_approx(sounds.pour.one_shot_volume_db, volume_db)
	var mid_pour: String = "playing in the pour %s, stopped after the charm %s, volume back %s" \
			% [playing_before, not player.playing, is_equal_approx(sounds.pour.one_shot_volume_db,
			volume_db)]
	floors.append(glutton)
	await _clear(floors)
	# In a long warning, before the sound is due.
	floors = _make_ledge()
	glutton = await _spawn_glutton(_pouring_stats(1.0, LONG_POUR), 0)
	sounds = glutton.get_node(SOUNDS) as GluttonSounds
	var plays: Array[int] = [0]
	sounds.pour.one_shot_played.connect(func(_at: Vector2, _side: float) -> void: plays[0] += 1)
	glutton.attacks = Glutton.ATTACK_POUR
	await wait_until(func() -> bool: return glutton.get_state() == Glutton.State.WARNING,
			WAIT_FRAMES)
	await wait_frames(CHARM_IN_WARNING_FRAME)
	glutton.charm(CHARM_TIME, glutton)
	await wait_frames(sounds.get_pour_wait_frames() + SPARE_FRAMES)
	var never_started: bool = plays[0] == 0
	floors.append(glutton)
	await _clear(floors)
	# A pour that ends by itself.
	floors = _make_ledge()
	glutton = await _spawn_glutton(_pouring_stats(0.5, SHORT_POUR), 0)
	sounds = glutton.get_node(SOUNDS) as GluttonSounds
	player = sounds.pour.one_shot_player
	glutton.attacks = Glutton.ATTACK_POUR
	await wait_until(func() -> bool: return glutton.get_state() == Glutton.State.POUR, WAIT_FRAMES)
	await wait_until(func() -> bool: return glutton.get_state() != Glutton.State.POUR, WAIT_FRAMES)
	var rings_on: bool = player.playing
	floors.append(glutton)
	await _clear(floors)
	return report(cut and never_started and rings_on,
			"Charmed mid-pour: %s; charmed in the warning, sound started %s; own end, rings on %s"
			% [mid_pour, not never_started, rings_on])


## Spat with no man in sight, at its own feet, and at the man: the spit at the mouth, once, and the
## splash where the spit lands, once.
func _the_spit_is_heard_at_the_mouth_and_its_splash_where_it_lands() -> bool:
	var ground: StaticBody2D = make_platform(-FLOOR_HALF_WIDTH, FLOOR_HALF_WIDTH)
	var stats: GluttonStats = _standing_stats()
	stats.sight_distance = 1.0
	var glutton: Glutton = await _spawn_glutton(stats, 0)
	var floor_case: Dictionary = await _spit_and_listen(glutton,
			Rect2(glutton.global_position, Vector2.ZERO))
	glutton.queue_free()
	await physics_frame
	glutton = await _spawn_glutton(_standing_stats(), 0)
	var man: Player = await spawn_on_floor(Vector2(MAN_X, SPAWN_Y))
	await physics_frame
	var size: Vector2 = body_size(man)
	var man_case: Dictionary = await _spit_and_listen(glutton,
			Rect2(man.global_position - Vector2(size.x / 2.0, size.y), size))
	var ok: bool = _spit_case_ok(floor_case, false, AT_TOLERANCE) \
			and _spit_case_ok(man_case, true, ON_MAN_TOLERANCE)
	await _clear([ground, glutton, man])
	return report(ok, "Spit at its feet: %s; spit at the man: %s"
			% [_spit_case_text(floor_case), _spit_case_text(man_case)])


## Makes glutton spit, aimed inside target, and listens to its spit and splash until it is gone.
func _spit_and_listen(glutton: Glutton, target: Rect2) -> Dictionary:
	var sounds: GluttonSounds = glutton.get_node(SOUNDS) as GluttonSounds
	var heard: Dictionary = {"spits": [], "splashes": [], "landed": [], "on_man": false,
			"mouth": glutton.get_mouth_position(), "target": target}
	var on_spit: Callable = func(at: Vector2, _side: float) -> void: (heard["spits"] as Array).append(at)
	var on_splash: Callable = func(at: Vector2, _side: float) -> void:
		(heard["splashes"] as Array).append(at)
	sounds.spit.one_shot_played.connect(on_spit)
	sounds.spit_splash.one_shot_played.connect(on_splash)
	var lumps: Array[VomitSpit] = []
	var catch_lump: Callable = func(lump: VomitSpit) -> void:
		lumps.append(lump)
		lump.landed.connect(func(at: Vector2, on_man: bool) -> void:
			(heard["landed"] as Array).append(at)
			heard["on_man"] = on_man)
	glutton.spat.connect(catch_lump)
	glutton.spit()
	await wait_until(func() -> bool: return not (heard["landed"] as Array).is_empty(), WAIT_FRAMES)
	await wait_frames(SPARE_FRAMES)
	sounds.spit.one_shot_played.disconnect(on_spit)
	sounds.spit_splash.one_shot_played.disconnect(on_splash)
	glutton.spat.disconnect(catch_lump)
	return heard


func _spit_case_ok(heard: Dictionary, on_man: bool, tolerance: float) -> bool:
	var spits: Array = heard["spits"]
	var splashes: Array = heard["splashes"]
	var landed: Array = heard["landed"]
	if spits.size() != 1 or splashes.size() != 1 or landed.size() != 1:
		return false
	var splash: Vector2 = splashes[0]
	return (spits[0] as Vector2).distance_to(heard["mouth"]) <= AT_TOLERANCE \
			and splash.distance_to(landed[0]) <= 0.01 \
			and _distance_to(splash, heard["target"]) <= tolerance and heard["on_man"] == on_man


## How far point is from rect, in px; 0 inside it.
func _distance_to(point: Vector2, rect: Rect2) -> float:
	return point.distance_to(point.clamp(rect.position, rect.end))


func _spit_case_text(heard: Dictionary) -> String:
	var spits: Array = heard["spits"]
	var splashes: Array = heard["splashes"]
	return "%d spit sounds %s (mouth %s), %d splashes %s (aimed at %s), on the man %s" % [spits.size(),
			spits, heard["mouth"], splashes.size(), splashes, heard["target"], heard["on_man"]]


## Dropped onto it, the man bounces on it again and again: one bounce sound each time it throws him.
func _bouncing_on_it_is_heard_each_time() -> bool:
	var ground: StaticBody2D = make_platform(-FLOOR_HALF_WIDTH, FLOOR_HALF_WIDTH)
	var stats: GluttonStats = _standing_stats()
	stats.sight_distance = 1.0
	var glutton: Glutton = await _spawn_glutton(stats, 0)
	var sounds: GluttonSounds = glutton.get_node(SOUNDS) as GluttonSounds
	var throws: Array[int] = [0]
	var plays: Array[Vector2] = []
	(glutton.get_node(^"%BouncePad") as BouncePad).touched.connect(
			func(_man: Player) -> void: throws[0] += 1)
	sounds.bounce.one_shot_played.connect(func(at: Vector2, _side: float) -> void: plays.append(at))
	var man: Player = spawn_player(Vector2(0.0, DROP_Y))
	await wait_frames(BOUNCE_FRAMES)
	var at_its_top: bool = not plays.is_empty() \
			and plays[0].distance_to(sounds.bounce.global_position) <= AT_TOLERANCE
	await _clear([ground, glutton, man])
	return report(throws[0] >= 2 and plays.size() == throws[0] and at_its_top,
			"Bouncing for %d frames: thrown %d times, %d bounce sounds, at its top %s"
			% [BOUNCE_FRAMES, throws[0], plays.size(), at_its_top])


## The pour's own Sound plays the splash scene's one-shot where the stream lands, on the landing step.
func _the_pour_splash_plays_where_the_stream_lands() -> bool:
	var ground: StaticBody2D = make_platform(-FLOOR_HALF_WIDTH, FLOOR_HALF_WIDTH, POUR_FLOOR_Y)
	var stats: GluttonStats = _standing_stats()
	stats.pour_sp_per_second = 0.0
	var pour: VomitPour = POUR_SCENE.instantiate() as VomitPour
	root.add_child(pour)
	var sound: VomitPourSound = pour.get_node(^"Sound") as VomitPourSound
	var emitter: SoundEmitter = null
	for child: Node in sound.get_children():
		if child is SoundEmitter:
			emitter = child as SoundEmitter
	var plays: Array[Vector2] = []
	var hits: Array[Vector2] = []
	if emitter != null:
		emitter.one_shot_played.connect(func(at: Vector2, _side: float) -> void: plays.append(at))
	sound.splashed.connect(func(at: Vector2, _surface: VomitPourSound.Surface) -> void: hits.append(at))
	await physics_frame
	pour.start(stats, 1.0)
	await wait_until(func() -> bool: return not hits.is_empty(), WAIT_FRAMES)
	var ok: bool = emitter != null and plays.size() == 1 and hits.size() == 1 \
			and plays[0].distance_to(hits[0]) <= 0.01 \
			and plays[0].distance_to(Vector2(stats.pour_reach, POUR_FLOOR_Y)) <= AT_TOLERANCE
	var has_emitter: bool = emitter != null
	pour.stop()
	# Its splash rings out in real time, which the frames here outrun.
	var until: int = Time.get_ticks_msec() + roundi(RING_OUT_WAIT * 1000.0)
	while is_instance_valid(sound) and Time.get_ticks_msec() < until:
		await physics_frame
	var sound_gone: bool = not is_instance_valid(sound)
	ground.queue_free()
	await physics_frame
	return report(ok, "Pour splash: emitter %s, %d splash sounds at %s for %d hits at %s; the sound node gone after %s"
			% [has_emitter, plays.size(), plays, hits.size(), hits, sound_gone])


## Each emitter of GluttonSounds and the pour's splash scene: its file, its bus, plays only when told;
## the buses exist and send where they should.
func _each_sound_has_its_file_and_its_bus() -> bool:
	var wrong: Array[String] = []
	var glutton: Glutton = GLUTTON_SCENE.instantiate() as Glutton
	for emitter_name: String in EMITTERS:
		var emitter: SoundEmitter = glutton.get_node(SOUNDS).get_node(emitter_name) as SoundEmitter
		var file: String = SOUND_FOLDER + (EMITTERS[emitter_name][0] as String)
		if emitter == null or emitter.one_shots == null or emitter.one_shots.resource_path != file \
				or emitter.one_shot_player.bus != EMITTERS[emitter_name][1] \
				or emitter.plays_on_its_own or emitter.loop != null:
			wrong.append(emitter_name)
	if not (glutton.get_node(SOUNDS).get_node(^"SpitSplash") as Node2D).top_level:
		wrong.append("SpitSplash not Top Level")
	glutton.free()
	var pour: VomitPour = POUR_SCENE.instantiate() as VomitPour
	var sound: VomitPourSound = pour.get_node(^"Sound") as VomitPourSound
	if sound.pour_sound != null:
		wrong.append("the pour's Pour Sound is set")
	var splash: SoundEmitter = sound.splash_sound.instantiate() as SoundEmitter \
			if sound.splash_sound != null else null
	if splash == null or splash.one_shots == null \
			or splash.one_shots.resource_path != SOUND_FOLDER + "glutton_puke_splash.wav" \
			or splash.one_shot_player.bus != &"GluttonSplash" or splash.loop != null:
		wrong.append("the pour's Splash Sound")
	if splash != null:
		splash.free()
	pour.free()
	for bus: StringName in BUSES:
		var index: int = AudioServer.get_bus_index(bus)
		if index < 0 or AudioServer.get_bus_send(index) != BUSES[bus]:
			wrong.append("bus %s" % bus)
	return report(wrong.is_empty(), "Files and buses: %d emitters, %d buses, wrong: %s"
			% [EMITTERS.size(), BUSES.size(), wrong])


func _standing_stats() -> GluttonStats:
	var stats: GluttonStats = (load(STATS_PATH) as GluttonStats).duplicate() as GluttonStats
	stats.patrol_width = 0.0
	return stats


## Stats for a glutton that stands where it is put and pours soon, with warning and pour_time.
func _pouring_stats(warning: float, pour_time: float) -> GluttonStats:
	var stats: GluttonStats = _standing_stats()
	stats.sight_distance = 1.0
	stats.pour_interval_min = QUICK_WAIT
	stats.pour_interval_max = QUICK_WAIT
	stats.warning_time = warning
	stats.pour_time = pour_time
	stats.pour_sp_per_second = 0.0
	return stats


## A ledge whose top is at y = 0 and whose right end is LEDGE_RIGHT, over a lower floor.
func _make_ledge() -> Array[Node]:
	return [make_platform(-FLOOR_HALF_WIDTH, LEDGE_RIGHT),
			make_platform(-FLOOR_HALF_WIDTH, FLOOR_HALF_WIDTH, LOWER_Y)]


## A glutton at x = 0, facing right, with stats and attacks, once it has landed.
func _spawn_glutton(stats: GluttonStats, attacks: int) -> Glutton:
	var glutton: Glutton = GLUTTON_SCENE.instantiate() as Glutton
	glutton.stats = stats
	glutton.attacks = attacks
	glutton.position = Vector2(0.0, SPAWN_Y)
	root.add_child(glutton)
	await wait_until(glutton.is_on_floor)
	return glutton


## Takes out what a case made, and every spit, puddle and pour left in root, at the end of the frame.
func _clear(nodes: Array[Node]) -> void:
	for child: Node in root.get_children():
		if child is VomitSpit or child is VomitPuddle or child is VomitPour or child is VomitPourSound:
			nodes.append(child)
	for node: Node in nodes:
		if is_instance_valid(node):
			node.queue_free()
	await physics_frame
