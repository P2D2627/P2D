extends "res://tests/support/player_test.gd"

const LEVEL_PATH: String = "res://scenes/levels/lust/level1_lit.tscn"
const WINDOW_SIZE: Vector2i = Vector2i(1600, 900)
const RIG_FRAMES: int = 120
const SETTLE_FRAMES: int = 45
const DIED_FRAMES: int = 6
const SURROUND: float = 72.0
const PLATE_INSET: float = 10.0
const EDGE_INSET: float = 8.0
const OUTSIDE_GAP: float = 4.0
const BAR_FILL: float = 0.6
const BAR_FILL_SAMPLE: float = 0.25
const BAR_TRACK_SAMPLE: float = 0.85
const HEAD_BOX: Rect2 = Rect2(-32.0, -110.0, 64.0, 50.0)
const MOTION_FRAMES: int = 120
const WHITE_SPOT: Vector2 = Vector2(960.0, 760.0)
const WHITE_FLOOR_HALF: float = 300.0


func _initialize() -> void:
	var out_dir: String = OS.get_user_data_dir()
	for argument: String in OS.get_cmdline_user_args():
		if not argument.begins_with("--"):
			out_dir = argument
	await process_frame
	var settings: GameSettings = root.get_node(^"Settings") as GameSettings
	settings.preview_window_mode(GameSettings.WINDOW_WINDOWED)
	settings.preview_window_size(WINDOW_SIZE)
	settings.set_reduce_motion(false)
	settings.set_background_motion(true)
	settings.set_hold_to_escape(false)
	settings.set_text_size(GameSettings.DEFAULT_TEXT_SIZE)
	var progress: GameProgress = root.get_node(^"GameState") as GameProgress
	progress.reset()
	progress.opening_due = false
	var level: Node = (load(LEVEL_PATH) as PackedScene).instantiate()
	root.add_child(level)
	await physics_frame
	level.get_node(^"Dogs").process_mode = Node.PROCESS_MODE_DISABLED
	var player: Player = level.get_node(^"Player") as Player
	put_a_stand_in(player)
	await wait_frames(RIG_FRAMES)
	await _shoot_the_grab(player, settings, "level", out_dir, true)
	level.queue_free()
	await physics_frame
	var backdrop: ColorRect = ColorRect.new()
	backdrop.color = Color.WHITE
	backdrop.size = root.get_visible_rect().size
	root.add_child(backdrop)
	make_platform(WHITE_SPOT.x - WHITE_FLOOR_HALF, WHITE_SPOT.x + WHITE_FLOOR_HALF, WHITE_SPOT.y)
	var bare: Player = spawn_player(WHITE_SPOT)
	put_a_stand_in(bare)
	await wait_until_on_floor(bare)
	await _shoot_the_grab(bare, settings, "white", out_dir, false)
	quit(0)


func _shoot_the_grab(player: Player, settings: GameSettings, place: String, out_dir: String,
		film: bool) -> void:
	var prompt: GrabPrompt = player.get_node(^"GrabPrompt") as GrabPrompt
	var escape: GrabEscape = player.get_node(^"GrabEscape") as GrabEscape
	var bare: Image = await _shot()
	var to_image: float = float(bare.get_size().y) / root.get_visible_rect().size.y
	await _show(prompt, escape, settings, false, GameSettings.DEFAULT_TEXT_SIZE)
	var image: Image = await _shot()
	image.save_png("%s/grab_%s_full.png" % [out_dir, place])
	var area: Rect2 = _area(prompt, player)
	_save_crop(image, area, to_image, "%s/grab_%s_press.png" % [out_dir, place])
	_save_crop(bare, area, to_image, "%s/grab_%s_none.png" % [out_dir, place])
	_report_look(prompt, image, to_image, "%s press" % place)
	var head: Rect2 = _in_image(player.get_global_transform_with_canvas() * HEAD_BOX, to_image)
	_report_head(bare, image, head)
	await _show(prompt, escape, settings, true, GameSettings.DEFAULT_TEXT_SIZE)
	image = await _shot()
	_save_crop(image, _area(prompt, player), to_image, "%s/grab_%s_hold.png" % [out_dir, place])
	_report_look(prompt, image, to_image, "%s hold" % place)
	_report_head(bare, image, head)
	var largest: float = GameSettings.TEXT_SIZES.max()
	await _show(prompt, escape, settings, true, largest)
	image = await _shot()
	_save_crop(image, _area(prompt, player), to_image, "%s/grab_%s_hold_largest.png" % [out_dir, place])
	_report_look(prompt, image, to_image, "%s hold, text x%.2f" % [place, largest])
	_report_head(bare, image, head)
	await _show(prompt, escape, settings, false, GameSettings.DEFAULT_TEXT_SIZE)
	if film:
		await _film(prompt, _area(prompt, player), to_image, "%s/motion_%s" % [out_dir, place])
	escape.died.emit()
	await wait_frames(DIED_FRAMES)
	image = await _shot()
	_save_crop(image, _area(prompt, player), to_image, "%s/grab_%s_died.png" % [out_dir, place])
	_report_look(prompt, image, to_image, "%s died" % place)
	escape.broke_free.emit()
	settings.set_hold_to_escape(false)


func _show(prompt: GrabPrompt, escape: GrabEscape, settings: GameSettings, hold: bool,
		text_size: float) -> void:
	settings.set_hold_to_escape(hold)
	settings.set_text_size(text_size)
	escape.grabbed.emit()
	prompt.set_process(false)
	(prompt.get_node(^"%Bar") as ProgressBar).value = BAR_FILL
	await wait_frames(SETTLE_FRAMES)


func _report_look(prompt: GrabPrompt, image: Image, to_image: float, what: String) -> void:
	var label: Label = prompt.get_node(^"%Label") as Label
	var glyph: PromptGlyph = prompt.get_node(^"%Glyph") as PromptGlyph
	var bar: ProgressBar = prompt.get_node(^"%Bar") as ProgressBar
	var plate: Rect2 = _in_image(_on_screen(_plate_of(prompt)), to_image)
	var behind: Color = _pixel(image, plate.position + Vector2(PLATE_INSET * to_image, plate.size.y * 0.5))
	var ink: Color = _brightest(image, _in_image(_on_screen(label), to_image))
	print("%s: \"%s\" at %d px, outline %d %s; prompt %s x%.2f, key %s, bar %s (world px)"
			% [what, label.text, label.get_theme_font_size(&"font_size"), label.get_theme_constant(&"outline_size"),
			label.get_theme_color(&"font_outline_color").to_html(), prompt.size, prompt.scale.x,
			glyph.size if glyph.is_visible_in_tree() else Vector2.ZERO,
			bar.size if bar.is_visible_in_tree() else Vector2.ZERO])
	print("  behind the text %s; caption ink %s at %.2f:1" % [behind.to_html(false), ink.to_html(false),
			_contrast(ink, behind)])
	if glyph.is_visible_in_tree():
		var key: Rect2 = _in_image(_on_screen(glyph), to_image)
		var edge: Rect2 = Rect2(key.position.x + EDGE_INSET * to_image, key.position.y,
				key.size.x - 2.0 * EDGE_INSET * to_image, 2.0 * to_image)
		var outline: Color = _brightest(image, edge)
		var outside: Color = _pixel(image, key.position + Vector2(key.size.x * 0.5, -OUTSIDE_GAP * to_image))
		print("  key \"%s\": outline %s against %s beside it: %.2f:1; name ink %.2f:1" % [glyph.get_text(),
				outline.to_html(false), outside.to_html(false), _contrast(outline, outside),
				_contrast(_brightest(image, key.grow(-4.0 * to_image)), outside)])
	if bar.is_visible_in_tree():
		var line: Rect2 = _in_image(_on_screen(bar), to_image)
		var middle: float = line.position.y + line.size.y * 0.5
		var fill: Color = _pixel(image, Vector2(line.position.x + line.size.x * BAR_FILL_SAMPLE, middle))
		var track: Color = _pixel(image, Vector2(line.position.x + line.size.x * BAR_TRACK_SAMPLE, middle))
		print("  bar %.0f px tall on screen: fill %s at %.2f:1 and track %s at %.2f:1 against %s"
				% [line.size.y, fill.to_html(false), _contrast(fill, behind), track.to_html(false),
				_contrast(track, behind), behind.to_html(false)])


func _report_head(bare: Image, image: Image, head: Rect2) -> void:
	var before: float = _mean_luminance(bare, head)
	var after: float = _mean_luminance(image, head)
	print("  the man's head %s: mean luminance %.4f without the prompt, %.4f with it (x%.2f)"
			% [head, before, after, after / maxf(before, 0.0001)])


func _film(prompt: GrabPrompt, area: Rect2, to_image: float, dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	var bar: ProgressBar = prompt.get_node(^"%Bar") as ProgressBar
	for i: int in MOTION_FRAMES:
		bar.value = float(i) / float(MOTION_FRAMES - 1)
		var image: Image = await _shot()
		_save_crop(image, area, to_image, "%s/frame_%03d.png" % [dir, i])
	print("%d frames in %s" % [MOTION_FRAMES, dir])


func _area(prompt: GrabPrompt, player: Player) -> Rect2:
	return _on_screen(_plate_of(prompt)).grow(SURROUND).merge(player.get_global_transform_with_canvas() * HEAD_BOX)


func _plate_of(prompt: GrabPrompt) -> Control:
	var plate: Control = prompt.get_node_or_null(^"%Plate") as Control
	return plate if plate != null else prompt


func _shot() -> Image:
	await process_frame
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()


func _save_crop(image: Image, area: Rect2, to_image: float, path: String) -> void:
	image.get_region(Rect2i(_in_image(area, to_image)).intersection(Rect2i(Vector2i.ZERO, image.get_size()))).save_png(path)


static func _on_screen(item: Control) -> Rect2:
	return item.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, item.size)


static func _in_image(rect: Rect2, scale: float) -> Rect2:
	return Rect2(rect.position * scale, rect.size * scale)


static func _pixel(image: Image, at: Vector2) -> Color:
	return image.get_pixelv(Vector2i(at).clamp(Vector2i.ZERO, image.get_size() - Vector2i.ONE))


static func _mean_luminance(image: Image, rect: Rect2) -> float:
	var area: Rect2i = Rect2i(rect).intersection(Rect2i(Vector2i.ZERO, image.get_size()))
	var total: float = 0.0
	for y: int in range(area.position.y, area.end.y):
		for x: int in range(area.position.x, area.end.x):
			total += image.get_pixel(x, y).srgb_to_linear().get_luminance()
	return total / maxf(float(area.get_area()), 1.0)


static func _brightest(image: Image, rect: Rect2) -> Color:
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
