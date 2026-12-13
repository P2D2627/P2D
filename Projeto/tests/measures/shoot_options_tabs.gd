extends "res://tests/support/menu_test.gd"

const WINDOW_SIZE: Vector2i = Vector2i(1600, 900)
const SETTLE_FRAMES: int = 60
const TAB_FRAMES: int = 30
const ROOM: float = 40.0
const WINDOW_SCALE: float = 0.5
const SECTION_LOOK: StringName = &"OptionsSection"
const OPTIONS_PATH: NodePath = ^"%OptionsMenu"
const OPTIONS_BUTTON_PATH: NodePath = ^"%OptionsButton"

var _out_dir: String = ""


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_out_dir = args[0] if not args.is_empty() else OS.get_user_data_dir()
	var main: Node = await new_main()
	settings.preview_window_mode(GameSettings.WINDOW_WINDOWED)
	settings.preview_window_size(WINDOW_SIZE)
	await wait_frames(SETTLE_FRAMES)
	(main_menu_node(main, OPTIONS_BUTTON_PATH) as Button).pressed.emit()
	await wait_frames(SETTLE_FRAMES)
	var options: OptionsMenu = main_menu_node(main, OPTIONS_PATH) as OptionsMenu
	var column: Rect2 = (options.get_parent() as Control).get_global_rect()
	for tab: Node in options.get_node(^"%Tabs").get_children():
		(tab as Button).grab_focus()
		await wait_frames(TAB_FRAMES)
		var menu: Rect2 = options.get_global_rect()
		print("%s: menu from x %.1f to %.1f (%.1f px wide), its column from %.1f to %.1f (%.1f px)"
				% [(tab as Button).text, menu.position.x, menu.end.x, menu.size.x, column.position.x,
				column.end.x, column.size.x])
		_print_indents(options)
		await RenderingServer.frame_post_draw
		var image: Image = root.get_texture().get_image()
		var to_image: float = float(image.get_size().y) / root.get_visible_rect().size.y
		var area: Rect2 = menu.grow(ROOM)
		var crop: Rect2i = Rect2i(Rect2(area.position * to_image, area.size * to_image)).intersection(
				Rect2i(Vector2i.ZERO, image.get_size()))
		var tab_name: String = (tab as Button).text.to_lower()
		image.get_region(crop).save_png(_out_dir.path_join("options_%s.png" % tab_name))
		image.resize(roundi(image.get_width() * WINDOW_SCALE), roundi(image.get_height() * WINDOW_SCALE))
		image.save_png(_out_dir.path_join("window_%s.png" % tab_name))
	await remove_main(main)
	finish([])


func _print_indents(options: OptionsMenu) -> void:
	var headings: Array[float] = []
	var titles: Array[float] = []
	var page_width: float = 0.0
	for label: Label in _visible_labels(options):
		if label.theme_type_variation == SECTION_LOOK:
			headings.append(_text_left(label))
		elif _is_row_title(label):
			titles.append(_text_left(label))
	for page: Node in options.get_node(^"Pages").get_children():
		if (page as Control).visible:
			page_width = (page as Control).size.x
	print("  page %.1f px wide; headings' text at x %s; row titles' text at x %s"
			% [page_width, _distinct(headings), _distinct(titles)])


func _visible_labels(options: OptionsMenu) -> Array[Label]:
	var labels: Array[Label] = []
	for node: Node in options.get_node(^"Pages").find_children("*", "Label", true, false):
		if (node as Label).is_visible_in_tree():
			labels.append(node as Label)
	return labels


func _is_row_title(label: Label) -> bool:
	var parent: Node = label.get_parent()
	if parent is GridContainer:
		return label.get_index() % (parent as GridContainer).columns == 0
	return parent is HBoxContainer and label.get_index() == 0


func _text_left(label: Label) -> float:
	return label.get_global_rect().position.x + label.get_theme_stylebox(&"normal").get_margin(SIDE_LEFT)


func _distinct(values: Array[float]) -> Array[float]:
	var seen: Array[float] = []
	for value: float in values:
		var rounded: float = snappedf(value, 0.1)
		if not seen.has(rounded):
			seen.append(rounded)
	return seen
