# Checks the gates' sounds: the lever as the man uses an unlocker, the gate as it slides open or shut,
# and, of level 3's rotating gates, only the nearest that move on a turn, never as the level starts.
extends "res://tests/support/base_test.gd"

const GATE_SCENE: PackedScene = preload("res://scenes/objects/gates/gate.tscn")
const UNLOCKER_SCENE: PackedScene = preload("res://scenes/objects/gates/gate_unlocker.tscn")
const ROUTE_GATE_SCENE: PackedScene = preload("res://scenes/objects/gates/route_gate.tscn")
const ROTATION_SCRIPT: GDScript = preload("res://scenes/objects/gates/route_rotation.gd")
## Where the camera looks, far from the origin: the middle of the screen, which hears.
const CAMERA_AT: Vector2 = Vector2(5000.0, -3000.0)
## Frames for the camera to take its place, and for a slide to end.
const SETTLE_FRAMES: int = 3
const SLIDE_FRAMES: int = 70
## A short turn, so the test sees one soon; and frames to wait for it and the gathering after it.
const ROTATION_TIME: float = 0.5
const TURN_FRAMES: int = 60
## Rotating gates, from the middle of the screen, in px: green open at the start, blue after the turn.
## The nearest is a green one that closes, the next a blue one that opens.
const GREEN_AT: Array[Vector2] = [Vector2(50.0, 0.0), Vector2(-600.0, 200.0), Vector2(900.0, -100.0)]
const BLUE_AT: Array[Vector2] = [Vector2(-120.0, 30.0), Vector2(700.0, 300.0), Vector2(-1000.0, 0.0)]
const SOUNDS_AT_ONCE: int = 2
## Real seconds for the audio thread to let go of the stopped playbacks before the test quits.
const PLAYBACK_WAIT: float = 0.2


func _initialize() -> void:
	var camera: Camera2D = Camera2D.new()
	camera.position = CAMERA_AT
	root.add_child(camera)
	await physics_frame
	camera.make_current()
	await _wait(SETTLE_FRAMES)
	var results: Array[bool] = []
	results.append(await _a_gate_sounds_as_it_slides_not_as_it_is_put_open())
	results.append(await _the_lever_sounds_as_he_uses_it_not_as_it_is_restored())
	results.append(await _only_the_nearest_rotating_gates_sound_on_a_turn())
	camera.queue_free()
	var until: int = Time.get_ticks_msec() + roundi(PLAYBACK_WAIT * 1000.0)
	while Time.get_ticks_msec() < until:
		await physics_frame
	finish(results)


func _a_gate_sounds_as_it_slides_not_as_it_is_put_open() -> bool:
	var restored: Gate = _add_gate()
	var used: Gate = _add_gate()
	await physics_frame
	restored.open_now()
	var quiet_restore: bool = not _sound(restored, "MoveSound").playing
	used.unlock()
	var on_open: bool = _sound(used, "MoveSound").playing
	await _wait(SLIDE_FRAMES)
	_sound(used, "MoveSound").stop()
	used.lock()
	var on_shut: bool = _sound(used, "MoveSound").playing
	await _free_quietly([restored, used])
	return report(quiet_restore and on_open and on_shut,
			"Gate: silent as a checkpoint puts it open %s; heard as it opens %s, as it shuts %s"
			% [quiet_restore, on_open, on_shut])


func _the_lever_sounds_as_he_uses_it_not_as_it_is_restored() -> bool:
	var gate: Gate = _add_gate()
	var other_gate: Gate = _add_gate()
	var used: GateUnlocker = _add_unlocker(gate)
	var restored: GateUnlocker = _add_unlocker(other_gate)
	await physics_frame
	restored.open_as_before()
	var quiet_restore: bool = not _sound(restored, "LeverSound").playing \
			and not _sound(other_gate, "MoveSound").playing
	used.activate()
	var lever: bool = _sound(used, "LeverSound").playing
	var gate_heard: bool = _sound(gate, "MoveSound").playing
	await _free_quietly([gate, other_gate, used, restored])
	return report(quiet_restore and lever and gate_heard,
			"Unlocker: silent as it is restored %s; lever heard as he uses it %s, and its gate %s"
			% [quiet_restore, lever, gate_heard])


func _only_the_nearest_rotating_gates_sound_on_a_turn() -> bool:
	var level: Node2D = Node2D.new()
	var greens: Array[RouteGate] = _add_route_gates(level, RouteGate.RouteColor.GREEN, GREEN_AT)
	var blues: Array[RouteGate] = _add_route_gates(level, RouteGate.RouteColor.BLUE, BLUE_AT)
	var rotation: RouteRotation = ROTATION_SCRIPT.new() as RouteRotation
	rotation.rotation_time = ROTATION_TIME
	rotation.sounds_at_once = SOUNDS_AT_ONCE
	level.add_child(rotation)
	root.add_child(level)
	var everyone: Array[RouteGate] = greens + blues
	await _wait(SETTLE_FRAMES)
	var quiet_start: Array[String] = _playing(everyone)
	# As after a death: resumed in blue's turn, then started again in green's, the gates change unheard.
	rotation.resume(1, ROTATION_TIME)
	await _wait(SETTLE_FRAMES)
	rotation.restart()
	await _wait(SETTLE_FRAMES)
	var quiet_restart: Array[String] = _playing(everyone)
	var turned: Array[bool] = [false]
	rotation.rotated.connect(func(_color: RouteGate.RouteColor) -> void: turned[0] = true)
	var frames: int = 0
	while frames < TURN_FRAMES and (not turned[0] or _playing(everyone).is_empty()):
		await physics_frame
		frames += 1
	await _wait(SETTLE_FRAMES)
	var heard: Array[String] = _playing(everyone)
	var nearest: Array[String] = [greens[0].name, blues[0].name]
	await _free_quietly([level])
	heard.sort()
	nearest.sort()
	var ok: bool = quiet_start.is_empty() and quiet_restart.is_empty() and turned[0] and heard == nearest
	return report(ok, "Rotating gates: heard as the level starts %s, as it restarts %s; on the turn %s (%s expected, %d gates moved)"
			% [quiet_start, quiet_restart, heard, nearest, everyone.size()])


func _add_gate() -> Gate:
	var gate: Gate = GATE_SCENE.instantiate() as Gate
	gate.position = CAMERA_AT
	root.add_child(gate)
	return gate


func _add_unlocker(gate: Gate) -> GateUnlocker:
	var unlocker: GateUnlocker = UNLOCKER_SCENE.instantiate() as GateUnlocker
	unlocker.gates = [gate]
	unlocker.position = CAMERA_AT
	root.add_child(unlocker)
	return unlocker


func _add_route_gates(level: Node2D, color: RouteGate.RouteColor, places: Array[Vector2]) -> Array[RouteGate]:
	var gates: Array[RouteGate] = []
	for index: int in places.size():
		var gate: RouteGate = ROUTE_GATE_SCENE.instantiate() as RouteGate
		gate.name = "%s%d" % [RouteGate.RouteColor.keys()[color].capitalize(), index]
		gate.route_color = color
		gate.position = CAMERA_AT + places[index]
		level.add_child(gate)
		gates.append(gate)
	return gates


## The names of the gates whose Move Sound plays now.
func _playing(gates: Array[RouteGate]) -> Array[String]:
	var names: Array[String] = []
	for gate: RouteGate in gates:
		if _sound(gate, "MoveSound").playing:
			names.append(String(gate.name))
	return names


## Stops every sound in nodes, then frees them: a player freed while it plays leaks at exit.
func _free_quietly(nodes: Array[Node]) -> void:
	for node: Node in nodes:
		for player: Node in node.find_children("*", "AudioStreamPlayer2D", true, false):
			(player as AudioStreamPlayer2D).stop()
		node.queue_free()
	await physics_frame


func _sound(node: Node, sound_name: String) -> AudioStreamPlayer2D:
	return node.get_node(sound_name) as AudioStreamPlayer2D


func _wait(frames: int) -> void:
	for _frame: int in frames:
		await physics_frame


func report(passed: bool, what: String) -> bool:
	print("%s: %s" % ["PASS" if passed else "FAIL", what])
	return passed


func finish(results: Array[bool]) -> void:
	quit(1 if results.has(false) else 0)
