# Checks the cutscene a statue makes for itself: the camera shows its gates, and the level waits.
extends "res://tests/support/player_test.gd"

const CAMERA_SCENE: PackedScene = preload("res://scenes/others/camera/game_camera.tscn")
const GATE_SCENE: PackedScene = preload("res://scenes/objects/gates/gate.tscn")
const UNLOCKER_SCENE: PackedScene = preload("res://scenes/objects/gates/gate_unlocker.tscn")
const GATE_X: float = 1400.0


## Counts the physics frames it runs: none while the level is paused.
class Ticker extends Node:
	var ticks: int = 0

	func _physics_process(_delta: float) -> void:
		ticks += 1


func _initialize() -> void:
	make_platform(-3000.0, 3000.0)
	var results: Array[bool] = []
	results.append(await _with_no_cutscene_it_shows_its_gate_and_the_level_waits())
	results.append(await _with_no_camera_it_opens_at_once())
	finish(results)


func _with_no_cutscene_it_shows_its_gate_and_the_level_waits() -> bool:
	var player: Player = await spawn_on_floor(Vector2.ZERO)
	var camera: GameCamera = CAMERA_SCENE.instantiate() as GameCamera
	camera.player = player
	root.add_child(camera)
	camera.make_current()
	var gate: Gate = _add_gate()
	var unlocker: GateUnlocker = UNLOCKER_SCENE.instantiate() as GateUnlocker
	unlocker.gates = [gate]
	root.add_child(unlocker)
	var ticker: Ticker = Ticker.new()
	root.add_child(ticker)
	await wait_frames(10)
	unlocker.activate()
	await physics_frame
	var cutscene: CameraCutscene = _cutscene_of(unlocker)
	var playing: bool = cutscene != null and cutscene.is_playing()
	var held: bool = root.get_tree().paused and CameraCutscene.holds_the_game(self)
	var ticks: int = ticker.ticks
	var unlocked_at_the_gate: Array[bool] = [false]
	var ticks_at_the_gate: Array[int] = [-1]
	if cutscene != null:
		cutscene.shot_reached.connect(func(_shot: CameraShot) -> void:
			ticks_at_the_gate[0] = ticker.ticks
			unlocked_at_the_gate[0] = camera.global_position.distance_to(gate.shut_rect().get_center()) < 400.0,
			CONNECT_ONE_SHOT)
	var ended: bool = cutscene != null and await wait_until(func() -> bool: return not cutscene.is_playing())
	var still: bool = ticks_at_the_gate[0] == ticks
	await wait_frames(5)
	var back: bool = not root.get_tree().paused and ticker.ticks > ticks and not CameraCutscene.holds_the_game(self)
	var open: bool = gate.is_unlocked()
	var passed: bool = playing and held and still and ended and open and back and unlocked_at_the_gate[0]
	for node: Node in [camera, gate, unlocker, ticker]:
		node.queue_free()
	await remove_player(player)
	return report(passed, "Statue with no cutscene: plays one %s, level paused %s and still %s, camera at the gate %s, "
			% [playing, held, still, unlocked_at_the_gate[0]]
			+ "gate open %s, level back after %s" % [open, back])


func _with_no_camera_it_opens_at_once() -> bool:
	var gate: Gate = _add_gate()
	var unlocker: GateUnlocker = UNLOCKER_SCENE.instantiate() as GateUnlocker
	unlocker.gates = [gate]
	root.add_child(unlocker)
	await physics_frame
	unlocker.activate()
	await physics_frame
	var open: bool = gate.is_unlocked()
	var passed: bool = open and not root.get_tree().paused and _cutscene_of(unlocker) == null
	gate.queue_free()
	unlocker.queue_free()
	return report(passed, "Statue with no camera: opens at once %s, level not paused %s" % [open, not root.get_tree().paused])


func _add_gate() -> Gate:
	var gate: Gate = GATE_SCENE.instantiate() as Gate
	gate.position = Vector2(GATE_X, 0.0)
	root.add_child(gate)
	return gate


func _cutscene_of(unlocker: GateUnlocker) -> CameraCutscene:
	for child: Node in unlocker.get_children():
		if child is CameraCutscene:
			return child as CameraCutscene
	return null
