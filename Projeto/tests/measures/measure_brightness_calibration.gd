extends "res://tests/support/menu_test.gd"

const Calibration = preload("res://scenes/screens/brightness_calibration.gd")
const SHOT_SIZE: Vector2i = Vector2i(1920, 1080)
const SETTLE_FRAMES: int = 30
const BRIGHTNESSES: Array[float] = [0.0, 0.5, 1.0]
const PATCH_SPOT: Vector2 = Vector2(0.75, 0.9)
const CROSS_DROP: float = 0.3

var _out_dir: String = ""


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if not args.is_empty() and DirAccess.dir_exists_absolute(args[0]):
		_out_dir = args[0]
	var main: Node = await new_main()
	settings.reset_to_defaults()
	settings.preview_window_mode(GameSettings.WINDOW_WINDOWED)
	settings.preview_window_size(SHOT_SIZE)
	settings.keep_window()
	await press_on(main.get_node_or_null(^"%MainMenu"), ^"%OptionsButton", KEY_ENTER)
	var options: OptionsMenu = main_menu_node(main, ^"%OptionsMenu") as OptionsMenu
	await press_on(options, ^"%DisplayTab", KEY_ENTER)
	var grid: Node = options.get_node(^"%Display")
	var slider: HSlider = null
	for child: Node in grid.get_children():
		if child is Label and (child as Label).text == OptionsMenu.BRIGHTNESS_TITLE:
			slider = grid.get_child(child.get_index() + 1) as HSlider
	var calibration: Control = null
	for child: Node in grid.get_parent().get_children():
		if child.get_script() == Calibration:
			calibration = child as Control
	if slider == null or calibration == null:
		print("No brightness slider or calibration on the Display page.")
		await remove_main(main)
		finish([false])
		return
	slider.grab_focus()
	for brightness: float in BRIGHTNESSES:
		slider.value = brightness
		for _frame: int in SETTLE_FRAMES:
			await process_frame
		_measure(calibration, brightness)
	settings.reset_to_defaults()
	await remove_main(main)
	finish([true])


func _measure(calibration: Control, brightness: float) -> void:
	var image: Image = root.get_texture().get_image()
	var window_scale: Vector2 = Vector2(image.get_size()) / root.get_visible_rect().size
	var to_screen: Transform2D = (Transform2D(0.0, window_scale, 0.0, Vector2.ZERO)
			* calibration.get_global_transform_with_canvas())
	var half: Vector2 = Vector2(calibration.size.x / 2.0, calibration.size.y)
	var tall: float = calibration.size.y * calibration.cross_share
	var drop: Vector2 = Vector2(0.0, tall * CROSS_DROP)
	var centres: Array[Vector2] = calibration.get_cross_centres()
	var patch: Color = _pixel(image, to_screen * (calibration.size * PATCH_SPOT))
	var seen: Color = _pixel(image, to_screen * (centres[0] + drop))
	var hidden: Color = _pixel(image, to_screen * (centres[1] + drop))
	var room: Rect2 = Rect2(to_screen * Vector2.ZERO, half * to_screen.get_scale())
	print(("Brightness %d%%: panel at %s, %s on screen; patch %s, visible cross %s, black cross %s; "
			+ "visible cross to patch %.2f:1, patch to black cross %.2f:1; room crop at %s")
			% [roundi(brightness * 100.0), calibration.get_global_rect(), calibration.is_visible_in_tree(),
			_bytes(patch), _bytes(seen), _bytes(hidden), _contrast(seen, patch), _contrast(patch, hidden), room])
	if not _out_dir.is_empty():
		image.save_png("%s/brightness_%03d.png" % [_out_dir, roundi(brightness * 100.0)])


func _pixel(image: Image, at: Vector2) -> Color:
	var spot: Vector2i = Vector2i(at.round()).clamp(Vector2i.ZERO, image.get_size() - Vector2i.ONE)
	return image.get_pixelv(spot)


func _bytes(colour: Color) -> Vector3i:
	return Vector3i(colour.r8, colour.g8, colour.b8)


func _contrast(light: Color, dark: Color) -> float:
	var high: float = light.srgb_to_linear().get_luminance()
	var low: float = dark.srgb_to_linear().get_luminance()
	return (maxf(high, low) + 0.05) / (minf(high, low) + 0.05)
