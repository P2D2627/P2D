# The options screen's band in pictures, with a window: the main menu's options with the band on the
# Audio tab, on the first row of each page, on Reset and on Back, and the reset's question, shot
# ROUNDS times a second apart, as the menu's smoke drifts behind. For each shot with the line, the
# contrast of the line against the shadow just under it, by the WCAG's relative luminance, column
# by column along the line, and the worst column. The pictures go to the folder given. Run from the
# repository root, with a window (not --headless):
# godot --path Projeto --resolution 1600x900 --script res://tests/measures/measure_options_highlight.gd -- <out dir>
extends "res://tests/support/menu_test.gd"

## How many times each selection is shot, ROUND_FRAMES apart.
const ROUNDS: int = 3
const ROUND_FRAMES: int = 60
## Frames for the screen to settle after a move, before a shot.
const SETTLE_FRAMES: int = 30
## How far under the line's middle the shadow is read, in the screen's own px: past the line's half
## width (1 px) and its soft edge (1 px).
const UNDER_LINE: float = 3.0
## The tabs, in their order.
const TABS: Array[String] = ["Audio", "Display", "Effects", "Controls", "Accessibility"]
## The window the shots are taken in, as the README's earlier shots, rather than the default full
## screen, which would take the whole display.
const WINDOW_SIZE: Vector2i = Vector2i(1600, 900)


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.is_empty() or not DirAccess.dir_exists_absolute(args[0]):
		print("Give an existing folder for the shots after --, as the README's command does.")
		finish([false])
		return
	var out_dir: String = args[0]
	var main: Node = await new_main()
	settings.reset_to_defaults()
	settings.preview_window_mode(GameSettings.WINDOW_WINDOWED)
	settings.preview_window_size(WINDOW_SIZE)
	settings.keep_window()
	for _frame: int in SETTLE_FRAMES:
		await process_frame
	await press_on(main.get_node_or_null(^"%MainMenu"), ^"%OptionsButton", KEY_ENTER)
	var options: OptionsMenu = main_menu_node(main, ^"%OptionsMenu") as OptionsMenu
	var worst: float = INF
	for round_index: int in ROUNDS:
		for tab_name: String in TABS:
			(options.get_node(NodePath("%" + tab_name + "Tab")) as Control).grab_focus()
			if tab_name == "Audio":
				worst = minf(worst, await _shoot(options, out_dir, "tab_%d" % round_index))
			await tap(KEY_DOWN)
			worst = minf(worst, await _shoot(options, out_dir,
					"%s_%d" % [tab_name.to_lower(), round_index]))
		# From Accessibility's only row, down to Reset, then right to Back.
		await tap(KEY_DOWN)
		worst = minf(worst, await _shoot(options, out_dir, "reset_%d" % round_index))
		await tap(KEY_RIGHT)
		worst = minf(worst, await _shoot(options, out_dir, "back_%d" % round_index))
		for _frame: int in ROUND_FRAMES:
			await process_frame
	(options.get_node(^"%ResetButton") as Control).grab_focus()
	await tap(KEY_ENTER)
	await _shoot(options, out_dir, "question")
	await tap(KEY_ESCAPE)
	print("Worst column of every shot: %.1f:1" % worst)
	await remove_main(main)
	finish([])


## Shoots the screen once it settles, saves it as shot_name, and hands back the worst contrast of
## the band's line against what is under it, the shadow or the backdrop, column by column; INF with
## no line, as under a tab.
func _shoot(options: OptionsMenu, out_dir: String, shot_name: String) -> float:
	for _frame: int in SETTLE_FRAMES:
		await process_frame
	var image: Image = root.get_texture().get_image()
	var path: String = "%s/%s.png" % [out_dir, shot_name]
	var saved: Error = image.save_png(path)
	if saved != OK:
		print("%s: not saved (%s)" % [path, error_string(saved)])
	var shadow: ShaderMaterial = options.material as ShaderMaterial
	if shadow.get_shader_parameter(&"line_shown") != true or not options.highlight_rect().has_area():
		print("%s: no line" % shot_name)
		return INF
	var band: Rect2 = options.highlight_rect()
	var margin: Vector2 = options.highlight_margin
	# From the screen's own px to the picture's: the window's stretch, its scale and any bars.
	var to_image: Transform2D = root.get_final_transform()
	var line_y: float = band.end.y - margin.y
	var worst: float = INF
	var line_sum: Color = Color(0.0, 0.0, 0.0, 0.0)
	var columns: int = 0
	# The line fades out over each end's margin, so only the span between the margins is read.
	for x: int in range(int(band.position.x + margin.x), int(band.end.x - margin.x)):
		var on_line: Vector2i = Vector2i((to_image * Vector2(x, line_y)).round())
		var under_line: Vector2i = Vector2i((to_image * Vector2(x, line_y + UNDER_LINE)).round())
		var line: Color = _brightest_near(image, on_line.x, on_line.y)
		var under: Color = image.get_pixelv(under_line)
		worst = minf(worst, _contrast(line, under))
		line_sum += line
		columns += 1
	var mean: Color = line_sum / float(maxi(columns, 1))
	print("%s: worst %.1f:1 over %d columns; the line's mean colour (%.2f, %.2f, %.2f)"
			% [shot_name, worst, columns, mean.r, mean.g, mean.b])
	return worst


## The brightest pixel of column within a pixel of row, up or down: at the picture's size, the
## line's 2 px may fall across two rows.
func _brightest_near(image: Image, column: int, row: int) -> Color:
	var brightest: Color = image.get_pixel(column, row)
	for other: int in [row - 1, row + 1]:
		var color: Color = image.get_pixel(column, other)
		if _luminance(color) > _luminance(brightest):
			brightest = color
	return brightest


## The WCAG's relative luminance of an sRGB colour.
func _luminance(color: Color) -> float:
	var linear: Color = color.srgb_to_linear()
	return 0.2126 * linear.r + 0.7152 * linear.g + 0.0722 * linear.b


## The WCAG's contrast ratio of two colours, the lighter over the darker.
func _contrast(a: Color, b: Color) -> float:
	var lighter: float = maxf(_luminance(a), _luminance(b))
	var darker: float = minf(_luminance(a), _luminance(b))
	return (lighter + 0.05) / (darker + 0.05)
