extends Node

const Stats := preload("res://scenes/others/fire_field/fire_field_stats.gd")
const FIELD_SHADER: Shader = preload("res://scenes/others/fire_field/fire_field.gdshader")
const RIM_PATH: NodePath = ^"Art/StoneRim"
const TWINS_PATH: NodePath = ^"ProtoDepth/Rim"
const SLABS_PATH: NodePath = ^"ProtoSlabs"
const CELL: int = 12
const TILE: int = 48
const SIDES: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
const HEAT_SCALE: float = 0.9
const MIN_DARKNESS: float = 0.01
const CURVE_STEPS: int = 64
const UNSEEN: int = 0
const REACHED: int = 1
const NEIGHBOURS: Array[Vector2i] = [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1),
		Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1)]
const FACE_LEFT: int = 1
const FACE_RIGHT: int = 2
const FACE_UP: int = 4
const FACE_DOWN: int = 8
const FACE_UP_LEFT: int = 16
const FACE_UP_RIGHT: int = 32
const FACE_DOWN_LEFT: int = 64
const FACE_DOWN_RIGHT: int = 128
const ALL_FACES: int = 255
const VARIANT_FLOOR: StringName = &"floor"
const VARIANT_ROCK: StringName = &"rock"
const VARIANT_OBJECT: StringName = &"object"
const VARIANT_HAZARD: StringName = &"hazard"
const VARIANT_META: StringName = &"fire_field_variant"
const RIM_UNIFORMS: Array[StringName] = [&"mode", &"surface_row", &"corner_point", &"fade_length",
		&"min_brightness"]
const SETTINGS_PATH: NodePath = ^"/root/Settings"

@export var stats: Stats

static var _cached_key: int = 0
static var _cached_texture: ImageTexture
static var _cached_counts := Vector2i.ZERO

var _texture: ImageTexture
var _origin := Vector2.ZERO
var _size := Vector2.ONE
var _heat_tint := Vector3.ONE
var _flicker_depth: float = 0.0
var _looks: Dictionary[String, ShaderMaterial] = {}
var _items: Dictionary[CanvasItem, Material] = {}
var _on: bool = true
var _settings: GameSettings


func setup(level: Node2D, grid: PackedByteArray, grid_size: Vector2i, origin: Vector2,
		centers: PackedVector2Array, radii: PackedFloat32Array, lit_centers: PackedVector2Array,
		lit_radius: float, energy: float, falloff: Gradient, fire_color: Color, darkness: Color) -> void:
	if stats == null:
		stats = Stats.new()
	_settings = get_node_or_null(SETTINGS_PATH) as GameSettings
	if _settings != null and not _settings.option_changed.is_connected(_on_option_changed):
		_settings.option_changed.connect(_on_option_changed)
	var started: int = Time.get_ticks_usec()
	_origin = origin
	@warning_ignore("integer_division")
	var cells := Vector2i(grid_size * (TILE / CELL))
	_size = Vector2(cells * CELL)
	var lit_plume: float = lit_radius * stats.lit_plume_share
	var key: int = hash([grid, grid_size, _origin, centers, radii, lit_centers, lit_plume, energy,
			falloff.offsets, falloff.colors, stats.plume_share, stats.floor_band, stats.floor_sink,
			stats.rock_depth, stats.floor_lift])
	var from_cache: bool = key == _cached_key and _cached_texture != null
	if not from_cache:
		_cached_texture = _build(grid, grid_size, cells, centers, radii, lit_centers, lit_plume, energy, falloff)
		_cached_key = key
	_texture = _cached_texture
	var built_ms: float = (Time.get_ticks_usec() - started) / 1000.0
	_flicker_depth = _tremble_depth()
	set_darkness(darkness, fire_color)
	var counts: Dictionary = _give_looks(level)
	print(("FireField: %d small fires (%d in open air), %d big fires reaching %.0f px, %d floor tiles, "
			+ "field %d x %d cells of %d px, %s in %.0f ms; looks on %d rim pieces (%d floors), %d hazards, "
			+ "%d object sprites, %d skipped")
			% [centers.size(), _cached_counts.x, lit_centers.size(), lit_plume, _cached_counts.y, cells.x,
			cells.y, CELL, "from the cache" if from_cache else "built", built_ms, counts[&"rim"],
			counts[&"floors"], counts[&"hazards"], counts[&"objects"], counts[&"skipped"]])


func set_on(value: bool) -> void:
	if value == _on:
		return
	_on = value
	for item: CanvasItem in _items:
		if is_instance_valid(item):
			item.material = _look_for(item) if value else _items[item]


func set_darkness(darkness: Color, fire_color: Color) -> void:
	_heat_tint = Vector3(fire_color.r / maxf(darkness.r, MIN_DARKNESS),
			fire_color.g / maxf(darkness.g, MIN_DARKNESS), fire_color.b / maxf(darkness.b, MIN_DARKNESS))
	for look: ShaderMaterial in _looks.values():
		look.set_shader_parameter(&"heat_tint", _heat_tint)


func lend_to(look: ShaderMaterial) -> void:
	_share_field(look)
	_looks["lent %d" % look.get_instance_id()] = look


func get_field() -> Texture2D:
	return _texture


func get_field_rect() -> Rect2:
	return Rect2(_origin, _size)


func _on_option_changed(section: String, _key: String) -> void:
	if section != GameSettings.SECTION_EFFECTS:
		return
	var depth: float = _tremble_depth()
	if depth == _flicker_depth:
		return
	_flicker_depth = depth
	for look: ShaderMaterial in _looks.values():
		look.set_shader_parameter(&"flicker_depth", _flicker_depth)


func _tremble_depth() -> float:
	var still: bool = _settings != null and (_settings.is_reduce_motion_on() or not _settings.is_background_motion_on())
	return 0.0 if still else stats.flicker_depth


func _build(grid: PackedByteArray, tiles: Vector2i, cells: Vector2i, centers: PackedVector2Array,
		radii: PackedFloat32Array, lit_centers: PackedVector2Array, lit_plume: float, energy: float,
		falloff: Gradient) -> ImageTexture:
	var data := PackedByteArray()
	data.resize(cells.x * cells.y * 2)
	var curve := PackedFloat32Array()
	for step: int in CURVE_STEPS + 1:
		curve.append(falloff.sample(float(step) / CURVE_STEPS).a * energy / HEAT_SCALE * 255.0)
	var floors: int = _paint_floors(data, grid, tiles, cells)
	var lit: int = 0
	for k: int in centers.size():
		if _paint_fire(data, grid, tiles, cells, centers[k] - _origin, radii[k], radii[k] * stats.plume_share,
				curve):
			lit += 1
	if lit_plume > 0.0:
		for center: Vector2 in lit_centers:
			_paint_fire(data, grid, tiles, cells, center - _origin, 0.0, lit_plume, curve)
	_cached_counts = Vector2i(lit, floors)
	return ImageTexture.create_from_image(Image.create_from_data(cells.x, cells.y, false, Image.FORMAT_RG8, data))


func _paint_floors(data: PackedByteArray, grid: PackedByteArray, tiles: Vector2i, cells: Vector2i) -> int:
	@warning_ignore("integer_division")
	var per_tile: int = TILE / CELL
	var count: int = 0
	for ty: int in range(1, tiles.y):
		for tx: int in tiles.x:
			if grid[ty * tiles.x + tx] != 1 or grid[(ty - 1) * tiles.x + tx] == 1:
				continue
			count += 1
			var surface: float = ty * TILE
			var top: float = surface - stats.floor_band
			var above: int = ty - 1
			while above >= 0 and grid[above * tiles.x + tx] != 1 and (above + 1) * TILE > top:
				above -= 1
			if above >= 0 and grid[above * tiles.x + tx] == 1:
				top = maxf(top, (above + 1) * TILE - stats.rock_depth)
			var first_row: int = maxi(floori(top / CELL), 0)
			var last_row: int = mini(ceili((surface + stats.floor_sink) / CELL), cells.y)
			for row: int in range(first_row, last_row):
				var y: float = (row + 0.5) * CELL
				var near: float = 1.0 if y >= surface else 1.0 - (surface - y) / maxf(stats.floor_band, 1.0)
				var value: int = int(near * stats.floor_lift * 255.0)
				for column: int in range(tx * per_tile, (tx + 1) * per_tile):
					var i: int = (row * cells.x + column) * 2
					data[i] = maxi(data[i], value)
	return count


func _paint_fire(data: PackedByteArray, grid: PackedByteArray, tiles: Vector2i, cells: Vector2i, center: Vector2,
		radius: float, plume: float, curve: PackedFloat32Array) -> bool:
	var reach: int = ceili(plume / TILE) + 1
	var side: int = reach * 2 + 1
	var home := Vector2i((center / TILE).floor())
	var corner: Vector2i = home - Vector2i(reach, reach)
	var start: Vector2i = home
	if _is_rock(grid, tiles, start):
		start = Vector2i(-1, -1)
		var nearest: float = INF
		for way: Vector2i in [Vector2i.UP, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.DOWN]:
			var tile: Vector2i = home + way
			var middle: Vector2 = (Vector2(tile) + Vector2(0.5, 0.5)) * TILE
			if not _is_rock(grid, tiles, tile) and middle.distance_to(center) < nearest:
				nearest = middle.distance_to(center)
				start = tile
		if start.x < 0:
			return false
	var reached := PackedByteArray()
	reached.resize(side * side)
	var queue: Array[Vector2i] = [start]
	reached[(start.y - corner.y) * side + start.x - corner.x] = REACHED
	var head: int = 0
	while head < queue.size():
		var tile: Vector2i = queue[head]
		head += 1
		for way: Vector2i in SIDES:
			var next: Vector2i = tile + way
			var local: Vector2i = next - corner
			if local.x < 0 or local.y < 0 or local.x >= side or local.y >= side:
				continue
			if reached[local.y * side + local.x] != UNSEEN or _is_rock(grid, tiles, next):
				continue
			if (Vector2(next) + Vector2(0.5, 0.5)).distance_to(center / TILE) > reach:
				continue
			reached[local.y * side + local.x] = REACHED
			queue.append(next)
	var faces: PackedByteArray = _faces(reached, grid, tiles, corner, side)
	var rock_depth: float = stats.rock_depth
	var first_row: int = maxi(floori((center.y - plume) / CELL), 0)
	var last_row: int = mini(ceili((center.y + plume) / CELL), cells.y)
	for row: int in range(first_row, last_row):
		var y: float = (row + 0.5) * CELL
		var across: float = plume * plume - (y - center.y) * (y - center.y)
		if across <= 0.0:
			continue
		across = sqrt(across)
		var tile_y: int = floori(y / TILE)
		var local_y: int = tile_y - corner.y
		if local_y < 0 or local_y >= side:
			continue
		var inside_y: float = y - tile_y * TILE
		var up: bool = inside_y < rock_depth
		var down: bool = inside_y > TILE - rock_depth
		for column: int in range(maxi(floori((center.x - across) / CELL), 0),
				mini(ceili((center.x + across) / CELL), cells.x)):
			var x: float = (column + 0.5) * CELL
			var tile_x: int = floori(x / TILE)
			var local_x: int = tile_x - corner.x
			if local_x < 0 or local_x >= side:
				continue
			var face: int = faces[local_y * side + local_x]
			if face == 0:
				continue
			if face != ALL_FACES:
				var inside_x: float = x - tile_x * TILE
				var left: bool = inside_x < rock_depth
				var right: bool = inside_x > TILE - rock_depth
				if not (((face & FACE_LEFT) != 0 and left) or ((face & FACE_RIGHT) != 0 and right)
						or ((face & FACE_UP) != 0 and up) or ((face & FACE_DOWN) != 0 and down)
						or ((face & FACE_UP_LEFT) != 0 and up and left) or ((face & FACE_UP_RIGHT) != 0 and up and right)
						or ((face & FACE_DOWN_LEFT) != 0 and down and left)
						or ((face & FACE_DOWN_RIGHT) != 0 and down and right)):
					continue
			var distance: float = Vector2(x, y).distance_to(center)
			if distance >= plume:
				continue
			var i: int = (row * cells.x + column) * 2
			data[i] = maxi(data[i], int((1.0 - distance / plume) * 255.0))
			if distance < radius:
				data[i + 1] = mini(data[i + 1] + roundi(curve[roundi(distance / radius * CURVE_STEPS)]), 255)
	return true


func _faces(reached: PackedByteArray, grid: PackedByteArray, tiles: Vector2i, corner: Vector2i,
		side: int) -> PackedByteArray:
	var faces := PackedByteArray()
	faces.resize(side * side)
	for y: int in side:
		for x: int in side:
			if reached[y * side + x] == REACHED:
				faces[y * side + x] = ALL_FACES
				continue
			if not _is_rock(grid, tiles, corner + Vector2i(x, y)):
				continue
			var face: int = 0
			for k: int in NEIGHBOURS.size():
				var n: Vector2i = Vector2i(x, y) + NEIGHBOURS[k]
				if n.x >= 0 and n.y >= 0 and n.x < side and n.y < side and reached[n.y * side + n.x] == REACHED:
					face |= 1 << k
			faces[y * side + x] = face
	return faces


func _is_rock(grid: PackedByteArray, tiles: Vector2i, tile: Vector2i) -> bool:
	if tile.x < 0 or tile.y < 0 or tile.x >= tiles.x or tile.y >= tiles.y:
		return true
	return grid[tile.y * tiles.x + tile.x] == 1


func _give_looks(level: Node2D) -> Dictionary:
	var counts: Dictionary = {&"rim": 0, &"floors": 0, &"hazards": 0, &"objects": 0, &"skipped": 0}
	for path: NodePath in [RIM_PATH, TWINS_PATH]:
		var rim: Node = level.get_node_or_null(path)
		if rim == null:
			continue
		for child: Node in rim.get_children():
			var piece := child as Sprite2D
			if piece == null:
				continue
			var is_floor: bool = String(piece.name).begins_with("Floor")
			_give(piece, VARIANT_FLOOR if is_floor else VARIANT_ROCK, counts, &"rim")
			counts[&"floors"] += 1 if is_floor else 0
	for node: Node in level.find_children("*", "Area2D", true, false):
		if node is LethalSpikes:
			_give(node as CanvasItem, VARIANT_HAZARD, counts, &"hazards")
	for node: Node in level.find_children("*", "Node2D", true, false):
		if node is GateArt:
			var gate := node as GateArt
			var layers: Array[Sprite2D] = gate.get_frame_layers()
			layers.append(gate.get_door())
			for layer: Sprite2D in layers:
				_give(layer, VARIANT_OBJECT, counts, &"objects")
		elif node is CollapsingPlatformArt:
			for child: Node in node.get_children():
				if child is Sprite2D:
					_give(child as CanvasItem, VARIANT_OBJECT, counts, &"objects")
	var slabs: Node = level.get_node_or_null(SLABS_PATH)
	if slabs != null:
		for child: Node in slabs.get_children():
			if child is Sprite2D:
				_give(child as CanvasItem, VARIANT_OBJECT, counts, &"objects")
	return counts


func _give(item: CanvasItem, variant: StringName, counts: Dictionary, kind: StringName) -> void:
	if item == null or _items.has(item):
		return
	var own := item.material as ShaderMaterial
	if item.material != null and (own == null or own.shader != StoneRim.FADE_SHADER):
		counts[&"skipped"] += 1
		return
	item.set_meta(VARIANT_META, variant)
	_items[item] = item.material
	item.material = _look_for(item)
	counts[kind] += 1


func _look_for(item: CanvasItem) -> ShaderMaterial:
	var variant: StringName = item.get_meta(VARIANT_META)
	var rim := _items[item] as ShaderMaterial
	var key: String = "%s %d" % [variant, rim.get_instance_id() if rim != null else 0]
	if _looks.has(key):
		return _looks[key]
	var look := ShaderMaterial.new()
	look.shader = FIELD_SHADER
	_share_field(look)
	look.set_shader_parameter(&"dark_reach", stats.dark_reach)
	var dark: float = {VARIANT_FLOOR: stats.floor_dark, VARIANT_ROCK: stats.rock_dark,
			VARIANT_OBJECT: stats.object_dark, VARIANT_HAZARD: stats.hazard_dark}[variant]
	look.set_shader_parameter(&"dark_floor", dark)
	if rim != null:
		look.set_shader_parameter(&"rim_fade", true)
		for uniform: StringName in RIM_UNIFORMS:
			look.set_shader_parameter(uniform, rim.get_shader_parameter(uniform))
	_looks[key] = look
	return look


func _share_field(look: ShaderMaterial) -> void:
	look.set_shader_parameter(&"field", _texture)
	look.set_shader_parameter(&"field_origin", _origin)
	look.set_shader_parameter(&"field_size", _size)
	look.set_shader_parameter(&"heat_tint", _heat_tint)
	look.set_shader_parameter(&"heat_scale", HEAT_SCALE)
	look.set_shader_parameter(&"flicker_depth", _flicker_depth)
	look.set_shader_parameter(&"flicker_hz", stats.flicker_hz)
