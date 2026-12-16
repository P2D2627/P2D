# Checks the sight in level 3's mazes: only their three camera zones are dark; in one his sight closes in to the
# rig's radius over its fade, with what he does not see black, and opens again out of it; starting in one, it is
# closed from the first frame; and no fire burns in a maze.
extends "res://tests/support/player_test.gd"

const LightingRig := preload("res://scenes/levels/prototypes/lighting/lighting_rig.gd")
const LIT_PATH: String = "res://scenes/levels/greed/level3_lit.tscn"
const DARK_ZONES: Array[StringName] = [&"ZonePhase1", &"ZonePhase2", &"ZonePhase3"]
const MAZE_1: NodePath = ^"SavePoints/Phase1Maze/Respawn"
## The start, in phase 1's base room under the maze.
const START: Vector2 = Vector2(3480.0, 8784.0)
## Where the passage after phase 2's maze is drawn over the maze's zone: the smaller zone, the passage, wins.
const PASSAGE_OVER_MAZE_2: Vector2 = Vector2(21000.0, 8000.0)
const MAZE_ANSWERED: Array[StringName] = [&"answered_gate_1", &"answered_gate_2", &"answered_gate_3"]
## Frames for the rig to set up, and for a fade to end.
const READY_FRAMES: int = 30
const FADE_FRAMES: int = 90
## Frames into a fade, when it has begun and not ended.
const MID_FADE_FRAMES: int = 6


func _initialize() -> void:
	# The autoloads join the tree on the first frame.
	await process_frame
	var results: Array[bool] = []
	results.append(_only_the_mazes_are_dark())
	results.append(await _his_sight_closes_in_the_maze_and_opens_out_of_it())
	results.append(await _starting_in_the_maze_it_is_dark_at_once())
	results.append(await _no_fire_burns_in_a_maze())
	finish(results)


func _only_the_mazes_are_dark() -> bool:
	var level: Level = (load(LIT_PATH) as PackedScene).instantiate() as Level
	var dark: Array[StringName] = []
	for zone: Node in level.get_node(^"CameraZones").get_children():
		if zone is CameraZone and (zone as CameraZone).dark:
			dark.append(zone.name)
	root.add_child(level)
	var maze: Vector2 = (level.get_node(MAZE_1) as Node2D).global_position
	var in_maze: bool = level.camera_zone_at(maze).dark
	var at_start: bool = level.camera_zone_at(START).dark
	var passage: CameraZone = level.camera_zone_at(PASSAGE_OVER_MAZE_2)
	var passage_name: StringName = passage.name
	var passage_dark: bool = passage.dark
	level.free()
	var passed: bool = dark == DARK_ZONES and in_maze and not at_start \
			and passage_name == &"ZonePassage2" and not passage_dark
	return report(passed, "Dark zones %s; maze 1 dark %s, the start %s, over maze 2 %s dark %s"
			% [dark, in_maze, at_start, passage_name, passage_dark])


func _his_sight_closes_in_the_maze_and_opens_out_of_it() -> bool:
	var level: Level = _new_level()
	var rig: LightingRig = level.get_node(^"LightingRig") as LightingRig
	await wait_until(rig.is_ready, READY_FRAMES)
	var cover: ColorRect = rig.get_sight_cover()
	var layer: CanvasLayer = cover.get_parent() as CanvasLayer
	var out_first: bool = rig.get_darkness() == 0.0 and not layer.visible
	_put(level, (level.get_node(MAZE_1) as Node2D).global_position)
	await wait_frames(MID_FADE_FRAMES)
	var fading: bool = rig.get_darkness() > 0.0 and rig.get_darkness() < 1.0 and layer.visible
	var closed: bool = await wait_until(func() -> bool: return rig.get_darkness() == 1.0, FADE_FRAMES)
	var look: ShaderMaterial = cover.material as ShaderMaterial
	var black: bool = is_zero_approx(float(look.get_shader_parameter(&"outside")))
	var radius: float = float(look.get_shader_parameter(&"sight_radius"))
	var reach: bool = is_equal_approx(radius, rig.dark_sight_radius)
	_put(level, START)
	var opened: bool = await wait_until(func() -> bool: return rig.get_darkness() == 0.0, FADE_FRAMES)
	var all_seen: bool = opened and not layer.visible
	await _remove(level)
	return report(out_first and fading and closed and black and reach and all_seen,
			"At the start no sight drawn %s; fading in %s, closed %s, black %s, radius %.0f %s; out again %s"
			% [out_first, fading, closed, black, radius, reach, all_seen])


func _starting_in_the_maze_it_is_dark_at_once() -> bool:
	var level: Level = _new_level()
	var rig: LightingRig = level.get_node(^"LightingRig") as LightingRig
	# Before the rig's setup, which is deferred: as after a death in the maze.
	_put(level, (level.get_node(MAZE_1) as Node2D).global_position)
	await wait_until(rig.is_ready, READY_FRAMES)
	var dark: bool = rig.get_darkness() == 1.0 and (rig.get_sight_cover().get_parent() as CanvasLayer).visible
	await _remove(level)
	return report(dark, "Starting in maze 1, his sight closed from the first frame: %s" % dark)


func _no_fire_burns_in_a_maze() -> bool:
	var level: Level = _new_level()
	var rig: LightingRig = level.get_node(^"LightingRig") as LightingRig
	await wait_until(rig.is_ready, READY_FRAMES)
	var fires: Array[Node] = level.get_node(^"ProtoFires").get_children()
	var in_mazes: PackedStringArray = []
	for fire: Node in fires:
		var at: Vector2 = (fire as Node2D).global_position
		var zone: CameraZone = level.camera_zone_at(at)
		if zone != null and zone.dark:
			in_mazes.append("%s at %s" % [zone.name, at])
	await _remove(level)
	return report(not fires.is_empty() and in_mazes.is_empty(),
			"%d fires; in a maze: %s" % [fires.size(), ", ".join(in_mazes)])


func _new_level() -> Level:
	var progress: GameProgress = root.get_node(^"/root/GameState") as GameProgress
	progress.reset()
	for event: StringName in MAZE_ANSWERED:
		progress.mark_event(event)
	var level: Level = (load(LIT_PATH) as PackedScene).instantiate() as Level
	root.add_child(level)
	current_scene = level
	return level


func _put(level: Level, point: Vector2) -> void:
	level.player.global_position = point
	level.player.velocity = Vector2.ZERO
	level.player.reset_physics_interpolation()


func _remove(level: Level) -> void:
	level.queue_free()
	await physics_frame
	await physics_frame
