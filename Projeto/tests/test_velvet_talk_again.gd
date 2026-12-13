extends "res://tests/support/player_test.gd"

const LEVEL_SCENE: PackedScene = preload("res://scenes/levels/lust/level1.tscn")
const NEAR: float = 200.0
const AWAY: float = -272.0
const SETTLE_FRAMES: int = 10
const PRESS_FRAMES: int = 5


func _initialize() -> void:
	await process_frame
	var results: Array[bool] = []
	results.append(await _after_a_talk_he_has_to_walk_away_first(false, "her first talk"))
	results.append(await _after_a_talk_he_has_to_walk_away_first(true, "a talk again"))
	results.append(await _a_talk_that_ends_with_him_away_leaves_the_key_ready())
	_progress().reset()
	finish(results)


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
