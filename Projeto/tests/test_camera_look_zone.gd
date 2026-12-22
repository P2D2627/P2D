# Test of the right stick look: only where the way is open, never behind a wall.
extends "res://tests/support/player_test.gd"

const CAMERA_SCENE: PackedScene = preload("res://scenes/others/camera/game_camera.tscn")
const SETTLE_STEPS: int = 180
## The layer one_way_platform, where the level's platforms are.
const ONE_WAY_LAYER: int = 256
## How far the moving platform goes each physics frame, in px.
const CARRIER_STEP: float = 0.5
const TOLERANCE: float = 5.0
## The most the camera may look while the man runs, in px: the first frames of a run, before he moves.
const MOST_PEEK_RUNNING: float = 20.0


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
	results.append(await _it_looks_only_with_the_man_standing_still())
	results.append(await _a_one_way_platform_below_is_looked_at())
	results.append(await _a_platform_farther_off_to_the_side_is_looked_at())
	results.append(await _from_a_platform_it_looks_at_the_floor_under_it())
	results.append(await _a_platform_over_a_long_drop_is_looked_at())
	results.append(await _on_a_moving_platform_it_looks_down_too())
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


## At the edge of a drop, holding Look Down while he runs moves nothing: left stick down is for the menus' too.
func _it_looks_only_with_the_man_standing_still() -> bool:
	var moved: float = await _push(Vector2(0.0, -2.0), &"look_down",
			[Rect2(-1500.0, 0.0, 1500.0, 100.0), Rect2(100.0, 500.0, 1500.0, 100.0)], GameCamera.OWN_FRAMING_NAME,
			&"move_left")
	return report(moved < MOST_PEEK_RUNNING, "Running away from an edge while looking down: it looked %.1f px (at most %.0f)"
			% [moved, MOST_PEEK_RUNNING])


## A platform below the edge, one-way as the level's are.
func _a_one_way_platform_below_is_looked_at() -> bool:
	var moved: float = await _push(Vector2(0.0, -2.0), &"look_down",
			[Rect2(-1500.0, 0.0, 1500.0, 100.0), Rect2(100.0, 650.0, 400.0, 40.0)], GameCamera.OWN_FRAMING_NAME, &"", 1)
	return report(moved > 100.0, "One-way platform below the edge: moved %.1f down" % moved)


## A platform that starts 250 px from him, past both look columns' first reach.
func _a_platform_farther_off_to_the_side_is_looked_at() -> bool:
	var moved: float = await _push(Vector2(0.0, -2.0), &"look_down",
			[Rect2(-1500.0, 0.0, 1500.0, 100.0), Rect2(250.0, 650.0, 400.0, 40.0)])
	return report(moved > 100.0, "Platform farther off: moved %.1f down" % moved)


## On a wide one-way platform, the floor below it, though every column goes through the platform.
func _from_a_platform_it_looks_at_the_floor_under_it() -> bool:
	var moved: float = await _push(Vector2(0.0, -2.0), &"look_down",
			[Rect2(-1000.0, 0.0, 2000.0, 24.0), Rect2(-1500.0, 650.0, 3000.0, 100.0)],
			GameCamera.OWN_FRAMING_NAME, &"", 0)
	return report(moved > 100.0, "From a wide one-way platform: moved %.1f down" % moved)


## Nothing but a platform within Look Down Limit: the platform is shown, the drop is not.
func _a_platform_over_a_long_drop_is_looked_at() -> bool:
	var moved: float = await _push(Vector2(0.0, -2.0), &"look_down",
			[Rect2(-1500.0, 0.0, 1500.0, 100.0), Rect2(100.0, 600.0, 500.0, 24.0),
			Rect2(-1500.0, 2500.0, 3000.0, 100.0)], GameCamera.OWN_FRAMING_NAME, &"", 1)
	return report(moved > 100.0, "Platform over a long drop: moved %.1f down" % moved)


## Standing on a platform that carries him along, with a lower one beside it.
func _on_a_moving_platform_it_looks_down_too() -> bool:
	var moved: float = await _push(Vector2(0.0, -2.0), &"look_down",
			[Rect2(-200.0, 0.0, 400.0, 24.0), Rect2(150.0, 650.0, 600.0, 40.0)], GameCamera.OWN_FRAMING_NAME,
			&"", -1, 0)
	return report(moved > 100.0, "On a moving platform: moved %.1f down" % moved)


## The camera's vertical shift after holding the stick, with solid boxes as the level.
func _push(at: Vector2, action: StringName, boxes: Array, framing: String = GameCamera.OWN_FRAMING_NAME,
		also: StringName = &"", one_way: int = -1, carried: int = -1) -> float:
	var nodes: Array = []
	for box: Rect2 in boxes:
		var body: StaticBody2D = AnimatableBody2D.new() if nodes.size() == carried else StaticBody2D.new()
		var shape: CollisionShape2D = CollisionShape2D.new()
		var rect: RectangleShape2D = RectangleShape2D.new()
		rect.size = box.size
		shape.shape = rect
		shape.one_way_collision = nodes.size() == one_way
		body.add_child(shape)
		if nodes.size() == one_way:
			body.collision_layer = ONE_WAY_LAYER
		body.position = box.get_center()
		root.add_child(body)
		nodes.append(body)
	var carrier: StaticBody2D = nodes[carried] if carried >= 0 else null
	var player: Player = spawn_player(at)
	var camera: GameCamera = CAMERA_SCENE.instantiate() as GameCamera
	camera.player = player
	camera.start_framing = framing
	root.add_child(camera)
	nodes.append_array([player, camera])
	await _wait(SETTLE_STEPS)
	var rest: float = camera.global_position.y
	Input.action_press(action, 1.0)
	if not also.is_empty():
		Input.action_press(also, 1.0)
	var most_peek: float = 0.0
	for _step_index: int in SETTLE_STEPS:
		await physics_frame
		if carrier != null:
			carrier.position.x += CARRIER_STEP
		most_peek = maxf(most_peek, absf(float(camera.get(&"_peek"))))
	var moved: float = most_peek if not also.is_empty() else camera.global_position.y - rest
	Input.action_release(action)
	if not also.is_empty():
		Input.action_release(also)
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
