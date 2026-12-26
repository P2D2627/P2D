# Checks the cutscene a statue makes for itself: the camera shows its gates, and the level waits.
extends "res://tests/support/player_test.gd"

const CAMERA_SCENE: PackedScene = preload("res://scenes/others/camera/game_camera.tscn")
const GATE_SCENE: PackedScene = preload("res://scenes/objects/gates/gate.tscn")
const UNLOCKER_SCENE: PackedScene = preload("res://scenes/objects/gates/gate_unlocker.tscn")
const GATE_X: float = 1400.0
const LEVEL3_SCENE: String = "res://scenes/levels/greed/level3.tscn"
const SETTLE_FRAMES: int = 120
const WATCH_FRAMES: int = 240
const FRAME_TOLERANCE: int = 2
const CHANGE: int = 5000


## Counts the physics frames it runs: none while the level is paused.
class Ticker extends Node:
	var ticks: int = 0

	func _physics_process(_delta: float) -> void:
		ticks += 1


func _initialize() -> void:
	await process_frame
	root.size = Vector2i(int(ProjectSettings.get_setting("display/window/size/viewport_width")),
			int(ProjectSettings.get_setting("display/window/size/viewport_height")))
	await process_frame
	var floor_body: StaticBody2D = make_platform(-3000.0, 3000.0)
	var results: Array[bool] = []
	results.append(await _with_no_cutscene_it_shows_its_gate_and_the_level_waits())
	results.append(await _with_no_camera_it_opens_at_once())
	results.append(await _only_a_gate_whole_on_the_screen_opens_with_no_cut())
	floor_body.queue_free()
	await physics_frame
	for number: int in [1, 2, 3]:
		results.append(await _a_paid_toll_of_level_3_opens_with_no_cut(number))
		results.append(await _a_paid_toll_of_level_3_opens_with_no_cut(number, CHANGE))
	finish(results)


func _only_a_gate_whole_on_the_screen_opens_with_no_cut() -> bool:
	var player: Player = await spawn_on_floor(Vector2.ZERO)
	var camera: GameCamera = CAMERA_SCENE.instantiate() as GameCamera
	camera.player = player
	root.add_child(camera)
	camera.make_current()
	await wait_frames(SETTLE_FRAMES)
	var edge: float = camera.global_position.x + root.get_visible_rect().size.x / camera.zoom.x / 2.0
	var whole: Array = await _use_a_lever(camera, edge - 2.0 * Gate.TILE)
	var cut_off: Array = await _use_a_lever(camera, edge)
	camera.queue_free()
	await remove_player(player)
	return report(whole[0] and not whole[1] and not whole[2] and whole[4] == 0.0 and _is_the_shown_slide(whole[3])
			and not cut_off[0] and cut_off[1] and cut_off[2] and cut_off[4] > 0.0 and _is_the_shown_slide(cut_off[3]),
			("[Open at once, cutscene made, camera taken or level paused, frames sliding, most trauma]: a gate whole on the "
			+ "screen %s, one the screen's edge cuts %s") % [whole, cut_off])


func _use_a_lever(camera: GameCamera, gate_x: float) -> Array:
	var gate: Gate = _add_gate(gate_x)
	var unlocker: GateUnlocker = UNLOCKER_SCENE.instantiate() as GateUnlocker
	unlocker.gates = [gate]
	root.add_child(unlocker)
	await physics_frame
	unlocker.activate()
	var at_once: bool = gate.is_unlocked()
	var seen: Array = await _watch_the_slide(gate, camera)
	var made: bool = _cutscene_of(unlocker) != null
	gate.queue_free()
	unlocker.queue_free()
	await wait_frames(SETTLE_FRAMES)
	return [at_once, made, seen[0], seen[1], seen[2]]


func _keep_the_change(toll: TollGate) -> bool:
	if not await wait_until(toll.is_asking):
		return false
	await wait_frames(SETTLE_FRAMES)
	toll.keep_the_change()
	for child: Node in toll.get_children():
		if child is DialogueBalloon:
			child.queue_free()
	return true


func _a_paid_toll_of_level_3_opens_with_no_cut(number: int, change: int = 0) -> bool:
	var state: GameProgress = root.get_node(^"GameState") as GameProgress
	state.reset()
	(root.get_node(^"RunStats") as GameRunStats).reset()
	var level: Level = (load(LEVEL3_SCENE) as PackedScene).instantiate() as Level
	level.get_node(^"MammonDirector").free()
	root.add_child(level)
	current_scene = level
	level.player.god_mode = true
	await physics_frame
	var toll: TollGate = level.get_node("Tolls/Toll%d" % number) as TollGate
	var camera: GameCamera = level.get_viewport().get_camera_2d() as GameCamera
	level.player.global_position = toll.global_position
	level.player.reset_physics_interpolation()
	await wait_until_on_floor(level.player)
	await wait_frames(SETTLE_FRAMES)
	state.ledger.receive(toll.price + change - state.ledger.man_total(), false)
	Input.action_press(&"interact")
	await wait_frames(PRESS_DELAY_FRAMES)
	Input.action_release(&"interact")
	var counted: bool = toll.is_counting()
	var asked: bool = await _keep_the_change(toll) if change > 0 else false
	var opened: bool = await wait_until(toll.gates[0].is_unlocked)
	var seen: Array = await _watch_the_slide(toll.gates[0], camera)
	var left: int = state.ledger.man_total()
	var made: bool = _cutscene_of(toll) != null
	level.queue_free()
	await physics_frame
	await physics_frame
	return report(counted and asked == (change > 0) and opened and left == change and not made and not seen[0]
			and _is_the_shown_slide(seen[1]),
			("Level 3's toll %d: counted %s, Mammon asked about the change %s, opened %s with %d coins left (%d), cutscene "
			+ "made %s, camera taken or level paused %s, slid for %d frames")
			% [number, counted, asked, opened, left, change, made, seen[0], seen[1]])


func _watch_the_slide(gate: Gate, camera: GameCamera) -> Array:
	var shake: CameraShake = camera.get_node(^"CameraShake") as CameraShake
	var taken: bool = false
	var slid: int = 0
	var trauma: float = 0.0
	for _frame: int in WATCH_FRAMES:
		taken = taken or paused or camera.is_directed()
		slid += int(gate.is_sliding())
		trauma = maxf(trauma, shake.get_trauma())
		await physics_frame
	return [taken, slid, trauma]


func _is_the_shown_slide(frames: int) -> bool:
	return absi(frames - roundi(GateUnlocker.SHOWN_SLIDE_TIME * Engine.physics_ticks_per_second)) <= FRAME_TOLERANCE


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


func _add_gate(at_x: float = GATE_X) -> Gate:
	var gate: Gate = GATE_SCENE.instantiate() as Gate
	gate.position = Vector2(at_x, 0.0)
	root.add_child(gate)
	return gate


func _cutscene_of(unlocker: GateUnlocker) -> CameraCutscene:
	for child: Node in unlocker.get_children():
		if child is CameraCutscene:
			return child as CameraCutscene
	return null
