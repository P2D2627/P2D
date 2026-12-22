extends SceneTree

const LEVEL_PATH: String = "res://scenes/levels/lust/level1_lit.tscn"
const ThunderLayerScript := preload("res://scenes/others/ambience/thunder_layer.gd")
const OUT_ARG: String = "--out="
const DARK_ARG: String = "--dark="
const TOP_ARG: String = "--top="
const USAGE: String = "measure_thunder_rooms: give --out=<dir>; --dark=<luma from 0 to 255> and --top=<zones on the sheet> are optional"
const FIRES_PATH: NodePath = ^"LivingBackdrop"
const PLAYER_PATH: NodePath = ^"Player"
const HIDDEN_PATHS: Array[NodePath] = [^"Background", ^"Backdrop"]
const SHEET_NAME: String = "thunder_rooms_sheet.png"
const TABLE_NAME: String = "thunder_rooms.csv"
const BUILD_WAIT_FRAMES: int = 400
const MOVE_FRAMES: int = 3
const LIT_FRAMES: int = 20
const LABEL_FRAMES: int = 2
const DEFAULT_DARK: float = 16.0
const DEFAULT_TOP: int = 24
const MAX_SCREENS: int = 12
const SPOT_STEP: float = 0.5
const SPOT_SNAP: float = 32.0
const KEY_COLOUR := Color(0.0, 1.0, 0.0)
const KEY_MIN: int = 48
const KEY_LEAD: int = 32
const SAMPLE_DIVISOR: float = 8.0
const LUMA := Vector3(0.2126, 0.7152, 0.0722)
const LUMA_LEVELS: float = 256.0
const HISTOGRAM_BINS: int = 16
const PANELS: int = 3
const PANEL_WIDTH: int = 320
const SHEET_COLUMNS: int = 2
const GAP: int = 8
const LABEL_HEIGHT: int = 34
const LABEL_FONT_SIZE: int = 20
const SHEET_BACK := Color(0.08, 0.08, 0.08)
const NOT_BACKDROP: int = 0
const LIT_BACKDROP: int = 1
const DARK_BACKDROP: int = 2
const MASK_COLOURS: Array[Color] = [Color(0.0, 0.0, 0.0), Color(0.4, 0.4, 0.4), Color(1.0, 1.0, 1.0)]
const PERCENT: float = 100.0
const MSEC_PER_SECOND: float = 1000.0

var _level: Node2D
var _fires: Node
var _player: Node2D
var _camera: Camera2D
var _hidden: Array[CanvasItem] = []
var _dark: float = DEFAULT_DARK
var _histogram := PackedInt64Array()


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var started: int = Time.get_ticks_msec()
	var out: String = ""
	var top: int = DEFAULT_TOP
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with(OUT_ARG):
			out = argument.trim_prefix(OUT_ARG)
		elif argument.begins_with(DARK_ARG):
			_dark = argument.trim_prefix(DARK_ARG).to_float()
		elif argument.begins_with(TOP_ARG):
			top = argument.trim_prefix(TOP_ARG).to_int()
	if out.is_empty():
		push_error(USAGE)
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(out)
	_level = (load(LEVEL_PATH) as PackedScene).instantiate() as Node2D
	_fires = _level.get_node(FIRES_PATH)
	root.add_child(_level)
	var held: int = 0
	for node: Node in _level.find_children("*", "", true, false):
		if node is ThunderLayerScript:
			(node as ThunderLayerScript).stop()
			held += 1
	for _frame: int in BUILD_WAIT_FRAMES:
		await process_frame
		if bool(_fires.get(&"_built")):
			break
	for node: Node in _level.find_children("*", "CanvasLayer", true, false):
		var layer := node as CanvasLayer
		if not layer.follow_viewport_enabled:
			layer.visible = false
	var game_camera := root.get_viewport().get_camera_2d() as GameCamera
	if game_camera == null:
		push_error("measure_thunder_rooms: the level has no GameCamera")
		quit(1)
		return
	_camera = Camera2D.new()
	_level.add_child(_camera)
	_camera.make_current()
	_player = _level.get_node(PLAYER_PATH) as Node2D
	_player.process_mode = Node.PROCESS_MODE_DISABLED
	var eyes: SightEyes = SightEyes.current
	if eyes != null:
		eyes.process_mode = Node.PROCESS_MODE_ALWAYS
	for path: NodePath in HIDDEN_PATHS:
		_hidden.append(_level.get_node(path) as CanvasItem)
	_set_fires(false)
	_histogram.resize(HISTOGRAM_BINS)
	print("lightning held: %d thunder layers stopped; backdrop fires off; dark below luma %.0f of 255"
			% [held, _dark])
	var results: Array[Dictionary] = []
	var screens: int = 0
	for node: Node in get_nodes_in_group(CameraZone.GROUP):
		var zone := node as CameraZone
		if zone == null or not _level.is_ancestor_of(zone):
			continue
		var result: Dictionary = await _measure_zone(zone, game_camera.get_zone_view(zone))
		screens += int(result[&"screens"])
		results.append(result)
	results.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a[&"dark"]) > float(b[&"dark"]))
	print("%d zones, %d screens of %s px, in %.1f s" % [results.size(), screens,
			root.get_texture().get_size(), (Time.get_ticks_msec() - started) / MSEC_PER_SECOND])
	_print_histogram()
	_write_table(results, out.path_join(TABLE_NAME))
	var chosen: Array[Dictionary] = results.slice(0, mini(top, results.size()))
	await _write_sheet(chosen, out.path_join(SHEET_NAME))
	print("sheet of %d zones and table of %d in %s" % [chosen.size(), results.size(), out])
	quit(0)


func _measure_zone(zone: CameraZone, view: Dictionary) -> Dictionary:
	var zoom: float = float(view["zoom"])
	var screen: Vector2 = view["screen"]
	var box: Rect2 = view["view"]
	var picked: Array[PackedVector2Array] = _spots(zone, screen, box.position + screen * 0.5,
			box.end - screen * 0.5)
	var spots: PackedVector2Array = picked[0]
	var centres: PackedVector2Array = picked[1]
	var seen: int = 0
	var backdrop: int = 0
	var dark: int = 0
	var best: float = -1.0
	var best_at: int = 0
	for k: int in centres.size():
		var look: Dictionary = await _look(spots[k], centres[k], zoom)
		seen += int(look[&"all"])
		backdrop += int(look[&"backdrop"])
		dark += int(look[&"dark"])
		var share: float = float(look[&"dark"]) / float(look[&"all"])
		if share > best:
			best = share
			best_at = k
	return {&"name": String(zone.name), &"zoom": zoom, &"screens": centres.size(), &"room": zone.limit_horizontally,
			&"limits": zone.get_limits(), &"backdrop": float(backdrop) / float(seen),
			&"dark": float(dark) / float(seen), &"best": best, &"spot": spots[best_at], &"centre": centres[best_at]}


func _spots(zone: CameraZone, screen: Vector2, low: Vector2, high: Vector2) -> Array[PackedVector2Array]:
	var taken: Dictionary[Vector2i, bool] = {}
	var spots := PackedVector2Array()
	var centres := PackedVector2Array()
	var step: Vector2 = screen * SPOT_STEP
	for rect: Rect2 in CameraZone.read_rects(zone):
		var columns: int = maxi(1, ceili(rect.size.x / step.x))
		var rows: int = maxi(1, ceili(rect.size.y / step.y))
		for row: int in rows:
			for column: int in columns:
				var spot: Vector2 = rect.position + rect.size * Vector2((column + 0.5) / columns, (row + 0.5) / rows)
				var centre: Vector2 = spot.clamp(low, high)
				var key := Vector2i((centre / SPOT_SNAP).round())
				if taken.has(key):
					continue
				taken[key] = true
				spots.append(spot)
				centres.append(centre)
	if centres.size() <= MAX_SCREENS:
		return [spots, centres]
	var some_spots := PackedVector2Array()
	var some_centres := PackedVector2Array()
	for k: int in MAX_SCREENS:
		var at: int = floori(float(k * centres.size()) / MAX_SCREENS)
		some_spots.append(spots[at])
		some_centres.append(centres[at])
	return [some_spots, some_centres]


func _look(spot: Vector2, centre: Vector2, zoom: float) -> Dictionary:
	_player.global_position = spot
	_camera.global_position = centre
	_camera.zoom = Vector2.ONE * zoom
	_camera.reset_physics_interpolation()
	for _frame: int in MOVE_FRAMES:
		await process_frame
	var shot: Image = await _shoot()
	var clear: Color = RenderingServer.get_default_clear_color()
	_show_backdrop(false)
	RenderingServer.set_default_clear_color(KEY_COLOUR)
	await process_frame
	var keyed: Image = await _shoot()
	RenderingServer.set_default_clear_color(clear)
	_show_backdrop(true)
	var look: Dictionary = _classify(_shrink(shot), _shrink(keyed))
	look[&"shot"] = shot
	return look


func _shoot() -> Image:
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()


func _shrink(image: Image) -> Image:
	var small := image.duplicate() as Image
	small.convert(Image.FORMAT_RGBA8)
	small.resize(maxi(1, floori(image.get_width() / SAMPLE_DIVISOR)),
			maxi(1, floori(image.get_height() / SAMPLE_DIVISOR)), Image.INTERPOLATE_NEAREST)
	return small


func _classify(shot: Image, keyed: Image) -> Dictionary:
	var seen: PackedByteArray = shot.get_data()
	var bare: PackedByteArray = keyed.get_data()
	var count: int = shot.get_width() * shot.get_height()
	var mask := PackedByteArray()
	mask.resize(count)
	mask.fill(NOT_BACKDROP)
	var backdrop: int = 0
	var dark: int = 0
	for i: int in count:
		var at: int = i * 4
		var green: int = bare[at + 1]
		if green < KEY_MIN or green - maxi(bare[at], bare[at + 2]) < KEY_LEAD:
			continue
		backdrop += 1
		var luma: float = LUMA.x * seen[at] + LUMA.y * seen[at + 1] + LUMA.z * seen[at + 2]
		_histogram[mini(floori(luma * HISTOGRAM_BINS / LUMA_LEVELS), HISTOGRAM_BINS - 1)] += 1
		if luma < _dark:
			dark += 1
			mask[i] = DARK_BACKDROP
		else:
			mask[i] = LIT_BACKDROP
	return {&"all": count, &"backdrop": backdrop, &"dark": dark, &"mask": mask, &"size": shot.get_size()}


func _set_fires(on: bool) -> void:
	_fires.set(&"on", on)
	_fires.call(&"_set_on", on)


func _show_backdrop(shown: bool) -> void:
	for item: CanvasItem in _hidden:
		item.visible = shown


func _print_histogram() -> void:
	var total: int = 0
	for count: int in _histogram:
		total += count
	var parts := PackedStringArray()
	var below: int = 0
	for bin: int in HISTOGRAM_BINS:
		below += _histogram[bin]
		parts.append("<%d: %.1f %%" % [roundi((bin + 1) * LUMA_LEVELS / HISTOGRAM_BINS),
				PERCENT * below / maxf(total, 1.0)])
	print("backdrop luma, share of the backdrop seen below each level: %s" % ", ".join(parts))


func _write_table(results: Array[Dictionary], path: String) -> void:
	var table := FileAccess.open(path, FileAccess.WRITE)
	table.store_line("rank,zone,dark_share,backdrop_share,best_screen_dark_share,screens,zoom,room,"
			+ "limits_x,limits_y,limits_w,limits_h,best_centre_x,best_centre_y")
	for k: int in results.size():
		var entry: Dictionary = results[k]
		var limits: Rect2 = entry[&"limits"]
		var centre: Vector2 = entry[&"centre"]
		table.store_line("%d,%s,%.4f,%.4f,%.4f,%d,%.2f,%s,%.0f,%.0f,%.0f,%.0f,%.0f,%.0f" % [k + 1, entry[&"name"],
				entry[&"dark"], entry[&"backdrop"], entry[&"best"], entry[&"screens"], entry[&"zoom"],
				entry[&"room"], limits.position.x, limits.position.y, limits.size.x, limits.size.y, centre.x, centre.y])
		print("%3d %-26s dark %5.1f %%  backdrop %5.1f %%  best screen %5.1f %%  %2d screens  zoom %.2f%s" % [
				k + 1, entry[&"name"], PERCENT * float(entry[&"dark"]), PERCENT * float(entry[&"backdrop"]),
				PERCENT * float(entry[&"best"]), entry[&"screens"], entry[&"zoom"],
				"  room" if bool(entry[&"room"]) else ""])
	table.close()


func _write_sheet(chosen: Array[Dictionary], path: String) -> void:
	if chosen.is_empty():
		return
	var cells: Array[Image] = []
	var labels := PackedStringArray(["off | on | mask: white dark backdrop (luma < %.0f), grey lit backdrop, black not backdrop"
			% _dark])
	for k: int in chosen.size():
		var entry: Dictionary = chosen[k]
		var off: Dictionary = await _look(entry[&"spot"], entry[&"centre"], float(entry[&"zoom"]))
		_set_fires(true)
		for _frame: int in LIT_FRAMES:
			await process_frame
		var lit: Image = await _shoot()
		_set_fires(false)
		cells.append(_cell(off, lit))
		labels.append("%d. %s  dark %.0f %%, backdrop %.0f %%, this screen %.0f %%, %d screens%s" % [k + 1,
				entry[&"name"], PERCENT * float(entry[&"dark"]), PERCENT * float(entry[&"backdrop"]),
				PERCENT * float(entry[&"best"]), entry[&"screens"], ", room" if bool(entry[&"room"]) else ""])
	var cell_size: Vector2i = cells[0].get_size()
	var pitch := Vector2i(cell_size.x + GAP * 2, cell_size.y + LABEL_HEIGHT + GAP)
	var rows: int = ceili(float(cells.size()) / SHEET_COLUMNS)
	var sheet := Image.create(pitch.x * SHEET_COLUMNS, LABEL_HEIGHT + pitch.y * rows, false, Image.FORMAT_RGBA8)
	sheet.fill(SHEET_BACK)
	var origins: Array[Vector2] = [Vector2(GAP, 0.0)]
	for k: int in cells.size():
		var corner := Vector2i(k % SHEET_COLUMNS * pitch.x + GAP,
				LABEL_HEIGHT + floori(float(k) / SHEET_COLUMNS) * pitch.y + LABEL_HEIGHT)
		sheet.blit_rect(cells[k], Rect2i(Vector2i.ZERO, cell_size), corner)
		origins.append(Vector2(corner.x, corner.y - LABEL_HEIGHT))
	await _write_labels(sheet, labels, origins)
	sheet.save_png(path)


func _cell(off: Dictionary, lit: Image) -> Image:
	var shot: Image = off[&"shot"]
	var size := Vector2i(PANEL_WIDTH, roundi(PANEL_WIDTH * float(shot.get_height()) / shot.get_width()))
	var panels: Array[Image] = [_fit(shot, size, Image.INTERPOLATE_BILINEAR), _fit(lit, size, Image.INTERPOLATE_BILINEAR),
			_fit(_mask_image(off), size, Image.INTERPOLATE_NEAREST)]
	var cell := Image.create(PANELS * PANEL_WIDTH + (PANELS - 1) * GAP, size.y, false, Image.FORMAT_RGBA8)
	cell.fill(SHEET_BACK)
	for p: int in PANELS:
		cell.blit_rect(panels[p], Rect2i(Vector2i.ZERO, size), Vector2i(p * (PANEL_WIDTH + GAP), 0))
	return cell


func _fit(image: Image, size: Vector2i, interpolation: Image.Interpolation) -> Image:
	var fitted := image.duplicate() as Image
	fitted.convert(Image.FORMAT_RGBA8)
	fitted.resize(size.x, size.y, interpolation)
	return fitted


func _mask_image(look: Dictionary) -> Image:
	var size: Vector2i = look[&"size"]
	var mask: PackedByteArray = look[&"mask"]
	var image := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	for y: int in size.y:
		for x: int in size.x:
			image.set_pixel(x, y, MASK_COLOURS[mask[y * size.x + x]])
	return image


func _write_labels(sheet: Image, labels: PackedStringArray, origins: Array[Vector2]) -> void:
	var port := SubViewport.new()
	port.size = sheet.get_size()
	port.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var back := ColorRect.new()
	back.color = SHEET_BACK
	back.size = Vector2(sheet.get_size())
	port.add_child(back)
	for k: int in labels.size():
		var label := Label.new()
		label.text = labels[k]
		label.position = origins[k]
		label.add_theme_font_size_override(&"font_size", LABEL_FONT_SIZE)
		port.add_child(label)
	root.add_child(port)
	for _frame: int in LABEL_FRAMES:
		await RenderingServer.frame_post_draw
	var written: Image = port.get_texture().get_image()
	written.convert(Image.FORMAT_RGBA8)
	port.queue_free()
	for origin: Vector2 in origins:
		var row := Rect2i(Vector2i(origin), Vector2i(sheet.get_width() - int(origin.x), LABEL_HEIGHT))
		sheet.blit_rect(written, row, row.position)
