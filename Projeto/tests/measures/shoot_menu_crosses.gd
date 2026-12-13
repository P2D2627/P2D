extends "res://tests/support/menu_test.gd"

const WINDOW_SIZE: Vector2i = Vector2i(1600, 900)
const SETTLE_FRAMES: int = 60
const SHOT_FRAMES: int = 14
const SHEET_COLUMNS: int = 5
const SHEET_SCALE: float = 0.5
const SHEET_GAP: int = 4
const SHEET_BACKGROUND: Color = Color(0.5, 0.5, 0.5)
const SIDE_ROOM: float = 220.0
const TOP_ROOM: float = 24.0
const EMPTY_SPOT: Vector2 = Vector2(10.0, 10.0)
const INK_ROOM: float = 8.0
const SMALLEST_SPAN: float = 0.001
const REPLACE_DIALOG_PATH: NodePath = ^"%ReplaceSaveDialog"

var _out_dir: String = ""
var _mouse_at: Vector2 = Vector2.ZERO


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_out_dir = args[0] if not args.is_empty() else OS.get_user_data_dir()
	var main: Node = await new_main()
	settings.preview_window_mode(GameSettings.WINDOW_WINDOWED)
	settings.preview_window_size(WINDOW_SIZE)
	await wait_frames(SETTLE_FRAMES)
	await tap(KEY_DOWN)
	await wait_frames(SETTLE_FRAMES)
	var crosses: MenuCrosses = main_menu_node(main, ^"Crosses") as MenuCrosses
	var panel: Rect2 = (main_menu_node(main, ^"%MainPanel") as Control).get_global_rect()
	var area: Rect2 = panel.grow_individual(SIDE_ROOM, TOP_ROOM, SIDE_ROOM, TOP_ROOM)
	await _shoot("menu_down", crosses, Vector2.ZERO, area, _press.bind(KEY_DOWN))
	await _move_mouse_to(EMPTY_SPOT)
	await wait_frames(SETTLE_FRAMES)
	await _shoot("menu_show", crosses, Vector2.ZERO, area, _press.bind(KEY_DOWN))
	var dialog: MenuDialog = main_menu_node(main, REPLACE_DIALOG_PATH) as MenuDialog
	var dialog_crosses: MenuCrosses = dialog.get_node(^"Crosses") as MenuCrosses
	dialog.popup_centered()
	await process_frame
	var window: Rect2 = Rect2(Vector2(dialog.position), Vector2(dialog.size))
	dialog.hide()
	await wait_frames(SETTLE_FRAMES)
	await _shoot("question_open", dialog_crosses, window.position, window, dialog.popup_centered)
	await _shoot("question_move", dialog_crosses, window.position, window,
			_press.bind(_sideways_key(dialog)))
	await _move_mouse_to(EMPTY_SPOT, dialog)
	await wait_frames(SETTLE_FRAMES)
	await _shoot("question_show", dialog_crosses, window.position, window,
			_press.bind(_sideways_key(dialog)))
	dialog.hide()
	await remove_main(main)
	finish([])


func _shoot(shot_name: String, crosses: MenuCrosses, origin: Vector2, area: Rect2, action: Callable) -> void:
	var left: TextureRect = crosses.get_child(0) as TextureRect
	var frames: Array[Image] = []
	var places: Array[Vector2] = []
	var alphas: Array[float] = []
	var to_image: float = 0.0
	var crop: Rect2i = Rect2i()
	for frame: int in SHOT_FRAMES + 1:
		if frame == 1:
			action.call()
		if frame > 0:
			await process_frame
		await RenderingServer.frame_post_draw
		var image: Image = root.get_texture().get_image()
		to_image = float(image.get_size().y) / root.get_visible_rect().size.y
		crop = Rect2i(Rect2(area.position * to_image, area.size * to_image)).intersection(
				Rect2i(Vector2i.ZERO, image.get_size()))
		frames.append(image.get_region(crop))
		places.append(origin + left.global_position)
		alphas.append(left.self_modulate.a * left.modulate.a if left.visible else 0.0)
	_release_keys()
	await wait_frames(SETTLE_FRAMES)
	await RenderingServer.frame_post_draw
	var settled: Image = root.get_texture().get_image()
	var cross_rect: Rect2 = Rect2(origin + left.global_position, left.size).grow(INK_ROOM)
	var ink_rect: Rect2i = Rect2i(Rect2(cross_rect.position * to_image, cross_rect.size * to_image))
	var settled_ink: float = _ink(settled, ink_rect)
	var in_crop: Rect2i = Rect2i(ink_rect.position - crop.position, ink_rect.size)
	_save_sheet(shot_name, frames)
	var travel: Vector2 = places[SHOT_FRAMES] - places[0]
	var biggest: float = 0.0
	print("%s: left cross from %s to %s, settled at %s; ink read in %s"
			% [shot_name, places[0], places[SHOT_FRAMES], cross_rect.get_center(), ink_rect])
	for frame: int in frames.size():
		var step: float = places[frame].distance_to(places[frame - 1]) if frame > 0 else 0.0
		biggest = maxf(biggest, step)
		var share: float = _ink(frames[frame], in_crop) / maxf(settled_ink, SMALLEST_SPAN)
		print("  frame %2d: at (%.1f, %.1f), step %.1f px, alpha %.2f, on-screen share %.2f"
				% [frame, places[frame].x, places[frame].y, step, alphas[frame], share])
	print("  travel %.1f px, biggest step in a frame %.1f px (%.0f %% of the travel)"
			% [travel.length(), biggest, 100.0 * biggest / maxf(travel.length(), SMALLEST_SPAN)])


func _save_sheet(shot_name: String, frames: Array[Image]) -> void:
	var tile: Vector2i = Vector2i(Vector2(frames[0].get_size()) * SHEET_SCALE)
	var rows: int = ceili(float(frames.size()) / SHEET_COLUMNS)
	var sheet: Image = Image.create_empty(SHEET_COLUMNS * (tile.x + SHEET_GAP) + SHEET_GAP,
			rows * (tile.y + SHEET_GAP) + SHEET_GAP, false, Image.FORMAT_RGBA8)
	sheet.fill(SHEET_BACKGROUND)
	for index: int in frames.size():
		var small: Image = frames[index].duplicate() as Image
		small.convert(Image.FORMAT_RGBA8)
		small.resize(tile.x, tile.y, Image.INTERPOLATE_BILINEAR)
		var at: Vector2i = Vector2i(SHEET_GAP + (index % SHEET_COLUMNS) * (tile.x + SHEET_GAP),
				SHEET_GAP + floori(float(index) / SHEET_COLUMNS) * (tile.y + SHEET_GAP))
		sheet.blit_rect(small, Rect2i(Vector2i.ZERO, tile), at)
	sheet.save_png("%s/%s_sheet.png" % [_out_dir, shot_name])


func _sideways_key(dialog: MenuDialog) -> Key:
	var answers: Array[Button] = []
	for child: Node in dialog.get_ok_button().get_parent().get_children():
		if child is Button and (child as Button).visible:
			answers.append(child as Button)
	var focused: Control = dialog.gui_get_focus_owner()
	return KEY_LEFT if not answers.is_empty() and focused == answers[answers.size() - 1] else KEY_RIGHT


func _press(key: Key) -> void:
	Input.parse_input_event(_key_event(key, true))


func _release_keys() -> void:
	for key: Key in [KEY_DOWN, KEY_LEFT, KEY_RIGHT]:
		Input.parse_input_event(_key_event(key, false))


func _move_mouse_to(at: Vector2, viewport: Viewport = root) -> void:
	var motion: InputEventMouseMotion = InputEventMouseMotion.new()
	motion.position = at
	motion.global_position = at
	motion.relative = at - _mouse_at
	_mouse_at = at
	viewport.push_input(motion, true)
	await wait_frames(2)


static func _ink(image: Image, rect: Rect2i) -> float:
	var area: Rect2i = rect.intersection(Rect2i(Vector2i.ZERO, image.get_size()))
	var lights: Array[float] = []
	for y: int in range(area.position.y, area.end.y):
		for x: int in range(area.position.x, area.end.x):
			lights.append(image.get_pixel(x, y).get_luminance())
	if lights.is_empty():
		return 0.0
	var sorted: Array[float] = lights.duplicate()
	sorted.sort()
	var ground: float = sorted[floori(sorted.size() / 2.0)]
	var ink: float = 0.0
	for light: float in lights:
		ink += maxf(0.0, light - ground)
	return ink
