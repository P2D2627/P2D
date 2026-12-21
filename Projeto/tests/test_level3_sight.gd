# Checks the sight in level 3's mazes: only their three camera zones are dark; in one his sight closes in to the
# rig's radius over its fade, with what he does not see black, and opens again out of it; starting in one, it is
# closed from the first frame; and no fire burns in a maze. His sight is two lights on him, in the world: the one on
# the world's things has the rock's soft shadows, the one on the backdrop and the rock none, and no cover is drawn.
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
	results.append(await _every_wall_casts_a_shadow())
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
	var lit: Color = rig.get_darkness_color()
	var out_first: bool = rig.get_darkness() == 0.0 and not layer.visible and not _sight_on(rig)
	_put(level, (level.get_node(MAZE_1) as Node2D).global_position)
	await wait_frames(MID_FADE_FRAMES)
	var fading: bool = rig.get_darkness() > 0.0 and rig.get_darkness() < 1.0 and _sight_on(rig)
	var closed: bool = await wait_until(func() -> bool: return rig.get_darkness() == 1.0, FADE_FRAMES)
	var black: bool = rig.get_darkness_color().get_luminance() < 0.01
	var lights: String = _sight_lights_wrong(rig)
	var behind: String = _shadowed_behind_the_rock(level, rig)
	var no_cover: bool = not layer.visible
	_put(level, START)
	var opened: bool = await wait_until(func() -> bool: return rig.get_darkness() == 0.0, FADE_FRAMES)
	var all_seen: bool = opened and not _sight_on(rig) and rig.get_darkness_color().is_equal_approx(lit)
	await _remove(level)
	return report(out_first and fading and closed and black and lights.is_empty() and behind.is_empty() and no_cover
			and all_seen, ("At the start no sight %s; fading in %s, closed %s, black %s, lights %s, lit through the walls"
			+ " %s, no cover %s; out again %s") % [out_first, fading, closed, black, lights if not lights.is_empty() else "right",
			behind if not behind.is_empty() else "nothing", no_cover, all_seen])


## What behind the rock a light with no shadows reaches, as the plain background and the backdrop: empty when nothing.
func _shadowed_behind_the_rock(level: Level, rig: LightingRig) -> String:
	var unshadowed: Array[PointLight2D] = rig.get_sight_lights().filter(
			func(light: PointLight2D) -> bool: return not light.shadow_enabled)
	if unshadowed.is_empty():
		return ""
	var reached: PackedStringArray = []
	var behind: Array[Node] = [level.get_node(^"Background")]
	behind.append_array(level.get_node(^"Backdrop").find_children("*", "CanvasItem", true, false))
	for node: Node in behind:
		if (node as CanvasItem).light_mask & unshadowed[0].range_item_cull_mask != 0:
			reached.append(String(level.get_path_to(node)))
	return ", ".join(reached.slice(0, 3)) + (" and %d more" % (reached.size() - 3) if reached.size() > 3 else "")


## True while his sight's lights are on.
func _sight_on(rig: LightingRig) -> bool:
	var lights: Array[PointLight2D] = rig.get_sight_lights()
	return not lights.is_empty() and lights.all(func(light: PointLight2D) -> bool: return light.enabled)


## What is wrong with his sight's two lights, closed in: empty when nothing.
func _sight_lights_wrong(rig: LightingRig) -> String:
	var lights: Array[PointLight2D] = rig.get_sight_lights()
	if lights.size() != 2:
		return "%d lights" % lights.size()
	var wrong: PackedStringArray = []
	for light: PointLight2D in lights:
		var radius: float = light.texture_scale * float(light.texture.get_width()) * 0.5
		if not light.enabled or not is_equal_approx(radius, rig.dark_sight_radius):
			wrong.append("%s on %s, radius %.0f" % [light.name, light.enabled, radius])
		# Nothing goes through a wall: only the shadowed light reaches the rock and the backdrop (20/12).
		var through_walls: int = LightingRig.MASK_ROCK | LightingRig.MASK_PARALLAX
		if not light.shadow_enabled and light.range_item_cull_mask & through_walls != 0:
			wrong.append("%s lights the rock or the backdrop through the walls" % light.name)
	var shadowed: Array[PointLight2D] = lights.filter(func(light: PointLight2D) -> bool: return light.shadow_enabled)
	var everything: int = LightingRig.MASK_WORLD | LightingRig.MASK_ROCK | LightingRig.MASK_PARALLAX
	if shadowed.size() != 1 or shadowed[0].range_item_cull_mask & everything != everything \
			or shadowed[0].shadow_filter == Light2D.SHADOW_FILTER_NONE:
		wrong.append("not one soft-shadowed light on the world's things")
	return ", ".join(wrong)


func _starting_in_the_maze_it_is_dark_at_once() -> bool:
	var level: Level = _new_level()
	var rig: LightingRig = level.get_node(^"LightingRig") as LightingRig
	# Before the rig's setup, which is deferred: as after a death in the maze.
	_put(level, (level.get_node(MAZE_1) as Node2D).global_position)
	await wait_until(rig.is_ready, READY_FRAMES)
	var dark: bool = rig.get_darkness() == 1.0 and _sight_on(rig)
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



## Every wall blocks his sight, the thin ones too: each rock tile's middle lies behind an occluder (20/12).
func _every_wall_casts_a_shadow() -> bool:
	var level: Level = _new_level()
	var rig: LightingRig = level.get_node(^"LightingRig") as LightingRig
	await wait_until(rig.is_ready, READY_FRAMES)
	var grid: PackedByteArray = rig.get(&"_grid")
	var rect: Rect2i = rig.get(&"_grid_rect")
	var origin: Vector2 = rig.get(&"_grid_origin")
	var covered := PackedByteArray()
	covered.resize(grid.size())
	for occluder: Node in rig.get_node(^"ProtoOccluders").get_children():
		var points: PackedVector2Array = (occluder as LightOccluder2D).occluder.polygon
		var box := Rect2(points[0], Vector2.ZERO)
		for point: Vector2 in points:
			box = box.expand(point)
		var first: Vector2i = Vector2i(((box.position - origin) / float(LightingRig.TILE)).ceil() - Vector2(0.5, 0.5))
		var last: Vector2i = Vector2i(((box.end - origin) / float(LightingRig.TILE) - Vector2(0.5, 0.5)).floor())
		for y: int in range(maxi(first.y, 0), mini(last.y, rect.size.y - 1) + 1):
			for x: int in range(maxi(first.x, 0), mini(last.x, rect.size.x - 1) + 1):
				covered[y * rect.size.x + x] = 1
	var open: int = 0
	for at: int in grid.size():
		if grid[at] == 1 and covered[at] == 0:
			open += 1
	await _remove(level)
	return report(open == 0, "Rock tiles his sight goes through: %d" % open)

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
