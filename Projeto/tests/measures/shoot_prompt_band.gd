extends "res://tests/support/base_test.gd"

const SCENE_PATH: String = "res://scenes/levels/lust/level1.tscn"
const MOST_FRAMES: int = 900
const SETTLE_FRAMES: int = 60
const PLATE_INSET: float = 10.0
const EDGE_INSET: float = 8.0
const OUTSIDE_GAP: float = 4.0
const SURROUND: float = 72.0
const MOTION_FRAMES: int = 150
const MOTION_IDLE_REPEAT: float = 60.0


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var out_dir: String = args[0] if not args.is_empty() else OS.get_user_data_dir()
	await process_frame
	var settings: GameSettings = root.get_node(^"Settings") as GameSettings
	settings.preview_window_mode(GameSettings.WINDOW_WINDOWED)
	settings.set_reduce_motion(true)
	var progress: GameProgress = root.get_node(^"GameState") as GameProgress
	progress.reset()
	progress.opening_due = false
	var level: Level = (load(SCENE_PATH) as PackedScene).instantiate() as Level
	root.add_child(level)
	await physics_frame
	level.get_node(^"Dogs").process_mode = Node.PROCESS_MODE_DISABLED
	var band: PromptBand = level.get_node(^"PromptBand") as PromptBand
	var frames: int = 0
	while not (band.is_showing() and is_equal_approx(band.get_drawn_alpha(), 1.0)) and frames < MOST_FRAMES:
		await physics_frame
		frames += 1
	if not band.is_showing():
		print("no hint after %d frames" % frames)
		quit(1)
		return
	for _frame: int in SETTLE_FRAMES:
		await physics_frame
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	image.save_png("%s/prompt_band.png" % out_dir)
	var to_image: float = float(image.get_size().y) / root.get_visible_rect().size.y
	var plate_rect: Rect2 = _in_image(band.get_plate_rect(), to_image)
	image.get_region(Rect2i(plate_rect.grow(PLATE_INSET * to_image))).save_png("%s/prompt_band_plate.png" % out_dir)
	var plate: Color = image.get_pixelv(Vector2i(plate_rect.position + Vector2(PLATE_INSET * to_image,
			plate_rect.size.y * 0.5)))
	var caption: Label = band.get_node(^"%Caption") as Label
	var caption_ink: Color = _brightest(image, _in_image(caption.get_global_rect(), to_image))
	print("prompt_band: image %s, scale %.3f, caption \"%s\", plate %s" % [image.get_size(), to_image,
			band.get_caption(), plate.to_html(false)])
	print("caption ink %s against the plate: %.2f:1" % [caption_ink.to_html(false), _contrast(caption_ink, plate)])
	for node: Node in band.find_children("*", "PanelContainer", true, false):
		var glyph: PromptGlyph = node as PromptGlyph
		if glyph == null or not glyph.is_visible_in_tree():
			continue
		var key: Rect2 = _in_image(glyph.get_global_rect(), to_image)
		var edge: Rect2 = Rect2(key.position.x + EDGE_INSET * to_image, key.position.y,
				key.size.x - 2.0 * EDGE_INSET * to_image, 2.0 * to_image)
		var outline: Color = _brightest(image, edge)
		var outside: Color = image.get_pixelv(Vector2i(key.position + Vector2(key.size.x * 0.5,
				-OUTSIDE_GAP * to_image)))
		var inner: Rect2 = key.grow(-4.0 * to_image)
		var name_ink: Color = _brightest(image, inner)
		print("key \"%s\" %s: outline %s against the plate beside it %s: %.2f:1; name ink %.2f:1"
				% [glyph.get_text(), key, outline.to_html(false), outside.to_html(false),
				_contrast(outline, outside), _contrast(name_ink, outside)])
		var frame: StyleBoxFlat = glyph.get_theme_stylebox(&"panel") as StyleBoxFlat
		if frame != null:
			var fill: Color = band.get_plate_color()
			for under: Color in [Color.BLACK, Color.WHITE]:
				var behind: Color = under.lerp(Color(fill, 1.0), fill.a)
				var drawn: Color = behind.lerp(Color(frame.border_color, 1.0), frame.border_color.a)
				print("  worked out over %s: outline %.2f:1 (border alpha %.2f)" % [under.to_html(false),
						_contrast(drawn, behind), frame.border_color.a])
	var around: Rect2 = band.get_plate_rect().grow(SURROUND)
	image.get_region(_crop(around, to_image, image)).save_png("%s/prompt_band_around.png" % out_dir)
	band.idle_repeat_time = MOTION_IDLE_REPEAT
	var light: CanvasLayer = CanvasLayer.new()
	light.layer = band.layer - 1
	var backdrop: ColorRect = ColorRect.new()
	backdrop.color = Color.WHITE
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	light.add_child(backdrop)
	root.add_child(light)
	var over_white: Image = await _shot()
	over_white.get_region(_crop(around, to_image, over_white)).save_png("%s/prompt_band_over_white.png" % out_dir)
	var white_plate: Color = over_white.get_pixelv(Vector2i(plate_rect.position + Vector2(PLATE_INSET * to_image,
			plate_rect.size.y * 0.5)))
	print("over white: plate %s, caption ink %.2f:1 against it" % [white_plate.to_html(false),
			_contrast(_brightest(over_white, _in_image(caption.get_global_rect(), to_image)), white_plate)])
	settings.set_reduce_motion(false)
	settings.set_background_motion(true)
	await _film(around, to_image, "%s/motion_over_white" % out_dir)
	light.queue_free()
	await _film(around, to_image, "%s/motion_over_level" % out_dir)
	quit(0)


func _shot() -> Image:
	await process_frame
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()


func _film(area: Rect2, to_image: float, dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	for i: int in MOTION_FRAMES:
		var image: Image = await _shot()
		image.get_region(_crop(area, to_image, image)).save_png("%s/frame_%03d.png" % [dir, i])
	print("%d frames in %s" % [MOTION_FRAMES, dir])


func _crop(area: Rect2, scale: float, image: Image) -> Rect2i:
	return Rect2i(_in_image(area, scale)).intersection(Rect2i(Vector2i.ZERO, image.get_size()))


func _in_image(rect: Rect2, scale: float) -> Rect2:
	return Rect2(rect.position * scale, rect.size * scale)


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
