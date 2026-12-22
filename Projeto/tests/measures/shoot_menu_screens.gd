extends "res://tests/support/base_test.gd"

const MAIN_SCENE_PATH: String = "res://main.tscn"
const SCRATCH_SETTINGS: String = "user://shoot_menu_screens.cfg"
const SETTLE_FRAMES: int = 90


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var out_dir: String = args[0] if not args.is_empty() else OS.get_user_data_dir()
	await process_frame
	var settings: GameSettings = root.get_node(^"Settings") as GameSettings
	settings.path = SCRATCH_SETTINGS
	var main: Node = await _new_main()
	var menu: Node = main.get_node(^"MainMenu")
	await _shoot(out_dir, "main_menu")
	(menu.get_node(^"%OptionsButton") as Button).pressed.emit()
	var options: Image = await _shoot(out_dir, "options")
	main.queue_free()
	await process_frame
	main = await _new_main()
	menu = main.get_node(^"MainMenu")
	(menu.get_node(^"%CreditsButton") as Button).pressed.emit()
	await _shoot(out_dir, "credits_team")
	await _next_tab()
	var third_party: Image = await _shoot(out_dir, "credits_third_party")
	await _next_tab()
	await _shoot(out_dir, "credits_licenses")
	_side_by_side(third_party, options).save_png("%s/credits_beside_options.png" % out_dir)
	quit(0)


func _next_tab() -> void:
	for pressed: bool in [true, false]:
		var event: InputEventAction = InputEventAction.new()
		event.action = &"menu_next_tab"
		event.pressed = pressed
		Input.parse_input_event(event)
		await process_frame


func _new_main() -> Node:
	var main: Node = (load(MAIN_SCENE_PATH) as PackedScene).instantiate()
	root.add_child(main)
	(root.get_node(^"Settings") as GameSettings).preview_window_mode(GameSettings.WINDOW_WINDOWED)
	for _frame: int in SETTLE_FRAMES:
		await process_frame
	return main


func _shoot(out_dir: String, shot_name: String) -> Image:
	for _frame: int in SETTLE_FRAMES:
		await process_frame
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	image.save_png("%s/%s.png" % [out_dir, shot_name])
	print("%s: %s" % [shot_name, image.get_size()])
	return image


static func _side_by_side(left: Image, right: Image) -> Image:
	var height: int = mini(left.get_height(), right.get_height())
	var left_part: Image = left.duplicate() as Image
	var right_part: Image = right.duplicate() as Image
	left_part.resize(roundi(left.get_width() * float(height) / left.get_height()), height)
	right_part.resize(roundi(right.get_width() * float(height) / right.get_height()), height)
	var both: Image = Image.create(left_part.get_width() + right_part.get_width(), height, false,
			left_part.get_format())
	right_part.convert(left_part.get_format())
	both.blit_rect(left_part, Rect2i(Vector2i.ZERO, left_part.get_size()), Vector2i.ZERO)
	both.blit_rect(right_part, Rect2i(Vector2i.ZERO, right_part.get_size()), Vector2i(left_part.get_width(), 0))
	return both
