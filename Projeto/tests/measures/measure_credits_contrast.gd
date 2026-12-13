extends "res://tests/measures/measure_text.gd"

const TILE: Vector2i = Vector2i(120, 60)
const STRIDE: int = 2
const SAMPLES: int = 10
const SAMPLE_GAP_FRAMES: int = 30
const SCROLL_SHARES: Array[float] = [0.0, 0.5, 1.0]
const PAGE_LAYOUT_WAIT_MS: int = 10000
const PAGE_PATHS: Array[NodePath] = [^"%TeamPage", ^"%ThirdPartyPage", ^"%LicensesText"]
const PAGE_NAMES: PackedStringArray = ["TEAM", "THIRD PARTY", "LICENSES"]
const BACK_SHARES: Array[float] = [0.9, 0.99]
const LARGE_TEXT_FLOOR: float = 3.0
const LISTED: int = 12
const HEADING_LOOK: StringName = &"OptionsSection"

var _linear: PackedFloat32Array = []
var _worst_overall: float = INF
var _worst_where: String = ""


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if not args.is_empty() and DirAccess.dir_exists_absolute(args[0]):
		_out_dir = args[0]
	for value: int in 256:
		_linear.append(Color8(value, 0, 0).srgb_to_linear().r)
	var main: Node = await new_main()
	settings.reset_to_defaults()
	settings.preview_window_mode(GameSettings.WINDOW_WINDOWED)
	settings.preview_window_size(SHOT_SIZE)
	settings.keep_window()
	await press_on(main.get_node_or_null(^"%MainMenu"), ^"%CreditsButton", KEY_ENTER)
	var screen: Control = main_menu_node(main, ^"%CreditsScreen") as Control
	for index: int in PAGE_PATHS.size():
		if index > 0:
			await tap(KEY_RIGHT)
		var page: Control = screen.get_node(PAGE_PATHS[index]) as Control
		await _wait_for_the_layout(page)
		await _hide_without_reshaping(page)
		for share: float in SCROLL_SHARES:
			await _measure_page(PAGE_NAMES[index], page, share)
	print("Worst of all, %d %% of the background: %.2f:1, %s" % [roundi(BACK_SHARES[0] * 100.0),
			_worst_overall, _worst_where])
	await remove_main(main)
	finish([])


func _measure_page(page_name: String, page: Control, share: float) -> void:
	var bar: ScrollBar = _page_bar(page)
	var bottom: float = maxf(bar.max_value - bar.page, bar.min_value)
	if share > 0.0 and bottom <= bar.min_value:
		return
	bar.value = lerpf(bar.min_value, bottom, share)
	for _frame: int in SETTLE_FRAMES:
		await process_frame
	var state: String = "%s at %d %%" % [page_name, roundi(share * 100.0)]
	var clip: Rect2i = _clip_of(page)
	var texts: Array[Control] = []
	var text_areas: Array[Rect2i] = []
	var probes: Array[Control] = []
	var inks: PackedFloat32Array = []
	var areas: Array[Rect2i] = []
	var candidates: Array[Control] = _shown_texts(page)
	if page is RichTextLabel:
		candidates.append(page)
	for text: Control in candidates:
		var area: Rect2i = _text_area(text, clip)
		if not area.has_area():
			continue
		texts.append(text)
		text_areas.append(area)
		for ink: float in _ink_luminances(text):
			probes.append(text)
			inks.append(ink)
			areas.append(area)
	var range_before: float = bar.max_value
	_save(root.get_texture().get_image(), state)
	var undo: Array[Callable] = _hide(texts)
	var worst: Array[PackedFloat32Array] = []
	for _share: float in BACK_SHARES:
		var row: PackedFloat32Array = []
		row.resize(probes.size())
		row.fill(INF)
		worst.append(row)
	var tile_samples: int = 0
	var below_floor: int = 0
	var below_large: int = 0
	var page_worst: float = INF
	var page_worst_where: String = ""
	var page_worst_behind: Image = null
	for sample: int in SAMPLES:
		for _frame: int in SAMPLE_GAP_FRAMES:
			await process_frame
		var behind: Image = root.get_texture().get_image()
		behind.convert(Image.FORMAT_RGB8)
		var data: PackedByteArray = behind.get_data()
		var width: int = behind.get_width()
		for index: int in probes.size():
			for tile: Rect2i in _tiles_of(areas[index]):
				var backs: PackedFloat32Array = _luminances(data, width, tile)
				if backs.is_empty():
					continue
				backs.sort()
				tile_samples += 1
				for at: int in BACK_SHARES.size():
					var back: float = backs[mini(floori(BACK_SHARES[at] * backs.size()), backs.size() - 1)]
					var ratio: float = (maxf(inks[index], back) + 0.05) / (minf(inks[index], back) + 0.05)
					worst[at][index] = minf(worst[at][index], ratio)
					if at != 0:
						continue
					if ratio < FLOOR_CONTRAST:
						below_floor += 1
					if ratio < LARGE_TEXT_FLOOR:
						below_large += 1
					if ratio < page_worst:
						page_worst = ratio
						page_worst_behind = behind
						page_worst_where = "%s, ink %.3f, sample %d, tile %s, \"%s\"" % [
								_short_path(probes[index]), inks[index], sample, tile,
								_text_of(probes[index]).left(30).replace("\n", " ")]
	var moved: int = 0
	for index: int in texts.size():
		if _text_area(texts[index], clip) != text_areas[index]:
			moved += 1
	var layout_kept: bool = moved == 0 and is_equal_approx(bar.max_value, range_before)
	for step: Callable in undo:
		step.call()
	if page_worst_behind != null:
		_save(page_worst_behind, state + " worst behind")
	if page_worst < _worst_overall:
		_worst_overall = page_worst
		_worst_where = "%s: %s" % [state, page_worst_where]
	var worst_rare: float = INF
	for ratio: float in worst[1]:
		worst_rare = minf(worst_rare, ratio)
	print(("%s: %d texts, %d inks, %d tile samples; worst %.2f:1 (%d %%), %.2f:1 (%d %%); "
			+ "below %.1f:1 %d (%.1f %%), below %.1f:1 %d; layout kept while hidden: %s")
			% [state, texts.size(), probes.size(), tile_samples, page_worst, roundi(BACK_SHARES[0] * 100.0),
			worst_rare, roundi(BACK_SHARES[1] * 100.0), FLOOR_CONTRAST, below_floor,
			100.0 * below_floor / maxi(tile_samples, 1), LARGE_TEXT_FLOOR, below_large, layout_kept])
	print("  worst at %s" % page_worst_where)
	var by_ink: Dictionary[float, float] = {}
	for index: int in probes.size():
		by_ink[inks[index]] = minf(by_ink.get(inks[index], INF), worst[0][index])
	var per_ink: PackedStringArray = []
	for ink: float in by_ink:
		per_ink.append("ink %.3f %.2f:1" % [ink, by_ink[ink]])
	print("  worst by ink, %d %%: %s" % [roundi(BACK_SHARES[0] * 100.0), ", ".join(per_ink)])
	var listed: int = 0
	for index: int in probes.size():
		if worst[0][index] < FLOOR_CONTRAST and listed < LISTED:
			listed += 1
			print("  %5.2f:1 (%5.2f:1) ink %.3f \"%s\"" % [worst[0][index], worst[1][index], inks[index],
					_text_of(probes[index]).left(40).replace("\n", " ")])


func _hide_without_reshaping(page: Control) -> void:
	var nodes: Array[Node] = page.find_children("*", "Control", true, false)
	nodes.append(page)
	for node: Node in nodes:
		if node is Label:
			(node as Label).visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
		elif node is RichTextLabel:
			(node as RichTextLabel).visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	await _wait_for_the_layout(page)


func _hide(texts: Array[Control]) -> Array[Callable]:
	var undo: Array[Callable] = []
	var others: Array[Control] = []
	for text: Control in texts:
		var label: Label = text as Label
		var rich: RichTextLabel = text as RichTextLabel
		if label != null:
			undo.append(label.set.bind(&"visible_characters", label.visible_characters))
			label.visible_characters = 0
		elif rich != null:
			undo.append(rich.set.bind(&"visible_characters", rich.visible_characters))
			rich.visible_characters = 0
		else:
			others.append(text)
	undo.append_array(super._hide(others))
	return undo


func _page_bar(page: Control) -> ScrollBar:
	if page is ScrollContainer:
		return (page as ScrollContainer).get_v_scroll_bar()
	return (page as RichTextLabel).get_v_scroll_bar()


func _wait_for_the_layout(page: Control) -> void:
	var rich: RichTextLabel = page as RichTextLabel
	if rich == null:
		return
	var deadline: int = Time.get_ticks_msec() + PAGE_LAYOUT_WAIT_MS
	while not rich.is_finished() and Time.get_ticks_msec() < deadline:
		await process_frame


func _clip_of(page: Control) -> Rect2i:
	var on_canvas: Rect2 = page.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, page.size)
	var window: Rect2i = Rect2i(Vector2i.ZERO, Vector2i(root.get_texture().get_size()))
	return Rect2i(root.get_final_transform() * on_canvas).intersection(window)


func _text_area(text: Control, clip: Rect2i) -> Rect2i:
	var to_canvas: Transform2D = text.get_global_transform_with_canvas()
	var local: Rect2 = Rect2(Vector2.ZERO, text.size)
	var label: Label = text as Label
	if label != null and label.get_line_count() == 1:
		var box: StyleBox = label.get_theme_stylebox(&"normal")
		var room: float = text.size.x - box.get_margin(SIDE_LEFT) - box.get_margin(SIDE_RIGHT)
		var width: float = minf(_font_of(text).get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT,
				-1, _size_of(text)).x, room)
		var offset: float = box.get_margin(SIDE_LEFT)
		if label.horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER:
			offset += (room - width) / 2.0
		elif label.horizontal_alignment == HORIZONTAL_ALIGNMENT_RIGHT:
			offset += room - width
		local = Rect2(offset, 0.0, width, text.size.y)
	var rich: RichTextLabel = text as RichTextLabel
	if rich != null and rich.get_v_scroll_bar().visible:
		local.size.x = minf(local.size.x, rich.get_v_scroll_bar().position.x)
	return Rect2i(root.get_final_transform() * (to_canvas * local)).intersection(clip)


func _ink_luminances(text: Control) -> PackedFloat32Array:
	var rich: RichTextLabel = text as RichTextLabel
	if rich != null:
		return PackedFloat32Array([_relative_luminance(rich.get_theme_color(&"default_color")),
				_relative_luminance(rich.get_theme_color(&"font_color", HEADING_LOOK))])
	var label: Label = text as Label
	if label != null and label.label_settings != null:
		return PackedFloat32Array([_relative_luminance(label.label_settings.font_color)])
	return PackedFloat32Array([_relative_luminance(text.get_theme_color(&"font_color"))])


func _tiles_of(area: Rect2i) -> Array[Rect2i]:
	var tiles: Array[Rect2i] = []
	for y: int in range(area.position.y, area.end.y, TILE.y):
		for x: int in range(area.position.x, area.end.x, TILE.x):
			tiles.append(Rect2i(x, y, TILE.x, TILE.y).intersection(area))
	return tiles


func _luminances(data: PackedByteArray, width: int, tile: Rect2i) -> PackedFloat32Array:
	var values: PackedFloat32Array = []
	for y: int in range(tile.position.y, tile.end.y, STRIDE):
		var row: int = y * width
		for x: int in range(tile.position.x, tile.end.x, STRIDE):
			var at: int = (row + x) * 3
			values.append(0.2126 * _linear[data[at]] + 0.7152 * _linear[data[at + 1]]
					+ 0.0722 * _linear[data[at + 2]])
	return values
