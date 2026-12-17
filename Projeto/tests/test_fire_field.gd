extends "res://tests/support/base_test.gd"

const LitLevel = preload("res://tests/support/lit_level.gd")
const SceneSignature = preload("res://tests/support/scene_signature.gd")
const FIRES_PATH: NodePath = ^"ProtoFires"
const TILES_PATH: NodePath = ^"Tiles"
const RIM_PATHS: Array[NodePath] = [^"Art/StoneRim", ^"ProtoDepth/Rim"]
const SLABS_PATH: NodePath = ^"ProtoSlabs"
const FLOOR_PREFIX: String = "Floor"
const WALL_DARK: float = 0.45
const FLOOR_DARK: float = 0.6
const OBJECT_DARK: float = 0.6
const HAZARD_DARK: float = 1.0
const NEAR_LIGHT: float = 0.15
const LIT_REACH: float = 0.8
const FLOOR_LIFT: float = 0.25
const FLOOR_PROBE_DEPTH: float = 6.0
const LIGHTS_PER_ITEM: int = 15
const BIG_LIGHT_RADIUS: float = 950.0
const RADIUS_SLACK: float = 1.0
const MOVING: Array[StringName] = []
const WRONG_SHOWN: int = 6

var _failed: bool = false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var level: Node2D = await LitLevel.open(self)
	var tiles := level.get_node(TILES_PATH) as TileMapLayer
	var items: Dictionary[CanvasItem, float] = _lit_items(level)
	var field: Texture2D = _field_of(items)
	_check(field != null, "the terrain reads a fire field (%s)" % field)
	if field != null:
		var near: CanvasItem = LitLevel.near(level)
		var near_look := near.material as ShaderMaterial if near != null else null
		var looks: Array[ShaderMaterial] = _looks_on(items, near_look)
		_items_darken_by_kind(level, items, field)
		_one_field_one_flicker(looks, field)
		var near_light: Variant = near_look.get_shader_parameter(&"fire_light") if near_look != null else null
		_check(near_light != null and is_equal_approx(float(near_light), NEAR_LIGHT),
				"the Near rocks take the field's light at %.2f (%s)" % [NEAR_LIGHT, near_light])
		var image: Image = field.get_image()
		_check(image != null and not image.is_empty(), "the field can be read (%s)" % image)
		if image != null and not image.is_empty():
			if image.is_compressed():
				image.decompress()
			var frame := Rect2(looks[0].get_shader_parameter(&"field_origin") as Vector2,
					looks[0].get_shader_parameter(&"field_size") as Vector2)
			_fires_light_round_them(level, image, frame)
			_floors_keep_their_band(tiles, image, frame)
		_fingerprint(level, items, field, near_look)
	_few_lights_on_each_block(level, tiles)
	await LitLevel.close(self, level)
	quit(1 if _failed else 0)


func _lit_items(level: Node) -> Dictionary[CanvasItem, float]:
	var items: Dictionary[CanvasItem, float] = {}
	for path: NodePath in RIM_PATHS:
		var rim: Node = level.get_node_or_null(path)
		for child: Node in rim.get_children() if rim != null else []:
			if child is Sprite2D:
				items[child as CanvasItem] = FLOOR_DARK if String(child.name).begins_with(FLOOR_PREFIX) else WALL_DARK
	for node: Node in level.find_children("*", "Area2D", true, false):
		if node is LethalSpikes:
			items[node as CanvasItem] = HAZARD_DARK
	for node: Node in level.find_children("*", "Node2D", true, false):
		if node is GateArt:
			var gate := node as GateArt
			var layers: Array[Sprite2D] = gate.get_frame_layers()
			layers.append(gate.get_door())
			for layer: Sprite2D in layers:
				if layer != null:
					items[layer] = OBJECT_DARK
		elif node is CollapsingPlatformArt:
			for child: Node in node.get_children():
				if child is Sprite2D:
					items[child as CanvasItem] = OBJECT_DARK
	var slabs: Node = level.get_node_or_null(SLABS_PATH)
	for child: Node in slabs.get_children() if slabs != null else []:
		if child is Sprite2D:
			items[child as CanvasItem] = OBJECT_DARK
	return items


func _field_of(items: Dictionary[CanvasItem, float]) -> Texture2D:
	for item: CanvasItem in items:
		var look := item.material as ShaderMaterial
		if look != null and look.get_shader_parameter(&"field") is Texture2D:
			return look.get_shader_parameter(&"field") as Texture2D
	return null


func _looks_on(items: Dictionary[CanvasItem, float], near_look: ShaderMaterial) -> Array[ShaderMaterial]:
	var looks: Array[ShaderMaterial] = []
	for item: CanvasItem in items:
		var look := item.material as ShaderMaterial
		if look != null and not looks.has(look) and look.get_shader_parameter(&"field") != null:
			looks.append(look)
	if near_look != null:
		looks.append(near_look)
	return looks


func _items_darken_by_kind(level: Node, items: Dictionary[CanvasItem, float], field: Texture2D) -> void:
	var counts: Dictionary[float, int] = {}
	var own: int = 0
	var wrong := PackedStringArray()
	for item: CanvasItem in items:
		var look := item.material as ShaderMaterial
		if look == null or look.get_shader_parameter(&"field") != field:
			if look != null and look.shader != StoneRim.FADE_SHADER:
				own += 1
				continue
			wrong.append("%s without the field" % level.get_path_to(item))
			continue
		var dark: float = float(look.get_shader_parameter(&"dark_floor"))
		counts[items[item]] = counts.get(items[item], 0) + 1
		if not is_equal_approx(dark, items[item]):
			wrong.append("%s darkens to %.2f" % [level.get_path_to(item), dark])
	_check(wrong.is_empty() and counts.size() == 3, ("away from the fires, %d walls and ceilings darken to %.2f, %d"
			+ " floors, gates, platforms and slabs to %.2f and %d hazards not at all; %d with a look of their own"
			+ " keep it%s") % [counts.get(WALL_DARK, 0), WALL_DARK, counts.get(FLOOR_DARK, 0), FLOOR_DARK,
			counts.get(HAZARD_DARK, 0), own, _listed(wrong)])


func _one_field_one_flicker(looks: Array[ShaderMaterial], field: Texture2D) -> void:
	var wrong := PackedStringArray()
	var first: ShaderMaterial = looks[0]
	for look: ShaderMaterial in looks:
		if look.get_shader_parameter(&"field") != field:
			wrong.append("a look reads another field")
		for uniform: StringName in [&"field_origin", &"field_size", &"flicker_depth", &"flicker_hz"]:
			if look.get_shader_parameter(uniform) != first.get_shader_parameter(uniform):
				wrong.append("%s %s against %s" % [uniform, look.get_shader_parameter(uniform),
						first.get_shader_parameter(uniform)])
	_check(wrong.is_empty(), ("the terrain's %d looks and the Near rocks read one field, %d x %d, and flicker as"
			+ " one%s") % [looks.size() - 1, field.get_width(), field.get_height(), _listed(wrong)])


func _fires_light_round_them(level: Node, image: Image, frame: Rect2) -> void:
	var fires: Node = level.get_node_or_null(FIRES_PATH)
	var small: int = 0
	var big: int = 0
	var dimmest := Vector2(INF, INF)
	var wrong := PackedStringArray()
	for fire: Node in fires.get_children() if fires != null else []:
		var flame: Sprite2D = _flame(fire)
		if flame == null:
			continue
		var middle: Vector2 = flame.to_global(Vector2(0.0, -float(flame.texture.get_height()) * 0.5))
		var at: Color = _sample(image, frame, middle)
		var is_big: bool = _has_big_light(fire)
		big += 1 if is_big else 0
		small += 0 if is_big else 1
		dimmest = Vector2(minf(dimmest.x, at.r), minf(dimmest.y, at.g if not is_big else INF))
		if at.r < LIT_REACH or (not is_big and at.g <= 0.0):
			wrong.append("%s (reach %.2f, light %.2f)" % [middle, at.r, at.g])
	_check(small > 0 and big > 0 and wrong.is_empty(), ("at the flame of each of %d small and %d big fires the field"
			+ " reaches %.1f or more (least %.2f), and each small one adds its light (least %.3f)%s")
			% [small, big, LIT_REACH, dimmest.x, dimmest.y, _listed(wrong)])


func _floors_keep_their_band(tiles: TileMapLayer, image: Image, frame: Rect2) -> void:
	var tile: float = float(tiles.tile_set.tile_size.y)
	var floors: int = 0
	var least: float = INF
	var wrong := PackedStringArray()
	var map_top: int = tiles.get_used_rect().position.y
	for cell: Vector2i in tiles.get_used_cells():
		if cell.y == map_top or not _is_rock(tiles, cell) or _is_rock(tiles, cell + Vector2i.UP):
			continue
		floors += 1
		var surface: Vector2 = tiles.to_global(tiles.map_to_local(cell) + Vector2(0.0, -tile * 0.5 + FLOOR_PROBE_DEPTH))
		var reach: float = _sample(image, frame, surface).r
		least = minf(least, reach)
		if reach < FLOOR_LIFT - 1.0 / 255.0:
			wrong.append("%s (%.2f)" % [cell, reach])
	_check(floors > 0 and wrong.is_empty(), "the top of each of %d floor tiles keeps the floor's lift, %.2f (least %.2f)%s"
			% [floors, FLOOR_LIFT, least, _listed(wrong)])


func _few_lights_on_each_block(level: Node, tiles: TileMapLayer) -> void:
	var block: float = float(tiles.rendering_quadrant_size * tiles.tile_set.tile_size.x)
	var counts: Dictionary[Vector2i, int] = {}
	var fires: Node = level.get_node_or_null(FIRES_PATH)
	for node: Node in fires.find_children("*", "PointLight2D", true, false) if fires != null else []:
		var light := node as PointLight2D
		if light.range_item_cull_mask & tiles.light_mask == 0 or light.texture == null:
			continue
		var radius: float = light.texture_scale * float(light.texture.get_width()) * 0.5
		var at: Vector2 = tiles.to_local(light.global_position)
		for y: int in range(floori((at.y - radius) / block), floori((at.y + radius) / block) + 1):
			for x: int in range(floori((at.x - radius) / block), floori((at.x + radius) / block) + 1):
				counts[Vector2i(x, y)] = counts.get(Vector2i(x, y), 0) + 1
	var most: int = 0
	for count: int in counts.values():
		most = maxi(most, count)
	_check(most <= LIGHTS_PER_ITEM, "at most %d of the fires' lights reach one %.0f px block of tiles (most %d)"
			% [LIGHTS_PER_ITEM, block, most])


func _fingerprint(level: Node, items: Dictionary[CanvasItem, float], field: Texture2D,
		near_look: ShaderMaterial) -> void:
	var lines := PackedStringArray(["field " + SceneSignature.describe(field)])
	var paths: Array[String] = []
	var by_path: Dictionary[String, CanvasItem] = {}
	for item: CanvasItem in items:
		var path := String(level.get_path_to(item))
		paths.append(path)
		by_path[path] = item
	paths.sort()
	for path: String in paths:
		lines.append("%s %s" % [path, SceneSignature.describe_material(by_path[path].material, MOVING)])
	lines.append("Near " + SceneSignature.describe_material(near_look, MOVING))
	var fingerprint: String = SceneSignature.of_lines(lines)
	print("fingerprint of the fire field and its looks: %s" % fingerprint)
	var expected: String = SceneSignature.expected()
	if not expected.is_empty():
		_check(fingerprint == expected, "the fire field and its looks are as they were (%s, expected %s)"
				% [fingerprint, expected])


func _sample(image: Image, frame: Rect2, at: Vector2) -> Color:
	var uv: Vector2 = (at - frame.position) / frame.size
	var pixel := Vector2i((uv * Vector2(image.get_size())).floor())
	if pixel.x < 0 or pixel.y < 0 or pixel.x >= image.get_width() or pixel.y >= image.get_height():
		return Color(0.0, 0.0, 0.0, 0.0)
	return image.get_pixelv(pixel)


func _has_big_light(fire: Node) -> bool:
	for child: Node in fire.get_children():
		var light := child as PointLight2D
		if light != null and light.texture != null and absf(light.texture_scale
				* float(light.texture.get_width()) * 0.5 - BIG_LIGHT_RADIUS) <= RADIUS_SLACK:
			return true
	return false


func _flame(fire: Node) -> Sprite2D:
	for child: Node in fire.get_children():
		var flame := child as Sprite2D
		if flame != null and flame.hframes > 1:
			return flame
	return null


func _is_rock(tiles: TileMapLayer, cell: Vector2i) -> bool:
	return tiles.get_cell_source_id(cell) != -1 and tiles.get_cell_alternative_tile(cell) == 0


func _listed(wrong: PackedStringArray) -> String:
	return "" if wrong.is_empty() else "; %d wrong, the first: %s" % [wrong.size(), ", ".join(wrong.slice(0, WRONG_SHOWN))]


func _check(passed: bool, what: String) -> void:
	print("%s %s" % ["PASS" if passed else "FAIL", what])
	_failed = _failed or not passed
