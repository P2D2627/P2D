# Test of the right stick look: only where the way is open, never behind a wall.
extends "res://tests/support/player_test.gd"

const CAMERA_SCENE: PackedScene = preload("res://scenes/others/camera/game_camera.tscn")
const SETTLE_STEPS: int = 180
const TOLERANCE: float = 5.0


func _initialize() -> void:
	await process_frame
	root.size = Vector2i(int(ProjectSettings.get_setting("display/window/size/viewport_width")),
			int(ProjectSettings.get_setting("display/window/size/viewport_height")))
	await process_frame
	var results: Array[bool] = []
	results.append(await _flat_floor_does_not_look_down())
	results.append(await _at_an_edge_it_looks_down_the_drop())
	results.append(await _a_wall_between_hides_the_drop())
	results.append(await _a_closed_ceiling_does_not_look_up())
	results.append(await _the_fixed_framing_of_level_2_looks_too())
	results.append(await _a_near_landing_needs_no_look_and_a_far_one_a_short_one())
	results.append(await _up_it_shows_only_a_platform_in_reach())
	results.append(await _a_chimney_cannot_be_looked_down())
	finish(results)


## The floor ends at x 100; beyond it the ground is 500 px lower.
func _flat_floor_does_not_look_down() -> bool:
	var moved: float = await _push(Vector2(-600.0, -2.0), &"look_down", [Rect2(-1500.0, 0.0, 3000.0, 100.0)])
	return report(absf(moved) < 1.0, "Flat floor: moved %.1f" % moved)


func _at_an_edge_it_looks_down_the_drop() -> bool:
	var moved: float = await _push(Vector2(0.0, -2.0), &"look_down",
			[Rect2(-1500.0, 0.0, 1500.0, 100.0), Rect2(100.0, 500.0, 1500.0, 100.0)])
	return report(moved > 100.0, "Edge: moved %.1f down" % moved)


func _a_wall_between_hides_the_drop() -> bool:
	var moved: float = await _push(Vector2(0.0, -2.0), &"look_down",
			[Rect2(-1500.0, 0.0, 1500.0, 100.0), Rect2(100.0, -400.0, 40.0, 1000.0),
			Rect2(140.0, 500.0, 1500.0, 100.0)])
	return report(absf(moved) < 1.0, "Wall: moved %.1f" % moved)


func _a_closed_ceiling_does_not_look_up() -> bool:
	var moved: float = await _push(Vector2(0.0, -2.0), &"look_up",
			[Rect2(-1500.0, 0.0, 3000.0, 100.0), Rect2(-1500.0, -150.0, 3000.0, 40.0)])
	return report(absf(moved) < 1.0, "Ceiling: moved %.1f" % moved)


## The camera's vertical shift after holding the stick, with solid boxes as the level.
func _push(at: Vector2, action: StringName, boxes: Array, framing: String = GameCamera.OWN_FRAMING_NAME) -> float:
	var nodes: Array = []
	for box: Rect2 in boxes:
		var body: StaticBody2D = StaticBody2D.new()
		var shape: CollisionShape2D = CollisionShape2D.new()
		var rect: RectangleShape2D = RectangleShape2D.new()
		rect.size = box.size
		shape.shape = rect
		body.add_child(shape)
		body.position = box.get_center()
		root.add_child(body)
		nodes.append(body)
	var player: Player = spawn_player(at)
	var camera: GameCamera = CAMERA_SCENE.instantiate() as GameCamera
	camera.player = player
	camera.start_framing = framing
	root.add_child(camera)
	nodes.append_array([player, camera])
	await _wait(SETTLE_STEPS)
	var rest: float = camera.global_position.y
	Input.action_press(action, 1.0)
	await _wait(SETTLE_STEPS)
	var moved: float = camera.global_position.y - rest
	Input.action_release(action)
	for node: Node in nodes:
		node.queue_free()
	await physics_frame
	return moved


func _wait(steps: int) -> void:
	for _step_index: int in steps:
		await physics_frame


## Level 2 frames with the Fixed brain: the stick must work there too.
func _the_fixed_framing_of_level_2_looks_too() -> bool:
	var moved: float = await _push(Vector2(0.0, -2.0), &"look_down",
			[Rect2(-1500.0, 0.0, 1500.0, 100.0), Rect2(100.0, 500.0, 1500.0, 100.0)], "Fixed")
	return report(moved > 100.0, "Fixed framing, edge: moved %.1f down" % moved)


## A landing already on screen needs no look, a far one only the shift to show it.
func _a_near_landing_needs_no_look_and_a_far_one_a_short_one() -> bool:
	var near: float = await _push(Vector2(0.0, -2.0), &"look_down",
			[Rect2(-1500.0, 0.0, 1500.0, 100.0), Rect2(100.0, 200.0, 1500.0, 100.0)])
	var far: float = await _push(Vector2(0.0, -2.0), &"look_down",
			[Rect2(-1500.0, 0.0, 1500.0, 100.0), Rect2(100.0, 650.0, 1500.0, 100.0)])
	return report(absf(near) < 1.0 and far > 100.0 and far < 650.0,
			"Near landing moved %.1f, far landing moved %.1f (not the whole 1000)" % [near, far])


## Up, only a platform he can reach counts: one beyond Look Up Reach is not shown.
func _up_it_shows_only_a_platform_in_reach() -> bool:
	var floor_box: Rect2 = Rect2(-1500.0, 0.0, 3000.0, 100.0)
	var reachable: float = await _push(Vector2(0.0, -2.0), &"look_up",
			[floor_box, Rect2(100.0, -490.0, 400.0, 40.0)])
	var too_high: float = await _push(Vector2(0.0, -2.0), &"look_up",
			[floor_box, Rect2(100.0, -1000.0, 400.0, 40.0)])
	return report(reachable < -50.0 and absf(too_high) < 1.0,
			"Reachable platform moved %.1f up, too high one moved %.1f" % [reachable, too_high])


## A drop longer than Look Down Limit (a chimney) is never shown.
func _a_chimney_cannot_be_looked_down() -> bool:
	var moved: float = await _push(Vector2(0.0, -2.0), &"look_down",
			[Rect2(-1500.0, 0.0, 1500.0, 100.0), Rect2(100.0, 1500.0, 1500.0, 100.0)])
	return report(absf(moved) < 1.0, "Chimney: moved %.1f" % moved)
