extends "res://tests/support/player_test.gd"

const LEVEL_SCENE: PackedScene = preload("res://scenes/levels/lust/level1.tscn")
const NEAR: float = 124.0
const AWAY: float = -360.0
const SETTLE_FRAMES: int = 10
const PRESS_FRAMES: int = 5
const ON_THE_BLOCK: Vector2 = Vector2(1380.0, 17328.0)
const FLOOR_Y: float = 17568.0
const ON_TOP: float = 2.0
const DROP_FRAMES: int = 120
const STROLL_FRAMES: int = 600
const AT_END: float = 0.5
const IN_HER_AREA_IN_THE_AIR: Vector2 = Vector2(1541.0, 17450.0)
const OUT_OF_HER_AREA_IN_THE_AIR: Vector2 = Vector2(1200.0, 17450.0)


func _initialize() -> void:
	await process_frame
	var results: Array[bool] = []
	results.append(await _after_a_talk_he_has_to_walk_away_first(false, "her first talk"))
	results.append(await _after_a_talk_he_has_to_walk_away_first(true, "a talk again"))
	results.append(await _a_talk_that_ends_with_him_away_leaves_the_key_ready())
	results.append(await _her_first_talk_waits_until_he_stands_on_the_floor(false))
	results.append(await _her_first_talk_waits_until_he_stands_on_the_floor(true))
	results.append(await _out_of_her_talk_area_before_he_lands_he_is_let_go())
	_progress().reset()
	finish(results)


func _out_of_her_talk_area_before_he_lands_he_is_let_go() -> bool:
	_progress().reset()
	var level: Node2D = LEVEL_SCENE.instantiate() as Node2D
	root.add_child(level)
	await physics_frame
	var velvet: TutorialDemon = level.get_node(^"Tutorial/TutorialDemon") as TutorialDemon
	var player: Player = level.get_node(^"Player") as Player
	var stand_in: StandInInput = put_a_stand_in(player)
	player.global_position = IN_HER_AREA_IN_THE_AIR
	var held: bool = await wait_until(player.is_held_still, SETTLE_FRAMES)
	player.global_position = OUT_OF_HER_AREA_IN_THE_AIR
	var landed: bool = await wait_until_on_floor(player)
	var let_go: bool = landed and not player.is_held_still()
	stand_in.run_direction = -1.0
	var runs: bool = await wait_until(func() -> bool: return player.velocity.x < 0.0, SETTLE_FRAMES)
	var waits: bool = velvet.get_state() == TutorialDemon.State.WAITING
	level.queue_free()
	await physics_frame
	return report(held and let_go and runs and waits,
			"Out of her Talk Area before he lands: held in it %s; out of it, let go %s, runs %s; she still waits %s"
			% [held, let_go, runs, waits])


func _her_first_talk_waits_until_he_stands_on_the_floor(at_her_left_end: bool) -> bool:
	_progress().reset()
	var level: Node2D = LEVEL_SCENE.instantiate() as Node2D
	root.add_child(level)
	await physics_frame
	var velvet: TutorialDemon = level.get_node(^"Tutorial/TutorialDemon") as TutorialDemon
	var player: Player = level.get_node(^"Player") as Player
	var body: Node2D = velvet.get_node(^"%Body") as Node2D
	var left_end: float = body.global_position.x - velvet.walk_reach
	var stand_in: StandInInput = put_a_stand_in(player)
	player.global_position = ON_THE_BLOCK - Vector2(0.0, 0.1)
	await wait_frames(SETTLE_FRAMES)
	var her_x: String = "anywhere"
	var reached: bool = true
	if at_her_left_end:
		reached = await wait_until(
				func() -> bool: return absf(body.global_position.x - left_end) <= AT_END, STROLL_FRAMES)
		her_x = "at her left end, x %.0f, %s" % [body.global_position.x, reached]
	var at_start: Dictionary = {}
	velvet.talk_started.connect(func() -> void:
		at_start["feet"] = "feet %s, on the floor %s" % [player.global_position.round(), player.is_on_floor()]
		at_start["on_floor"] = player.is_on_floor() and absf(player.global_position.y - FLOOR_Y) <= ON_TOP)
	stand_in.run_direction = 1.0
	var off_the_block: int = -1
	var talk_frame: int = -1
	for frame: int in DROP_FRAMES:
		await physics_frame
		if off_the_block < 0 and not player.is_on_floor():
			off_the_block = frame
		if not at_start.is_empty():
			talk_frame = frame
			break
	level.queue_free()
	await physics_frame
	var talked: bool = not at_start.is_empty()
	var on_floor: bool = talked and bool(at_start["on_floor"])
	return report(reached and talked and on_floor,
			("Her first talk, as he runs off the 5-tile block from x %.0f with her %s: started %s, %s, %d frames"
			+ " after he left the block; on the corridor's floor %s")
			% [ON_THE_BLOCK.x, her_x, talked, at_start.get("feet", "-"), talk_frame - off_the_block, on_floor])


func _a_talk_that_ends_with_him_away_leaves_the_key_ready() -> bool:
	_progress().reset()
	_progress().mark_event(TutorialDemon.MET_EVENT)
	var level: Node2D = LEVEL_SCENE.instantiate() as Node2D
	root.add_child(level)
	await physics_frame
	var velvet: TutorialDemon = level.get_node(^"Tutorial/TutorialDemon") as TutorialDemon
	var player: Player = level.get_node(^"Player") as Player
	var key: Node2D = velvet.get_node(^"%TalkKey") as Node2D
	player.global_position = velvet.global_position + Vector2(NEAR, 0.0)
	await wait_frames(SETTLE_FRAMES)
	await _press_interact()
	var talked: bool = velvet.get_state() == TutorialDemon.State.TALKING
	player.global_position = velvet.global_position + Vector2(AWAY, 0.0)
	await wait_frames(SETTLE_FRAMES)
	_end_the_talk(velvet)
	await wait_until(func() -> bool: return velvet.get_state() == TutorialDemon.State.IDLE)
	player.global_position = velvet.global_position + Vector2(NEAR, 0.0)
	await wait_frames(SETTLE_FRAMES)
	var shown: bool = key.visible
	level.queue_free()
	await physics_frame
	return report(talked and shown,
			"A talk that ends with the man away: talked %s; on his first step back in, key shown %s"
			% [talked, shown])


func _progress() -> GameProgress:
	return root.get_node(^"GameState") as GameProgress


func _after_a_talk_he_has_to_walk_away_first(met: bool, what: String) -> bool:
	_progress().reset()
	if met:
		_progress().mark_event(TutorialDemon.MET_EVENT)
	var level: Node2D = LEVEL_SCENE.instantiate() as Node2D
	root.add_child(level)
	await physics_frame
	var velvet: TutorialDemon = level.get_node(^"Tutorial/TutorialDemon") as TutorialDemon
	var player: Player = level.get_node(^"Player") as Player
	var key: Node2D = velvet.get_node(^"%TalkKey") as Node2D
	player.global_position = velvet.global_position + Vector2(NEAR, 0.0)
	await wait_frames(SETTLE_FRAMES)
	if met:
		await _press_interact()
	var talked: bool = velvet.get_state() == TutorialDemon.State.TALKING
	_end_the_talk(velvet)
	var idle: bool = await wait_until(func() -> bool: return velvet.get_state() == TutorialDemon.State.IDLE)
	await wait_frames(SETTLE_FRAMES)
	var hidden_near: bool = not key.visible
	await _press_interact()
	var no_talk_near: bool = velvet.get_state() == TutorialDemon.State.IDLE
	player.global_position = velvet.global_position + Vector2(AWAY, 0.0)
	await wait_frames(SETTLE_FRAMES)
	var hidden_away: bool = not key.visible
	player.global_position = velvet.global_position + Vector2(NEAR, 0.0)
	await wait_frames(SETTLE_FRAMES)
	var shown_back: bool = key.visible
	await _press_interact()
	var talks_back: bool = velvet.get_state() == TutorialDemon.State.TALKING
	level.queue_free()
	await physics_frame
	return report(talked and idle and hidden_near and no_talk_near and hidden_away and shown_back
			and talks_back,
			("After %s: talked %s, idle again %s; still near her, key hidden %s and Interact talks not %s; "
			+ "away, key hidden %s; back near her, key shown %s and Interact talks %s")
			% [what, talked, idle, hidden_near, no_talk_near, hidden_away, shown_back, talks_back])


func _press_interact() -> void:
	Input.action_press(&"interact")
	await wait_frames(PRESS_FRAMES)
	Input.action_release(&"interact")
	await physics_frame


func _end_the_talk(velvet: TutorialDemon) -> void:
	for child: Node in velvet.get_children():
		if child is DialogueBalloon and not child.is_queued_for_deletion():
			child.queue_free()
