extends "res://tests/support/base_test.gd"

const DIALOG_PATH: String = "res://scenes/screens/menu_dialog.tscn"
const QUESTION: String = "You have changes that are not applied."
const SETTLE_FRAMES: int = 30
const BACKGROUNDS: Array[Color] = [Color.WHITE, Color.BLACK]
const INSIDE_FADE: float = 20.0
const EDGE_GAP: float = 2.0
const SMALLEST_SPAN: float = 0.001


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var out_dir: String = args[0] if not args.is_empty() else OS.get_user_data_dir()
	await process_frame
	var settings: GameSettings = root.get_node(^"Settings") as GameSettings
	settings.preview_window_mode(GameSettings.WINDOW_WINDOWED)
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
		dialog.hide()
	quit(0)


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
