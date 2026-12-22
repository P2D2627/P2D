# Checks the pour's weight: down on the man in its fall, the way it runs in its foot, and gone with it.
extends "res://tests/support/player_test.gd"

const POUR_SCENE: PackedScene = preload("res://scenes/characters/demon/glutton/vomit_pour.tscn")
const STATS_PATH: String = "res://scenes/characters/demon/glutton/glutton_stats.tres"
const FLOOR_Y: float = 300.0
## The foot case: the man in the air by the mouth, his body across the foot of the L.
const BY_THE_MOUTH: Vector2 = Vector2(0.0, 30.0)
const WAIT_FRAMES: int = 120


func _initialize() -> void:
	var results: Array[bool] = []
	results.append(await _it_weighs_down_on_him_and_lets_go_when_gone())
	results.append(await _its_foot_pushes_him_the_way_it_runs())
	finish(results)


func _it_weighs_down_on_him_and_lets_go_when_gone() -> bool:
	var ground: StaticBody2D = make_platform(-1000.0, 1000.0, FLOOR_Y)
	var stats: GluttonStats = _harmless_stats()
	var man: Player = spawn_player(Vector2(stats.pour_reach, FLOOR_Y - 2.0))
	await wait_until_on_floor(man)
	var pour: VomitPour = await _start_pour(stats, 1.0)
	var pushed: bool = await wait_until(func() -> bool: return man.get_wind() != Vector2.ZERO,
			WAIT_FRAMES)
	var wind: Vector2 = man.get_wind()
	pour.stop()
	var frames: int = 0
	while is_instance_valid(pour) and frames < WAIT_FRAMES:
		await physics_frame
		frames += 1
	var gone: bool = not is_instance_valid(pour)
	await physics_frame
	var after: Vector2 = man.get_wind()
	remove_player(man)
	ground.queue_free()
	var down: bool = pushed and wind.is_equal_approx(Vector2(0.0, stats.pour_push_down))
	return report(down and gone and after == Vector2.ZERO,
			"Man under the stream: pushed %s, wind %s (%s expected) %s; stream gone %s, wind after %s"
			% [pushed, wind, Vector2(0.0, stats.pour_push_down), down, gone, after])


func _its_foot_pushes_him_the_way_it_runs() -> bool:
	var stats: GluttonStats = _harmless_stats()
	var results: Array[bool] = []
	var seen: Array[Vector2] = []
	for way: float in [1.0, -1.0]:
		var ground: StaticBody2D = make_platform(-1000.0, 1000.0, FLOOR_Y)
		var pour: VomitPour = await _start_pour(stats, way)
		var man: Player = spawn_player(BY_THE_MOUTH)
		var pushed: bool = await wait_until(func() -> bool: return man.get_wind() != Vector2.ZERO,
				WAIT_FRAMES)
		var wind: Vector2 = man.get_wind()
		seen.append(wind)
		results.append(pushed and wind.is_equal_approx(Vector2(way * stats.pour_push_along, 0.0)))
		remove_player(man)
		pour.queue_free()
		ground.queue_free()
		await physics_frame
	return report(not results.has(false),
			"Man by the mouth, in the foot: wind %s going right, %s going left (%.0f px/s the way it runs)"
			% [seen[0], seen[1], stats.pour_push_along])


## The stats, with a stream that takes no SP, so the man lives through every case.
func _harmless_stats() -> GluttonStats:
	var stats: GluttonStats = (load(STATS_PATH) as GluttonStats).duplicate() as GluttonStats
	stats.pour_sp_per_second = 0.0
	return stats


func _start_pour(stats: GluttonStats, way: float) -> VomitPour:
	var pour: VomitPour = POUR_SCENE.instantiate() as VomitPour
	root.add_child(pour)
	await physics_frame
	pour.start(stats, way)
	return pour
