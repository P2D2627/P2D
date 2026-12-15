extends "res://tests/support/base_test.gd"

const LitLevel = preload("res://tests/support/lit_level.gd")
const BackdropFiresScript := preload("res://scenes/others/backdrop_fires/backdrop_fires.gd")
const BackdropStats := preload("res://scenes/others/backdrop_fires/backdrop_fires_stats.gd")
const SHIPPED: BackdropStats = preload("res://scenes/others/backdrop_fires/lust_backdrop_fires_stats.tres")
const DARKENED: PackedStringArray = ["ZoneP2SEGapE", "ZoneP1RoomTL", "ZoneP2EastShaftMid", "ZoneP1TopRight2",
		"ZoneP3BigColumnTop", "ZoneP2HallHigh", "ZoneP2SERoom", "ZoneP2ChamberHigh"]
const BURNING: PackedStringArray = ["ZoneP1RoomTL", "ZoneP1TopRight2", "ZoneP3BigColumnTop", "ZoneP2SERoom",
		"ZoneP2ChamberHigh"]
const FIRES_PATH: NodePath = ^"LivingBackdrop"
const BACKDROP_PATH: NodePath = ^"Backdrop"
const LAYER_NAMES: Array[StringName] = [&"Far", &"Mid"]
const SAMPLES_PER_SCREEN: float = 4.0
const WRONG_SHOWN: int = 6

var _failed: bool = false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	root.size = Vector2i(int(ProjectSettings.get_setting("display/window/size/viewport_width")),
			int(ProjectSettings.get_setting("display/window/size/viewport_height")))
	await process_frame
	_check(SHIPPED.thunder_rooms.is_empty(), "the level lists no room to keep without backdrop flames%s"
			% _listed(SHIPPED.thunder_rooms))
	var everywhere: int = await _flames_as_shipped()
	_check(everywhere > 0, "the backdrop burns with the level's own %d thunder rooms: %d flames"
			% [SHIPPED.thunder_rooms.size(), everywhere])
	var level: Node2D = await _open_with(DARKENED)
	var zones: Dictionary[String, CameraZone] = _zones(level)
	var rooms: PackedStringArray = DARKENED.duplicate()
	for room: String in SHIPPED.thunder_rooms:
		if not rooms.has(room):
			rooms.append(room)
	var missing := PackedStringArray()
	for room: String in rooms:
		if not zones.has(room):
			missing.append(room)
	_check(missing.is_empty(), "the %d thunder rooms, the level's own and the test's, are camera zones of the level%s"
			% [rooms.size(), _listed(missing)])
	var rocks: Array[ParallaxSprite] = _burning_rocks(level.get_node(BACKDROP_PATH))
	var flames: int = _count_flames(rocks)
	_check(flames > 0 and (flames < everywhere or not SHIPPED.thunder_rooms.is_empty()),
			"with %d thunder rooms the backdrop still burns outside them: %d flames on %d rocks in %s"
			% [DARKENED.size(), flames, rocks.size(), ", ".join(LAYER_NAMES)])
	var camera := root.get_viewport().get_camera_2d() as GameCamera
	_check(camera != null, "the level's camera is a GameCamera")
	if camera != null:
		for room: String in DARKENED:
			if zones.has(room):
				_no_flame_in_sight(room, camera.get_zone_view(zones[room]), rocks)
	await LitLevel.close(self, level)
	quit(1 if _failed else 0)


func _flames_as_shipped() -> int:
	var level: Node2D = await _open_with(SHIPPED.thunder_rooms)
	var zones: Dictionary[String, CameraZone] = _zones(level)
	var rocks: Array[ParallaxSprite] = _burning_rocks(level.get_node(BACKDROP_PATH))
	var camera := root.get_viewport().get_camera_2d() as GameCamera
	var without := PackedStringArray()
	for room: String in BURNING:
		if camera == null or not zones.has(room) or _rocks_in_sight(camera.get_zone_view(zones[room]), rocks).is_empty():
			without.append(room)
	_check(without.is_empty(), ("%d of the rooms the test darkens, those with seated rocks in sight, show backdrop"
			+ " flames in the level%s") % [BURNING.size(), _listed(without)])
	var flames: int = _count_flames(rocks)
	await LitLevel.close(self, level)
	return flames


func _open_with(rooms: PackedStringArray) -> Node2D:
	var stats := SHIPPED.duplicate() as BackdropStats
	stats.thunder_rooms = rooms
	var dress := func(node: Node) -> void:
		var fires := node as BackdropFiresScript
		if fires != null:
			fires.stats = stats
	node_added.connect(dress)
	var level: Node2D = await LitLevel.open(self)
	node_added.disconnect(dress)
	return level


func _count_flames(rocks: Array[ParallaxSprite]) -> int:
	var flames: int = 0
	for rock: ParallaxSprite in rocks:
		flames += _quads(rock).size()
	return flames


func _no_flame_in_sight(room: String, view: Dictionary, rocks: Array[ParallaxSprite]) -> void:
	var spots: Vector2i = _camera_spots(view)
	var seen: Dictionary[String, bool] = _rocks_in_sight(view, rocks)
	_check(seen.is_empty(), "%s shows no backdrop flame from any of its %d camera spots (zoom %.2f)%s"
			% [room, (spots.y + 1) * (spots.x + 1), float(view["zoom"]), _listed(PackedStringArray(seen.keys()))])


func _camera_spots(view: Dictionary) -> Vector2i:
	var screen: Vector2 = view["screen"]
	var range_of_centres: Vector2 = (view["view"] as Rect2).size - screen
	var step: Vector2 = screen / SAMPLES_PER_SCREEN
	return Vector2i(maxi(1, ceili(range_of_centres.x / step.x)), maxi(1, ceili(range_of_centres.y / step.y)))


func _rocks_in_sight(view: Dictionary, rocks: Array[ParallaxSprite]) -> Dictionary[String, bool]:
	var screen: Vector2 = view["screen"]
	var box: Rect2 = view["view"]
	var low: Vector2 = box.position + screen * 0.5
	var high: Vector2 = box.end - screen * 0.5
	var spots: Vector2i = _camera_spots(view)
	var seen: Dictionary[String, bool] = {}
	for row: int in spots.y + 1:
		for column: int in spots.x + 1:
			var centre := Vector2(lerpf(low.x, high.x, float(column) / spots.x),
					lerpf(low.y, high.y, float(row) / spots.y))
			var sight := Rect2(centre - screen * 0.5, screen)
			for rock: ParallaxSprite in rocks:
				var shift: float = rock.slide_x(centre.x) - rock.global_position.x
				for quad: ColorRect in _quads(rock):
					var rect: Rect2 = quad.get_global_rect()
					rect.position.x += shift
					if sight.intersects(rect):
						seen["%s/%s" % [rock.get_parent().name, rock.name]] = true
	return seen


func _zones(level: Node) -> Dictionary[String, CameraZone]:
	var zones: Dictionary[String, CameraZone] = {}
	for node: Node in get_nodes_in_group(CameraZone.GROUP):
		if level.is_ancestor_of(node):
			zones[String(node.name)] = node as CameraZone
	return zones


func _burning_rocks(backdrop: Node) -> Array[ParallaxSprite]:
	var rocks: Array[ParallaxSprite] = []
	for layer_name: StringName in LAYER_NAMES:
		for child: Node in backdrop.get_node(NodePath(layer_name)).get_children():
			var rock := child as ParallaxSprite
			if rock != null and not _quads(rock).is_empty():
				rocks.append(rock)
	return rocks


func _quads(rock: Node) -> Array[ColorRect]:
	var quads: Array[ColorRect] = []
	for node: Node in rock.find_children("*", "ColorRect", true, false):
		quads.append(node as ColorRect)
	return quads


func _listed(wrong: PackedStringArray) -> String:
	return "" if wrong.is_empty() else "; %d wrong, the first: %s" % [wrong.size(), ", ".join(wrong.slice(0, WRONG_SHOWN))]


func _check(passed: bool, what: String) -> void:
	print("%s %s" % ["PASS" if passed else "FAIL", what])
	_failed = _failed or not passed
