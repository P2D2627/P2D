extends "res://tests/support/menu_test.gd"

const GAME_NAME: String = "O Deus!"
const SETTLE_FRAMES: int = 4


func _initialize() -> void:
	await process_frame
	root.size = Vector2i(ProjectSettings.get_setting("display/window/size/viewport_width") as int,
			ProjectSettings.get_setting("display/window/size/viewport_height") as int)
	await process_frame
	var results: Array[bool] = []
	results.append(await _the_game_s_name_shows_over_the_options(false, 4))
	results.append(await _the_game_s_name_shows_over_the_options(true, 6))
	finish(results)


func _the_game_s_name_shows_over_the_options(with_save: bool, expected_options: int) -> bool:
	var main: Node = await new_main()
	var menu: MainMenu = main.get_node(^"MainMenu") as MainMenu
	if with_save:
		var saved: SaveSlots.Summary = SaveSlots.Summary.new()
		saved.slot = 1
		saved.state = SaveSlots.State.READY
		menu.set_slots([saved], PackedStringArray(["Lust"]))
	for _frame: int in SETTLE_FRAMES:
		await process_frame
	var title: Label = menu.get_node(^"%Title") as Label
	var name_shows: bool = title.is_visible_in_tree() and title.text == GAME_NAME and title.uppercase
	var panel: Control = menu.get_node(^"%MainPanel") as Control
	var inside: bool = root.get_visible_rect().encloses(panel.get_global_rect())
	var options: int = 0
	var largest_option: int = 0
	var above: bool = true
	for node: Node in panel.get_children():
		var option: Button = node as Button
		if option == null or not option.visible:
			continue
		options += 1
		largest_option = maxi(largest_option, option.get_theme_font_size(&"font_size"))
		above = above and title.get_global_rect().end.y <= option.get_global_rect().position.y
	var size: int = title.get_theme_font_size(&"font_size")
	await remove_main(main)
	return report(name_shows and inside and above and options == expected_options and size > largest_option,
			"with %d options (%d), the menu shows the game's name %s, above them %s, in %d px against %d, all on the screen %s"
			% [options, expected_options, name_shows, above, size, largest_option, inside])
