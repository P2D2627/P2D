extends Node2D

const Stats := preload("res://scenes/others/backdrop_fires/backdrop_fires_stats.gd")
const LightingRig := preload("res://scenes/levels/prototypes/lighting/lighting_rig.gd")
const FLAME_SHADER: Shader = preload("res://scenes/others/backdrop_fires/band_flame.gdshader")
const AIR_SHADER: Shader = preload("res://scenes/others/backdrop_fires/layer_air.gdshader")
const HEAT_SHADER: Shader = preload("res://scenes/others/backdrop_fires/layer_heat.gdshader")
const ROCK_SHADER: Shader = preload("res://scenes/others/backdrop_fires/rock_light.gdshader")
const NEAR_SHADER: Shader = preload("res://scenes/others/backdrop_fires/near_rock.gdshader")
const FireFieldScript := preload("res://scenes/others/fire_field/fire_field.gd")

const RIG_PATH: NodePath = ^"../LightingRig"
const TILES_PATH: NodePath = ^"Tiles"
const BACKDROP_PATH: NodePath = ^"Backdrop"
const SETTINGS_PATH: NodePath = ^"/root/Settings"
const LAYER_NAMES: Array[StringName] = [&"Far", &"Mid"]
const NEAR_PATH: NodePath = ^"Near"
const PLACEMENT_SEED: int = 394
const DECOR_SEED: int = 3940
const EMBER_FADE_OFFSETS: PackedFloat32Array = [0.0, 0.2, 0.8, 1.0]
const EMBER_SPEED_SPREAD: float = 0.2
const EMBER_HEIGHT_BIAS: float = 1.5
const EMBER_DOT: int = 16
const NOISE_SIZE: int = 256
const NOISE_FREQUENCY: float = 0.006
const NOISE_OCTAVES: int = 3
const NOISE_LACUNARITY: float = 2.0
const NOISE_CYCLES: float = NOISE_FREQUENCY * NOISE_SIZE
const FLAME_ABOVE: float = 1.3
const FLAME_BELOW: float = 0.5
const RUN_FADE_SHARE: float = 0.3
const FIELD_CELL: int = 32
const FIELD_ALIGN: int = 8
const PROFILE_STEP: int = 4
const SOLID_ALPHA: int = 128
const EMBER_REFRESH: float = 0.25
const VIEW_MARGIN: float = 32.0
const ANYWHERE := Rect2(-100000.0, -100000.0, 200000.0, 200000.0)
const DARK_REACH: float = 100000.0
const MIN_GAIN_SHARE: float = 0.05
const MIN_DEPTH: float = 0.01
const TONE_SAMPLES: int = 32

@export var stats: Stats
@export var on: bool = true

var _built: bool = false
var _rig: LightingRig
var _settings: GameSettings
var _tiles: TileMapLayer
var _rng := RandomNumberGenerator.new()
var _decor_rng := RandomNumberGenerator.new()
var _noise: ImageTexture
var _ember_dot: Texture2D
var _ember_look: CanvasItemMaterial
var _profiles: Dictionary[Texture2D, PackedInt32Array] = {}
var _tones: Dictionary[Texture2D, Color] = {}
var _layers: Array[Dictionary] = []
var _flame_holders: Array[Node2D] = []
var _flames: Array[Dictionary] = []
var _clock_looks: Array[ShaderMaterial] = []
var _tremble_looks: Array[ShaderMaterial] = []
var _hidden: PackedStringArray = []
var _still: bool = false
var _phase: float = 0.0
var _ember_clock: float = 0.0
var _last_wind_speed: float = 0.0
var _near: Node2D
var _near_haze: Material
var _near_look: ShaderMaterial
var _room_centres: Array[Rect2] = []
var _room_reach := PackedVector2Array()
var _dark_centres: Array[Rect2] = []
var _dark_reach := PackedVector2Array()
## How much of the glow shows, as last set: 1 out of the dark.
var _shown_in_dark: float = 1.0


func _process(delta: float) -> void:
	if not _built:
		_try_build()
		return
	if not _still:
		_phase += delta
		for look: ShaderMaterial in _clock_looks:
			look.set_shader_parameter(&"phase", _phase)
	var camera: Camera2D = get_viewport().get_camera_2d()
	if camera == null:
		return
	var center: Vector2 = camera.get_screen_center_position()
	var view: Vector2 = get_viewport().get_visible_rect().size / camera.zoom
	var corner: Vector2 = center - view * 0.5 - Vector2.ONE * VIEW_MARGIN
	var size: Vector2 = view + Vector2.ONE * VIEW_MARGIN * 2.0
	var lean: float = _wind() * stats.lean_per_wind
	var wind_speed: float = _rig.get_wind_speed()
	var wind_change: float = (wind_speed - _last_wind_speed) / delta if delta > 0.0 else 0.0
	_last_wind_speed = wind_speed
	_ember_clock -= delta
	var refresh: bool = _ember_clock <= 0.0
	if refresh:
		_ember_clock = EMBER_REFRESH
	for entry: Dictionary in _layers:
		var offset: float = center.x * (1.0 - float(entry[&"depth"]))
		for key: StringName in [&"back", &"front", &"heat"]:
			var sheet: ColorRect = entry[key]
			sheet.global_position = corner
			if sheet.size != size:
				sheet.size = size
			var look := sheet.material as ShaderMaterial
			look.set_shader_parameter(&"layer_offset", offset)
			look.set_shader_parameter(&"lean", lean)
		var rock_look: ShaderMaterial = entry[&"rock_look"]
		if rock_look != null:
			rock_look.set_shader_parameter(&"layer_offset", offset)
		var space: Node2D = entry[&"space"]
		space.global_position = Vector2(offset, 0.0)
		_blow_embers(entry, wind_speed, wind_change)
		if refresh:
			_aim_embers(entry, Rect2(corner - Vector2(offset, 0.0), size))
	_fade_in_the_dark()


## In a dark zone the glow, flames and embers go with his sight closing in: they light themselves, through any wall.
func _fade_in_the_dark() -> void:
	var shown: float = 1.0 - _rig.get_darkness()
	if is_equal_approx(shown, _shown_in_dark):
		return
	_shown_in_dark = shown
	var tint := Color(shown, shown, shown, shown)
	for entry: Dictionary in _layers:
		for key: StringName in [&"back", &"front", &"heat"]:
			(entry[key] as CanvasItem).modulate = tint
		(entry[&"space"] as CanvasItem).modulate = tint
	for holder: Node2D in _flame_holders:
		if is_instance_valid(holder):
			holder.modulate = tint


func keep_only(names: PackedStringArray) -> void:
	_hidden.clear()
	for layer: String in ["glow", "flames", "smoke", "embers", "fade"]:
		if not names.has(layer):
			_hidden.append(layer)
	_set_on(on)


func _try_build() -> void:
	var rig := get_node_or_null(RIG_PATH) as LightingRig
	if rig == null or not rig.is_ready():
		return
	_built = true
	_rig = rig
	if stats == null:
		stats = Stats.new()
	_last_wind_speed = _rig.get_wind_speed()
	_settings = get_node_or_null(SETTINGS_PATH) as GameSettings
	if _settings != null:
		_settings.option_changed.connect(_on_option_changed)
	var started: int = Time.get_ticks_usec()
	var level: Node = get_parent()
	_tiles = level.get_node(TILES_PATH) as TileMapLayer
	var backdrop: Node = level.get_node(BACKDROP_PATH)
	_rng.seed = PLACEMENT_SEED
	_decor_rng.seed = DECOR_SEED
	_make_looks()
	_read_zones(level)
	var report := PackedStringArray(["%d rooms, %d thunder rooms" % [_room_centres.size(), _dark_centres.size()]])
	for layer_name: StringName in LAYER_NAMES:
		var layer := backdrop.get_node(NodePath(layer_name)) as Node2D
		report.append(_build_layer(layer, layer_name))
	report.append(_build_near(level, backdrop))
	get_viewport().size_changed.connect(_reseat_flames)
	_still = _is_still()
	_set_on(on)
	print("BackdropFires: %s; built in %.0f ms" % ["; ".join(report), (Time.get_ticks_usec() - started) / 1000.0])


func _build_layer(layer: Node2D, layer_name: StringName) -> String:
	var far: bool = layer_name == &"Far"
	var size: float = stats.far_size if far else 1.0
	var depth: float = 1.0
	var smoke_sources: Array[Vector3] = []
	var glow_sources: Array[Vector3] = []
	var points := PackedVector2Array()
	var rocks: Array[ParallaxSprite] = []
	var hanging: Array[ParallaxSprite] = []
	for child: Node in layer.get_children():
		var rock := child as ParallaxSprite
		if rock == null or rock.texture == null:
			continue
		if rock.flip_v:
			hanging.append(rock)
		else:
			rocks.append(rock)
	var standing: int = 0
	var runs: int = 0
	var unseated: int = 0
	var put_out: int = 0
	var run_length: float = 0.0
	for rock: ParallaxSprite in rocks:
		depth = maxf(rock.depth, MIN_DEPTH)
		var rect: Rect2 = rock.get_rect()
		var packed: float = rock.get_home_x() * rock.depth
		var ends := Vector2(rock.to_global(rect.position).x, rock.to_global(rect.end).x) \
				- Vector2.ONE * rock.global_position.x
		var foot_y: float = maxf(rock.to_global(rect.position).y, rock.to_global(rect.end).y)
		var ground: float = _ground_y(_at_home(rock, Vector2(rect.get_center().x, rect.end.y)))
		smoke_sources.append(Vector3(packed + minf(ends.x, ends.y), packed + maxf(ends.x, ends.y),
				foot_y if is_nan(ground) else ground))
		if is_nan(ground):
			continue
		standing += 1
		var dark: bool = _in_thunder_room(rock, ground)
		var ground_local: float = rock.to_local(Vector2(rock.global_position.x, ground)).y
		for run: Vector2 in _flame_runs(rock, ground_local):
			var reach := Vector2(run.x, run.y) * rock.scale.x
			var left: float = packed + minf(reach.x, reach.y)
			var right: float = packed + maxf(reach.x, reach.y)
			var span := Vector2(minf(reach.x, reach.y), maxf(reach.x, reach.y))
			var seated: bool = _is_seated(rock, span, ground)
			if dark:
				put_out += 1 if seated else 0
				continue
			glow_sources.append(Vector3(left, right, ground))
			if not seated:
				unseated += 1
				continue
			var quad: ColorRect = _add_flame(rock, run, ground_local, left, right - left, far)
			_flames.append({&"quad": quad, &"rock": rock, &"span": span, &"ground": ground})
			_scatter_embers(points, left, right, ground, stats.ember_base_jitter * size,
					roundi((right - left) / (stats.ember_spacing * size)))
			runs += 1
			run_length += right - left
	var field: Dictionary = _build_field(smoke_sources, glow_sources, size)
	var entry: Dictionary = {&"depth": depth, &"points": points, &"size": size,
			&"wind_share": stats.ember_wind_far if far else stats.ember_wind_mid}
	var all_rocks: Array[ParallaxSprite] = rocks.duplicate()
	all_rocks.append_array(hanging)
	var soot: Color = _rock_tone(all_rocks, layer.material as ShaderMaterial)
	var dark_share: float = stats.dark_far if far else stats.dark_mid
	var gain: float = 1.0 / maxf(dark_share, MIN_GAIN_SHARE)
	var back: ColorRect = _add_sheet(layer, AIR_SHADER, field, 0)
	_tune_air(back, far, stats.back_glow, stats.back_density, 1.0, soot)
	(back.material as ShaderMaterial).set_shader_parameter(&"glow_gain", gain)
	entry[&"back"] = back
	_add_dark(layer, dark_share)
	entry[&"front"] = _add_sheet(layer, AIR_SHADER, field, -1)
	_tune_air(entry[&"front"] as ColorRect, far, stats.front_glow, stats.front_density, stats.front_power, soot)
	var copy := BackBufferCopy.new()
	copy.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	layer.add_child(copy)
	entry[&"copy"] = copy
	entry[&"heat"] = _add_sheet(layer, HEAT_SHADER, field, -1)
	_tune_heat(entry[&"heat"] as ColorRect, far)
	var space := Node2D.new()
	space.name = &"EmberSpace"
	layer.add_child(space)
	entry[&"space"] = space
	entry[&"embers"] = _add_embers(space, far)
	entry[&"layer"] = layer
	entry[&"haze"] = layer.material
	var rock_look: ShaderMaterial = _make_rock_look(layer.material as ShaderMaterial, field, far)
	entry[&"rock_look"] = rock_look
	entry[&"hanging_rocks"] = hanging
	if rock_look != null:
		var hanging_look := rock_look.duplicate() as ShaderMaterial
		hanging_look.set_shader_parameter(&"light_strength", 0.0)
		_clock_looks.append(hanging_look)
		_tremble_looks.append(hanging_look)
		entry[&"hanging_rock_look"] = hanging_look
		for rock: ParallaxSprite in hanging:
			rock.material = hanging_look
		rock_look.set_shader_parameter(&"light_gain", gain)
	_layers.append(entry)
	var grid: Vector2i = (field[&"texture"] as ImageTexture).get_size()
	return ("%s depth %.2f, %d of %d rocks standing, %d flame runs seated, %d not, %d put out in the thunder rooms, "
			+ "%.0f px of flame, %d hanging rocks, %d ember points, up to %d embers; field %d x %d; soot #%s") \
			% [layer_name, depth, standing, rocks.size(), runs, unseated, put_out, run_length, hanging.size(),
			points.size(), (entry[&"embers"] as Array).size(), grid.x, grid.y, soot.to_html(false)]


func _build_near(level: Node, backdrop: Node) -> String:
	var near := backdrop.get_node_or_null(NEAR_PATH) as Node2D
	if near == null:
		near = level.get_node_or_null(NEAR_PATH) as Node2D
	var field: FireFieldScript = _rig.get_fire_field()
	if near == null or field == null or not near.material is ShaderMaterial:
		return "Near not found"
	var haze := near.material as ShaderMaterial
	var look := ShaderMaterial.new()
	look.shader = NEAR_SHADER
	look.set_shader_parameter(&"haze_color", haze.get_shader_parameter(&"haze_color"))
	look.set_shader_parameter(&"haze_amount", haze.get_shader_parameter(&"haze_amount"))
	field.lend_to(look)
	look.set_shader_parameter(&"fire_light", stats.near_fire_light)
	look.set_shader_parameter(&"fire_lift", stats.near_fire_lift)
	look.set_shader_parameter(&"fade_floor", stats.near_fade_floor)
	look.set_shader_parameter(&"fade_top", stats.near_fade_top)
	look.set_shader_parameter(&"fade_bottom", stats.near_fade_bottom)
	_near = near
	_near_haze = haze
	_near_look = look
	var rocks: int = 0
	var hanging: int = 0
	for child: Node in near.get_children():
		var rock := child as Sprite2D
		if rock == null or not rock.use_parent_material:
			continue
		rocks += 1
		hanging += 1 if rock.flip_v else 0
	return "Near %d rocks (%d hanging), tips at %.2f, fire light x%.2f, lift x%.1f" \
			% [rocks, hanging, stats.near_fade_floor, stats.near_fire_light, stats.near_fire_lift]


func _read_zones(level: Node) -> void:
	_room_centres.clear()
	_room_reach.clear()
	_dark_centres.clear()
	_dark_reach.clear()
	var views: Dictionary[String, Dictionary] = _zone_views(level)
	for view: Dictionary in views.values():
		var screen: Vector2 = view["screen"]
		var box: Rect2 = view["view"]
		_room_centres.append(Rect2(box.position + screen * 0.5, box.size - screen))
		_room_reach.append(screen * 0.5)
	if views.is_empty():
		_room_centres.append(ANYWHERE)
		_room_reach.append(get_viewport_rect().size * 0.5)
	for room: String in stats.thunder_rooms:
		if not views.has(room):
			push_error("BackdropFires: the thunder room %s is not a camera zone of the level" % room)
			continue
		var view: Dictionary = views[room]
		var screen: Vector2 = view["screen"]
		var box: Rect2 = view["view"]
		_dark_centres.append(Rect2(box.position + screen * 0.5, box.size - screen))
		_dark_reach.append(screen * (0.5 + stats.thunder_margin))


func _zone_views(level: Node) -> Dictionary[String, Dictionary]:
	var views: Dictionary[String, Dictionary] = {}
	var camera := get_viewport().get_camera_2d() as GameCamera
	if camera == null:
		push_error("BackdropFires: no GameCamera to read the level's zones with")
		return views
	for node: Node in get_tree().get_nodes_in_group(CameraZone.GROUP):
		if level.is_ancestor_of(node):
			views[String(node.name)] = camera.get_zone_view(node as CameraZone)
	return views


func _reseat_flames() -> void:
	_read_zones(get_parent())
	for flame: Dictionary in _flames:
		var quad: ColorRect = flame[&"quad"]
		quad.visible = _is_seated(flame[&"rock"], flame[&"span"], flame[&"ground"])


func _in_thunder_room(rock: ParallaxSprite, ground: float) -> bool:
	var box: Rect2 = rock.get_global_transform() * rock.get_rect()
	var left: float = box.position.x - rock.global_position.x
	var right: float = box.end.x - rock.global_position.x
	var bottom: float = maxf(box.end.y, ground)
	for k: int in _dark_centres.size():
		var centres: Rect2 = _dark_centres[k]
		var reach: Vector2 = _dark_reach[k]
		if box.position.y >= centres.end.y + reach.y or bottom <= centres.position.y - reach.y:
			continue
		var most_right: float = rock.slide_x(centres.position.x) - centres.position.x
		var most_left: float = rock.slide_x(centres.end.x) - centres.end.x
		if most_left + left < reach.x and most_right + right > -reach.x:
			return true
	return false


func _is_seated(rock: ParallaxSprite, span: Vector2, ground: float) -> bool:
	var depth: float = maxf(rock.depth, MIN_DEPTH)
	var home: float = rock.get_home_x()
	var offset: float = (span.x + span.y) * 0.5
	var half_span: float = (span.y - span.x) * 0.5
	var row: int = _tiles.local_to_map(_tiles.to_local(Vector2(home, ground + stats.seat_gap))).y
	for k: int in _room_centres.size():
		var centres: Rect2 = _room_centres[k]
		var reach: Vector2 = _room_reach[k]
		if ground <= centres.position.y - reach.y \
				or ground - stats.flame_height * FLAME_ABOVE >= centres.end.y + reach.y:
			continue
		var low: float = maxf(centres.position.x, home + (offset - reach.x - half_span) / depth)
		var high: float = minf(centres.end.x, home + (offset + reach.x + half_span) / depth)
		if low > high:
			continue
		var left: float = maxf(rock.slide_x(low) + span.x, low - reach.x)
		var right: float = minf(rock.slide_x(high) + span.y, high + reach.x)
		var first: int = _tiles.local_to_map(_tiles.to_local(Vector2(left, ground))).x
		var last: int = _tiles.local_to_map(_tiles.to_local(Vector2(right, ground))).x
		for column: int in range(first, last + 1):
			if not _rig.is_solid(Vector2i(column, row)):
				return false
	return true


func _flame_runs(rock: ParallaxSprite, ground_local: float) -> Array[Vector2]:
	var rows: PackedInt32Array = _bottom_rows(rock.texture)
	var rect: Rect2 = rock.get_rect()
	var ground_row: float = (ground_local - rect.position.y) / float(PROFILE_STEP)
	var reach: float = stats.contact_band / absf(rock.scale.y) / float(PROFILE_STEP)
	var runs: Array[Vector2] = []
	var start: int = -1
	for column: int in rows.size() + 1:
		var touching: bool = column < rows.size() and rows[column] >= 0 \
				and float(rows[column]) >= ground_row - reach
		if touching and start < 0:
			start = column
		elif not touching and start >= 0:
			var x0: float = rect.position.x + start * PROFILE_STEP
			var x1: float = minf(rect.position.x + column * PROFILE_STEP, rect.end.x)
			if rock.flip_h:
				var mirror: float = rect.position.x + rect.end.x
				var flipped := Vector2(mirror - x1, mirror - x0)
				x0 = flipped.x
				x1 = flipped.y
			if (x1 - x0) * absf(rock.scale.x) >= stats.min_run:
				runs.append(Vector2(x0, x1))
			start = -1
	return runs


func _bottom_rows(texture: Texture2D) -> PackedInt32Array:
	if not _profiles.has(texture):
		_profiles[texture] = _read_profile(texture)
	return _profiles[texture]


static func _read_profile(texture: Texture2D) -> PackedInt32Array:
	var image := Image.new()
	image.copy_from(texture.get_image())
	if image.is_compressed():
		image.decompress()
	image.convert(Image.FORMAT_RGBA8)
	image.resize(maxi(floori(float(image.get_width()) / PROFILE_STEP), 1),
			maxi(floori(float(image.get_height()) / PROFILE_STEP), 1), Image.INTERPOLATE_BILINEAR)
	var width: int = image.get_width()
	var height: int = image.get_height()
	var data: PackedByteArray = image.get_data()
	var bottoms := PackedInt32Array()
	bottoms.resize(width)
	for x: int in width:
		bottoms[x] = -1
		for y: int in height:
			if data[(y * width + x) * 4 + 3] >= SOLID_ALPHA:
				bottoms[x] = y
	return bottoms


func _add_flame(rock: ParallaxSprite, run: Vector2, ground_local: float, origin_x: float, span: float,
		far: bool) -> ColorRect:
	var size: float = stats.far_size if far else 1.0
	var height: float = stats.flame_height * size
	var sink: float = stats.flame_sink * size
	var holder := Node2D.new()
	holder.position = Vector2(run.x if rock.scale.x > 0.0 else run.y, ground_local)
	holder.scale = Vector2(1.0 / rock.scale.x, 1.0 / rock.scale.y)
	rock.add_child(holder)
	var fade: float = minf(stats.run_fade, span * RUN_FADE_SHARE)
	var frame: Dictionary = {&"seed": _rng.randf(),
			&"speed": _rng.randf_range(1.0 - stats.speed_spread, 1.0 + stats.speed_spread),
			&"origin_x": origin_x, &"fade_left": fade, &"fade_right": fade}
	var rect := ColorRect.new()
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.position = Vector2(0.0, sink - height * FLAME_ABOVE)
	rect.size = Vector2(span, height * (FLAME_ABOVE + FLAME_BELOW))
	var look := ShaderMaterial.new()
	look.shader = FLAME_SHADER
	_tune_flame(look, far)
	look.set_shader_parameter(&"quad_size", rect.size)
	look.set_shader_parameter(&"base_from_bottom", height * FLAME_BELOW)
	for parameter: StringName in frame:
		look.set_shader_parameter(parameter, frame[parameter])
	rect.material = look
	holder.add_child(rect)
	_flame_holders.append(holder)
	return rect


func _tune_flame(look: ShaderMaterial, far: bool) -> void:
	var size: float = stats.far_size if far else 1.0
	look.set_shader_parameter(&"noise", _noise)
	look.set_shader_parameter(&"lean", _wind() * stats.lean_per_wind)
	look.set_shader_parameter(&"flame_height", stats.flame_height * size)
	look.set_shader_parameter(&"tongue_tile", stats.tongue_tile * size)
	look.set_shader_parameter(&"body_tile", stats.body_tile * size)
	look.set_shader_parameter(&"rise", stats.flame_rise * size)
	look.set_shader_parameter(&"erosion", stats.erosion)
	look.set_shader_parameter(&"strength", stats.flame_strength * (stats.far_strength if far else 1.0))
	look.set_shader_parameter(&"flicker_hz", stats.flame_flicker_hz)
	look.set_shader_parameter(&"noise_cycles", NOISE_CYCLES)
	if far:
		look.set_shader_parameter(&"desaturation", stats.far_desaturation)


func _scatter_embers(into: PackedVector2Array, left: float, right: float, base: float, height: float,
		count: int) -> void:
	for k: int in count:
		into.append(Vector2(_decor_rng.randf_range(left, right),
				base - height * pow(_decor_rng.randf(), EMBER_HEIGHT_BIAS)))


func _build_field(smoke: Array[Vector3], glow: Array[Vector3], size: float) -> Dictionary:
	var smoke_reach: float = stats.smoke_height * size
	var glow_reach: float = stats.glow_height * size
	var smoke_side: float = stats.smoke_spread * size
	var glow_side: float = stats.glow_spread * size
	var low := Vector2(INF, INF)
	var high := Vector2(-INF, -INF)
	for source: Vector3 in smoke:
		low = low.min(Vector2(source.x - smoke_side, source.z - smoke_reach))
		high = high.max(Vector2(source.y + smoke_side, source.z + smoke_reach * stats.fade_below))
	for source: Vector3 in glow:
		low = low.min(Vector2(source.x - glow_side, source.z - glow_reach))
		high = high.max(Vector2(source.y + glow_side, source.z + glow_reach * stats.fade_below))
	if smoke.is_empty():
		low = Vector2.ZERO
		high = Vector2.ONE
	var cell := float(FIELD_CELL)
	var origin: Vector2 = low - Vector2.ONE * cell
	var columns: int = (ceili((high.x - origin.x) / cell / FIELD_ALIGN) + 1) * FIELD_ALIGN
	var rows: int = (ceili((high.y - origin.y) / cell / FIELD_ALIGN) + 1) * FIELD_ALIGN
	var data := PackedByteArray()
	data.resize(columns * rows * 2)
	var grid := Vector2i(columns, rows)
	for source: Vector3 in smoke:
		_paint(data, grid, origin, source, Vector2(smoke_reach, smoke_side), 0)
	for source: Vector3 in glow:
		_paint(data, grid, origin, source, Vector2(glow_reach, glow_side), 1)
	var image := Image.create_from_data(columns, rows, false, Image.FORMAT_RG8, data)
	for step: int in stats.field_blur:
		image.shrink_x2()
	image.resize(floori(columns * 0.5), floori(rows * 0.5), Image.INTERPOLATE_CUBIC)
	return {&"texture": ImageTexture.create_from_image(image), &"origin": origin,
			&"size": Vector2(columns, rows) * cell}


func _paint(data: PackedByteArray, grid: Vector2i, origin: Vector2, source: Vector3, reach: Vector2,
		channel: int) -> void:
	var cell := float(FIELD_CELL)
	var below: float = reach.x * stats.fade_below
	var side: float = maxf(reach.y, 1.0)
	var first := Vector2i(maxi(floori((source.x - reach.y - origin.x) / cell), 0),
			maxi(floori((source.z - reach.x - origin.y) / cell), 0))
	var last := Vector2i(mini(ceili((source.y + reach.y - origin.x) / cell), grid.x),
			mini(ceili((source.z + below - origin.y) / cell), grid.y))
	for row: int in range(first.y, last.y):
		var y: float = origin.y + (row + 0.5) * cell
		var vy: float = 1.0 - smoothstep(0.0, 1.0, (source.z - y) / reach.x if y <= source.z
				else (y - source.z) / below)
		if vy <= 0.0:
			continue
		for column: int in range(first.x, last.x):
			var x: float = origin.x + (column + 0.5) * cell
			var outside: float = maxf(source.x - x, x - source.y)
			var vx: float = 1.0 if outside <= 0.0 else 1.0 - smoothstep(0.0, 1.0, outside / side)
			if vx <= 0.0:
				continue
			var value: int = int(vx * vy * 255.0)
			var index: int = (row * grid.x + column) * 2 + channel
			if value > data[index]:
				data[index] = value


func _add_sheet(layer: Node2D, shader: Shader, field: Dictionary, index: int) -> ColorRect:
	var sheet := ColorRect.new()
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var look := ShaderMaterial.new()
	look.shader = shader
	look.set_shader_parameter(&"noise", _noise)
	look.set_shader_parameter(&"field", field[&"texture"])
	look.set_shader_parameter(&"field_origin", field[&"origin"])
	look.set_shader_parameter(&"field_size", field[&"size"])
	sheet.material = look
	layer.add_child(sheet)
	if index >= 0:
		layer.move_child(sheet, index)
	return sheet


func _tune_air(sheet: ColorRect, far: bool, glow_amount: float, density: float, power: float,
		soot: Color) -> void:
	var size: float = stats.far_size if far else 1.0
	var strength: float = stats.far_strength if far else 1.0
	var look := sheet.material as ShaderMaterial
	look.set_shader_parameter(&"glow_color", stats.glow_color)
	look.set_shader_parameter(&"glow_strength", glow_amount * strength)
	look.set_shader_parameter(&"glow_falloff", stats.glow_falloff)
	look.set_shader_parameter(&"glow_tile", stats.glow_tile * size)
	look.set_shader_parameter(&"flicker_depth", stats.glow_flicker)
	look.set_shader_parameter(&"flicker_hz", stats.glow_flicker_hz)
	look.set_shader_parameter(&"noise_cycles", NOISE_CYCLES)
	_clock_looks.append(look)
	_tremble_looks.append(look)
	look.set_shader_parameter(&"soot_color", soot)
	look.set_shader_parameter(&"lit_color", stats.smoke_lit)
	look.set_shader_parameter(&"density", density * strength)
	look.set_shader_parameter(&"presence_power", power)
	look.set_shader_parameter(&"smoke_reach", stats.smoke_height * size)
	look.set_shader_parameter(&"smoke_tile", stats.smoke_tile * size)
	look.set_shader_parameter(&"smoke_rise", stats.smoke_rise * size)
	look.set_shader_parameter(&"curl", stats.curl)
	look.set_shader_parameter(&"lit_amount", stats.lit_amount)
	look.set_shader_parameter(&"edge_warp", stats.edge_warp * size)
	look.set_shader_parameter(&"warp_tile", stats.warp_tile * size)
	look.set_shader_parameter(&"warp_rise", stats.warp_rise * size)
	look.set_shader_parameter(&"edge_fray", stats.edge_fray)
	look.set_shader_parameter(&"fray_tile", stats.fray_tile * size)
	look.set_shader_parameter(&"fade_floor", stats.fade_floor_far if far else stats.fade_floor_mid)
	look.set_shader_parameter(&"fade_peak", stats.fade_peak_far if far else stats.fade_peak_mid)
	look.set_shader_parameter(&"fade_top", stats.fade_top)
	look.set_shader_parameter(&"fade_bottom", stats.fade_bottom)


func _tune_heat(sheet: ColorRect, far: bool) -> void:
	var size: float = stats.far_size if far else 1.0
	var look := sheet.material as ShaderMaterial
	look.set_shader_parameter(&"heat_tile", stats.heat_tile * size)
	look.set_shader_parameter(&"heat_rise", stats.heat_rise * size)
	look.set_shader_parameter(&"wobble", stats.heat_wobble * size)
	_clock_looks.append(look)


func _make_rock_look(haze: ShaderMaterial, field: Dictionary, far: bool) -> ShaderMaterial:
	if haze == null:
		return null
	var size: float = stats.far_size if far else 1.0
	var look := ShaderMaterial.new()
	look.shader = ROCK_SHADER
	for uniform: Dictionary in haze.shader.get_shader_uniform_list():
		var uniform_name := StringName(uniform["name"])
		look.set_shader_parameter(uniform_name, haze.get_shader_parameter(uniform_name))
	look.set_shader_parameter(&"noise", _noise)
	look.set_shader_parameter(&"field", field[&"texture"])
	look.set_shader_parameter(&"field_origin", field[&"origin"])
	look.set_shader_parameter(&"field_size", field[&"size"])
	look.set_shader_parameter(&"light_color", stats.glow_color)
	look.set_shader_parameter(&"light_strength", stats.rock_light * (stats.far_strength if far else 1.0))
	look.set_shader_parameter(&"light_falloff", stats.rock_light_falloff)
	look.set_shader_parameter(&"desaturation", stats.far_desaturation if far else 0.0)
	look.set_shader_parameter(&"glow_tile", stats.glow_tile * size)
	look.set_shader_parameter(&"flicker_depth", stats.glow_flicker)
	look.set_shader_parameter(&"flicker_hz", stats.glow_flicker_hz)
	look.set_shader_parameter(&"noise_cycles", NOISE_CYCLES)
	look.set_shader_parameter(&"fade_floor", stats.fade_floor_far if far else stats.fade_floor_mid)
	look.set_shader_parameter(&"fade_peak", stats.fade_peak_far if far else stats.fade_peak_mid)
	look.set_shader_parameter(&"fade_top", stats.fade_top)
	look.set_shader_parameter(&"fade_bottom", stats.fade_bottom)
	_clock_looks.append(look)
	_tremble_looks.append(look)
	return look


func _rock_tone(rocks: Array[ParallaxSprite], haze: ShaderMaterial) -> Color:
	var sum := Color(0.0, 0.0, 0.0, 0.0)
	for rock: ParallaxSprite in rocks:
		if not _tones.has(rock.texture):
			_tones[rock.texture] = _texture_tone(rock.texture)
		sum += _tones[rock.texture] * rock.modulate * rock.self_modulate
	var tone := Color(0.0, 0.0, 0.0)
	if not rocks.is_empty():
		tone = Color(sum.r / rocks.size(), sum.g / rocks.size(), sum.b / rocks.size())
	if haze == null:
		return tone
	var haze_color: Variant = haze.get_shader_parameter(&"haze_color")
	var haze_amount: Variant = haze.get_shader_parameter(&"haze_amount")
	if not haze_color is Color or haze_amount == null:
		return tone
	return tone.lerp(haze_color as Color, float(haze_amount))


static func _texture_tone(texture: Texture2D) -> Color:
	var image := Image.new()
	image.copy_from(texture.get_image())
	if image.is_compressed():
		image.decompress()
	image.resize(TONE_SAMPLES, TONE_SAMPLES, Image.INTERPOLATE_NEAREST)
	var sum := Color(0.0, 0.0, 0.0, 0.0)
	for y: int in TONE_SAMPLES:
		for x: int in TONE_SAMPLES:
			var pixel: Color = image.get_pixel(x, y)
			sum += Color(pixel.r * pixel.a, pixel.g * pixel.a, pixel.b * pixel.a, pixel.a)
	if sum.a <= 0.0:
		return Color(0.0, 0.0, 0.0)
	return Color(sum.r / sum.a, sum.g / sum.a, sum.b / sum.a)


func _add_dark(layer: Node2D, share: float) -> void:
	var shade := Polygon2D.new()
	shade.color = Color(share, share, share)
	shade.polygon = PackedVector2Array([Vector2(-DARK_REACH, -DARK_REACH), Vector2(DARK_REACH, -DARK_REACH),
			Vector2(DARK_REACH, DARK_REACH), Vector2(-DARK_REACH, DARK_REACH)])
	var look := CanvasItemMaterial.new()
	look.blend_mode = CanvasItemMaterial.BLEND_MODE_MUL
	look.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	shade.material = look
	layer.add_child(shade)


func _add_embers(space: Node2D, far: bool) -> Array[CPUParticles2D]:
	var size: float = stats.far_size if far else 1.0
	var strength: float = stats.far_strength if far else 1.0
	var fade := Gradient.new()
	fade.offsets = EMBER_FADE_OFFSETS
	fade.colors = PackedColorArray([Color(1.0, 1.0, 1.0, 0.0), Color.WHITE, Color.WHITE, Color(1.0, 1.0, 1.0, 0.0)])
	var heat := Gradient.new()
	heat.colors = PackedColorArray([stats.ember_color, stats.ember_hot_color])
	var emitters: Array[CPUParticles2D] = []
	for index: int in (stats.ember_cap_far if far else stats.ember_cap_mid):
		var embers := CPUParticles2D.new()
		embers.amount = 1
		embers.lifetime = stats.ember_life
		embers.lifetime_randomness = stats.ember_life_spread
		embers.local_coords = true
		embers.emitting = false
		embers.emission_shape = CPUParticles2D.EMISSION_SHAPE_POINTS
		embers.direction = LightingRig.WIND_DIRECTION
		embers.spread = LightingRig.WIND_SPREAD
		embers.scale_amount_min = stats.ember_size.x * size / float(EMBER_DOT)
		embers.scale_amount_max = stats.ember_size.y * size / float(EMBER_DOT)
		embers.texture = _ember_dot
		embers.material = _ember_look
		embers.color = Color(1.0, 1.0, 1.0, strength)
		embers.color_ramp = fade
		embers.color_initial_ramp = heat
		space.add_child(embers)
		emitters.append(embers)
	return emitters


func _blow_embers(entry: Dictionary, speed: float, change: float) -> void:
	var share: float = entry[&"wind_share"]
	for embers: CPUParticles2D in entry[&"embers"]:
		embers.gravity = LightingRig.WIND_DIRECTION * change * share + Vector2(0.0, -LightingRig.DUST_RISE)
		embers.initial_velocity_min = speed * share * (1.0 - EMBER_SPEED_SPREAD)
		embers.initial_velocity_max = speed * share * (1.0 + EMBER_SPEED_SPREAD)


func _aim_embers(entry: Dictionary, view: Rect2) -> void:
	var seen := PackedVector2Array()
	for point: Vector2 in entry[&"points"] as PackedVector2Array:
		if view.has_point(point):
			seen.append(point)
	var emitters: Array[CPUParticles2D] = entry[&"embers"]
	var wanted: int = 0
	if not seen.is_empty():
		var flame: float = seen.size() * stats.ember_spacing * float(entry[&"size"])
		wanted = clampi(ceili(flame / stats.flame_per_ember), 1, _ember_share(emitters.size()))
	for index: int in emitters.size():
		var embers: CPUParticles2D = emitters[index]
		if not seen.is_empty():
			embers.emission_points = seen
		var emit: bool = on and embers.visible and not _still and index < wanted
		if embers.emitting != emit:
			embers.emitting = emit


func _make_looks() -> void:
	var source := FastNoiseLite.new()
	source.frequency = NOISE_FREQUENCY
	source.fractal_octaves = NOISE_OCTAVES
	source.fractal_lacunarity = NOISE_LACUNARITY
	_noise = ImageTexture.create_from_image(source.get_seamless_image(NOISE_SIZE, NOISE_SIZE))
	_ember_dot = _make_dot(EMBER_DOT)
	_ember_look = CanvasItemMaterial.new()
	_ember_look.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_ember_look.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED


func _set_on(value: bool) -> void:
	for holder: Node2D in _flame_holders:
		holder.visible = value and not _hidden.has("flames")
	for look: ShaderMaterial in _tremble_looks:
		look.set_shader_parameter(&"flicker_depth", 0.0 if _still else stats.glow_flicker)
	for entry: Dictionary in _layers:
		for key: StringName in [&"back", &"front"]:
			var sheet: ColorRect = entry[key]
			sheet.visible = value
			var look := sheet.material as ShaderMaterial
			look.set_shader_parameter(&"show_glow", 0.0 if _hidden.has("glow") else 1.0)
			look.set_shader_parameter(&"show_smoke", 0.0 if _hidden.has("smoke") else 1.0)
			look.set_shader_parameter(&"show_fade", 0.0 if _hidden.has("fade") else 1.0)
		var heat_shown: bool = value and not _hidden.has("glow") and stats.heat_wobble > 0.0
		var heat: ColorRect = entry[&"heat"]
		heat.visible = heat_shown
		var copy: BackBufferCopy = entry[&"copy"]
		copy.visible = heat_shown
		for embers: CPUParticles2D in entry[&"embers"]:
			embers.visible = not _hidden.has("embers")
			embers.speed_scale = 0.0 if _still else 1.0
			if _still or not (value and embers.visible):
				embers.emitting = false
		var rock_look: ShaderMaterial = entry[&"rock_look"]
		if rock_look == null:
			continue
		(entry[&"layer"] as Node2D).material = rock_look if value else entry[&"haze"] as Material
		rock_look.set_shader_parameter(&"show_light", 0.0 if _hidden.has("glow") else 1.0)
		rock_look.set_shader_parameter(&"show_fade", 0.0 if _hidden.has("fade") else 1.0)
		var hanging_look: ShaderMaterial = entry[&"hanging_rock_look"]
		hanging_look.set_shader_parameter(&"show_fade", 0.0 if _hidden.has("fade") else 1.0)
		for rock: ParallaxSprite in entry[&"hanging_rocks"]:
			rock.use_parent_material = not value
	if _near_look != null:
		_near.material = _near_look if value else _near_haze
		_near_look.set_shader_parameter(&"show_light", 0.0 if _hidden.has("glow") else 1.0)
		_near_look.set_shader_parameter(&"show_fade", 0.0 if _hidden.has("fade") else 1.0)


func _ground_y(foot: Vector2) -> float:
	var cell: Vector2i = _tiles.local_to_map(_tiles.to_local(foot))
	var floor_row: int = _rig.floor_near(cell.x, cell.y)
	if floor_row == LightingRig.NO_FLOOR:
		return NAN
	var floor_y: float = _tiles.to_global(_tiles.map_to_local(Vector2i(cell.x, floor_row))).y \
			- float(_tiles.tile_set.tile_size.y) * 0.5
	if absf(foot.y - floor_y) > stats.standing_tolerance:
		return NAN
	return minf(foot.y, floor_y)


func _wind() -> float:
	return _rig.get_wind_speed() * LightingRig.WIND_DIRECTION.x


func _on_option_changed(section: String, _key: String) -> void:
	if section != GameSettings.SECTION_EFFECTS:
		return
	var still: bool = _is_still()
	if still != _still:
		_still = still
		_set_on(on)


func _is_still() -> bool:
	return _settings != null and (_settings.is_reduce_motion_on() or not _settings.is_background_motion_on())


func _ember_share(full: int) -> int:
	return _settings.particle_amount(full) if _settings != null else full


static func _at_home(rock: ParallaxSprite, local: Vector2) -> Vector2:
	return rock.to_global(local) + Vector2(rock.get_home_x() - rock.global_position.x, 0.0)


static func _make_dot(size: int) -> GradientTexture2D:
	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color.WHITE, Color(1.0, 1.0, 1.0, 0.0)])
	fade.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CUBIC
	var dot := GradientTexture2D.new()
	dot.gradient = fade
	dot.width = size
	dot.height = size
	dot.fill = GradientTexture2D.FILL_RADIAL
	dot.fill_from = Vector2(0.5, 0.5)
	dot.fill_to = Vector2(0.5, 0.0)
	return dot
