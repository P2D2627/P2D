extends "res://tests/support/menu_test.gd"

const DIALOG_PATH: String = "res://scenes/screens/menu_dialog.tscn"
const QUESTION: String = "You have changes that are not applied."
const SETTLE_FRAMES: int = 30
const BACKGROUNDS: Array[Color] = [Color.WHITE, Color.BLACK]
const INSIDE_FADE: float = 20.0
const EDGE_GAP: float = 2.0
const SMALLEST_SPAN: float = 0.001
const LINE_WIDTH: float = 3.0
const LINE_SEARCH: float = 3.0
const PLATE_GAP: float = 8.0
const OUTSIDE_GAP: float = 12.0
const SCRATCH_SAVE: String = "user://shoot_dialog_plate_save.cfg"
const SAVED_SCENE_PATH: String = "res://scenes/levels/lust/LustLevel_Phase2.tscn"
const LEVEL_1_PATH: String = "res://scenes/levels/lust/LustLevel_Phase1_Cave.tscn"
const SAVED_EVENT: StringName = &"shoot_dialog_plate_event"
const REPLACE_DIALOG_PATH: NodePath = ^"%ReplaceSaveDialog"
const WINDOW_SIZES: Array[Vector2i] = [Vector2i(1600, 900), Vector2i(1280, 720)]


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var out_dir: String = args[0] if not args.is_empty() else OS.get_user_data_dir()
	await process_frame
	(root.get_node(^"Settings") as GameSettings).preview_window_mode(GameSettings.WINDOW_WINDOWED)
	var behind: ColorRect = ColorRect.new()
	behind.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(behind)
	var dialog: MenuDialog = (load(DIALOG_PATH) as PackedScene).instantiate() as MenuDialog
	dialog.dialog_text = QUESTION
	root.add_child(dialog)
	var plate: StyleBoxFlat = dialog.get_theme_stylebox(&"panel") as StyleBoxFlat
	var fade: float = float(plate.shadow_size) if plate != null else 0.0
	for under: Color in BACKGROUNDS:
		behind.color = under
		dialog.popup_centered()
		for _frame: int in SETTLE_FRAMES:
			await process_frame
		await RenderingServer.frame_post_draw
		var image: Image = root.get_texture().get_image()
		image.save_png("%s/dialog_plate_%s.png" % [out_dir, under.to_html(false)])
		var to_image: float = float(image.get_size().y) / root.get_visible_rect().size.y
		var window: Rect2 = Rect2(Vector2(dialog.position), Vector2(dialog.size))
		var middle: float = window.get_center().y
		var inside: Color = _pixel(image, Vector2(window.position.x + fade + INSIDE_FADE, middle), to_image)
		var edge: Color = _pixel(image, Vector2(window.position.x + EDGE_GAP, middle), to_image)
		var label: Label = dialog.get_label()
		var text_rect: Rect2 = Rect2(window.position + label.get_global_rect().position, label.size).intersection(
				window.grow(-fade))
		var ink: Color = _brightest(image, Rect2(text_rect.position * to_image, text_rect.size * to_image))
		print("dialog over %s: window %s, scale %.3f; plate inside the fade %s, at the edge %s"
				% [under.to_html(false), window, to_image, inside.to_html(false), edge.to_html(false)])
		print("  plate against what is behind: %.2f:1; at the edge %.2f:1; question ink %s against the plate %.2f:1"
				% [_contrast(inside, under), _contrast(edge, under), ink.to_html(false), _contrast(ink, inside)])
		if under == Color.WHITE and plate != null:
			var drawn_alpha: float = (under.r - inside.r) / maxf(under.r - plate.shadow_color.r, SMALLEST_SPAN)
			print("  drawn plate opacity %.2f (style %.2f)" % [drawn_alpha, plate.shadow_color.a])
		print("  %s" % _line_contrast(image, dialog, to_image))
		dialog.hide()
	dialog.queue_free()
	behind.queue_free()
	await _shoot_the_new_game_question(out_dir)
	finish([])


func _shoot_the_new_game_question(out_dir: String) -> void:
	SaveFile.default_path = SCRATCH_SAVE
	_fill_every_slot()
	var level_1: LevelEntry = LevelEntry.new()
	level_1.title = "Level 1"
	level_1.scene = load(LEVEL_1_PATH) as PackedScene
	level_1.starts_game = true
	var levels: Array[LevelEntry] = [level_1]
	var main: Node = await new_main(levels)
	settings.preview_window_mode(GameSettings.WINDOW_WINDOWED)
	for key: Key in [KEY_DOWN, KEY_DOWN, KEY_ENTER, KEY_ENTER]:
		await tap(key)
	var dialog: MenuDialog = main_menu_node(main, REPLACE_DIALOG_PATH) as MenuDialog
	for window_size: Vector2i in WINDOW_SIZES:
		settings.preview_window_size(window_size)
		for _frame: int in SETTLE_FRAMES:
			await process_frame
		await tap(KEY_ENTER)
		for _frame: int in SETTLE_FRAMES:
			await process_frame
		await RenderingServer.frame_post_draw
		var shot_name: String = "dialog_new_game_%dx%d" % [window_size.x, window_size.y]
		if not dialog.visible:
			print("%s: the question is not shown" % shot_name)
			continue
		var image: Image = root.get_texture().get_image()
		image.save_png("%s/%s.png" % [out_dir, shot_name])
		var to_image: float = float(image.get_size().y) / root.get_visible_rect().size.y
		var window: Rect2 = Rect2(Vector2(dialog.position), Vector2(dialog.size))
		var middle: float = window.get_center().y
		var plate: StyleBoxFlat = dialog.get_theme_stylebox(&"panel") as StyleBoxFlat
		var inside: Color = _pixel(image, Vector2(window.position.x + float(plate.shadow_size) + INSIDE_FADE,
				middle), to_image)
		var outside: Color = _pixel(image, Vector2(window.position.x - OUTSIDE_GAP, middle), to_image)
		print("%s: window %s, scale %.3f; plate inside the fade %s, the screen beside it %s, %.2f:1"
				% [shot_name, window, to_image, inside.to_html(false), outside.to_html(false),
				_contrast(inside, outside)])
		print("  %s" % _line_contrast(image, dialog, to_image))
		await tap(KEY_ESCAPE)
	await remove_main(main)
	_empty_every_slot()


func _line_contrast(image: Image, dialog: MenuDialog, to_image: float) -> String:
	var ornaments: Control = dialog.get_node(^"Ornaments") as Control
	var top_left: Rect2 = (ornaments.get_node(^"TopLeft") as Control).get_rect()
	var bottom_right: Rect2 = (ornaments.get_node(^"BottomRight") as Control).get_rect()
	var origin: Vector2 = Vector2(dialog.position)
	var middle: Vector2 = Vector2(dialog.size) / 2.0
	var half: float = LINE_WIDTH / 2.0
	var lines: Array[Vector2] = [
		Vector2(middle.x, top_left.position.y + half),
		Vector2(middle.x, bottom_right.end.y - half),
		Vector2(top_left.position.x + half, middle.y),
		Vector2(bottom_right.end.x - half, middle.y),
	]
	var inwards: Array[Vector2] = [Vector2.DOWN, Vector2.UP, Vector2.RIGHT, Vector2.LEFT]
	var worst: float = INF
	var read: PackedStringArray = []
	for index: int in lines.size():
		var across: Vector2 = inwards[index] * LINE_SEARCH
		var band: Rect2 = Rect2(origin + lines[index] - across, Vector2.ZERO).expand(
				origin + lines[index] + across).grow(1.0)
		var line: Color = _brightest(image, Rect2(band.position * to_image, band.size * to_image))
		var beside: Color = _pixel(image, origin + lines[index] + inwards[index] * PLATE_GAP, to_image)
		var figure: float = _contrast(line, beside)
		worst = minf(worst, figure)
		read.append("%s on %s %.2f:1" % [line.to_html(false), beside.to_html(false), figure])
	return "frame line against the plate beside it: worst %.2f:1 (top, bottom, left, right: %s)" % [
			worst, ", ".join(read)]


func _fill_every_slot() -> void:
	var progress: GameProgress = root.get_node(^"GameState") as GameProgress
	progress.reset()
	progress.mark_event(SAVED_EVENT)
	for slot: int in range(1, SaveSlots.COUNT + 1):
		var file: SaveFile = SaveSlots.file_of(slot)
		file.write(SAVED_SCENE_PATH, progress.to_save(), 1)
		file.write_run({})
	progress.reset()


func _empty_every_slot() -> void:
	for slot: int in range(1, SaveSlots.COUNT + 1):
		var file: SaveFile = SaveSlots.file_of(slot)
		for path: String in [file.path, file.get_run_path()]:
			DirAccess.remove_absolute(path)
			DirAccess.remove_absolute(path + SaveFile.COPY_SUFFIX)


func _pixel(image: Image, at: Vector2, scale: float) -> Color:
	return image.get_pixelv(Vector2i(at * scale))


func _brightest(image: Image, rect: Rect2) -> Color:
	var best: Color = Color.BLACK
	var area: Rect2i = Rect2i(rect).intersection(Rect2i(Vector2i.ZERO, image.get_size()))
	for y: int in range(area.position.y, area.end.y):
		for x: int in range(area.position.x, area.end.x):
			var pixel: Color = image.get_pixel(x, y)
			if pixel.srgb_to_linear().get_luminance() > best.srgb_to_linear().get_luminance():
				best = pixel
	return best


static func _contrast(a: Color, b: Color) -> float:
	var la: float = a.srgb_to_linear().get_luminance()
	var lb: float = b.srgb_to_linear().get_luminance()
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)
