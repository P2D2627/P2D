# Opens level 2's rooms as level 1's: one where phase 2 starts, on the path, one where phase 3 starts, and Beelzebub's
# alone at the end, through the pit's left wall, past the old edge. It writes into the scene's text and leaves the
# rest as it is, hand edits included; once done, it refuses to run again.
# Run: godot --headless --path Projeto --script res://scenes/levels/gluttony/builders/add_level2_rooms.gd
# then --import, for the shade's new image.
extends SceneTree

const SCENE_PATH: String = "res://scenes/levels/gluttony/level2.tscn"
const SHADE_PATH: String = "res://assets/sprites/backgrounds/level2_cave_shade.png"
const TILE: float = 48.0
const ROCK_SOURCE: int = 0
const ROCK_ATLAS: Vector2i = Vector2i(0, 0)
## add_level2_art.gd's shade: its scale and its greys.
const SHADE_SCALE: float = 8.0
const SHADE_ROCK: float = 0x4c / 255.0
const SHADE_AIR: float = 0xed / 255.0

## Phase 2: the room over the hall, the way across from the old chimney's middle, and the new chimney up into the room.
const PHASE_2_ROOM: Rect2i = Rect2i(203, 210, 24, 9)
const PHASE_2_WAY: Rect2i = Rect2i(203, 226, 24, 5)
const PHASE_2_CHIMNEY: Rect2i = Rect2i(222, 219, 5, 7)
## The old chimney's top half, made rock: the room is reached only by the way across.
const OLD_CHIMNEY_TOP: Rect2i = Rect2i(193, 219, 10, 7)
## Phase 3: the top corridor widened into a room round its save point.
const PHASE_3_ROOM: Rect2i = Rect2i(79, 9, 24, 5)
## The end: Beelzebub's room and the opening to it, left of the old edge, in new rock.
const END_ROOM: Rect2i = Rect2i(-30, 214, 22, 12)
const END_OPENING: Rect2i = Rect2i(-8, 221, 9, 5)
## The new rock runs the level's whole height, as the old edge did, so no void shows over or under it.
const NEW_ROCK: Rect2i = Rect2i(-45, 0, 45, 302)
## The pit's floor at the end, all spikes: its top row of rock and the columns it spans.
const END_FLOOR_ROW: int = 226
const END_FLOOR_COLUMNS: Vector2i = Vector2i(1, 91)

## Where things go, in pixels.
## Over the room's floor, its area across the new chimney's mouth.
const PHASE_2_SAVE_AT: Vector2 = Vector2(10488, 10416)
const BEELZEBUB_AT: Vector2 = Vector2(-744, 10848)
const TABLE_AT: Vector2 = Vector2(-1028, 10848)
const EXIT_AT: Vector2 = Vector2(-944, 10848)
## The last left cannon, up over the opening, so its wind no longer blows him back out of it.
const LAST_LEFT_CANNON_AT: Vector2 = Vector2(75.53167, 10416)
## The left wall's bushes over the opening, split round the cannon: rows 200-214, then row 220.
const BUSHES_OVER: String = "position = Vector2(48, 9960)\nrotation = 1.5707964\nwidth_tiles = 15\n"
const BUSHES_UNDER: String = "\n[node name=\"Spikes169_4\" parent=\"Spikes\" instance=ExtResource(\"%s\")]\nposition = Vector2(48, 10584)\nrotation = 1.5707964\nwidth_tiles = 1\n"
const ZONE_LAYER: int = 512


func _initialize() -> void:
	var text: String = FileAccess.get_file_as_string(SCENE_PATH)
	if text.contains("[node name=\"ZoneBeelzebubRoom\""):
		printerr("add_level2_rooms.gd: %s already has its rooms, so nothing was added." % SCENE_PATH)
		quit(1)
		return
	var level: Node = (load(SCENE_PATH) as PackedScene).instantiate()
	var tiles: TileMapLayer = level.get_node(^"Tiles") as TileMapLayer
	var covered: Dictionary[int, bool] = _floor_spiked(level)
	_fill(tiles, NEW_ROCK)
	_fill(tiles, OLD_CHIMNEY_TOP)
	for room: Rect2i in [PHASE_2_ROOM, PHASE_2_WAY, PHASE_2_CHIMNEY, PHASE_3_ROOM, END_ROOM, END_OPENING]:
		_carve(tiles, room)
	var box: Rect2i = tiles.get_used_rect()
	var shade: Image = _shade(tiles, box)
	var problems: PackedStringArray = PackedStringArray()
	text = _replace_line(text, "tile_map_data = PackedByteArray(", "tile_map_data = PackedByteArray(\"%s\")"
			% Marshalls.raw_to_base64(tiles.tile_map_data), problems)
	var left: float = box.position.x * TILE
	text = _replace(text, "polygon = PackedVector2Array(0, 0, 13008, 0, 13008, 14496, 0, 14496)",
			"polygon = PackedVector2Array(%d, 0, 13008, 0, 13008, 14496, %d, 14496)" % [left - 16, left - 16], problems)
	text = _replace(text, "limit_left = 0\n", "limit_left = %d\n" % left, problems)
	text = _in_block(text, "[node name=\"Shade\"", "scale = Vector2(8, 8)",
			"position = Vector2(%d, %d)\nscale = Vector2(8, 8)" % [left, box.position.y * TILE], problems)
	text = _in_block(text, "[node name=\"Phase2Save\"", "position = Vector2(9384, 10416)", _position(PHASE_2_SAVE_AT), problems)
	text = _in_block(text, "[node name=\"Beelzebub\" ", "position = Vector2(1424, 10848)", _position(BEELZEBUB_AT), problems)
	text = _in_block(text, "[node name=\"BeelzebubHome\"", "position = Vector2(1424, 10848)", _position(BEELZEBUB_AT), problems)
	text = _in_block(text, "[node name=\"BeelzebubTable\"", "position = Vector2(1140, 10848)", _position(TABLE_AT), problems)
	text = _in_block(text, "[node name=\"PhaseExit\"", "position = Vector2(1224, 10848)", _position(EXIT_AT), problems)
	text = _in_block(text, "[node name=\"WindP3Left9\"", "position = Vector2(75.53167, 10704)",
			_position(LAST_LEFT_CANNON_AT), problems)
	text = _without_block(text, "[node name=\"Spikes169_3\"", problems)
	text = _in_block(text, "[node name=\"Spikes169_2\"", "position = Vector2(48, 10128)\nrotation = 1.5707964\nwidth_tiles = 22\n",
			BUSHES_OVER + BUSHES_UNDER % _spikes_id(text), problems)
	var spikes: String = _end_spikes(covered, text)
	text = _insert_before(text, "\n[node name=\"WindVents\"", spikes, problems)
	text = _add_zones(text, problems)
	level.free()
	if not problems.is_empty():
		printerr("add_level2_rooms.gd: nothing was saved: %s" % ", ".join(problems))
		quit(1)
		return
	var error: Error = shade.save_png(ProjectSettings.globalize_path(SHADE_PATH))
	if error != OK:
		printerr("add_level2_rooms.gd: the shade was not saved (%s), so nothing was." % error_string(error))
		quit(1)
		return
	var file: FileAccess = FileAccess.open(SCENE_PATH, FileAccess.WRITE)
	file.store_string(text)
	file.close()
	print("Opened the rooms in %s: tiles %s, %d spike runs added" % [SCENE_PATH, box, spikes.count("[node ")])
	quit(0)


func _fill(tiles: TileMapLayer, box: Rect2i) -> void:
	for x: int in range(box.position.x, box.end.x):
		for y: int in range(box.position.y, box.end.y):
			if tiles.get_cell_source_id(Vector2i(x, y)) == -1:
				tiles.set_cell(Vector2i(x, y), ROCK_SOURCE, ROCK_ATLAS, 0)


func _carve(tiles: TileMapLayer, box: Rect2i) -> void:
	for x: int in range(box.position.x, box.end.x):
		for y: int in range(box.position.y, box.end.y):
			tiles.erase_cell(Vector2i(x, y))


## The end floor's columns that already have spikes on them, or a glutton standing on them over its own gap.
func _floor_spiked(level: Node) -> Dictionary[int, bool]:
	var covered: Dictionary[int, bool] = {}
	for node: Node in level.get_node(^"Spikes").get_children():
		var spikes: LethalSpikes = node as LethalSpikes
		if spikes == null or not is_zero_approx(spikes.rotation) or not is_equal_approx(spikes.position.y, END_FLOOR_ROW * TILE):
			continue
		var first: int = roundi(spikes.position.x / TILE - spikes.width_tiles / 2.0)
		for k: int in spikes.width_tiles:
			covered[first + k] = true
	for node: Node in level.get_node(^"Gluttons").get_children():
		var glutton: Node2D = node as Node2D
		if glutton != null and is_equal_approx(glutton.position.y, END_FLOOR_ROW * TILE):
			covered[floori(glutton.position.x / TILE)] = true
	return covered


## A spikes node for each run of the end floor still bare, so all of it is spikes.
func _end_spikes(covered: Dictionary[int, bool], text: String) -> String:
	var spikes_id: String = _spikes_id(text)
	var out: String = ""
	var run_start: int = -1
	var number: int = 0
	for column: int in range(END_FLOOR_COLUMNS.x, END_FLOOR_COLUMNS.y + 2):
		var bare: bool = column <= END_FLOOR_COLUMNS.y and not covered.has(column)
		if bare and run_start < 0:
			run_start = column
		elif not bare and run_start >= 0:
			number += 1
			var width: int = column - run_start
			out += "\n[node name=\"SpikesEnd%d\" parent=\"Spikes\" instance=ExtResource(\"%s\")]\nposition = Vector2(%d, %d)\nwidth_tiles = %d\n" \
					% [number, spikes_id, (run_start + width / 2.0) * TILE,
					END_FLOOR_ROW * TILE, width]
			run_start = -1
	return out


## Phase 2's room and Beelzebub's as zones the camera ignores, so a death names its room (phase 3's is the top corridor's).
func _add_zones(text: String, problems: PackedStringArray) -> String:
	var script_id: RegExMatch = RegEx.create_from_string(
			"\\[ext_resource type=\"Script\"[^\\]]* path=\"res://scenes/others/camera/camera_zone.gd\" id=\"([^\"]+)\"\\]").search(text)
	if script_id == null:
		problems.append("no camera_zone.gd")
		return text
	var rooms: Dictionary[String, Rect2i] = {
		"ZoneP2TalkRoom": PHASE_2_ROOM, "ZoneBeelzebubRoom": END_ROOM.merge(END_OPENING)}
	var shapes: String = ""
	var nodes: String = ""
	for zone: String in rooms:
		var rect: Rect2 = Rect2(Vector2(rooms[zone].position) * TILE, Vector2(rooms[zone].size) * TILE)
		shapes += "\n[sub_resource type=\"RectangleShape2D\" id=\"RectangleShape2D_%s\"]\nsize = Vector2(%d, %d)\n" \
				% [zone, rect.size.x, rect.size.y]
		nodes += ("\n[node name=\"%s\" type=\"Area2D\" parent=\"CameraZones\"]\ncollision_layer = %d\ncollision_mask = 0\n"
				+ "monitoring = false\nmonitorable = false\nscript = ExtResource(\"%s\")\ncamera = false\n"
				+ "\n[node name=\"CollisionShape2D\" type=\"CollisionShape2D\" parent=\"CameraZones/%s\"]\n"
				+ "position = Vector2(%d, %d)\nshape = SubResource(\"RectangleShape2D_%s\")\n") \
				% [zone, ZONE_LAYER, script_id.get_string(1), zone, rect.get_center().x, rect.get_center().y, zone]
	var last_zone: int = text.rfind("parent=\"CameraZones")
	var after_zones: int = text.find("\n[node ", last_zone)
	var first_node: int = text.find("\n[node ")
	if last_zone < 0 or after_zones < 0 or first_node < 0:
		problems.append("no CameraZones")
		return text
	text = text.insert(after_zones, nodes)
	return text.insert(first_node, shapes)


## add_level2_art.gd's shade, from the tiles as they are now.
func _shade(tiles: TileMapLayer, box: Rect2i) -> Image:
	var air := Image.create_empty(box.size.x, box.size.y, false, Image.FORMAT_L8)
	for row: int in box.size.y:
		for column: int in box.size.x:
			var open: float = 0.0 if RockScatter.is_rock(tiles, box.position + Vector2i(column, row)) else 1.0
			air.set_pixel(column, row, Color(open, open, open))
	var soft := Image.create_empty(box.size.x, box.size.y, false, Image.FORMAT_L8)
	for row: int in box.size.y:
		for column: int in box.size.x:
			var sum: float = 0.0
			for dy: int in range(-1, 2):
				for dx: int in range(-1, 2):
					sum += air.get_pixel(clampi(column + dx, 0, box.size.x - 1), clampi(row + dy, 0, box.size.y - 1)).r
			var grey: float = lerpf(SHADE_ROCK, SHADE_AIR, sum / 9.0)
			soft.set_pixel(column, row, Color(grey, grey, grey))
	var per_tile: int = roundi(TILE / SHADE_SCALE)
	soft.resize(box.size.x * per_tile, box.size.y * per_tile, Image.INTERPOLATE_CUBIC)
	return soft


func _position(at: Vector2) -> String:
	return "position = Vector2(%s, %s)" % [snappedf(at.x, 0.00001), snappedf(at.y, 0.00001)]


## Replaces old inside the node block that starts with header.
func _in_block(text: String, header: String, old: String, new: String, problems: PackedStringArray) -> String:
	var start: int = text.find(header)
	var end: int = text.find("\n[", start + 1)
	var at: int = text.find(old, start)
	if start < 0 or at < 0 or (end >= 0 and at > end):
		problems.append("no %s in %s" % [old, header])
		return text
	return text.substr(0, at) + new + text.substr(at + old.length())


func _without_block(text: String, header: String, problems: PackedStringArray) -> String:
	var start: int = text.find(header)
	var end: int = text.find("\n[", start + 1)
	if start < 0 or end < 0:
		problems.append("no %s" % header)
		return text
	return text.substr(0, start) + text.substr(end + 1)


func _replace_line(text: String, begins: String, new: String, problems: PackedStringArray) -> String:
	var start: int = text.find("\n" + begins)
	if start < 0 or text.find("\n" + begins, start + 1) >= 0:
		problems.append("not one %s" % begins)
		return text
	var end: int = text.find("\n", start + 1)
	return text.substr(0, start + 1) + new + text.substr(end)


func _insert_before(text: String, mark: String, added: String, problems: PackedStringArray) -> String:
	var at: int = text.find(mark)
	if at < 0:
		problems.append("no %s" % mark.strip_edges())
		return text
	return text.insert(at, added)


func _replace(text: String, old: String, new: String, problems: PackedStringArray) -> String:
	if text.count(old) != 1:
		problems.append("%d times: %s" % [text.count(old), old.strip_edges()])
		return text
	return text.replace(old, new)


func _spikes_id(text: String) -> String:
	var found: RegExMatch = RegEx.create_from_string(
			"\\[ext_resource type=\"PackedScene\"[^\\]]* path=\"res://scenes/objects/traps/lethal_spikes_gluttony.tscn\" id=\"([^\"]+)\"\\]").search(text)
	return found.get_string(1) if found != null else ""
