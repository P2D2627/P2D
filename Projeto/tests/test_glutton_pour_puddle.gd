# Checks the pour's puddle: it comes as the stream lands on a floor, lasts while it pours and Puddle Time after.
extends "res://tests/support/player_test.gd"

const POUR_SCENE: PackedScene = preload("res://scenes/characters/demon/glutton/vomit_pour.tscn")
const STATS_PATH: String = "res://scenes/characters/demon/glutton/glutton_stats.tres"
const FLOOR_Y: float = 300.0
const POUR_SECONDS: float = 1.5
## How many frames late the puddle may come, and off Puddle Time it may go.
const FRAME_TOLERANCE: int = 2
## Where the man stands under the stream, its Pour Reach ahead of the mouth at x = 0.
const MAN_SPAWN_Y: float = FLOOR_Y - 2.0


func _initialize() -> void:
	var results: Array[bool] = []
	results.append(await _a_puddle_comes_as_it_lands_and_stays_after())
	results.append(await _no_puddle_when_it_lands_on_the_man())
	finish(results)


func _a_puddle_comes_as_it_lands_and_stays_after() -> bool:
	var ground: StaticBody2D = make_platform(-1000.0, 1000.0, FLOOR_Y)
	var stats: GluttonStats = load(STATS_PATH) as GluttonStats
	var pour: VomitPour = await _start_pour(stats)
	var frames: int = 0
	var landed_at: int = -1
	var puddle_at: int = -1
	var puddle: VomitPuddle = null
	var z: int = 0
	var stop_frame: int = roundi(POUR_SECONDS * Engine.physics_ticks_per_second)
	var gone_at: int = -1
	var puddle_lived_through_pour: bool = true
	while frames < MAX_FRAMES:
		await physics_frame
		frames += 1
		if frames == stop_frame and is_instance_valid(pour):
			pour.stop()
		if landed_at < 0 and is_instance_valid(pour) and pour.get_front() >= pour.get_length():
			landed_at = frames
		if puddle_at < 0 and not _puddles().is_empty():
			puddle = _puddles()[0]
			puddle_at = frames
			z = puddle.z_index
		if is_instance_valid(pour) and puddle_at >= 0 and not is_instance_valid(puddle):
			puddle_lived_through_pour = false
		if gone_at < 0 and not is_instance_valid(pour):
			gone_at = frames
		if gone_at >= 0 and puddle_at >= 0 and not is_instance_valid(puddle):
			break
	var lasted_after: int = frames - gone_at
	var on_time: bool = landed_at >= 0 and puddle_at >= landed_at and puddle_at - landed_at <= FRAME_TOLERANCE
	var stays: bool = puddle_lived_through_pour and gone_at >= 0 \
			and absi(lasted_after - stats.get_puddle_frames()) <= FRAME_TOLERANCE
	await _clear([ground])
	return report(on_time and stays and z > 0,
			"Pour onto a floor %d px down: landed frame %d, puddle frame %d %s; lived through the pour %s, lasted %d frames after it (Puddle Time %d) %s; z_index %d, over the level's art %s"
			% [FLOOR_Y, landed_at, puddle_at, on_time, puddle_lived_through_pour, lasted_after,
			stats.get_puddle_frames(), stays, z, z > 0])


func _no_puddle_when_it_lands_on_the_man() -> bool:
	var ground: StaticBody2D = make_platform(-1000.0, 1000.0, FLOOR_Y)
	var stats: GluttonStats = (load(STATS_PATH) as GluttonStats).duplicate() as GluttonStats
	stats.pour_sp_per_second = 0.0
	var man: Player = spawn_player(Vector2(stats.pour_reach, MAN_SPAWN_Y))
	await wait_until_on_floor(man)
	var pour: VomitPour = await _start_pour(stats)
	var on_him: bool = await wait_until(func() -> bool:
			return is_instance_valid(pour) and pour.get_front() >= pour.get_length(), MAX_FRAMES)
	await wait_frames(30)
	var puddles: int = _puddles().size()
	if is_instance_valid(pour):
		pour.queue_free()
	remove_player(man)
	await _clear([ground])
	return report(on_him and puddles == 0,
			"Pour onto the man: landed on him %s; puddles %d" % [on_him, puddles])


func _start_pour(stats: GluttonStats) -> VomitPour:
	var pour: VomitPour = POUR_SCENE.instantiate() as VomitPour
	root.add_child(pour)
	await physics_frame
	pour.start(stats, 1.0)
	return pour


func _puddles() -> Array[VomitPuddle]:
	var found: Array[VomitPuddle] = []
	for child: Node in root.get_children():
		if child is VomitPuddle and not child.is_queued_for_deletion():
			found.append(child as VomitPuddle)
	return found


func _clear(nodes: Array) -> void:
	for node: Node in nodes:
		if is_instance_valid(node):
			node.queue_free()
	for puddle: VomitPuddle in _puddles():
		puddle.queue_free()
	await physics_frame
