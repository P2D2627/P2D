extends "res://tests/support/menu_test.gd"

const BigMap := preload("res://scenes/screens/level_map/big_map.gd")
const BIG_MAP_SCENE: PackedScene = preload("res://scenes/screens/level_map/big_map.tscn")
const SETTINGS_PATH: NodePath = ^"/root/Settings"
const SCREEN: Vector2i = Vector2i(1920, 1080)
const GOES_BACK: StringName = &"ui_cancel"
const ON_THE_KEYBOARD: PackedStringArray = ["M", "Escape"]
const ON_THE_PAD: PackedStringArray = ["View", "B"]


func _initialize() -> void:
	await process_frame
	root.size = SCREEN
	await process_frame
	var big_map: CanvasLayer = BIG_MAP_SCENE.instantiate() as CanvasLayer
	root.add_child(big_map)
	big_map.show()
	await process_frame
	var results: Array[bool] = []
	results.append(_it_shows_the_map_s_button_and_the_one_every_menu_goes_back_with(big_map))
	results.append(await _it_names_them_on_each_device(big_map))
	results.append(await _it_fits_at_every_text_size(big_map))
	big_map.queue_free()
	await process_frame
	finish(results)


func _it_shows_the_map_s_button_and_the_one_every_menu_goes_back_with(big_map: Node) -> bool:
	var shown: Array[StringName] = []
	for glyph: PromptGlyph in _closing_glyphs(big_map):
		shown.append(glyph.action)
	var closing: Array[StringName] = [BigMap.OPENS_AND_CLOSES]
	closing.append_array(BigMap.ONLY_CLOSES)
	var idle: Array[StringName] = shown.filter(
			func(action: StringName) -> bool: return action not in closing)
	return report(shown == [BigMap.OPENS_AND_CLOSES, GOES_BACK] and idle.is_empty(),
			"Back shows %s; shown and closing nothing: %s" % [shown, idle])


func _it_names_them_on_each_device(big_map: Node) -> bool:
	await tap(KEY_DOWN)
	var keyboard: PackedStringArray = _names(big_map)
	await tap_joypad(JOY_BUTTON_DPAD_DOWN)
	var pad: PackedStringArray = _names(big_map)
	await tap(KEY_DOWN)
	return report(keyboard == ON_THE_KEYBOARD and pad == ON_THE_PAD,
			"Back is %s on the keyboard and %s on the pad" % [keyboard, pad])


func _it_fits_at_every_text_size(big_map: Node) -> bool:
	var settings: GameSettings = root.get_node(SETTINGS_PATH) as GameSettings
	var screen: Rect2 = Rect2(Vector2.ZERO, SCREEN)
	var back: Control = big_map.get_node(^"%Right") as Control
	var move: Control = big_map.get_node(^"%Left") as Control
	var wrong: PackedStringArray = []
	var rects: PackedStringArray = []
	for size: float in GameSettings.TEXT_SIZES:
		settings.set_text_size(size)
		await process_frame
		await process_frame
		var rect: Rect2 = back.get_global_rect()
		rects.append("%d%% %s" % [roundi(size * 100.0), rect])
		if not screen.encloses(rect) or rect.intersects(move.get_global_rect()):
			wrong.append("%d%%" % roundi(size * 100.0))
	settings.set_text_size(GameSettings.DEFAULT_TEXT_SIZE)
	return report(wrong.is_empty(), "Back stays on the screen, clear of Move: %s; wrong at: %s" % [rects, wrong])


func _names(big_map: Node) -> PackedStringArray:
	var names: PackedStringArray = []
	for glyph: PromptGlyph in _closing_glyphs(big_map):
		names.append(glyph.get_text())
	return names


func _closing_glyphs(big_map: Node) -> Array[PromptGlyph]:
	var glyphs: Array[PromptGlyph] = []
	for node: Node in big_map.get_node(^"%Right/Row").get_children():
		if node is PromptGlyph:
			glyphs.append(node as PromptGlyph)
	return glyphs
