# Checks level 2's looks at its gates, as level 1's: gate A locking where phase 2 starts, and each lever's gate opening.
extends "res://tests/support/player_test.gd"

const SCENE_PATH: String = "res://scenes/levels/gluttony/level2.tscn"
const LEVEL1_PATH: String = "res://scenes/levels/lust/level1.tscn"
const TILE: float = 48.0
## On the floor of the room where phase 2 starts, and in the air over the new chimney's mouth next to it.
const ON_THE_LEDGE: Vector2i = Vector2i(218, 218)
const IN_THE_MOUTH: Vector2i = Vector2i(224, 216)
const AIR_FRAMES: int = 5
const START_FRAMES: int = 30
## Longer than a whole look, and than a death and the level starting over.
const LOOK_FRAMES: int = 240
const RESTART_FRAMES: int = 300
const REPLAY_FRAMES: int = 120
const CENTRE_TOLERANCE: float = 1.0
const FRAME_TOLERANCE: int = 2
const LOOKS: Dictionary[String, String] = {"Phase2Intro": "GateA", "GateAOpening": "GateA", "GateBOpening": "GateB"}
## Beelzebub's phase 2 offer: frames to wait for his talk or a line, choices answered at most, and the first refusal.
const TALK_FRAMES: int = 180
const MAX_CHOICES: int = 8
const REFUSE: int = 0


func _initialize() -> void:
	# The autoloads join the tree on the first frame.
	await process_frame
	var results: Array[bool] = []
	results.append(await _the_looks_are_level_1s())
	if results[0]:
		results.append(await _phase_2_starts_with_gate_a_locking())
		results.append(await _in_the_air_it_waits_for_the_floor())
		results.append(await _only_the_first_death_shows_it_again())
		for letter: String in ["A", "B"]:
			results.append(await _a_lever_shows_its_gate_opening_every_time(letter))
	finish(results)


func _the_looks_are_level_1s() -> bool:
	var level: Level = await _new_level()
	var level1: Node = (load(LEVEL1_PATH) as PackedScene).instantiate()
	var wrong: Array[String] = []
	for look: String in LOOKS:
		var cutscene: CameraCutscene = level.get_node_or_null("Cutscenes/" + look) as CameraCutscene
		if cutscene == null:
			wrong.append(look + " is missing")
			continue
		var model: CameraCutscene = level1.get_node("Cutscenes/%s" % ("Phase2Intro" if look == "Phase2Intro"
				else "GateBOpening")) as CameraCutscene
		# Not Replay Phase: level 1 stopped replaying (#352), level 2 replays once (_only_the_first_death_shows_it_again).
		for key: StringName in [&"return_time", &"zoom_out_to_travel", &"motion_blur", &"max_blur",
				&"replay_delay", &"skip_action", &"skip_delay", &"cuts_to_the_shots", &"lean_time", &"lean_distance",
				&"cut_zoom", &"close_in", &"close_in_time", &"settle_time", &"gate_shake"]:
			if cutscene.get(key) != model.get(key):
				wrong.append("%s %s" % [look, key])
		var shot: CameraShot = cutscene.get_child(0) as CameraShot
		for key: StringName in [&"travel_time", &"hold_time", &"keep_zoom"]:
			if shot.get(key) != model.get_child(0).get(key):
				wrong.append("%s %s" % [look, key])
		var gate: Gate = level.get_node("Gates/" + LOOKS[look]) as Gate
		var middle: Vector2 = gate.global_position + Vector2.UP * gate.height_tiles * TILE / 2.0
		if shot.get_view().get_center().distance_to(middle) > CENTRE_TOLERANCE:
			wrong.append(look + " is not on its gate")
		if look != "Phase2Intro" and not cutscene.event.is_empty():
			wrong.append(look + " plays only once")
	level1.free()
	await _remove(level)
	return report(wrong.is_empty(), "The looks at the gates are level 1's %s" % [wrong])


func _phase_2_starts_with_gate_a_locking() -> bool:
	var level: Level = await _new_level()
	var look: CameraCutscene = _look(level, "Phase2Intro")
	await wait_frames(START_FRAMES)
	var early: bool = look.is_playing()
	_put(level, ON_THE_LEDGE)
	var talked: bool = await _his_offer_refused(level, look)
	var gate: Gate = _gate(level, "A")
	var sliding: Array[int] = [0]
	var count: Callable = func() -> void: sliding[0] += int(gate.is_sliding())
	physics_frame.connect(count)
	var watched: Array[bool] = await _watch(look, gate)
	physics_frame.disconnect(count)
	var slide: int = roundi(GateUnlocker.SHOWN_SLIDE_TIME * Engine.physics_ticks_per_second)
	var again: bool = await wait_until(look.is_playing, START_FRAMES)
	var alive: bool = not level.player.is_dead()
	await _remove(level)
	return report(not early and talked and watched == [true, true, true, false] and alive and not again
			and absi(sliding[0] - slide) <= FRAME_TOLERANCE,
			"Phase 2's start: at the level's start %s; on the ledge Beelzebub's offer first, refused %s; then played, "
			% [early, talked] + "gate A open first, on the screen and shut at the end, open at the end %s; alive %s; "
			% [watched, alive] + "again %s; gate A slid shut in %d frames of %d" % [again, sliding[0], slide])


func _in_the_air_it_waits_for_the_floor() -> bool:
	var level: Level = await _new_level()
	var look: CameraCutscene = _look(level, "Phase2Intro")
	_put(level, IN_THE_MOUTH)
	await wait_frames(AIR_FRAMES)
	var reached: bool = _progress().has_event(&"gluttony_phase_2_reached")
	var in_the_air: bool = (look.is_playing() or look.was_seen()
			or (level.get_node(^"Beelzebub") as Asmodeus).is_talking())
	await _remove(level)
	return report(reached and not in_the_air,
			"In the air in the shaft's mouth: checkpoint reached %s, Beelzebub's talk or the look started %s"
			% [reached, in_the_air])


func _only_the_first_death_shows_it_again() -> bool:
	var level: Level = await _new_level()
	_put(level, ON_THE_LEDGE)
	await _his_offer_refused(level, _look(level, "Phase2Intro"))
	await _watch(_look(level, "Phase2Intro"), _gate(level, "A"))
	var shown: Array[Array] = []
	for death: int in 3:
		level = await _die(level)
		if level == null:
			return report(false, "The level did not start over")
		var look: CameraCutscene = _look(level, "Phase2Intro")
		shown.append(await _watch(look, _gate(level, "A"), REPLAY_FRAMES))
	await _remove(level)
	return report(shown[0] == [true, true, true, false] and not shown[1][0] and not shown[2][0],
			"Gate A locking shown again after deaths 1, 2 and 3: %s" % [shown])


func _a_lever_shows_its_gate_opening_every_time(letter: String) -> bool:
	var level: Level = await _new_level()
	var shown: Array[Array] = []
	for time: int in 3:
		var unlocker: GateUnlocker = level.get_node("GateUnlockers/Unlocker" + letter) as GateUnlocker
		level.player.global_position = unlocker.global_position
		level.player.reset_physics_interpolation()
		await wait_until_on_floor(level.player)
		unlocker.activate()
		shown.append(await _watch(_look(level, "Gate%sOpening" % letter), _gate(level, letter)))
		level = await _die(level)
		if level == null:
			return report(false, "The level did not start over")
	await _remove(level)
	var as_it_should: Array[bool] = [true, false, true, true]
	return report(shown.all(func(one: Array) -> bool: return one == as_it_should),
			"Lever %s, used in 3 lives: played, gate open at the start, on the screen, open at the end %s" % [letter, shown])


## Waits for look and through it: whether it played, the gate open as it started, shown on the screen's middle while
## the look stayed on it, and open at the end.
func _watch(look: CameraCutscene, gate: Gate, frames: int = START_FRAMES) -> Array[bool]:
	var arrived: Array[bool] = [false]
	if not await wait_until(look.is_playing, frames):
		return [false, gate.is_unlocked(), false, gate.is_unlocked()]
	var open_first: bool = gate.is_unlocked()
	look.shot_reached.connect(func(_shot: CameraShot) -> void:
		var middle: Vector2 = gate._shut_position + Vector2.UP * gate.height_tiles * TILE / 2.0
		var off: Vector2 = (middle - look.camera.global_position).abs() * look.camera.zoom.x
		var half: Vector2 = look.camera.get_viewport_rect().size / 2.0
		arrived[0] = off.x < half.x and off.y < half.y, CONNECT_ONE_SHOT)
	await wait_until(func() -> bool: return not look.is_playing(), LOOK_FRAMES)
	return [true, open_first, arrived[0], gate.is_unlocked()]


## Beelzebub says his phase 2 offer before look plays, and he refuses it: whether all of it happened, in that order.
func _his_offer_refused(level: Level, look: CameraCutscene) -> bool:
	var beelzebub: Asmodeus = level.get_node(^"Beelzebub") as Asmodeus
	var found: Array[DialogueBalloon] = []
	await wait_until(func() -> bool:
		if beelzebub.get_talking_cue() != "beelzebub_offer":
			return false
		for child: Node in beelzebub.get_children():
			if child is DialogueBalloon and (child as DialogueBalloon).dialogue_line != null:
				found.append(child)
				return true
		return false, TALK_FRAMES)
	if found.is_empty() or look.is_playing() or look.was_seen():
		return false
	# Weak, as the balloon goes when the talk ends.
	var balloon: WeakRef = weakref(found[0])
	found.clear()
	var ended: Array[bool] = [false]
	var refused: bool = false
	beelzebub.talk_ended.connect(func(_cue: String) -> void: ended[0] = true, CONNECT_ONE_SHOT)
	var at_a_choice: Callable = func() -> bool:
		var open: DialogueBalloon = balloon.get_ref() as DialogueBalloon
		return open != null and open.is_at_a_choice()
	for i: int in MAX_CHOICES:
		if ended[0] or balloon.get_ref() == null:
			break
		(balloon.get_ref() as DialogueBalloon).skip_to_the_next_choice()
		await wait_until(func() -> bool: return ended[0] or balloon.get_ref() == null or at_a_choice.call(),
				TALK_FRAMES)
		if ended[0] or not at_a_choice.call():
			break
		var line: DialogueLine = (balloon.get_ref() as DialogueBalloon).dialogue_line
		(balloon.get_ref() as DialogueBalloon).next(line.responses[REFUSE].next_id)
		refused = true
		await wait_until(func() -> bool:
			var open: DialogueBalloon = balloon.get_ref() as DialogueBalloon
			return ended[0] or open == null or open.dialogue_line != line, TALK_FRAMES)
	return refused and await wait_until(func() -> bool: return ended[0], TALK_FRAMES)


## He dies and the level starts over: its new copy, or null.
func _die(level: Level) -> Level:
	var old: int = level.get_instance_id()
	await wait_frames(2)
	level.player.die(&"test", &"test")
	await wait_until(func() -> bool: return current_scene != null and current_scene.get_instance_id() != old,
			RESTART_FRAMES)
	if current_scene == null or current_scene.get_instance_id() == old:
		return null
	await physics_frame
	return current_scene as Level


## A new copy of the level as the current scene, as F6 plays it, in a new game.
func _new_level() -> Level:
	_progress().reset()
	(root.get_node(^"/root/RunStats") as GameRunStats).reset()
	var level: Level = (load(SCENE_PATH) as PackedScene).instantiate() as Level
	root.add_child(level)
	current_scene = level
	await physics_frame
	return level


func _remove(level: Level) -> void:
	level.queue_free()
	await physics_frame
	await physics_frame


func _put(level: Level, cell: Vector2i) -> void:
	level.player.global_position = Vector2((cell.x + 0.5) * TILE, (cell.y + 1) * TILE)
	level.player.reset_physics_interpolation()


func _look(level: Level, look: String) -> CameraCutscene:
	return level.get_node("Cutscenes/" + look) as CameraCutscene


func _gate(level: Level, letter: String) -> Gate:
	return level.get_node("Gates/Gate" + letter) as Gate


func _progress() -> GameProgress:
	return root.get_node(^"/root/GameState") as GameProgress
