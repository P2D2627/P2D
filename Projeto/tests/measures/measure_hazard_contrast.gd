extends SceneTree

const FireFieldScript := preload("res://scenes/others/fire_field/fire_field.gd")
const LEVEL_PATH: String = "res://scenes/levels/lust/level1_lit.tscn"
const ROUTE_PATH: String = "res://tests/support/level1_route.json"
const CROPS_ARG: String = "--crops="
const FIRST_ARG: String = "--first="
const FIELD_ONLY_ARG: String = "--field-only"
const BUILD_WAIT_FRAMES: int = 400
const SETTLE_FRAMES: int = 90
const PAUSED_FRAMES: int = 3
const TILE: float = 48.0
const MAN_GAP := Vector2(160.0, 900.0)
const MAN_ABOVE: float = 160.0
const RING: int = 24
const WINDOW_MARGIN: int = 48
const ALONE_LAYER: int = 1 << 18
const BACKING := Color(0.0, 0.2, 0.0)
const BACKING_TOLERANCE: int = 3
const SAME_TOLERANCE: int = 12
const REFERENCE_RATIO: float = 3.0
const LUMA := Vector3(0.2126, 0.7152, 0.0722)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var crops_dir: String = ""
	var first: int = -1
	var field_only: bool = false
	for argument: String in OS.get_cmdline_user_args():
		if argument == FIELD_ONLY_ARG:
			field_only = true
		elif argument.begins_with(CROPS_ARG):
			crops_dir = argument.trim_prefix(CROPS_ARG)
		elif argument.begins_with(FIRST_ARG):
			first = argument.trim_prefix(FIRST_ARG).to_int()
	if not crops_dir.is_empty() and not DirAccess.dir_exists_absolute(crops_dir):
		DirAccess.make_dir_recursive_absolute(crops_dir)
	var level := (load(LEVEL_PATH) as PackedScene).instantiate() as Node2D
	root.add_child(level)
	var backdrop: Node = level.get_node_or_null(^"LivingBackdrop")
	for _frame: int in BUILD_WAIT_FRAMES:
		await process_frame
		if backdrop == null or bool(backdrop.get(&"_built")):
			break
	for node: Node in level.find_children("*", "CanvasLayer", true, false):
		var layer := node as CanvasLayer
		if not layer.follow_viewport_enabled:
			layer.visible = false
	var player := level.get_node(^"Player") as Node2D
	var game_camera: Camera2D = root.get_viewport().get_camera_2d()
	var camera := Camera2D.new()
	camera.zoom = game_camera.zoom if game_camera != null else Vector2.ONE
	level.add_child(camera)
	camera.make_current()
	player.process_mode = Node.PROCESS_MODE_DISABLED
	var eyes: SightEyes = SightEyes.current
	if eyes != null:
		eyes.process_mode = Node.PROCESS_MODE_ALWAYS
	var route: Array[Vector2] = _route_spots()
	var hazards: Array[LethalSpikes] = []
	for node: Node in level.find_children("*", "Area2D", true, false):
		if node is LethalSpikes:
			hazards.append(node as LethalSpikes)
	if first >= 0:
		hazards.resize(mini(first, hazards.size()))
	print("hazard contrast: %d hazards, %d route spots, man's eyes %s" % [hazards.size(), route.size(),
			"look" if eyes != null else "missing"])
	print("key | turned | seen | pixels | hazard L | ring L | ratio | clipped")
	var field := level.find_child("FireField", true, false) as FireFieldScript
	var field_image: Image = null
	var field_rect := Rect2()
	if field != null:
		field_image = field.get_field().get_image()
		field_rect = field.get_field_rect()
		print("field | key | R in the middle | G in the middle | G at most over the hazard")
	var ratios: Array[float] = []
	var below: int = 0
	var unseen: int = 0
	for hazard: LethalSpikes in hazards:
		var bounds: Rect2 = _world_bounds(hazard)
		var middle: Vector2 = bounds.get_center()
		if field_only:
			if field_image != null:
				_print_field(field_image, field_rect.position, field_rect.size, bounds,
						"%d,%d" % [roundi(hazard.global_position.x), roundi(hazard.global_position.y)])
			continue
		player.global_position = _man_spot(route, middle, hazard)
		camera.global_position = middle
		for _frame: int in SETTLE_FRAMES:
			await process_frame
		paused = true
		for _frame: int in PAUSED_FRAMES:
			await process_frame
		await RenderingServer.frame_post_draw
		var shown: Image = root.get_texture().get_image()
		var alone: Image = await _shoot_alone(hazard)
		paused = false
		alone.convert(Image.FORMAT_RGB8)
		var window: Rect2i = _screen_window(bounds, camera, shown.get_size())
		var result: Dictionary = _contrast(shown, alone, window)
		var key: String = "%d,%d" % [roundi(hazard.global_position.x), roundi(hazard.global_position.y)]
		var seen: bool = hazard.modulate.a >= 0.99
		unseen += 0 if seen else 1
		var ratio: float = result[&"ratio"]
		if int(result[&"pixels"]) > 0:
			ratios.append(ratio)
			below += 1 if ratio < REFERENCE_RATIO else 0
		print("%s | %s | %s | %d | %.4f | %.4f | %.2f | %s" % [key, hazard.is_turned(), seen, result[&"pixels"],
				result[&"hazard"], result[&"ring"], ratio, result[&"clipped"]])
		if field_image != null:
			_print_field(field_image, field_rect.position, field_rect.size, bounds, key)
		if not crops_dir.is_empty():
			shown.get_region(window).save_png(crops_dir.path_join("hazard_%s.png" % key.replace(",", "_")))
			alone.get_region(window).save_png(crops_dir.path_join("hazard_%s_alone.png" % key.replace(",", "_")))
	if field_only:
		quit(0)
		return
	ratios.sort()
	if ratios.is_empty():
		push_error("hazard contrast: no hazard pixels found")
		quit(1)
		return
	var total: float = 0.0
	for ratio: float in ratios:
		total += ratio
	print("summary: %d measured, %d not fully seen; ratio min %.2f, median %.2f, mean %.2f, max %.2f; %d below %.0f:1"
			% [ratios.size(), unseen, ratios[0], ratios[ratios.size() / 2], total / ratios.size(),
			ratios[ratios.size() - 1], below, REFERENCE_RATIO])
	quit(0)


func _print_field(image: Image, origin: Vector2, size: Vector2, bounds: Rect2, key: String) -> void:
	var cell: Vector2 = size / Vector2(image.get_size())
	var first := Vector2i(((bounds.position - origin) / cell).floor()).clamp(Vector2i.ZERO, image.get_size() - Vector2i.ONE)
	var last := Vector2i(((bounds.end - origin) / cell).ceil()).clamp(Vector2i.ZERO, image.get_size() - Vector2i.ONE)
	var middle := Vector2i(((bounds.get_center() - origin) / cell).floor()).clamp(Vector2i.ZERO,
			image.get_size() - Vector2i.ONE)
	var most: float = 0.0
	for y: int in range(first.y, last.y + 1):
		for x: int in range(first.x, last.x + 1):
			most = maxf(most, image.get_pixel(x, y).g)
	var at_middle: Color = image.get_pixel(middle.x, middle.y)
	print("field | %s | %.2f | %.2f | %.2f" % [key, at_middle.r, at_middle.g, most])


func _shoot_alone(hazard: LethalSpikes) -> Image:
	var layers: Dictionary[CanvasItem, int] = {}
	var up: Node = hazard
	while up != null:
		var item := up as CanvasItem
		if item != null:
			layers[item] = item.visibility_layer
			item.visibility_layer |= ALONE_LAYER
		up = up.get_parent()
	var mask: int = root.canvas_cull_mask
	var clear: Color = RenderingServer.get_default_clear_color()
	root.canvas_cull_mask = ALONE_LAYER
	RenderingServer.set_default_clear_color(BACKING)
	for _frame: int in PAUSED_FRAMES:
		await process_frame
	await RenderingServer.frame_post_draw
	var alone: Image = root.get_texture().get_image()
	root.canvas_cull_mask = mask
	RenderingServer.set_default_clear_color(clear)
	for item: CanvasItem in layers:
		item.visibility_layer = layers[item]
	return alone


func _world_bounds(hazard: LethalSpikes) -> Rect2:
	var half_width: float = hazard.width_tiles * TILE * 0.5
	var height: float = hazard.tooth_height * (1.0 + hazard.art_size_spread)
	var local := Rect2(-half_width, -height, half_width * 2.0, height)
	var box := Rect2(hazard.to_global(local.position), Vector2.ZERO)
	for corner: Vector2 in [Vector2(local.end.x, local.position.y), local.end,
			Vector2(local.position.x, local.end.y)]:
		box = box.expand(hazard.to_global(corner))
	return box


func _man_spot(route: Array[Vector2], middle: Vector2, hazard: LethalSpikes) -> Vector2:
	var best: Vector2 = Vector2.INF
	var best_distance: float = INF
	for spot: Vector2 in route:
		var distance: float = spot.distance_to(middle)
		if distance >= MAN_GAP.x and distance <= MAN_GAP.y and distance < best_distance:
			best = spot
			best_distance = distance
	if best_distance < INF:
		return best
	var up: Vector2 = -hazard.global_transform.y.normalized()
	return middle + up * MAN_ABOVE


func _screen_window(bounds: Rect2, camera: Camera2D, image_size: Vector2i) -> Rect2i:
	var scale: float = float(image_size.x) / root.get_visible_rect().size.x
	var half: Vector2 = bounds.size * 0.5 * camera.zoom * scale + Vector2.ONE * (RING + WINDOW_MARGIN)
	var center := Vector2(image_size) * 0.5
	var window := Rect2i(Vector2i((center - half).floor()), Vector2i((half * 2.0).ceil()))
	return window.intersection(Rect2i(Vector2i.ZERO, image_size))


func _contrast(shown: Image, alone: Image, window: Rect2i) -> Dictionary:
	var first: Image = shown.get_region(window)
	var second: Image = alone.get_region(window)
	first.convert(Image.FORMAT_RGB8)
	second.convert(Image.FORMAT_RGB8)
	var width: int = window.size.x
	var height: int = window.size.y
	var a: PackedByteArray = first.get_data()
	var b: PackedByteArray = second.get_data()
	var mask := PackedByteArray()
	mask.resize(width * height)
	var linear := PackedFloat32Array()
	linear.resize(256)
	for value: int in 256:
		var c: float = value / 255.0
		linear[value] = c / 12.92 if c <= 0.04045 else pow((c + 0.055) / 1.055, 2.4)
	var clipped: bool = false
	var backing := Vector3i(BACKING.r8, BACKING.g8, BACKING.b8)
	for i: int in width * height:
		if absi(b[i * 3] - backing.x) > BACKING_TOLERANCE or absi(b[i * 3 + 1] - backing.y) > BACKING_TOLERANCE \
				or absi(b[i * 3 + 2] - backing.z) > BACKING_TOLERANCE:
			var covered: bool = absi(a[i * 3] - b[i * 3]) > SAME_TOLERANCE \
					or absi(a[i * 3 + 1] - b[i * 3 + 1]) > SAME_TOLERANCE \
					or absi(a[i * 3 + 2] - b[i * 3 + 2]) > SAME_TOLERANCE
			mask[i] = 2 if covered else 1
			var x: int = i % width
			@warning_ignore("integer_division")
			var y: int = i / width
			if x == 0 or y == 0 or x == width - 1 or y == height - 1:
				clipped = true
	var grown: PackedByteArray = _grow(mask, width, height, RING)
	var hazard_sum: float = 0.0
	var ring_sum: float = 0.0
	var hazard_count: int = 0
	var ring_count: int = 0
	for i: int in width * height:
		var lum: float = linear[a[i * 3]] * LUMA.x + linear[a[i * 3 + 1]] * LUMA.y + linear[a[i * 3 + 2]] * LUMA.z
		if mask[i] == 1:
			hazard_sum += lum
			hazard_count += 1
		elif mask[i] == 0 and grown[i] == 1:
			ring_sum += lum
			ring_count += 1
	var hazard_mean: float = hazard_sum / maxi(hazard_count, 1)
	var ring_mean: float = ring_sum / maxi(ring_count, 1)
	var ratio: float = (maxf(hazard_mean, ring_mean) + 0.05) / (minf(hazard_mean, ring_mean) + 0.05)
	return {&"pixels": hazard_count, &"hazard": hazard_mean, &"ring": ring_mean, &"ratio": ratio,
			&"clipped": clipped}


func _grow(mask: PackedByteArray, width: int, height: int, reach: int) -> PackedByteArray:
	var rows := PackedByteArray()
	rows.resize(width * height)
	for y: int in height:
		var count: int = 0
		for x: int in range(-reach, width + reach):
			var enter: int = x + reach
			if enter < width:
				count += mask[y * width + enter]
			var leave: int = x - reach - 1
			if leave >= 0:
				count -= mask[y * width + leave]
			if x >= 0 and x < width and count > 0:
				rows[y * width + x] = 1
	var grown := PackedByteArray()
	grown.resize(width * height)
	for x: int in width:
		var count: int = 0
		for y: int in range(-reach, height + reach):
			var enter: int = y + reach
			if enter < height:
				count += rows[enter * width + x]
			var leave: int = y - reach - 1
			if leave >= 0:
				count -= rows[leave * width + x]
			if y >= 0 and y < height and count > 0:
				grown[y * width + x] = 1
	return grown


func _route_spots() -> Array[Vector2]:
	var spots: Array[Vector2] = []
	var route: Variant = JSON.parse_string(FileAccess.get_file_as_string(ROUTE_PATH))
	if not route is Dictionary:
		return spots
	for leg: Variant in (route as Dictionary).get("legs", []):
		for step: Variant in (leg as Dictionary).get("steps", []):
			var move: Dictionary = (step as Dictionary).get("move", {})
			if move.has("x") and move.has("y"):
				spots.append(Vector2(float(move["x"]), float(move["y"])))
	return spots
