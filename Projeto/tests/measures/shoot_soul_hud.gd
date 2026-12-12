extends "res://tests/support/player_test.gd"

const HUD_SCENE: PackedScene = preload("res://scenes/screens/soul_hud/soul_hud.tscn")
const WINDOW_SIZE: Vector2i = Vector2i(1920, 1080)
const BACKDROP: Color = Color("1b1517")
const CROP_MARGIN: int = 24
const COLUMNS: int = 2
const SHOWN_SP: float = 60.0
const NEAR_FULL_GAP: float = 1.0
const SETTLE_SECONDS: float = 1.0
const RAISE_FRAMES: int = 30
const REGEN_WAIT_FRAMES: int = 240
const FULL_WAIT_FRAMES: int = 600
const LIGHT_SHOTS: Array[float] = [0.15, 0.45, 0.8]
const REGEN_SHOTS: Array[float] = [0.3, 0.45]
const FULL_SHOTS: Array[float] = [0.05, 0.15]
const SHEET_PATH: String = "soul_hud_sheet.png"
const USEC_PER_SECOND: float = 1000000.0

var _tiles: Array[Image] = []
var _names: PackedStringArray = []
var _crop: Rect2i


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
	var stand_in: StandInInput = put_a_stand_in(player)
	player.hide()
	var progress: GameProgress = root.get_node(^"GameState") as GameProgress
	progress.reset()
	var settings: GameSettings = root.get_node(^"Settings") as GameSettings
	var motion_was: bool = settings.is_reduce_motion_on()
	settings.set_reduce_motion(false)
	var soul_points: SoulPoints = player.soul_points
	var crucifix: Crucifix = player.get_node(^"Crucifix") as Crucifix
	var hud: SoulHud = HUD_SCENE.instantiate() as SoulHud
	hud.player = player
	hud.crucifix = crucifix
	root.add_child(hud)
	soul_points.set_physics_process(false)
	soul_points.take_damage(soul_points.get_sp() - SHOWN_SP)
	await _wait_seconds(SETTLE_SECONDS)
	var art: Control = hud.get_node(^"%Art") as Control
	var area: Rect2 = art.get_global_rect().grow(CROP_MARGIN)
	_crop = Rect2i(area).intersection(Rect2i(Vector2i.ZERO, DisplayServer.window_get_size()))
	soul_points.feed()
	await _wait_seconds(SETTLE_SECONDS)
	await _shoot("extra SP after a meal, at rest")
	await physics_frame
	stand_in.crucifix_held = true
	var raised: bool = await wait_until(crucifix.is_raised, RAISE_FRAMES)
	stand_in.crucifix_held = false
	progress.grant_upgrade(Stomach.UPGRADE)
	progress.grant_upgrade(Charm.UPGRADE)
	await _shoot_after("first raise, the cross's light", LIGHT_SHOTS)
	soul_points.heal(soul_points.get_max_sp() - SHOWN_SP - NEAR_FULL_GAP * 3.0)
	soul_points.feed()
	soul_points.set_physics_process(true)
	var regenerating: bool = await wait_until(func() -> bool: return soul_points.get_regen_rate() > 0.0,
			REGEN_WAIT_FRAMES)
	await _shoot_after("regenerating beside the extra SP", REGEN_SHOTS)
	var full: bool = await wait_until(func() -> bool: return soul_points.get_sp() >= soul_points.get_max_sp(),
			FULL_WAIT_FRAMES)
	await _shoot_after("full again beside the extra SP", FULL_SHOTS)
	settings.set_reduce_motion(motion_was)
	var path: String = _save_sheet()
	print("Raised %s, regenerating %s, full %s; %d shots of %d x %d px in %s" % [raised, regenerating, full,
			_tiles.size(), _crop.size.x, _crop.size.y, path])
	for index: int in _names.size():
		print("%d: %s" % [index + 1, _names[index]])
	quit(0 if raised and regenerating and full else 1)


func _add_backdrop() -> void:
	var layer := CanvasLayer.new()
	layer.layer = -1
	var backdrop := ColorRect.new()
	backdrop.color = BACKDROP
	backdrop.size = Vector2(WINDOW_SIZE)
	layer.add_child(backdrop)
	root.add_child(layer)


func _shoot_after(what: String, seconds: Array[float]) -> void:
	var start: int = Time.get_ticks_usec()
	for at: float in seconds:
		while Time.get_ticks_usec() - start < int(at * USEC_PER_SECOND):
			await process_frame
		await _shoot("%s, %.2f s" % [what, at])


func _shoot(what: String) -> void:
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	_tiles.append(image.get_region(_crop))
	_names.append(what)


func _save_sheet() -> String:
	var rows: int = ceili(float(_tiles.size()) / COLUMNS)
	var tile_size: Vector2i = _crop.size
	var sheet: Image = Image.create(tile_size.x * COLUMNS, tile_size.y * rows, false, _tiles[0].get_format())
	for index: int in _tiles.size():
		var at := Vector2i(index % COLUMNS * tile_size.x, floori(float(index) / COLUMNS) * tile_size.y)
		sheet.blit_rect(_tiles[index], Rect2i(Vector2i.ZERO, tile_size), at)
	var directory: String = OS.get_environment("SHOOT_DIR")
	var path: String = directory.path_join(SHEET_PATH) if not directory.is_empty() else "user://" + SHEET_PATH
	sheet.save_png(path)
	return ProjectSettings.globalize_path(path)


func _wait_seconds(seconds: float) -> void:
	var until: int = Time.get_ticks_usec() + int(seconds * USEC_PER_SECOND)
	while Time.get_ticks_usec() < until:
		await process_frame
