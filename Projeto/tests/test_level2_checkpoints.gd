# Checks level 2's checkpoints: one at the start of each phase, where the man comes back after he dies.
extends "res://tests/support/player_test.gd"

const SCENE_PATH: String = "res://scenes/levels/gluttony/level2.tscn"
const PHASES: int = 3
const TILE: float = 48.0
## How far from his checkpoint's Respawn he may be once he is back, in px.
const BACK_WITHIN: float = 8.0
const SEE_FRAMES: int = 10
## Two seconds: long enough for a glutton or a bush in reach of the spot to kill him.
const SAFE_FRAMES: int = 120
const RESTART_FRAMES: int = 300
## Where he comes into phases 2 and 3, in tiles: up the new chimney into its room (add_level2_rooms.gd), and along the top corridor.
const WAYS_IN: Dictionary[int, Array] = {
	2: [Vector2i(222, 217), Vector2i(224, 217), Vector2i(226, 217), Vector2i(218, 218)],
	3: [Vector2i(90, 16), Vector2i(90, 14)],
}
## Short of them, where the next phase must not count as reached yet.
const SHORT_OF: Dictionary[int, Vector2i] = {2: Vector2i(224, 224), 3: Vector2i(100, 16)}


func _initialize() -> void:
	# The autoloads join the tree on the first frame.
	await process_frame
	var results: Array[bool] = []
	results.append(await _one_checkpoint_starts_each_phase())
	if not results[0]:
		finish(results)
		return
	for phase: int in WAYS_IN:
		for cell: Vector2i in WAYS_IN[phase]:
			results.append(await _coming_in_reaches(phase, cell, true))
		results.append(await _coming_in_reaches(phase, SHORT_OF[phase], false))
	for phase: int in range(1, PHASES + 1):
		results.append(await _a_death_brings_him_back_to(phase))
	finish(results)


func _one_checkpoint_starts_each_phase() -> bool:
	var level: Level = await _new_level()
	await wait_frames(SEE_FRAMES)
	var phases: Array[int] = []
	var reached: Array[bool] = []
	var events: Dictionary[StringName, bool] = {}
	for point: SavePoint in _points(level):
		phases.append(point.starts_phase)
		reached.append(point.is_reached())
		events[point.event] = true
	await _remove(level)
	return report(phases == [1, 2, 3] and reached == [true, false, false] and events.size() == PHASES,
			"Checkpoints of phases %s, at the start reached %s, %d different events" % [phases, reached, events.size()])


func _coming_in_reaches(phase: int, cell: Vector2i, expected: bool) -> bool:
	var level: Level = await _new_level()
	level.player.global_position = _feet(cell)
	level.player.reset_physics_interpolation()
	await wait_frames(SEE_FRAMES)
	var reached: bool = _points(level)[phase - 1].is_reached()
	await _remove(level)
	return report(reached == expected, "At %s phase %d's checkpoint is reached %s (%s)" % [cell, phase, reached, expected])


## He dies with this phase's checkpoint reached: the level starts over with him on its Respawn, alive and on the floor.
func _a_death_brings_him_back_to(phase: int) -> bool:
	var level: Level = await _new_level()
	var respawn: Vector2 = Vector2.ZERO
	for point: SavePoint in _points(level).slice(0, phase):
		_progress().mark_event(point.event)
		respawn = point.respawn.global_position
	level.player.die(&"test", &"test")
	var old: int = level.get_instance_id()
	await wait_until(func() -> bool: return current_scene != null and current_scene.get_instance_id() != old,
			RESTART_FRAMES)
	var back: Level = current_scene as Level
	if back == null or back.get_instance_id() == old:
		return report(false, "Phase %d: the level did not start over" % phase)
	await wait_frames(SAFE_FRAMES)
	var away: float = back.player.global_position.distance_to(respawn)
	var alive: bool = not back.player.is_dead()
	var standing: bool = back.player.is_on_floor()
	var counted: int = (root.get_node(^"/root/RunStats") as GameRunStats).get_phase()
	await _remove(back)
	return report(away <= BACK_WITHIN and alive and standing and counted == phase,
			"Dead in phase %d: back %.0f px from its Respawn, alive %s, on the floor %s, counted in phase %d"
			% [phase, away, alive, standing, counted])


## A new copy of the level as the current scene, as F6 plays it, in a new game.
func _new_level() -> Level:
	_progress().reset()
	var level: Level = (load(SCENE_PATH) as PackedScene).instantiate() as Level
	root.add_child(level)
	current_scene = level
	await physics_frame
	return level


func _remove(level: Level) -> void:
	level.queue_free()
	await physics_frame
	await physics_frame


func _points(level: Level) -> Array[SavePoint]:
	var points: Array[SavePoint] = []
	for node: Node in get_nodes_in_group(SavePoint.GROUP):
		if level.is_ancestor_of(node):
			points.append(node as SavePoint)
	return points


func _feet(cell: Vector2i) -> Vector2:
	return Vector2((cell.x + 0.5) * TILE, (cell.y + 1) * TILE)


func _progress() -> GameProgress:
	return root.get_node(^"/root/GameState") as GameProgress
