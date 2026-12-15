# Checks level 3's rooms: many small zones the camera ignores, never tall strips, that name where he dies.
extends "res://tests/support/player_test.gd"

const SCENE_PATH: String = "res://scenes/levels/greed/level3.tscn"
## At least this many rooms, and none taller than a screen at the level's zoom.
const LEAST_ROOMS: int = 100
const MOST_HEIGHT: float = 830.0
## Wide floor right of the start.
const PHASE_1_FLOOR: Vector2 = Vector2(4344.0, 8784.0)


func _initialize() -> void:
	# The autoloads join the tree on the first frame.
	await process_frame
	var level: Level = (load(SCENE_PATH) as PackedScene).instantiate() as Level
	root.add_child(level)
	current_scene = level
	await physics_frame
	var results: Array[bool] = []
	results.append(_the_rooms_are_many_and_low(level))
	results.append(await _the_camera_ignores_them_and_the_deaths_count_them(level))
	finish(results)


func _the_rooms_are_many_and_low(level: Level) -> bool:
	var rooms: int = 0
	var tall: Array[String] = []
	for node: Node in level.find_children("*", "Area2D", true, false):
		var zone: CameraZone = node as CameraZone
		if zone == null or zone.camera:
			continue
		rooms += 1
		if CameraZone.read_rects(zone).any(func(rect: Rect2) -> bool: return rect.size.y > MOST_HEIGHT):
			tall.append(String(zone.name))
	return report(rooms >= LEAST_ROOMS and tall.is_empty(),
			"Rooms: %d (at least %d), taller than %d px %s" % [rooms, LEAST_ROOMS, MOST_HEIGHT, tall])


## Standing in a room, the camera keeps its own zone, the light its own dark, and his zone is the room.
func _the_camera_ignores_them_and_the_deaths_count_them(level: Level) -> bool:
	level.player.global_position = PHASE_1_FLOOR
	level.player.reset_physics_interpolation()
	await wait_until_on_floor(level.player)
	var camera: GameCamera = level.get_node(^"GameCamera") as GameCamera
	var camera_zone: CameraZone = camera.get_zone()
	var lit_zone: CameraZone = level.camera_zone_at(level.player.global_position)
	var his: StringName = level.man_zone()
	var room: CameraZone = level.find_child(String(his), true, false) as CameraZone
	var at_point: StringName = level.zone_at(level.player.global_position)
	return report(camera_zone != null and camera_zone.camera and lit_zone != null and lit_zone.camera
			and room != null and not room.camera and at_point == his,
			"In a room: the camera's zone %s, the light's %s; his zone %s, a room %s, the same at his point %s"
			% [camera_zone.name if camera_zone != null else &"none", lit_zone.name if lit_zone != null else &"none",
			his, room != null and not room.camera, at_point == his])
