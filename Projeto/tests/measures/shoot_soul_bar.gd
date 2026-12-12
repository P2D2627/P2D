extends "res://tests/support/player_test.gd"

const HUD_SCENE: PackedScene = preload("res://scenes/screens/soul_hud/soul_hud.tscn")
const BarFeedback = preload("res://scenes/screens/soul_hud/soul_bar_feedback.gd")
const WINDOW_SIZE: Vector2i = Vector2i(1920, 1080)
const BACKDROP: Color = Color("1b1517")
const CROP_GROW: Vector4 = Vector4(24.0, 46.0, 72.0, 30.0)
const ZOOM: int = 2
const COLUMNS: int = 3
const SHOWN_SP: float = 60.0
const LOW_SP: float = 20.0
const HIT: float = 30.0
const LOW_HIT_FROM: float = 30.0
const LOW_HIT: float = 10.0
const STILL_SHOTS: int = 3
const STILL_GAP: float = 1.0 / 6.0
const REGEN_SHOTS: Array[float] = [0.2, 2.7, 2.8]
const FULL_SHOTS: Array[float] = [0.0, 0.12, 0.27]
const HIT_SHOTS: Array[float] = [0.05, 0.55, 0.67]
const LOW_HIT_SHOTS: Array[float] = [0.55, 0.66, 0.74]
const STILL_REGEN_SHOTS: Array[float] = [0.3]
const SETTLE_SECONDS: float = 1.0
const REGEN_WAIT_FRAMES: int = 240
const GLOW_SHOTS: int = 24
const GLOW_SHOT_GAP: float = 1.0 / 6.0
const LOW_COLOR_ENV: String = "SHOOT_LOW_COLOR"
const RIM_COLOR_ENV: String = "SHOOT_RIM_COLOR"
const EDGE_INSET: int = 2
const COLOR_MATCH: float = 0.05
const BURN_WAIT_FRAMES: int = 120
const NEIGHBOURS: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
const SHEET_PATH: String = "soul_bar_sheet.png"
const EDGE_SHEET_PATH: String = "soul_bar_edges.png"
const EDGE_HALF_WIDTH: int = 24
const EDGE_PAD: int = 6
const EDGE_ZOOM: int = 8
const USEC_PER_SECOND: float = 1000000.0
const LUMINANCE: Vector3 = Vector3(0.2126, 0.7152, 0.0722)
const OVERLAYS: Array[NodePath] = [^"Art/Frame", ^"Art/Aura"]

var _tiles: Array[Image] = []
var _edge_tiles: Array[Image] = []
var _crop: Rect2i
var _trail: Control


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(WINDOW_SIZE)
	await process_frame
	_add_backdrop()
	make_platform(-2000.0, 2000.0)
	var player: Player = await spawn_on_floor(Vector2.ZERO)
	if player == null:
		printerr("The player never landed")
		quit(1)
		return
	put_a_stand_in(player)
	player.hide()
	var soul_points: SoulPoints = player.soul_points
	var settings: GameSettings = root.get_node(^"Settings") as GameSettings
	settings.set_reduce_motion(false)
	settings.set_reduced_particles(false)
	var hud: SoulHud = HUD_SCENE.instantiate() as SoulHud
	hud.player = player
	root.add_child(hud)
	_apply_palette(hud)
	await _wait_seconds(SETTLE_SECONDS)
	var back: Rect2 = (hud.get_node(^"%BarBack") as Control).get_global_rect()
	_crop = Rect2i(back.grow_individual(CROP_GROW.x, CROP_GROW.y, CROP_GROW.z, CROP_GROW.w))
	_trail = hud.get_node(^"%BarTrail") as Control
	var legend: PackedStringArray = []
	await _hold_at(soul_points, SHOWN_SP)
	for index: int in STILL_SHOTS:
		legend.append(await _shot("still at 60 SP, %.2f s" % (index * STILL_GAP)))
		await _wait_seconds(STILL_GAP)
	soul_points.set_physics_process(true)
	await wait_until(func() -> bool: return soul_points.get_regen_rate() > 0.0, REGEN_WAIT_FRAMES)
	legend.append_array(await _shots_after(REGEN_SHOTS, "regenerating", soul_points))
	soul_points.heal(soul_points.get_max_sp())
	legend.append_array(await _shots_after(FULL_SHOTS, "full", soul_points))
	soul_points.take_damage(HIT)
	legend.append_array(await _shots_after(HIT_SHOTS, "hit of 30 SP", soul_points, true))
	await _hold_at(soul_points, LOW_SP)
	legend.append(await _shot("low, still at 20 SP"))
	await _hold_at(soul_points, LOW_HIT_FROM)
	soul_points.take_damage(LOW_HIT)
	legend.append_array(await _shots_after(LOW_HIT_SHOTS, "low, hit of 10 SP from 30", soul_points, true))
	settings.set_reduce_motion(true)
	await _hold_at(soul_points, SHOWN_SP)
	legend.append(await _shot("Reduce motion, still at 60 SP"))
	soul_points.set_physics_process(true)
	await wait_until(func() -> bool: return soul_points.get_regen_rate() > 0.0, REGEN_WAIT_FRAMES)
	legend.append_array(await _shots_after(STILL_REGEN_SHOTS, "Reduce motion, regenerating", soul_points))
	settings.set_reduce_motion(false)
	var path: String = _save_sheet(_tiles, SHEET_PATH)
	print("Sheet of %d shots, %d a row, %dx: %s" % [_tiles.size(), COLUMNS, ZOOM, path])
	for index: int in legend.size():
		print("  %2d. %s" % [index + 1, legend[index]])
	var edges: String = _save_sheet(_edge_tiles, EDGE_SHEET_PATH)
	print("Sheet of the lost piece's end in the %d hit shots, %d px each side, %dx: %s" % [_edge_tiles.size(),
			EDGE_HALF_WIDTH, EDGE_ZOOM, edges])
	for node_path: NodePath in OVERLAYS:
		(hud.get_node(node_path) as CanvasItem).hide()
	var core_on_fill: int = await _report_edge_contacts("hit of 30 SP from 60", hud, soul_points, SHOWN_SP, HIT)
	core_on_fill += await _report_edge_contacts("low, hit of 10 SP from 30", hud, soul_points, LOW_HIT_FROM,
			LOW_HIT)
	await _hold_at(soul_points, SHOWN_SP)
	await _report_luminance("still at 60 SP, cyan", hud)
	await _hold_at(soul_points, LOW_SP)
	settings.set_reduce_motion(true)
	await _report_luminance("still at 20 SP, low colour, Reduce motion (no low pulse)", hud)
	settings.set_reduce_motion(false)
	quit(0 if core_on_fill == 0 else 1)


func _add_backdrop() -> void:
	var layer := CanvasLayer.new()
	layer.layer = -1
	var backdrop := ColorRect.new()
	backdrop.color = BACKDROP
	backdrop.size = Vector2(WINDOW_SIZE)
	layer.add_child(backdrop)
	root.add_child(layer)


func _hold_at(soul_points: SoulPoints, sp: float) -> void:
	soul_points.set_physics_process(false)
	if soul_points.get_sp() > sp:
		soul_points.take_damage(soul_points.get_sp() - sp)
	else:
		soul_points.heal(sp - soul_points.get_sp())
	await _wait_seconds(SETTLE_SECONDS)


func _shots_after(times: Array[float], what: String, soul_points: SoulPoints,
		edge: bool = false) -> PackedStringArray:
	var start: int = Time.get_ticks_usec()
	var legend: PackedStringArray = []
	for seconds: float in times:
		while Time.get_ticks_usec() - start < int(seconds * USEC_PER_SECOND):
			await process_frame
		legend.append(await _shot("%s, %.2f s later, %.0f SP, %.1f SP/s" % [what, seconds, soul_points.get_sp(),
				soul_points.get_regen_rate()], edge))
	return legend


func _shot(what: String, edge: bool = false) -> String:
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	var tile: Image = image.get_region(_crop)
	tile.resize(tile.get_width() * ZOOM, tile.get_height() * ZOOM, Image.INTERPOLATE_NEAREST)
	_tiles.append(tile)
	if edge:
		var trail: Rect2 = _trail.get_global_rect()
		var around := Rect2i(roundi(trail.end.x) - EDGE_HALF_WIDTH, floori(trail.position.y) - EDGE_PAD,
				EDGE_HALF_WIDTH * 2, ceili(trail.size.y) + EDGE_PAD * 2)
		var close: Image = image.get_region(around)
		close.resize(close.get_width() * EDGE_ZOOM, close.get_height() * EDGE_ZOOM, Image.INTERPOLATE_NEAREST)
		_edge_tiles.append(close)
	return what


func _save_sheet(tiles: Array[Image], file_name: String) -> String:
	var tile_size: Vector2i = tiles[0].get_size()
	var rows: int = ceili(float(tiles.size()) / COLUMNS)
	var sheet: Image = Image.create(tile_size.x * COLUMNS, tile_size.y * rows, false, tiles[0].get_format())
	for index: int in tiles.size():
		var at := Vector2i(index % COLUMNS * tile_size.x, floori(float(index) / COLUMNS) * tile_size.y)
		sheet.blit_rect(tiles[index], Rect2i(Vector2i.ZERO, tile_size), at)
	var directory: String = OS.get_environment("SHOOT_DIR")
	var path: String = directory.path_join(file_name) if not directory.is_empty() else "user://" + file_name
	sheet.save_png(path)
	return ProjectSettings.globalize_path(path)


func _report_luminance(what: String, hud: SoulHud) -> void:
	var fill: Rect2i = Rect2i((hud.get_node(^"%BarFill") as Control).get_global_rect()).grow(-EDGE_INSET)
	var lowest: float = INF
	var highest: float = 0.0
	var widest: float = 0.0
	for _shot_index: int in GLOW_SHOTS:
		await RenderingServer.frame_post_draw
		var image: Image = root.get_texture().get_image()
		var shot_low: float = INF
		var shot_high: float = 0.0
		for y: int in range(fill.position.y, fill.end.y):
			for x: int in range(fill.position.x, fill.end.x):
				var color: Color = image.get_pixel(x, y).srgb_to_linear()
				var luminance: float = Vector3(color.r, color.g, color.b).dot(LUMINANCE)
				shot_low = minf(shot_low, luminance)
				shot_high = maxf(shot_high, luminance)
		lowest = minf(lowest, shot_low)
		highest = maxf(highest, shot_high)
		widest = maxf(widest, shot_high / shot_low - 1.0)
		await _wait_seconds(GLOW_SHOT_GAP)
	print(("Luminance inside the fill, %s, %d px in from its edges, %d shots %.2f s apart: %.3f to %.3f;"
			+ " the lightest at most %.1f %% above the body in one shot") % [what, EDGE_INSET, GLOW_SHOTS,
			GLOW_SHOT_GAP, lowest, highest, widest * 100.0])


func _report_edge_contacts(what: String, hud: SoulHud, soul_points: SoulPoints, from_sp: float,
		hit: float) -> int:
	var feedback: BarFeedback = hud.get_node(^"BarFeedback") as BarFeedback
	var core: Color = feedback.trail_burn.get_shader_parameter(&"core_color")
	var rim: Color = feedback.trail_burn.get_shader_parameter(&"rim_color")
	var fill: Control = hud.get_node(^"%BarFill") as Control
	var embers: CanvasItem = hud.get_node(^"%BarBurst") as CanvasItem
	embers.hide()
	await _hold_at(soul_points, from_sp)
	soul_points.take_damage(hit)
	await wait_until(func() -> bool: return _trail.material != null, BURN_WAIT_FRAMES)
	var frames: int = 0
	var core_on_fill: int = 0
	var rim_on_empty: int = 0
	var nearest: float = INF
	while _trail.material != null:
		await RenderingServer.frame_post_draw
		if _trail.material == null:
			break
		frames += 1
		var contacts: Vector3 = _edge_contacts(root.get_texture().get_image(), fill.get_global_rect().end.x,
				core, rim, hud.empty_color)
		core_on_fill += int(contacts.x)
		rim_on_empty += int(contacts.y)
		nearest = minf(nearest, contacts.z)
	embers.show()
	print(("Burning edge, %s, %d frames of the descent: %d px of the light border beside the fill (the"
			+ " nearest %.1f px from the fill's end), %d px of the dark band beside the empty bar")
			% [what, frames, core_on_fill, nearest, rim_on_empty])
	return core_on_fill


func _edge_contacts(image: Image, fill_end: float, core: Color, rim: Color, empty: Color) -> Vector3:
	var trail: Rect2i = Rect2i(_trail.get_global_rect())
	var core_on_fill: int = 0
	var rim_on_empty: int = 0
	var nearest: float = INF
	for y: int in range(trail.position.y + 1, trail.end.y - 1):
		for x: int in range(maxi(floori(fill_end) - 1, trail.position.x + 1), trail.end.x + 1):
			var color: Color = image.get_pixel(x, y)
			if _matches(color, core):
				nearest = minf(nearest, float(x) + 0.5 - fill_end)
				if float(x) - 0.5 < fill_end:
					core_on_fill += 1
			elif _matches(color, rim):
				for step: Vector2i in NEIGHBOURS:
					if _matches(image.get_pixelv(Vector2i(x, y) + step), empty):
						rim_on_empty += 1
						break
	return Vector3(core_on_fill, rim_on_empty, nearest)


func _apply_palette(hud: SoulHud) -> void:
	var feedback: BarFeedback = hud.get_node(^"BarFeedback") as BarFeedback
	var low: String = OS.get_environment(LOW_COLOR_ENV)
	if not low.is_empty():
		feedback.low_color = Color(low)
	var rim: String = OS.get_environment(RIM_COLOR_ENV)
	if not rim.is_empty():
		feedback.trail_burn.set_shader_parameter(&"rim_color", Color(rim))


func _matches(color: Color, target: Color) -> bool:
	return absf(color.r - target.r) < COLOR_MATCH and absf(color.g - target.g) < COLOR_MATCH \
			and absf(color.b - target.b) < COLOR_MATCH


func _wait_seconds(seconds: float) -> void:
	var until: int = Time.get_ticks_usec() + int(seconds * USEC_PER_SECOND)
	while Time.get_ticks_usec() < until:
		await process_frame
