extends "res://tests/support/base_test.gd"

const LitLevel = preload("res://tests/support/lit_level.gd")
const SceneSignature = preload("res://tests/support/scene_signature.gd")
const DrawOrder = preload("res://tests/support/draw_order.gd")
const BACKDROP_PATH: NodePath = ^"Backdrop"
const TILES_PATH: NodePath = ^"Tiles"
const FIRES_PATH: NodePath = ^"LivingBackdrop"
const PROGRESS_PATH: NodePath = ^"/root/GameState"
const OPENING_FRAMES: int = 60
const WINDOW_SHAPES: Array[Vector2i] = [Vector2i(1920, 1200), Vector2i(1440, 1080), Vector2i(2560, 1080),
		Vector2i(3840, 1080)]
const WIDER_VIEWS: Array[Vector2i] = [Vector2i(2560, 1080), Vector2i(3840, 1080)]
const LAYERS: Dictionary[StringName, Dictionary] = {
	&"Far": {"depth": 0.55, "light": Vector2(0.0, 0.35), "embers": 5, "ember_px": Vector2(1.4, 2.8)},
	&"Mid": {"depth": 0.8, "light": Vector2(0.08, 1.0), "embers": 8, "ember_px": Vector2(2.0, 4.0)},
}
const NEAR_TIPS: float = 0.35
const EMBER_LIFE := Vector2(5.0, 8.0)
const SLACK: float = 0.001
const SWEEP_STEP: float = 8.0
const SCREEN_READ: String = "hint_screen_texture"
const FIRE_ART: String = "/fire/"
const MOVING: Array[StringName] = [&"layer_offset", &"lean", &"phase"]
const WRONG_SHOWN: int = 6

var _failed: bool = false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	root.size = Vector2i(int(ProjectSettings.get_setting("display/window/size/viewport_width")),
			int(ProjectSettings.get_setting("display/window/size/viewport_height")))
	await process_frame
	var level: Node2D = await LitLevel.open(self)
	var backdrop: Node = level.get_node(BACKDROP_PATH)
	var tiles := level.get_node(TILES_PATH) as TileMapLayer
	var lines := PackedStringArray()
	var flames := PackedStringArray()
	var views: Array[Dictionary] = _room_views(level)
	var play_zoom: float = root.get_viewport().get_camera_2d().zoom.x
	_no_fire_sprite_light_or_shadow(backdrop)
	for layer_name: StringName in LAYERS:
		var layer := backdrop.get_node(NodePath(layer_name)) as Node2D
		var spec: Dictionary = LAYERS[layer_name]
		_rocks_keep_their_depth(layer, layer_name, float(spec["depth"]))
		_flames_stand_on_solid_tiles(layer, layer_name, tiles, views)
		_glow_and_smoke_wrap_the_rocks(layer, layer_name)
		_embers_drift_like_dust(layer, layer_name, int(spec["embers"]), spec["ember_px"] as Vector2)
		_rocks_light_up_from_their_base(layer, layer_name, spec["light"] as Vector2)
		var layer_lines: PackedStringArray = _layer_lines(layer)
		flames.append_array(layer_lines)
		lines.append_array(layer_lines)
	var near: CanvasItem = LitLevel.near(level)
	var near_look := near.material as ShaderMaterial if near != null else null
	var tips: Variant = near_look.get_shader_parameter(&"fade_floor") if near_look != null else null
	_check(tips != null and is_equal_approx(float(tips), NEAR_TIPS),
			"the Near rocks fade to %.2f at their tips (%s)" % [NEAR_TIPS, tips])
	lines.append("Near " + SceneSignature.describe_material(near_look, MOVING))
	_fingerprint(lines)
	await _flames_stay_on_rock_in_other_windows(level, backdrop, tiles)
	await LitLevel.close(self, level)
	await _the_same_fires_burn_in_a_new_game(flames, play_zoom)
	quit(1 if _failed else 0)


func _no_fire_sprite_light_or_shadow(backdrop: Node) -> void:
	var wrong := PackedStringArray()
	for node: Node in backdrop.find_children("*", "", true, false):
		var sprite := node as Sprite2D
		if node is Light2D or node is LightOccluder2D or node is AnimatedSprite2D:
			wrong.append("%s (%s)" % [backdrop.get_path_to(node), node.get_class()])
		elif sprite != null and (sprite.hframes > 1 or sprite.texture != null
				and sprite.texture.resource_path.contains(FIRE_ART)):
			wrong.append("%s (a fire sprite)" % backdrop.get_path_to(node))
	_check(wrong.is_empty(), "the backdrop's fire is all shader: no fire sprite, no light and no shadow in it%s"
			% _listed(wrong))


func _rocks_keep_their_depth(layer: Node2D, layer_name: StringName, depth: float) -> void:
	var wrong := PackedStringArray()
	var rocks: Array[ParallaxSprite] = _rocks(layer)
	for rock: ParallaxSprite in rocks:
		if not is_equal_approx(rock.depth, depth):
			wrong.append("%s at %.2f" % [rock.name, rock.depth])
	_check(not rocks.is_empty() and wrong.is_empty(), "the %d %s rocks keep the scene's parallax depth, %.2f%s"
			% [rocks.size(), layer_name, depth, _listed(wrong)])


func _flames_stand_on_solid_tiles(layer: Node2D, layer_name: StringName, tiles: TileMapLayer,
		views: Array[Dictionary]) -> void:
	var flames: int = 0
	var standing: int = 0
	var shown: int = 0
	var wrong := PackedStringArray()
	for rock: ParallaxSprite in _rocks(layer):
		var quads: Array[ColorRect] = _quads(rock)
		if rock.flip_v:
			if not quads.is_empty():
				wrong.append("%s hangs and burns" % rock.name)
			continue
		standing += 1 if not quads.is_empty() else 0
		for quad: ColorRect in quads:
			if not quad.visible:
				continue
			flames += 1
			var columns: Dictionary[Vector2i, bool] = _tiles_under(rock, quad, tiles, views)
			shown += 1 if not columns.is_empty() else 0
			for cell: Vector2i in columns:
				if not _is_rock(tiles, cell):
					wrong.append("%s's flame over the gap at tile %s" % [rock.name, cell])
					break
	_check(shown > 0 and wrong.is_empty(), ("the %d %s flames burn at the foot of %d standing rocks, none on"
			+ " hanging ones, and the %d that come on screen are on rock tiles wherever the camera of any of the"
			+ " %d rooms shows them%s") % [flames, layer_name, standing, shown, views.size(), _listed(wrong)])


func _flames_stay_on_rock_in_other_windows(level: Node, backdrop: Node, tiles: TileMapLayer) -> void:
	var usual: Vector2i = root.size
	var before: Array[ColorRect] = _visible_quads(backdrop)
	for shape: Vector2i in WINDOW_SHAPES:
		var burning: Array[ColorRect] = await _flames_in_the_window(shape, level, backdrop, tiles)
		_check(burning == before, "the window's shape changes no flame: %d burn (%d at %d x %d)"
				% [burning.size(), before.size(), usual.x, usual.y])
	var game_aspect: Window.ContentScaleAspect = root.content_scale_aspect
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	for shape: Vector2i in WIDER_VIEWS:
		var burning: Array[ColorRect] = await _flames_in_the_window(shape, level, backdrop, tiles)
		_check(burning.size() < before.size(), "a wider view puts out the flames it would show over a gap: %d burn (%d before)"
				% [burning.size(), before.size()])
	root.content_scale_aspect = game_aspect
	root.size = usual
	await process_frame
	var after: Array[ColorRect] = _visible_quads(backdrop)
	_check(not before.is_empty() and before == after,
			"back at %d x %d the same %d flames burn (%d before)" % [usual.x, usual.y, after.size(), before.size()])


func _flames_in_the_window(shape: Vector2i, level: Node, backdrop: Node, tiles: TileMapLayer) -> Array[ColorRect]:
	root.size = shape
	await process_frame
	var shown: Vector2 = root.get_visible_rect().size
	print("with the window at %d x %d, showing %.0f x %.0f:" % [shape.x, shape.y, shown.x, shown.y])
	var views: Array[Dictionary] = _room_views(level)
	for layer_name: StringName in LAYERS:
		_flames_stand_on_solid_tiles(backdrop.get_node(NodePath(layer_name)) as Node2D, layer_name, tiles, views)
	return _visible_quads(backdrop)


func _visible_quads(backdrop: Node) -> Array[ColorRect]:
	var quads: Array[ColorRect] = []
	for layer_name: StringName in LAYERS:
		for rock: ParallaxSprite in _rocks(backdrop.get_node(NodePath(layer_name))):
			quads.append_array(_quads(rock).filter(func(quad: ColorRect) -> bool: return quad.visible))
	return quads


func _the_same_fires_burn_in_a_new_game(flames: PackedStringArray, play_zoom: float) -> void:
	var progress := root.get_node(PROGRESS_PATH) as GameProgress
	progress.opening_due = true
	var level := (load(LitLevel.LIT_SCENE) as PackedScene).instantiate() as Node2D
	var fires: Node = level.get_node(FIRES_PATH)
	fires.process_mode = Node.PROCESS_MODE_DISABLED
	root.add_child(level)
	var camera: Camera2D = root.get_viewport().get_camera_2d()
	for _frame: int in OPENING_FRAMES:
		if not is_equal_approx(camera.zoom.x, play_zoom):
			break
		await physics_frame
	var zoom: float = camera.zoom.x
	fires.process_mode = Node.PROCESS_MODE_INHERIT
	for _frame: int in LitLevel.BUILD_FRAMES:
		await process_frame
	var backdrop: Node = level.get_node(BACKDROP_PATH)
	var here := PackedStringArray()
	for layer_name: StringName in LAYERS:
		here.append_array(_layer_lines(backdrop.get_node(NodePath(layer_name)) as Node2D))
	var differ: int = absi(here.size() - flames.size())
	for k: int in mini(here.size(), flames.size()):
		differ += 1 if here[k] != flames[k] else 0
	_check(zoom > play_zoom and here == flames, ("the backdrop burns the same in a new game, built while the opening"
			+ " holds the camera at %.2f and not at %.2f (%d lines differ of %d)")
			% [zoom, play_zoom, differ, flames.size()])
	progress.opening_due = false
	await LitLevel.close(self, level)


func _room_views(level: Node) -> Array[Dictionary]:
	var camera := root.get_viewport().get_camera_2d() as GameCamera
	var views: Array[Dictionary] = []
	for zone: CameraZone in _camera_zones(level):
		views.append(camera.get_zone_view(zone))
	return views


func _camera_zones(level: Node) -> Array[CameraZone]:
	var zones: Array[CameraZone] = []
	for node: Node in get_nodes_in_group(CameraZone.GROUP):
		if level.is_ancestor_of(node):
			zones.append(node as CameraZone)
	return zones


func _glow_and_smoke_wrap_the_rocks(layer: Node2D, layer_name: StringName) -> void:
	var rocks: Array[ParallaxSprite] = _rocks(layer)
	var behind: int = 0
	var in_front: int = 0
	var shimmer: int = 0
	var copies: Array[BackBufferCopy] = []
	for node: Node in layer.find_children("*", "BackBufferCopy", true, false):
		copies.append(node as BackBufferCopy)
	for sheet: ColorRect in _sheets(layer):
		var under_all: bool = true
		var over_all: bool = true
		for rock: ParallaxSprite in rocks:
			under_all = under_all and DrawOrder.drawn_over(rock, sheet)
			over_all = over_all and DrawOrder.drawn_over(sheet, rock)
		behind += 1 if under_all else 0
		in_front += 1 if over_all else 0
		var look := sheet.material as ShaderMaterial
		if over_all and look != null and look.shader.code.contains(SCREEN_READ):
			for copy: BackBufferCopy in copies:
				if DrawOrder.drawn_over(sheet, copy) and DrawOrder.drawn_over(copy, rocks.back()):
					shimmer += 1
					break
	_check(behind >= 1 and in_front >= 2 and shimmer >= 1, ("the %s rocks have glow and smoke drawn behind them"
			+ " (%d sheets) and in front (%d), one of those making the air above them shimmer from a copy of the"
			+ " screen taken after them (%d)") % [layer_name, behind, in_front, shimmer])


func _embers_drift_like_dust(layer: Node2D, layer_name: StringName, most: int, size: Vector2) -> void:
	var total: int = 0
	var wrong := PackedStringArray()
	for node: Node in layer.find_children("*", "CPUParticles2D", true, false):
		var embers := node as CPUParticles2D
		total += embers.amount
		var shortest: float = embers.lifetime * (1.0 - embers.lifetime_randomness)
		var width: float = float(embers.texture.get_width()) if embers.texture != null else NAN
		var px := Vector2(embers.scale_amount_min, embers.scale_amount_max) * width
		if embers.amount != 1:
			wrong.append("%s has %d at once" % [embers.name, embers.amount])
		if absf(shortest - EMBER_LIFE.x) > SLACK or absf(embers.lifetime - EMBER_LIFE.y) > SLACK:
			wrong.append("%s lives %.2f to %.2f s" % [embers.name, shortest, embers.lifetime])
		if not px.is_equal_approx(size):
			wrong.append("%s is %s px" % [embers.name, px])
		if not _fades_in_and_out_once(embers.color_ramp):
			wrong.append("%s twinkles" % embers.name)
		if embers.gravity.y >= 0.0:
			wrong.append("%s is not lifted (gravity %s)" % [embers.name, embers.gravity])
	_check(total == most and wrong.is_empty(), ("the %s has at most %d embers (has %d), each its own emitter,"
			+ " living %.0f to %.0f s, %.1f to %.1f px, fading in and out once and lifted as they drift%s")
			% [layer_name, most, total, EMBER_LIFE.x, EMBER_LIFE.y, size.x, size.y, _listed(wrong)])


func _rocks_light_up_from_their_base(layer: Node2D, layer_name: StringName, light: Vector2) -> void:
	var look := layer.material as ShaderMaterial
	var seen := Vector2(NAN, NAN)
	if look != null and look.get_shader_parameter(&"fade_floor") != null:
		seen = Vector2(float(look.get_shader_parameter(&"fade_floor")), float(look.get_shader_parameter(&"fade_peak")))
	var hanging: int = 0
	var wrong := PackedStringArray()
	for rock: ParallaxSprite in _rocks(layer):
		if not rock.flip_v:
			continue
		hanging += 1
		var own := rock.material as ShaderMaterial
		if rock.use_parent_material or own == null or own == look:
			wrong.append("%s shares the standing rocks' look" % rock.name)
		elif not is_zero_approx(float(own.get_shader_parameter(&"light_strength"))):
			wrong.append("%s takes the fires' light" % rock.name)
	_check(seen.is_equal_approx(light) and wrong.is_empty(), ("the %s rocks' light fades from %.2f at the base"
			+ " to %.2f (%s), and the %d hanging rocks have a look of their own, without the fires' light%s")
			% [layer_name, light.x, light.y, seen, hanging, _listed(wrong)])


func _layer_lines(layer: Node2D) -> PackedStringArray:
	var lines := PackedStringArray()
	lines.append("%s %s" % [layer.name, SceneSignature.describe_material(layer.material, MOVING)])
	for child: Node in layer.get_children():
		var rock := child as ParallaxSprite
		if rock == null:
			lines.append("  %s" % _item_line(child))
			for inner: Node in child.find_children("*", "", true, false):
				lines.append("    %s" % _item_line(inner))
			continue
		lines.append("  rock %s %s %s" % [rock.name, SceneSignature.describe(rock.self_modulate),
				SceneSignature.describe_material(null if rock.use_parent_material else rock.material, MOVING)])
		for quad: ColorRect in _quads(rock):
			lines.append("    flame %s %s %s" % [SceneSignature.describe(quad.get_parent().position),
					SceneSignature.describe(quad.size), SceneSignature.describe_material(quad.material, MOVING)])
	return lines


func _item_line(node: Node) -> String:
	var embers := node as CPUParticles2D
	if embers != null:
		return "embers %d %.2f %.3f %.4f %.4f %s %s %s" % [embers.amount, embers.lifetime,
				embers.lifetime_randomness, embers.scale_amount_min, embers.scale_amount_max,
				SceneSignature.describe(embers.color), SceneSignature.describe(embers.color_ramp),
				SceneSignature.describe(embers.color_initial_ramp)]
	var shade := node as Polygon2D
	if shade != null:
		return "polygon %s %s" % [SceneSignature.describe(shade.color), SceneSignature.describe_material(shade.material, MOVING)]
	var sheet := node as ColorRect
	if sheet != null:
		return "sheet " + SceneSignature.describe_material(sheet.material, MOVING)
	var copy := node as BackBufferCopy
	if copy != null:
		return "copy %d" % copy.copy_mode
	return node.get_class()


func _fingerprint(lines: PackedStringArray) -> void:
	var fingerprint: String = SceneSignature.of_lines(lines)
	print("fingerprint of the backdrop's fires: %s" % fingerprint)
	var expected: String = SceneSignature.expected()
	if not expected.is_empty():
		_check(fingerprint == expected, "the backdrop's fires are as they were (%s, expected %s)"
				% [fingerprint, expected])


func _tiles_under(rock: ParallaxSprite, quad: ColorRect, tiles: TileMapLayer,
		views: Array[Dictionary]) -> Dictionary[Vector2i, bool]:
	var cells: Dictionary[Vector2i, bool] = {}
	var rect: Rect2 = quad.get_global_rect()
	var left: float = rect.position.x - rock.global_position.x
	var right: float = rect.end.x - rock.global_position.x
	var look := quad.material as ShaderMaterial
	var base_y: float = rect.end.y - float(look.get_shader_parameter(&"base_from_bottom"))
	for view: Dictionary in views:
		var box: Rect2 = view["view"]
		if base_y <= box.position.y or rect.position.y >= box.end.y:
			continue
		var half: float = (view["screen"] as Vector2).x * 0.5
		var low: float = box.position.x + half
		var high: float = maxf(box.end.x - half, low)
		for step: int in ceili((high - low) / SWEEP_STEP) + 1:
			var camera_x: float = minf(low + step * SWEEP_STEP, high)
			var rock_x: float = rock.slide_x(camera_x)
			var from: float = maxf(rock_x + left, camera_x - half)
			var to: float = minf(rock_x + right, camera_x + half)
			if from >= to:
				continue
			var first: Vector2i = tiles.local_to_map(tiles.to_local(Vector2(from, base_y)))
			var last: Vector2i = tiles.local_to_map(tiles.to_local(Vector2(to, base_y)))
			for column: int in range(first.x, last.x + 1):
				cells[Vector2i(column, first.y)] = true
	return cells


func _fades_in_and_out_once(ramp: Gradient) -> bool:
	if ramp == null:
		return false
	var rising: bool = true
	for k: int in range(1, ramp.get_point_count()):
		var step: float = ramp.get_color(k).a - ramp.get_color(k - 1).a
		if step < 0.0:
			rising = false
		elif step > 0.0 and not rising:
			return false
	return true


func _rocks(layer: Node) -> Array[ParallaxSprite]:
	var rocks: Array[ParallaxSprite] = []
	for child: Node in layer.get_children():
		if child is ParallaxSprite:
			rocks.append(child as ParallaxSprite)
	return rocks


func _quads(rock: Node) -> Array[ColorRect]:
	var quads: Array[ColorRect] = []
	for node: Node in rock.find_children("*", "ColorRect", true, false):
		quads.append(node as ColorRect)
	return quads


func _sheets(layer: Node) -> Array[ColorRect]:
	var sheets: Array[ColorRect] = []
	for node: Node in layer.find_children("*", "ColorRect", true, false):
		var owned: bool = false
		var parent: Node = node.get_parent()
		while parent != layer and parent != null:
			owned = owned or parent is ParallaxSprite
			parent = parent.get_parent()
		if not owned:
			sheets.append(node as ColorRect)
	return sheets


func _is_rock(tiles: TileMapLayer, cell: Vector2i) -> bool:
	return tiles.get_cell_source_id(cell) != -1 and tiles.get_cell_alternative_tile(cell) == 0


func _listed(wrong: PackedStringArray) -> String:
	return "" if wrong.is_empty() else "; %d wrong, the first: %s" % [wrong.size(), ", ".join(wrong.slice(0, WRONG_SHOWN))]


func _check(passed: bool, what: String) -> void:
	print("%s %s" % ["PASS" if passed else "FAIL", what])
	_failed = _failed or not passed
