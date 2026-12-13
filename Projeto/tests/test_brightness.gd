extends "res://tests/support/player_test.gd"

const LightingRig := preload("res://scenes/levels/prototypes/lighting/lighting_rig.gd")
const SETTINGS_SCRIPT: GDScript = preload("res://scenes/autoload/settings.gd")
const TEST_PATH: String = "user://test_brightness.cfg"
const LIT_LEVEL_PATH: String = "res://scenes/levels/lust/level1_lit.tscn"
const OPTIONS_SCENE: PackedScene = preload("res://scenes/screens/options_menu.tscn")
const Calibration = preload("res://scenes/screens/brightness_calibration.gd")
const SETUP_FRAMES: int = 120
const TODAYS_AMBIENT: float = 0.35


func _initialize() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_PATH))
	await process_frame
	var results: Array[bool] = []
	results.append(await _the_brightness_is_saved_read_back_and_put_right())
	results.append(_the_ambient_runs_from_a_floor_to_a_cap_with_todays_look_at_half())
	results.append(await _the_rig_darkness_follows_the_brightness_live())
	results.append(await _the_display_page_has_a_brightness_row())
	_set_brightness(GameSettings.DEFAULT_BRIGHTNESS)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_PATH))
	finish(results)


func _the_brightness_is_saved_read_back_and_put_right() -> bool:
	var settings: GameSettings = await _new_settings()
	var at_first: float = settings.get_brightness()
	settings.set_brightness(0.8)
	settings.queue_free()
	await process_frame
	var again: GameSettings = await _new_settings()
	var read_back: float = again.get_brightness()
	again.set_brightness(3.0)
	var clamped: float = again.get_brightness()
	again.queue_free()
	await process_frame
	var from_file: Array[float] = []
	for written: Variant in ["bright", 3.0, -1.0, NAN]:
		var file: ConfigFile = ConfigFile.new()
		file.set_value(GameSettings.SECTION_DISPLAY, GameSettings.BRIGHTNESS_KEY, written)
		file.save(TEST_PATH)
		var read: GameSettings = await _new_settings()
		from_file.append(read.get_brightness())
		read.queue_free()
		await process_frame
	return report(at_first == GameSettings.DEFAULT_BRIGHTNESS and is_equal_approx(read_back, 0.8)
			and clamped == 1.0 and from_file == [GameSettings.DEFAULT_BRIGHTNESS, 1.0, 0.0,
			GameSettings.DEFAULT_BRIGHTNESS],
			"brightness %.2f at first, %.2f read back, %.2f set to 3.0; read from the file for \"bright\", 3.0, -1.0 and nan: %s"
			% [at_first, read_back, clamped, from_file])


func _the_ambient_runs_from_a_floor_to_a_cap_with_todays_look_at_half() -> bool:
	var settings: GameSettings = root.get_node(^"/root/Settings") as GameSettings
	var ambients: Array[float] = []
	for brightness: float in [0.0, GameSettings.DEFAULT_BRIGHTNESS, 1.0]:
		settings.set_brightness(brightness)
		ambients.append(settings.get_ambient())
	settings.set_brightness(GameSettings.DEFAULT_BRIGHTNESS)
	return report(is_equal_approx(ambients[0], 0.2) and is_equal_approx(ambients[1], TODAYS_AMBIENT)
			and is_equal_approx(ambients[2], 0.5)
			and is_equal_approx(GameSettings.DEFAULT_AMBIENT, LightingRig.ambient),
			"the ambient at 0, half and full brightness: %s; the default %.2f is the rig's own %.2f"
			% [ambients, GameSettings.DEFAULT_AMBIENT, LightingRig.ambient])


func _the_rig_darkness_follows_the_brightness_live() -> bool:
	var level: Node = (load(LIT_LEVEL_PATH) as PackedScene).instantiate()
	root.add_child(level)
	var rig: LightingRig = null
	for _frame: int in SETUP_FRAMES:
		await process_frame
		rig = level.find_child("LightingRig", true, false) as LightingRig
		if rig != null and rig.is_ready():
			break
	if rig == null or not rig.is_ready():
		level.queue_free()
		await process_frame
		return report(false, "the lit level 1 has no ready LightingRig")
	var calibration: Control = Calibration.new()
	root.add_child(calibration)
	var colours: Array[Color] = []
	var expected: Array[Color] = []
	for brightness: float in [0.0, GameSettings.DEFAULT_BRIGHTNESS, 1.0]:
		_set_brightness(brightness)
		colours.append(rig.get_darkness_color())
		expected.append(calibration.get_darkness())
	_set_brightness(GameSettings.DEFAULT_BRIGHTNESS)
	calibration.queue_free()
	level.queue_free()
	await process_frame
	var same: bool = true
	for k: int in colours.size():
		same = same and colours[k].is_equal_approx(expected[k])
	var rising: bool = (colours[0].get_luminance() < colours[1].get_luminance()
			and colours[1].get_luminance() < colours[2].get_luminance())
	return report(same and rising,
			"the rig's darkness at none, half and full brightness: %s, the calibration's %s, lighter each step %s"
			% [colours, expected, rising])


func _the_display_page_has_a_brightness_row() -> bool:
	var options: Control = OPTIONS_SCENE.instantiate() as Control
	root.add_child(options)
	await process_frame
	var grid: Node = options.get_node(^"%Display")
	var slider: HSlider = null
	for child: Node in grid.get_children():
		if child is Label and (child as Label).text == OptionsMenu.BRIGHTNESS_TITLE:
			slider = grid.get_child(child.get_index() + 1) as HSlider
	if slider == null:
		options.queue_free()
		await process_frame
		return report(false, "the Display page has no %s slider" % OptionsMenu.BRIGHTNESS_TITLE)
	var value_text: Label = grid.get_child(slider.get_index() + 1) as Label
	var calibration: Control = null
	for child: Node in grid.get_parent().get_children():
		if child.get_script() == Calibration:
			calibration = child as Control
	var hidden_at_first: bool = calibration != null and not calibration.visible
	slider.grab_focus()
	await process_frame
	var shown_on_focus: bool = calibration != null and calibration.visible
	slider.value = 1.0
	var held: float = (root.get_node(^"/root/Settings") as GameSettings).get_brightness()
	var shown: String = value_text.text
	var lighter: bool = false
	if calibration != null:
		var patch: Color = calibration.get_patch_color()
		var cross: Color = calibration.get_visible_cross_color()
		lighter = cross.get_luminance() > patch.get_luminance() and patch.get_luminance() > 0.0
	slider.release_focus()
	await process_frame
	var hidden_after: bool = calibration != null and not calibration.visible
	slider.value = GameSettings.DEFAULT_BRIGHTNESS
	options.queue_free()
	await process_frame
	return report(held == 1.0 and shown == "100%" and hidden_at_first and shown_on_focus and lighter
			and hidden_after,
			("the %s slider at its end holds %.2f and shows %s; its calibration hidden %s, shown on focus %s, "
			+ "the visible cross lighter than its patch %s, hidden again %s")
			% [OptionsMenu.BRIGHTNESS_TITLE, held, shown, hidden_at_first, shown_on_focus, lighter, hidden_after])


func _set_brightness(brightness: float) -> void:
	(root.get_node(^"/root/Settings") as GameSettings).set_brightness(brightness)


func _new_settings() -> GameSettings:
	var settings: GameSettings = SETTINGS_SCRIPT.new() as GameSettings
	settings.path = TEST_PATH
	root.add_child(settings)
	await process_frame
	return settings
