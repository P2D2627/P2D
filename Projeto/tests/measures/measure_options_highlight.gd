# The options screen's marks in pictures, with a window, at each of WINDOW_SIZES: the main menu's
# options with the selection on the Audio tab and on a middle one, Effects, on the first row of
# each page, on Reset and on Back, shot ROUNDS times a second apart, as the menu's smoke drifts
# behind; then the reset's question. For each shot, the contrast of the crosses beside the
# selection, by the WCAG's relative luminance, against what lies behind each. A cross's stroke is
# the screen's px whose middle falls on its own picture's near opaque px; what lies behind, the px
# the picture leaves clear, each and its 8 neighbours, so the cross's soft edge is not read as
# backdrop. The least contrasting area, as the W3C's Understanding 1.4.11 asks, is the lower of the
# contrasts against the backdrop's 10th and 90th percentiles, its dark and bright, bar a stray spark
# of the smoke. Two figures: the cross's own colour, the one 1.4.11 measures; and its stroke as
# drawn, the middle of its px, fainter, as a stroke thinner than a px blends with what is behind,
# which the W3C advises against. Each cross prints the luminances read and its stroke's px. A shot
# with a cross missing counts as 0:1. With Band Line Shown on, the line too, against the shadow
# just under it, column by column, as a figure of its own. The worst of each round and of each
# window. The pictures go to the folder given. Run from the repository root, with a window (not
# --headless), three times, for the spread between runs:
# godot --path Projeto --script res://tests/measures/measure_options_highlight.gd -- <out dir>
extends "res://tests/support/menu_test.gd"

## How many times each selection is shot, ROUND_FRAMES apart.
const ROUNDS: int = 3
const ROUND_FRAMES: int = 60
## Frames for the screen to settle after a move, before a shot.
const SETTLE_FRAMES: int = 30
## How far under the line's middle the shadow is read, in the screen's own px: past the line's half
## width (1 px) and its soft edge (1 px).
const UNDER_LINE: float = 3.0
## The tabs, in their order, and those shot with the selection on them: the first and a middle one.
const TABS: Array[String] = ["Audio", "Display", "Effects", "Controls", "Accessibility"]
const SHOT_TABS: Array[String] = ["Audio", "Effects"]
## The windows the shots are taken in: the README's earlier shots' and the smallest on offer, where
## the crosses are fewest px. Not the default full screen, which would take the whole display.
const WINDOW_SIZES: Array[Vector2i] = [Vector2i(1600, 900), Vector2i(1280, 720)]
## A pixel of the cross's picture is its stroke from this alpha up, and lets what is behind show
## from CLEAR_ALPHA down; the soft edge between counts for neither.
const STROKE_ALPHA: float = 0.9
const CLEAR_ALPHA: float = 0.05
## What lies behind a cross is read at these shares of its pixels by luminance, from the darkest:
## its dark and its bright, bar a stray spark of the smoke.
const BEHIND_SHARES: Array[float] = [0.1, 0.9]
## No figure: a line that does not show.
const NONE: float = INF

## The cross's own picture's size, its alpha px by px, row by row, and its own colour's luminance:
## the middle of its near opaque px.
var _cross_size: Vector2i
var _cross_alpha: PackedFloat32Array = []
var _cross_light: float = 0.0


## Swallows the real mouse's events before the screen hears them, as the last of the root's
## children hears input first: a hand on the mouse, or the window resizing under the pointer, would
## hand the selection to the pointer, and hide the marks the measure reads, as the screen should.
class MouseBlock:
	extends Node

	func _input(event: InputEvent) -> void:
		if event is InputEventMouse:
			get_viewport().set_input_as_handled()


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.is_empty() or not DirAccess.dir_exists_absolute(args[0]):
		print("Give an existing folder for the shots after --, as the README's command does.")
		finish([false])
		return
	var out_dir: String = args[0]
	var picture: Image = MenuCrosses.CROSS.get_image()
	if picture.is_compressed():
		picture.decompress()
	_cross_size = picture.get_size()
	var opaque: Array[float] = []
	for y: int in _cross_size.y:
		for x: int in _cross_size.x:
			var texel: Color = picture.get_pixel(x, y)
			_cross_alpha.append(texel.a)
			if texel.a >= STROKE_ALPHA:
				opaque.append(_luminance(texel))
	opaque.sort()
	_cross_light = opaque[floori(opaque.size() / 2.0)]
	var main: Node = await new_main()
	root.add_child(MouseBlock.new())
	settings.reset_to_defaults()
	settings.preview_window_mode(GameSettings.WINDOW_WINDOWED)
	await press_on(main.get_node_or_null(^"%MainMenu"), ^"%OptionsButton", KEY_ENTER)
	var options: OptionsMenu = main_menu_node(main, ^"%OptionsMenu") as OptionsMenu
	var worst_by_window: Array[String] = []
	for window_size: Vector2i in WINDOW_SIZES:
		settings.preview_window_size(window_size)
		settings.keep_window()
		var window: String = "%dx%d" % [window_size.x, window_size.y]
		var window_worst: Vector3 = Vector3(INF, INF, NONE)
		for round_index: int in ROUNDS:
			var round_worst: Vector3 = await _shoot_each_selection(options, out_dir,
					"%s_%d" % [window, round_index])
			print("Round %d in %s: %s" % [round_index, window, _figures(round_worst)])
			window_worst = window_worst.min(round_worst)
			for _frame: int in ROUND_FRAMES:
				await process_frame
		worst_by_window.append("%s: %s" % [window, _figures(window_worst)])
	(options.get_node(^"%ResetButton") as Control).grab_focus()
	await tap(KEY_ENTER)
	await _shoot(options, out_dir, "question", false)
	await tap(KEY_ESCAPE)
	print("Worst mark of every shot, by window: %s" % "; ".join(worst_by_window))
	await remove_main(main)
	finish([])


## The worst marks of some shots, as _shoot hands them back, in words.
func _figures(worst: Vector3) -> String:
	var line: String = "%.2f:1" % worst.z if worst.z != NONE else "not shown"
	return "%.2f:1 by the crosses' own colour (WCAG 1.4.11), %.2f:1 as drawn; the line %s" % [
			worst.x, worst.y, line]


## Shoots the selection on each of SHOT_TABS, on each page's first row, on Reset and on Back, each
## shot named after what it shows and suffix, and hands back the worst marks of them, as _shoot.
func _shoot_each_selection(options: OptionsMenu, out_dir: String, suffix: String) -> Vector3:
	var worst: Vector3 = Vector3(INF, INF, NONE)
	for tab_name: String in TABS:
		(options.get_node(NodePath("%" + tab_name + "Tab")) as Control).grab_focus()
		if tab_name in SHOT_TABS:
			worst = worst.min(await _shoot(options, out_dir,
					"tab_%s_%s" % [tab_name.to_lower(), suffix]))
		await tap(KEY_DOWN)
		worst = worst.min(await _shoot(options, out_dir, "%s_%s" % [tab_name.to_lower(), suffix]))
	# From Accessibility's only row, down to Reset, then right to Back.
	await tap(KEY_DOWN)
	worst = worst.min(await _shoot(options, out_dir, "reset_%s" % suffix))
	await tap(KEY_RIGHT)
	return worst.min(await _shoot(options, out_dir, "back_%s" % suffix))


## Shoots the screen once it settles, saves it as shot_name, and hands back the worst contrast of
## the selection's marks: the crosses' by their own colour (x) and as drawn (y), and the band's
## line (z), NONE where it does not show. A shot that should be marked and lacks a cross gives 0
## for the crosses; one that should not, as while a question is open, gives INF.
func _shoot(options: OptionsMenu, out_dir: String, shot_name: String,
		marked: bool = true) -> Vector3:
	for _frame: int in SETTLE_FRAMES:
		await process_frame
	var image: Image = root.get_texture().get_image()
	var path: String = "%s/%s.png" % [out_dir, shot_name]
	var saved: Error = image.save_png(path)
	if saved != OK:
		print("%s: not saved (%s)" % [path, error_string(saved)])
	var crosses: Array[Rect2] = options.cross_rects()
	if not marked:
		print("%s: %d crosses" % [shot_name, crosses.size()])
		return Vector3(INF, INF, NONE)
	if crosses.size() != 2:
		print("%s: a cross is missing (%d shown)" % [shot_name, crosses.size()])
		return Vector3(0.0, 0.0, NONE)
	# From the screen's own px to the picture's: the window's stretch, its scale and any bars.
	var to_image: Transform2D = root.get_final_transform()
	# The right cross, the second, is the mirrored one.
	var worst: Vector2 = _cross_contrast(image, to_image * crosses[0], false, "left").min(
			_cross_contrast(image, to_image * crosses[1], true, "right"))
	print("%s: the crosses' worst %.2f:1 by their own colour, %.2f:1 as drawn"
			% [shot_name, worst.x, worst.y])
	var shadow: ShaderMaterial = options.material as ShaderMaterial
	var line: float = NONE
	if (shadow.get_shader_parameter(&"line_shown") == true
			and options.highlight_rect().has_area()):
		line = _line_contrast(options, image, to_image, shot_name)
	return Vector3(worst.x, worst.y, line)


## The contrast of a cross drawn in the picture's box, mirrored or not, by its own colour (x) and
## as drawn (y), against the lower of what lies behind it at each of BEHIND_SHARES. Its stroke is
## the px whose middle falls on its picture's near opaque px, read at the middle of them as drawn;
## what lies behind, the px the picture leaves clear, each and its 8 neighbours. The box's px are
## read whole, from the floor of its corner to the ceiling of its end. Zero if either set is empty,
## as a cross off the picture.
func _cross_contrast(image: Image, box: Rect2, mirrored: bool, side: String) -> Vector2:
	var corner: Vector2i = Vector2i(box.position.floor())
	var area: Rect2i = Rect2i(corner, Vector2i(box.end.ceil()) - corner).intersection(
			Rect2i(Vector2i.ZERO, image.get_size()))
	# How opaque the picture is under each px of the area and of a px around it.
	var around: Rect2i = area.grow(1)
	var cover: PackedFloat32Array = []
	for y: int in range(around.position.y, around.end.y):
		for x: int in range(around.position.x, around.end.x):
			cover.append(_cover(box, Vector2i(x, y), mirrored))
	var stroke: Array[float] = []
	var behind: Array[float] = []
	for y: int in range(area.position.y, area.end.y):
		for x: int in range(area.position.x, area.end.x):
			if _middle_alpha(box, Vector2i(x, y), mirrored) >= STROKE_ALPHA:
				stroke.append(_luminance(image.get_pixel(x, y)))
			elif _clear_around(cover, around, Vector2i(x, y)):
				behind.append(_luminance(image.get_pixel(x, y)))
	if stroke.is_empty() or behind.is_empty():
		print("  %s cross: %d stroke px, %d behind" % [side, stroke.size(), behind.size()])
		return Vector2.ZERO
	stroke.sort()
	behind.sort()
	var drawn_light: float = stroke[floori(stroke.size() / 2.0)]
	var own: float = INF
	var drawn: float = INF
	var behind_lights: Array[String] = []
	for share: float in BEHIND_SHARES:
		var behind_light: float = behind[mini(floori(behind.size() * share), behind.size() - 1)]
		own = minf(own, _ratio(_cross_light, behind_light))
		drawn = minf(drawn, _ratio(drawn_light, behind_light))
		behind_lights.append("%.4f" % behind_light)
	print("  %s cross: behind %s (p10, p90 of %d px); drawn %.4f over %d stroke px"
			% [side, ", ".join(behind_lights), behind.size(), drawn_light, stroke.size()])
	return Vector2(own, drawn)


## The alpha of the cross's picture at the middle of px, drawn in box, mirrored or not: 0 off it.
func _middle_alpha(box: Rect2, px: Vector2i, mirrored: bool) -> float:
	var uv: Vector2 = (Vector2(px) + Vector2(0.5, 0.5) - box.position) / box.size
	if uv.x < 0.0 or uv.y < 0.0 or uv.x >= 1.0 or uv.y >= 1.0:
		return 0.0
	if mirrored:
		uv.x = 1.0 - uv.x
	var texel: Vector2i = Vector2i((uv * Vector2(_cross_size)).floor()).clamp(
			Vector2i.ZERO, _cross_size - Vector2i.ONE)
	return _cross_alpha[texel.y * _cross_size.x + texel.x]


## The most opaque of the cross's picture's px under the whole of px, drawn in box, mirrored or
## not: 0 off it.
func _cover(box: Rect2, px: Vector2i, mirrored: bool) -> float:
	var scale: Vector2 = Vector2(_cross_size) / box.size
	var from: Vector2 = (Vector2(px) - box.position) * scale
	var to: Vector2 = (Vector2(px + Vector2i.ONE) - box.position) * scale
	if mirrored:
		var left: float = _cross_size.x - to.x
		to.x = _cross_size.x - from.x
		from.x = left
	var first: Vector2i = Vector2i(from.floor()).max(Vector2i.ZERO)
	var last: Vector2i = Vector2i(to.ceil()).min(_cross_size)
	var most: float = 0.0
	for y: int in range(first.y, last.y):
		for x: int in range(first.x, last.x):
			most = maxf(most, _cross_alpha[y * _cross_size.x + x])
	return most


## Whether the picture leaves px and its 8 neighbours clear, by cover, read over around.
func _clear_around(cover: PackedFloat32Array, around: Rect2i, px: Vector2i) -> bool:
	for y: int in range(px.y - 1, px.y + 2):
		for x: int in range(px.x - 1, px.x + 2):
			var at: Vector2i = Vector2i(x, y) - around.position
			if cover[at.y * around.size.x + at.x] > CLEAR_ALPHA:
				return false
	return true


## The WCAG's contrast ratio of two relative luminances, the lighter over the darker.
func _ratio(a: float, b: float) -> float:
	return (maxf(a, b) + 0.05) / (minf(a, b) + 0.05)


## The worst contrast of the band's line against what is under it, the shadow or the backdrop,
## column by column.
func _line_contrast(options: OptionsMenu, image: Image, to_image: Transform2D,
		shot_name: String) -> float:
	var band: Rect2 = options.highlight_rect()
	var margin: Vector2 = options.highlight_margin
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
	print("%s: worst %.2f:1 over %d columns; the line's mean colour (%.2f, %.2f, %.2f)"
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
