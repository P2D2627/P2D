# Lays level 3's rooms: camera zones the camera ignores, about a screen each, round the air he stands in over each floor,
# so a death names the room it was in and a demon's offer waits there. Run it again after the tiles change: it writes
# the rooms anew into the scene's text and leaves the rest as it is.
# Run: godot --headless --path Projeto --script res://scenes/levels/greed/builders/add_level3_rooms.gd
extends SceneTree

const SCENE_PATH: String = "res://scenes/levels/greed/level3.tscn"
const ZONE_SCRIPT_PATH: String = "res://scenes/others/camera/camera_zone.gd"
const TILE: float = 48.0
## A room is at most this many cells: a screen wide at the level's zoom, and never a tall strip.
const ROOM: Vector2i = Vector2i(32, 12)
## How many cells over a floor count as standing on it.
const STAND: int = 5
## Below the floor, so his feet on it are inside.
const FEET: float = 24.0
const GROUP: String = "CameraZones/Rooms"
const ID_PREFIX: String = "Room_"
## The camera zones' layer, CameraZones (README, collision layers).
const ZONE_LAYER: int = 512


func _initialize() -> void:
	var text: String = FileAccess.get_file_as_string(SCENE_PATH)
	var script_id: RegExMatch = RegEx.create_from_string(
			"\\[ext_resource type=\"Script\"[^\\]]* path=\"%s\" id=\"([^\"]+)\"\\]" % ZONE_SCRIPT_PATH).search(text)
	if script_id == null:
		printerr("add_level3_rooms.gd: %s has no camera_zone.gd, so nothing was laid." % SCENE_PATH)
		quit(1)
		return
	var level: Node = (load(SCENE_PATH) as PackedScene).instantiate()
	var rooms: Dictionary[Vector2i, Rect2i] = _rooms(level)
	level.free()
	text = _without_rooms(text)
	var keys: Array[Vector2i] = rooms.keys()
	keys.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.x < b.x or (a.x == b.x and a.y < b.y))
	var shapes: String = ""
	var nodes: String = "\n[node name=\"Rooms\" type=\"Node2D\" parent=\"CameraZones\"]\n"
	for key: Vector2i in keys:
		var room_name: String = "%s%d_%d" % [ID_PREFIX, key.x, key.y]
		var rect: Rect2 = Rect2(Vector2(rooms[key].position) * TILE, Vector2(rooms[key].size) * TILE)
		rect.size.y += FEET
		shapes += "\n[sub_resource type=\"RectangleShape2D\" id=\"%s\"]\nsize = Vector2(%d, %d)\n" \
				% [room_name, rect.size.x, rect.size.y]
		nodes += ("\n[node name=\"%s\" type=\"Area2D\" parent=\"%s\"]\ncollision_layer = %d\ncollision_mask = 0\n"
				+ "monitoring = false\nmonitorable = false\nscript = ExtResource(\"%s\")\ncamera = false\n") \
				% [room_name, GROUP, ZONE_LAYER, script_id.get_string(1)]
		nodes += "\n[node name=\"CollisionShape2D\" type=\"CollisionShape2D\" parent=\"%s/%s\"]\n" % [GROUP, room_name] \
				+ "position = Vector2(%d, %d)\nshape = SubResource(\"%s\")\n" \
				% [rect.get_center().x, rect.get_center().y, room_name]
	var first_node: int = text.find("\n[node ")
	var last_zone: int = text.rfind("parent=\"CameraZones")
	var after_zones: int = text.find("\n[node ", last_zone)
	if first_node < 0 or last_zone < 0 or after_zones < 0:
		printerr("add_level3_rooms.gd: %s has no CameraZones, so nothing was laid." % SCENE_PATH)
		quit(1)
		return
	text = text.insert(after_zones, nodes)
	text = text.insert(first_node, shapes)
	var file: FileAccess = FileAccess.open(SCENE_PATH, FileAccess.WRITE)
	file.store_string(text)
	file.close()
	print("Laid %d rooms in %s" % [rooms.size(), SCENE_PATH])
	quit(0)


## Each room's cells by its place on a grid of ROOM: the box round the air over the floors he can reach in it.
func _rooms(level: Node) -> Dictionary[Vector2i, Rect2i]:
	var tiles: TileMapLayer = level.get_node(^"Tiles") as TileMapLayer
	var box: Rect2i = tiles.get_used_rect()
	var air: Dictionary[Vector2i, bool] = CaveBackdrop.reachable_air(tiles, box,
			(level.get_node(^"Player") as Node2D).position)
	var rooms: Dictionary[Vector2i, Rect2i] = {}
	for x: int in range(box.position.x, box.end.x):
		for y: int in range(box.position.y, box.end.y - 1):
			if not air.has(Vector2i(x, y)) or air.has(Vector2i(x, y + 1)):
				continue
			for up: int in STAND:
				var cell: Vector2i = Vector2i(x, y - up)
				if not air.has(cell):
					break
				var key: Vector2i = Vector2i(floori(float(cell.x) / ROOM.x), floori(float(cell.y) / ROOM.y))
				var one: Rect2i = Rect2i(cell, Vector2i.ONE)
				rooms[key] = rooms[key].merge(one) if rooms.has(key) else one
	return rooms


## The text with no rooms: their group, zones, shapes and rectangles left out.
func _without_rooms(text: String) -> String:
	var blocks: PackedStringArray = text.split("\n[")
	var kept: PackedStringArray = PackedStringArray()
	for block: String in blocks:
		var header: String = block.get_slice("\n", 0)
		if header.contains("parent=\"%s" % GROUP) or header.begins_with("node name=\"Rooms\" type=\"Node2D\" parent=\"CameraZones\"") \
				or (header.begins_with("sub_resource ") and header.contains("id=\"%s" % ID_PREFIX)):
			continue
		kept.append(block)
	return "\n[".join(kept)
