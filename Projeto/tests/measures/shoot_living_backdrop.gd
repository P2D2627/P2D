extends SceneTree

const LEVEL_PATH: String = "res://scenes/levels/lust/level1_lit.tscn"
const ROUTE_PATH: String = "res://tests/support/level1_route.json"
const ThunderLayerScript := preload("res://scenes/others/ambience/thunder_layer.gd")
const SHOTS_ARG: String = "--shots="
const MEASURE_ARG: String = "--measure="
const LAYERS_ARG: String = "--layers="
const SCRIPT_ARG: String = "--backdrop-script="
const SHARES_ARG: String = "--shares="
const ALL_LAYERS: PackedStringArray = ["glow", "flames", "smoke", "embers", "fade"]
const BUILD_WAIT_FRAMES: int = 400
const SETTLE_FRAMES: int = 90
const ROUTE_SPOTS: int = 20
const CHECK_SCALE: float = 0.5
const GRID_CELLS: int = 32
const SURROUND: int = 6
const LUMA := Vector3(0.2126, 0.7152, 0.0722)
const DIFF_GAIN: float = 6.0
const CHANGE_MARK := Color(1.0, 0.0, 0.0)
const EMBER_WARM_FRAMES: int = 480
const STRIP_FRAMES: int = 4
const STRIP_GAP_FRAMES: int = 15
const STRIP_SHARE: float = 0.5
const SHEET_WIDTH: int = 512
const SHEET_COLUMNS: int = 5
const CENSUS_LAYER: int = 1 << 19
const CENSUS_SETTLE_FRAMES: int = 2
const CENSUS_GAP_FRAMES: int = 6
const SPECK_LUMA: int = 12
const MATCH_RADIUS: float = 24.0
const EMBER_SPACE: String = "EmberSpace"
const DUST_PATH: NodePath = ^"ProtoDust"
const TILES_PATH: NodePath = ^"Tiles"
const FIRES_PATH: NodePath = ^"ProtoFires"
const FULLY_DRAWN: float = 0.99
const FIRE_EXAMPLES: int = 3
const FIRE_SLOTS: int = 5
const FIRE_SIDES: PackedStringArray = ["floors", "walls"]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var shots_dir: String = ""
	var measure_dir: String = ""
	var layers: PackedStringArray = ALL_LAYERS.duplicate()
	var script_path: String = ""
	var shares: Array[float] = []
	for step: int in range(1, ROUTE_SPOTS):
		shares.append(float(step) / ROUTE_SPOTS)
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with(SCRIPT_ARG):
			script_path = argument.trim_prefix(SCRIPT_ARG)
		elif argument.begins_with(SHOTS_ARG):
			shots_dir = argument.trim_prefix(SHOTS_ARG)
		elif argument.begins_with(MEASURE_ARG):
			measure_dir = argument.trim_prefix(MEASURE_ARG)
		elif argument.begins_with(LAYERS_ARG):
			layers = argument.trim_prefix(LAYERS_ARG).split(",")
		elif argument.begins_with(SHARES_ARG):
			shares.clear()
			for share: String in argument.trim_prefix(SHARES_ARG).split(","):
				shares.append(share.to_float())
	if not measure_dir.is_empty():
		_measure_folder(measure_dir)
		quit(0)
		return
	if shots_dir.is_empty():
		push_error("shoot_living_backdrop: give --shots=<dir> or --measure=<dir>")
		quit(1)
		return
	var level := (load(LEVEL_PATH) as PackedScene).instantiate() as Node2D
	var backdrop: Node = level.get_node(^"LivingBackdrop")
	if not script_path.is_empty():
		backdrop.set_script(load(script_path))
	root.add_child(level)
	var held: int = 0
	for node: Node in level.find_children("*", "", true, false):
		if node is ThunderLayerScript:
			(node as ThunderLayerScript).stop()
			held += 1
	print("lightning held: %d thunder layers stopped" % held)
	for _frame: int in BUILD_WAIT_FRAMES:
		await process_frame
		if bool(backdrop.get(&"_built")):
			break
	backdrop.call(&"keep_only", layers)
	for node: Node in level.find_children("*", "CanvasLayer", true, false):
		var layer := node as CanvasLayer
		if not layer.follow_viewport_enabled:
			layer.visible = false
	var player := level.get_node(^"Player") as Node2D
	var spots: Array[Vector2] = [player.global_position]
	var names: PackedStringArray = ["start"]
	var route: Array[Vector2] = _route_spots()
	if not route.is_empty():
		for share: float in shares:
			spots.append(route[mini(int(share * route.size()), route.size() - 1)])
			names.append("route_%02d" % roundi(share * 100.0))
	var game_camera: Camera2D = root.get_viewport().get_camera_2d()
	var camera := Camera2D.new()
	camera.zoom = game_camera.zoom if game_camera != null else Vector2.ONE
	level.add_child(camera)
	camera.make_current()
	player.process_mode = Node.PROCESS_MODE_DISABLED
	var eyes: SightEyes = SightEyes.current
	if eyes != null:
		eyes.process_mode = Node.PROCESS_MODE_ALWAYS
	print("the man is held still at each spot; %s" % ("his eyes look" if eyes != null
			else "no eyes, so every fire is drawn"))
	var tiles := level.get_node(TILES_PATH) as TileMapLayer
	var embers: Array[Node] = level.find_children(EMBER_SPACE, "", true, false)
	var dust: Node = level.get_node_or_null(DUST_PATH)
	var fires: Node = level.get_node_or_null(FIRES_PATH)
	var thumbs: Array[Image] = []
	for k: int in spots.size():
		camera.global_position = spots[k]
		player.global_position = spots[k]
		await process_frame
		var shots: Array[Image] = []
		for on: bool in [false, true]:
			backdrop.set(&"on", on)
			backdrop.call(&"_set_on", on)
			for _frame: int in SETTLE_FRAMES:
				await process_frame
			await RenderingServer.frame_post_draw
			shots.append(root.get_texture().get_image())
		var pair := Image.create(shots[0].get_width() * 2, shots[0].get_height(), false, shots[0].get_format())
		pair.blit_rect(shots[0], Rect2i(Vector2i.ZERO, shots[0].get_size()), Vector2i.ZERO)
		pair.blit_rect(shots[1], Rect2i(Vector2i.ZERO, shots[1].get_size()), Vector2i(shots[0].get_width(), 0))
		pair.save_png(shots_dir.path_join("backdrop_%s.png" % names[k]))
		_check_sheet(_scaled(shots[0], CHECK_SCALE), _scaled(shots[1], CHECK_SCALE)).save_png(
				shots_dir.path_join("check_%s.png" % names[k]))
		for _frame: int in EMBER_WARM_FRAMES:
			await process_frame
		var strip: Image = await _strip()
		strip.save_png(shots_dir.path_join("strip_%s.png" % names[k]))
		var scale: float = shots[1].get_width() / (root.get_visible_rect().size.x / camera.zoom.x)
		if k == 0:
			print("shots of %d x %d px, %.2f screen px per world px" % [shots[1].get_width(), shots[1].get_height(), scale])
		print("%s at %s, zoom %s: %s" % [names[k], spots[k], camera.zoom, _added(shots[0], shots[1])])
		if fires != null:
			print("  drawn fires: %s" % _fire_count(fires))
		var ember_count: String = await _census(embers, tiles, scale,
				shots_dir.path_join("census_embers_%s.png" % names[k]))
		print("  embers: %s" % ember_count)
		if dust != null:
			var dust_count: String = await _census([dust], tiles, scale,
					shots_dir.path_join("census_dust_%s.png" % names[k]))
			print("  the level's dust: %s" % dust_count)
		thumbs.append(_scaled(shots[1], float(SHEET_WIDTH) / shots[1].get_width()))
	_sheet(thumbs).save_png(shots_dir.path_join("sheet_on.png"))
	quit(0)


func _fire_count(fires: Node) -> String:
	var view: Rect2 = root.get_canvas_transform().affine_inverse() * root.get_visible_rect()
	var tally := PackedInt32Array()
	tally.resize(FIRE_SIDES.size() * FIRE_SLOTS)
	var examples: Array[Array] = [[], []]
	for node: Node in fires.get_children():
		var fire := node as Node2D
		if fire == null or not view.has_point(fire.global_position):
			continue
		var side: int = 0 if int(fire.get(&"wall_side")) == 0 else 1
		var at: int = side * FIRE_SLOTS
		var opacity: float = fire.modulate.a
		tally[at] += 1
		tally[at + (1 if opacity >= FULLY_DRAWN else (2 if opacity > 0.0 else 3))] += 1
		if not fire.can_process():
			tally[at + 4] += 1
		if opacity < FULLY_DRAWN and examples[side].size() < FIRE_EXAMPLES:
			var seen: float = NAN
			for child: Node in fire.get_children():
				if child is SightReveal:
					seen = float(child.get(&"_share"))
			examples[side].append("(%.0f, %.0f) alpha %.2f, seen %.2f"
					% [fire.global_position.x, fire.global_position.y, opacity, seen])
	var parts := PackedStringArray()
	for side: int in FIRE_SIDES.size():
		var at: int = side * FIRE_SLOTS
		var shown := PackedStringArray()
		for example: Variant in examples[side]:
			shown.append(str(example))
		parts.append("%s %d on the screen: %d drawn, %d partly, %d hidden, %d not processing%s" % [
				FIRE_SIDES[side], tally[at], tally[at + 1], tally[at + 2], tally[at + 3], tally[at + 4],
				"" if shown.is_empty() else "; e.g. " + ", ".join(shown)])
	return "; ".join(parts)


func _strip() -> Image:
	var strip: Image = null
	for index: int in STRIP_FRAMES:
		if index > 0:
			for _frame: int in STRIP_GAP_FRAMES:
				await process_frame
		await RenderingServer.frame_post_draw
		var shot: Image = root.get_texture().get_image()
		var crop := Vector2i(Vector2(shot.get_size()) * STRIP_SHARE)
		var corner := Vector2i(Vector2(shot.get_size() - crop) * 0.5)
		if strip == null:
			strip = Image.create(crop.x * STRIP_FRAMES, crop.y, false, shot.get_format())
		strip.blit_rect(shot, Rect2i(corner, crop), Vector2i(crop.x * index, 0))
	return strip


func _census(targets: Array[Node], tiles: TileMapLayer, scale: float, save_path: String) -> String:
	if targets.is_empty():
		return "nothing to count"
	var emitters: int = 0
	var emitting: int = 0
	for target: Node in targets:
		for node: Node in target.find_children("*", "CPUParticles2D", true, false):
			emitters += 1
			emitting += 1 if (node as CPUParticles2D).emitting else 0
	var layers: Dictionary[CanvasItem, int] = {}
	for target: Node in targets:
		var nodes: Array[Node] = target.find_children("*", "CanvasItem", true, false)
		var up: Node = target
		while up != null:
			nodes.append(up)
			up = up.get_parent()
		for node: Node in nodes:
			var item := node as CanvasItem
			if item != null and not layers.has(item):
				layers[item] = item.visibility_layer
				item.visibility_layer |= CENSUS_LAYER
	var mask: int = root.canvas_cull_mask
	var clear: Color = RenderingServer.get_default_clear_color()
	root.canvas_cull_mask = CENSUS_LAYER
	RenderingServer.set_default_clear_color(Color.BLACK)
	for _frame: int in CENSUS_SETTLE_FRAMES:
		await process_frame
	await RenderingServer.frame_post_draw
	var first_shot: Image = root.get_texture().get_image()
	var elapsed: float = 0.0
	for _frame: int in CENSUS_GAP_FRAMES:
		await process_frame
		elapsed += root.get_process_delta_time()
	await RenderingServer.frame_post_draw
	var second_shot: Image = root.get_texture().get_image()
	root.canvas_cull_mask = mask
	RenderingServer.set_default_clear_color(clear)
	for item: CanvasItem in layers:
		item.visibility_layer = layers[item]
	first_shot.save_png(save_path)
	var first: Array[Vector3] = _specks(first_shot)
	var second: Array[Vector3] = _specks(second_shot)
	var to_world: Transform2D = root.get_canvas_transform().affine_inverse()
	var to_view: float = root.get_visible_rect().size.x / first_shot.get_width()
	var open: int = 0
	var sizes := PackedFloat32Array()
	var gaps := PackedFloat32Array()
	for index: int in first.size():
		var at := Vector2(first[index].x, first[index].y)
		var world: Vector2 = to_world * (at * to_view)
		if tiles.get_cell_source_id(tiles.local_to_map(tiles.to_local(world))) == -1:
			open += 1
		sizes.append(first[index].z)
		var nearest: float = INF
		for other: int in first.size():
			if other != index:
				nearest = minf(nearest, at.distance_to(Vector2(first[other].x, first[other].y)))
		if nearest < INF:
			gaps.append(nearest / scale)
	var speeds := PackedFloat32Array()
	var drift := Vector2.ZERO
	for index: int in first.size():
		var at := Vector2(first[index].x, first[index].y)
		var found: int = _nearest(at, second)
		if found < 0:
			continue
		var there := Vector2(second[found].x, second[found].y)
		if _nearest(there, first) != index:
			continue
		var velocity: Vector2 = (there - at) / maxf(elapsed, 0.001) / scale
		speeds.append(velocity.length())
		drift += velocity
	if not speeds.is_empty():
		drift /= speeds.size()
	return ("%d of %d emitters on; %d on the screen, %d over open air; %.0f px each (median, screen), the largest %.0f; "
			+ "%.0f px to the nearest (median, world); %.0f px/s (median), %.0f at p90, drift (%.0f, %.0f) px/s, "
			+ "of %d followed over %.2f s") % [emitting, emitters, first.size(), open, _quantile(sizes, 0.5), _quantile(sizes, 1.0),
			_quantile(gaps, 0.5), _quantile(speeds, 0.5), _quantile(speeds, 0.9), drift.x, drift.y,
			speeds.size(), elapsed]


func _specks(shot: Image) -> Array[Vector3]:
	var image: Image = shot.duplicate() as Image
	image.convert(Image.FORMAT_L8)
	var width: int = image.get_width()
	var height: int = image.get_height()
	var data: PackedByteArray = image.get_data()
	var taken := PackedByteArray()
	taken.resize(data.size())
	var specks: Array[Vector3] = []
	var stack := PackedVector2Array()
	for y: int in height:
		var row: int = y * width
		for x: int in width:
			if data[row + x] < SPECK_LUMA or taken[row + x] == 1:
				continue
			taken[row + x] = 1
			stack.append(Vector2(x, y))
			var sum := Vector2.ZERO
			var count: int = 0
			while not stack.is_empty():
				var at: Vector2 = stack[stack.size() - 1]
				stack.remove_at(stack.size() - 1)
				sum += at
				count += 1
				for near_y: int in range(maxi(0, int(at.y) - 1), mini(height, int(at.y) + 2)):
					for near_x: int in range(maxi(0, int(at.x) - 1), mini(width, int(at.x) + 2)):
						var next: int = near_y * width + near_x
						if data[next] >= SPECK_LUMA and taken[next] == 0:
							taken[next] = 1
							stack.append(Vector2(near_x, near_y))
			specks.append(Vector3(sum.x / count, sum.y / count, count))
	return specks


static func _nearest(from: Vector2, among: Array[Vector3]) -> int:
	var best: int = -1
	var best_distance: float = MATCH_RADIUS
	for index: int in among.size():
		var distance: float = from.distance_to(Vector2(among[index].x, among[index].y))
		if distance < best_distance:
			best_distance = distance
			best = index
	return best


static func _quantile(values: PackedFloat32Array, share: float) -> float:
	if values.is_empty():
		return 0.0
	var sorted: PackedFloat32Array = values.duplicate()
	sorted.sort()
	return sorted[mini(int(share * sorted.size()), sorted.size() - 1)]


static func _scaled(shot: Image, share: float) -> Image:
	var copy: Image = shot.duplicate() as Image
	copy.resize(maxi(1, roundi(copy.get_width() * share)), maxi(1, roundi(copy.get_height() * share)),
			Image.INTERPOLATE_BILINEAR)
	return copy


static func _sheet(thumbs: Array[Image]) -> Image:
	var size: Vector2i = thumbs[0].get_size()
	var rows: int = ceili(float(thumbs.size()) / SHEET_COLUMNS)
	var sheet := Image.create(size.x * SHEET_COLUMNS, size.y * rows, false, thumbs[0].get_format())
	for index: int in thumbs.size():
		var cell := Vector2i(index % SHEET_COLUMNS, floori(float(index) / SHEET_COLUMNS))
		sheet.blit_rect(thumbs[index], Rect2i(Vector2i.ZERO, size), cell * size)
	return sheet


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


func _check_sheet(off: Image, lit: Image) -> Image:
	var size: Vector2i = off.get_size()
	var before: Image = off.duplicate() as Image
	var after: Image = lit.duplicate() as Image
	before.convert(Image.FORMAT_RGB8)
	after.convert(Image.FORMAT_RGB8)
	var diff := Image.create(size.x, size.y, false, Image.FORMAT_RGB8)
	var marked: Image = before.duplicate() as Image
	for y: int in size.y:
		for x: int in size.x:
			var was: Color = before.get_pixel(x, y)
			var now: Color = after.get_pixel(x, y)
			var change: float = clampf(maxf(maxf(absf(now.r - was.r), absf(now.g - was.g)), absf(now.b - was.b))
					* DIFF_GAIN, 0.0, 1.0)
			diff.set_pixel(x, y, Color(change, change, change))
			marked.set_pixel(x, y, was.lerp(CHANGE_MARK, change))
	var sheet := Image.create(size.x * 2, size.y * 2, false, Image.FORMAT_RGB8)
	var whole := Rect2i(Vector2i.ZERO, size)
	sheet.blit_rect(before, whole, Vector2i.ZERO)
	sheet.blit_rect(after, whole, Vector2i(size.x, 0))
	sheet.blit_rect(diff, whole, Vector2i(0, size.y))
	sheet.blit_rect(marked, whole, size)
	return sheet


func _measure_folder(folder: String) -> void:
	for file: String in DirAccess.get_files_at(folder):
		if not (file.begins_with("backdrop_") and file.ends_with(".png")):
			continue
		var pair: Image = Image.load_from_file(folder.path_join(file))
		var half: int = int(pair.get_width() * 0.5)
		var off: Image = pair.get_region(Rect2i(0, 0, half, pair.get_height()))
		var lit: Image = pair.get_region(Rect2i(half, 0, half, pair.get_height()))
		print("%s: %s" % [file, _added(off, lit)])


func _added(off: Image, lit: Image) -> String:
	var across: int = GRID_CELLS
	var down: int = maxi(1, roundi(GRID_CELLS * float(off.get_height()) / off.get_width()))
	var grids: Array[Image] = []
	for shot: Image in [off, lit]:
		var grid: Image = shot.duplicate() as Image
		grid.convert(Image.FORMAT_RGB8)
		grid.resize(across, down, Image.INTERPOLATE_TRILINEAR)
		grids.append(grid)
	var change := PackedFloat32Array()
	change.resize(across * down)
	var total: float = 0.0
	var most: float = 0.0
	for y: int in down:
		for x: int in across:
			var before: Color = grids[0].get_pixel(x, y)
			var after: Color = grids[1].get_pixel(x, y)
			var added: float = Vector3(after.r - before.r, after.g - before.g, after.b - before.b).dot(LUMA) * 255.0
			change[y * across + x] = added
			total += absf(added)
			most = maxf(most, added)
	var stand_out: float = 0.0
	var where := Vector2i.ZERO
	for y: int in down:
		for x: int in across:
			var sum: float = 0.0
			var cells: int = 0
			for v: int in range(maxi(0, y - SURROUND), mini(down, y + SURROUND + 1)):
				for u: int in range(maxi(0, x - SURROUND), mini(across, x + SURROUND + 1)):
					sum += change[v * across + u]
					cells += 1
			var excess: float = change[y * across + x] - sum / cells
			if excess > stand_out:
				stand_out = excess
				where = Vector2i(x, y)
	return ("changes %.1f on average, adds %.1f at most, a cell stands out by %.1f at (%d%%, %d%%), luma 0-255"
			% [total / change.size(), most, stand_out, roundi(100.0 * (where.x + 0.5) / across),
			roundi(100.0 * (where.y + 0.5) / down)])
