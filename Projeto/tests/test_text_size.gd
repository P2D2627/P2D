extends "res://tests/support/player_test.gd"

const Scaler = preload("res://scenes/others/text_size/text_scaler.gd")
const SETTINGS_SCRIPT: GDScript = preload("res://scenes/autoload/settings.gd")
const TEST_PATH: String = "user://test_text_size.cfg"
const BALLOON_SCENE: PackedScene = preload("res://scenes/screens/dialogue_balloon.tscn")
const BAND_SCENE: PackedScene = preload("res://scenes/levels/prompt_band.tscn")
const OPTIONS_SCENE: PackedScene = preload("res://scenes/screens/options_menu.tscn")
const LEVEL_SCENE_PATH: String = "res://scenes/levels/lust/level1.tscn"
const SCREEN: Vector2i = Vector2i(1920, 1080)
const WIDE_SCREEN: Vector2i = Vector2i(2560, 1080)
const TALL_SCREEN: Vector2i = Vector2i(1920, 1200)
const LARGEST: float = 1.4
const NOT_ON_OFFER: float = 1.3
const SCALE_TOLERANCE: float = 0.001
const DRAWN_STAGE_SCALE: float = 0.8
const POSITION_TOLERANCE: float = 1.0
const LEVEL_1_WORLD_GROUPS: int = 6


func _initialize() -> void:
	await process_frame
	root.size = SCREEN
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_PATH))
	await process_frame
	var results: Array[bool] = []
	results.append(await _the_size_is_saved_read_back_and_put_right())
	results.append(await _a_scaler_grows_its_item_from_its_own_scale())
	results.append(await _every_world_text_of_level_1_grows_with_the_option())
	results.append(await _every_world_text_of_level_1_keeps_its_bottom_centre())
	results.append(await _the_band_grows_with_the_option())
	results.append(await _the_balloon_grows_whole_and_keeps_its_box_on_screen())
	results.append(await _the_open_balloon_follows_the_option_and_the_window_shape(root.content_scale_aspect, 0.0))
	results.append(await _the_open_balloon_follows_the_option_and_the_window_shape(
			Window.CONTENT_SCALE_ASPECT_EXPAND, (WIDE_SCREEN.x - SCREEN.x) / 2.0))
	for aspect: Window.ContentScaleAspect in [root.content_scale_aspect, Window.CONTENT_SCALE_ASPECT_EXPAND]:
		results.append(await _the_left_balloon_keeps_its_margin_as_the_screen_changes_with_no_new_line(aspect))
	results.append(await _the_accessibility_page_has_a_text_size_row())
	_set_size(GameSettings.DEFAULT_TEXT_SIZE)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_PATH))
	finish(results)


func _the_size_is_saved_read_back_and_put_right() -> bool:
	var settings: GameSettings = await _new_settings()
	var at_first: float = settings.get_text_size()
	settings.set_text_size(LARGEST)
	settings.queue_free()
	await process_frame
	var again: GameSettings = await _new_settings()
	var read_back: float = again.get_text_size()
	again.set_text_size(NOT_ON_OFFER)
	var not_on_offer: float = again.get_text_size()
	again.queue_free()
	await process_frame
	var file: ConfigFile = ConfigFile.new()
	file.set_value(GameSettings.SECTION_ACCESSIBILITY, GameSettings.TEXT_SIZE_KEY, "big")
	file.save(TEST_PATH)
	var wrong: GameSettings = await _new_settings()
	var put_right: float = wrong.get_text_size()
	wrong.queue_free()
	await process_frame
	return report(at_first == GameSettings.DEFAULT_TEXT_SIZE and read_back == LARGEST
			and not_on_offer == GameSettings.DEFAULT_TEXT_SIZE and put_right == GameSettings.DEFAULT_TEXT_SIZE
			and GameSettings.TEXT_SIZES == [1.0, 1.25, 1.4],
			"text size %s on offer: %.2f at first, %.2f read back, %.2f for %.2f, %.2f for a wrong value"
			% [GameSettings.TEXT_SIZES, at_first, read_back, not_on_offer, NOT_ON_OFFER, put_right])


func _a_scaler_grows_its_item_from_its_own_scale() -> bool:
	var item: Node2D = Node2D.new()
	item.scale = Vector2(0.6, 0.6)
	root.add_child(item)
	var box: Control = Control.new()
	box.size = Vector2(200.0, 50.0)
	root.add_child(box)
	item.add_child(Scaler.new(item))
	box.add_child(Scaler.new(box))
	_set_size(LARGEST)
	var grown: Vector2 = item.scale
	var box_grown: Vector2 = box.scale
	var pivot: Vector2 = box.pivot_offset
	box.size = Vector2(300.0, 80.0)
	var pivot_resized: Vector2 = box.pivot_offset
	_set_size(GameSettings.DEFAULT_TEXT_SIZE)
	var back: Vector2 = item.scale
	item.queue_free()
	box.queue_free()
	await process_frame
	return report(grown.is_equal_approx(Vector2(0.84, 0.84)) and back.is_equal_approx(Vector2(0.6, 0.6))
			and box_grown.is_equal_approx(Vector2.ONE * LARGEST) and pivot.is_equal_approx(Vector2(100.0, 50.0))
			and pivot_resized.is_equal_approx(Vector2(150.0, 80.0)),
			"at %.2f a 0.6 item is %s and back at 1.00 %s; a box %s, from its bottom centre %s, %s once resized"
			% [LARGEST, grown, back, box_grown, pivot, pivot_resized])


func _every_world_text_of_level_1_grows_with_the_option() -> bool:
	var level: Node = (load(LEVEL_SCENE_PATH) as PackedScene).instantiate()
	root.add_child(level)
	await process_frame
	var labels: Array[Label] = []
	var before: Dictionary[Label, float] = {}
	for node: Node in level.find_children("*", "Label", true, false):
		var label: Label = node as Label
		if label.get_canvas_layer_node() == null and not label.text.strip_edges().is_empty():
			labels.append(label)
			before[label] = label.get_global_transform().get_scale().y
	_set_size(LARGEST)
	var still: Array[String] = []
	for label: Label in labels:
		var ratio: float = label.get_global_transform().get_scale().y / before[label]
		if absf(ratio - LARGEST) > SCALE_TOLERANCE:
			still.append("\"%s\" x%.2f" % [label.text, ratio])
	_set_size(GameSettings.DEFAULT_TEXT_SIZE)
	level.queue_free()
	await process_frame
	return report(not labels.is_empty() and still.is_empty(),
			"level 1's %d world texts grow %.2f times at %.2f; those that do not: %s"
			% [labels.size(), LARGEST, LARGEST, still])


func _every_world_text_of_level_1_keeps_its_bottom_centre() -> bool:
	var level: Node = (load(LEVEL_SCENE_PATH) as PackedScene).instantiate()
	root.add_child(level)
	await process_frame
	var items: Array[Node2D] = []
	var before: Dictionary[Node2D, Vector2] = {}
	for node: Node in level.find_children("*", "", true, false):
		var scaler: Scaler = node as Scaler
		var item: Node2D = scaler.target as Node2D if scaler != null else null
		if item != null and item.get_canvas_layer_node() == null:
			items.append(item)
			before[item] = _bottom_centre_of_texts(item)
	_set_size(LARGEST)
	var moved: Array[String] = []
	for item: Node2D in items:
		var shift: Vector2 = _bottom_centre_of_texts(item) - before[item]
		if absf(shift.x) > POSITION_TOLERANCE or absf(shift.y) > POSITION_TOLERANCE:
			moved.append("%s %s" % [item.name, shift.round()])
	_set_size(GameSettings.DEFAULT_TEXT_SIZE)
	var back: Array[String] = []
	for item: Node2D in items:
		if not _bottom_centre_of_texts(item).is_equal_approx(before[item]):
			back.append(item.name)
	level.queue_free()
	await process_frame
	return report(items.size() >= LEVEL_1_WORLD_GROUPS and moved.is_empty() and back.is_empty(),
			("level 1's %d world text groups at %.2f keep the bottom centre of their texts within %.0f px; "
			+ "those that move: %s; not back at 1.00: %s")
			% [items.size(), LARGEST, POSITION_TOLERANCE, moved, back])


func _the_band_grows_with_the_option() -> bool:
	var band: PromptBand = BAND_SCENE.instantiate() as PromptBand
	root.add_child(band)
	await process_frame
	band.show_hint([&"jump"], "Jump")
	await process_frame
	var plate: Control = band.get_node(^"%Plate") as Control
	var bottom: float = band.get_plate_rect().end.y
	_set_size(LARGEST)
	await process_frame
	var grown: Vector2 = plate.scale
	var grown_bottom: float = band.get_plate_rect().end.y
	_set_size(GameSettings.DEFAULT_TEXT_SIZE)
	band.queue_free()
	await process_frame
	return report(grown.is_equal_approx(Vector2.ONE * LARGEST) and absf(grown_bottom - bottom) < 1.0,
			"the band's plate is %s at %.2f, its bottom at %.1f px as at 1.00 (%.1f)"
			% [grown, LARGEST, grown_bottom, bottom])


func _the_balloon_grows_whole_and_keeps_its_box_on_screen() -> bool:
	var balloon: DialogueBalloon = BALLOON_SCENE.instantiate()
	root.add_child(balloon)
	await process_frame
	var stage: Control = balloon.get_node(^"Balloon/Stage") as Control
	var box: Control = balloon.get_node(^"%Box") as Control
	var at_first: float = stage.scale.y
	var right_at_first: Rect2 = box.get_global_rect()
	_set_size(LARGEST)
	var sides: Array[String] = []
	var inside: bool = true
	var margin: float = balloon.screen_margin - SCALE_TOLERANCE
	for on_left: bool in [false, true]:
		balloon._place_side(on_left)
		var rect: Rect2 = box.get_global_rect()
		inside = (inside and rect.position.x >= margin and rect.end.x <= SCREEN.x - margin
				and rect.end.y <= SCREEN.y)
		sides.append("%s %.0f to %.0f" % ["left" if on_left else "right", rect.position.x, rect.end.x])
	var wheel: DialogueWheel = balloon.get_node(^"%Wheel") as DialogueWheel
	var screen: Rect2 = Rect2(Vector2.ZERO, SCREEN)
	for slot: Control in wheel.slots:
		var text: Control = slot.get_node(^"Text") as Control
		for part: Control in [slot, text]:
			var grown_part: Rect2 = part.get_global_rect().grow(part.get_global_rect().size.y * (wheel.pointed_scale - 1.0))
			if not screen.encloses(grown_part):
				inside = false
				sides.append("%s/%s off screen %s" % [slot.name, part.name, grown_part])
	var grown: float = stage.scale.y
	_set_size(GameSettings.DEFAULT_TEXT_SIZE)
	balloon._place_side(false)
	var back: Rect2 = box.get_global_rect()
	balloon.queue_free()
	await process_frame
	return report(is_equal_approx(at_first, DRAWN_STAGE_SCALE)
			and is_equal_approx(grown, DRAWN_STAGE_SCALE * LARGEST) and inside
			and back.is_equal_approx(right_at_first),
			"the stage %.2f at 1.00, %.2f at %.2f, the box on screen %s: %s; back at 1.00 where it was %s"
			% [at_first, grown, LARGEST, inside, sides, back.is_equal_approx(right_at_first)])


func _the_open_balloon_follows_the_option_and_the_window_shape(aspect: Window.ContentScaleAspect,
		wide_shift: float) -> bool:
	var game_aspect: Window.ContentScaleAspect = root.content_scale_aspect
	root.content_scale_aspect = aspect
	var balloon: DialogueBalloon = BALLOON_SCENE.instantiate()
	root.add_child(balloon)
	await process_frame
	balloon._place_side(false)
	var stage: Control = balloon.get_node(^"Balloon/Stage") as Control
	var box: Control = balloon.get_node(^"%Box") as Control
	var first_box: Rect2 = box.get_global_rect()
	var expected_shifts: Dictionary[Vector2i, Vector2] = {
		WIDE_SCREEN: Vector2(wide_shift, 0.0),
		TALL_SCREEN: Vector2(0.0, (TALL_SCREEN.y - SCREEN.y) / 2.0),
	}
	var moved_as_expected: bool = true
	var shifts: Array[String] = []
	for window: Vector2i in expected_shifts:
		root.size = window
		await process_frame
		await process_frame
		balloon._place_side(false)
		var shift: Vector2 = box.get_global_rect().position - first_box.position
		moved_as_expected = moved_as_expected and shift.is_equal_approx(expected_shifts[window])
		shifts.append("%s by %s (expected %s)" % [window, shift, expected_shifts[window]])
	root.size = SCREEN
	await process_frame
	await process_frame
	_set_size(LARGEST)
	var live_scale: float = stage.scale.y
	var live_box: Rect2 = box.get_global_rect()
	var margin: float = balloon.screen_margin - SCALE_TOLERANCE
	var live_inside: bool = live_box.position.x >= margin and live_box.end.x <= SCREEN.x - margin
	_set_size(GameSettings.DEFAULT_TEXT_SIZE)
	var back: Rect2 = box.get_global_rect()
	balloon.queue_free()
	root.content_scale_aspect = game_aspect
	await process_frame
	return report(moved_as_expected
			and is_equal_approx(live_scale, DRAWN_STAGE_SCALE * LARGEST) and live_inside
			and back.is_equal_approx(first_box),
			("in other windows a new line moves the box %s; with the balloon open, "
			+ "the option at %.2f makes the stage %.2f and the box %.0f to %.0f, inside %s; back where it was %s")
			% [shifts, LARGEST, live_scale, live_box.position.x,
			live_box.end.x, live_inside, back.is_equal_approx(first_box)])


func _the_left_balloon_keeps_its_margin_as_the_screen_changes_with_no_new_line(aspect: Window.ContentScaleAspect) -> bool:
	var game_aspect: Window.ContentScaleAspect = root.content_scale_aspect
	root.content_scale_aspect = aspect
	root.size = WIDE_SCREEN
	await process_frame
	await process_frame
	var balloon: DialogueBalloon = BALLOON_SCENE.instantiate()
	root.add_child(balloon)
	await process_frame
	_set_size(LARGEST)
	balloon._place_side(true)
	var box: Control = balloon.get_node(^"%Box") as Control
	var wanted: float = balloon.screen_margin
	var margin: float = wanted - SCALE_TOLERANCE
	var seen: Array[String] = []
	var inside: bool = true
	for window: Vector2i in [WIDE_SCREEN, SCREEN, WIDE_SCREEN, TALL_SCREEN, SCREEN]:
		root.size = window
		await process_frame
		await process_frame
		var rect: Rect2 = box.get_global_rect()
		var shown: Vector2 = root.get_visible_rect().size
		inside = (inside and rect.position.x >= margin and rect.end.x <= shown.x - margin
				and rect.end.y <= shown.y)
		seen.append("%.0f x %.0f shown: %.0f to %.0f" % [shown.x, shown.y, rect.position.x, rect.end.x])
	_set_size(GameSettings.DEFAULT_TEXT_SIZE)
	balloon.queue_free()
	root.content_scale_aspect = game_aspect
	await process_frame
	return report(inside,
			"on the left at %.2f, with no new line and the aspect at %d, the box at least %.0f px from each edge: %s"
			% [LARGEST, aspect, wanted, seen])


func _the_accessibility_page_has_a_text_size_row() -> bool:
	_set_size(GameSettings.TEXT_SIZES[1])
	var options: OptionsMenu = OPTIONS_SCENE.instantiate() as OptionsMenu
	root.add_child(options)
	await process_frame
	options.open()
	var grid: Node = options.get_node(^"%Accessibility")
	var slider: HSlider = null
	for child: Node in grid.get_children():
		if child is Label and (child as Label).text == OptionsMenu.TEXT_SIZE_TITLE:
			slider = grid.get_child(child.get_index() + 1) as HSlider
	if slider == null:
		options.queue_free()
		await process_frame
		return report(false, "the Accessibility page has no %s slider" % OptionsMenu.TEXT_SIZE_TITLE)
	var value_text: Label = grid.get_child(slider.get_index() + 1) as Label
	var opened_at: String = "%d, %s" % [roundi(slider.value), value_text.text]
	var shown: Array[String] = []
	var held: Array[float] = []
	for index: int in range(GameSettings.TEXT_SIZES.size() - 1, -1, -1):
		slider.value = index
		shown.push_front(value_text.text)
		held.push_front((root.get_node(^"/root/Settings") as GameSettings).get_text_size())
	options.queue_free()
	await process_frame
	return report(opened_at == "1, 125%" and held == GameSettings.TEXT_SIZES and shown == ["100%", "125%", "140%"],
			"with 1.25 saved the %s slider opens at step %s; its steps hold %s and show %s"
			% [OptionsMenu.TEXT_SIZE_TITLE, opened_at, held, shown])


func _bottom_centre_of_texts(item: Node2D) -> Vector2:
	var rect: Rect2 = Rect2()
	var found: bool = false
	var pending: Array[Node] = [item]
	while not pending.is_empty():
		for child: Node in pending.pop_back().get_children():
			var control: Control = child as Control
			if control != null:
				var drawn: Rect2 = control.get_global_transform() * Rect2(Vector2.ZERO, control.size)
				rect = rect.merge(drawn) if found else drawn
				found = true
			elif child is Node2D:
				pending.append(child)
	return Vector2(rect.get_center().x, rect.end.y)


func _set_size(size: float) -> void:
	(root.get_node(^"/root/Settings") as GameSettings).set_text_size(size)


func _new_settings() -> GameSettings:
	var settings: GameSettings = SETTINGS_SCRIPT.new() as GameSettings
	settings.path = TEST_PATH
	root.add_child(settings)
	await process_frame
	return settings
