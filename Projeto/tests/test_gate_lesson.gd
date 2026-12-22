# Checks the lesson that a gate shuts again: the first death after a statue opened one, the camera shows it shut, once.
extends "res://tests/support/player_test.gd"

const CAMERA_SCENE: PackedScene = preload("res://scenes/others/camera/game_camera.tscn")
const GATE_SCENE: PackedScene = preload("res://scenes/objects/gates/gate.tscn")
const UNLOCKER_SCENE: PackedScene = preload("res://scenes/objects/gates/gate_unlocker.tscn")
## Frames past the lesson's delay for it to start.
const LESSON_FRAMES: int = 120

var _progress: GameProgress
var _camera: GameCamera
var _player: Player


func _initialize() -> void:
	await process_frame
	_progress = root.get_node(^"GameState") as GameProgress
	_progress.forget_event(GateUnlocker.LESSON_EVENT)
	(root.get_node(^"RunStats") as GameRunStats).set_log_path("")
	(root.get_node(^"RunStats") as GameRunStats).set_events_path("")
	(root.get_node(^"RunStats") as GameRunStats).enter(&"a_level", 1)
	make_platform(-3000.0, 3000.0)
	_player = await spawn_on_floor(Vector2.ZERO)
	_camera = CAMERA_SCENE.instantiate() as GameCamera
	_camera.player = _player
	root.add_child(_camera)
	_camera.make_current()
	var results: Array[bool] = []
	results.append(await _after_a_death_the_gate_it_opened_shows_shut_once())
	finish(results)


func _after_a_death_the_gate_it_opened_shows_shut_once() -> bool:
	var first: Node2D = _add_level()
	var unlocker: GateUnlocker = first.get_node(^"Unlocker") as GateUnlocker
	await wait_frames(5)
	unlocker.activate()
	await wait_until(func() -> bool: return not CameraCutscene.holds_the_game(self) and (first.get_node(^"Gate") as Gate).is_unlocked())
	await wait_frames(5)
	first.queue_free()
	await physics_frame
	# The death: counted, and the level comes back with the gate shut.
	(root.get_node(^"RunStats") as GameRunStats).record_death(&"test")
	var second: Node2D = _add_level()
	var gate: Gate = second.get_node(^"Gate") as Gate
	var seen_open: Array[bool] = [false]
	var seen_paused: Array[bool] = [false]
	var started: bool = await wait_until(func() -> bool:
		seen_open[0] = seen_open[0] or gate.is_unlocked()
		seen_paused[0] = seen_paused[0] or root.get_tree().paused
		return _progress.has_event(GateUnlocker.LESSON_EVENT), LESSON_FRAMES)
	await wait_until(func() -> bool: return not CameraCutscene.holds_the_game(self))
	await wait_frames(int((gate.slide_time + 0.2) * Engine.physics_ticks_per_second))
	var shut: bool = not gate.is_unlocked()
	var free: bool = not _player._movement_modifiers.has(CameraCutscene.SOURCE)
	second.queue_free()
	await physics_frame
	# Another death: it is taught, so the level comes back as it is.
	(root.get_node(^"RunStats") as GameRunStats).record_death(&"test")
	var third: Node2D = _add_level()
	var again: bool = false
	for frame: int in LESSON_FRAMES:
		await physics_frame
		again = again or root.get_tree().paused or (third.get_node(^"Gate") as Gate).is_unlocked()
	third.queue_free()
	return report(started and seen_open[0] and seen_paused[0] and shut and free and not again,
			"Gate lesson: played %s, gate shown open %s and the level waited %s, shut after %s, the man free after %s, played again %s"
			% [started, seen_open[0], seen_paused[0], shut, free, again])


## The same level each time, as after a death: a gate and the statue that opens it.
func _add_level() -> Node2D:
	var level: Node2D = Node2D.new()
	level.name = &"Level"
	var gate: Gate = GATE_SCENE.instantiate() as Gate
	gate.name = &"Gate"
	gate.position = Vector2(1200.0, 0.0)
	level.add_child(gate)
	var unlocker: GateUnlocker = UNLOCKER_SCENE.instantiate() as GateUnlocker
	unlocker.name = &"Unlocker"
	unlocker.gates = [gate]
	unlocker.position = Vector2(200.0, 0.0)
	level.add_child(unlocker)
	root.add_child(level)
	return level
