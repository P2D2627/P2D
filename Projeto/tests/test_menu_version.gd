extends "res://tests/support/player_test.gd"

const MENU_SCENE: PackedScene = preload("res://scenes/screens/main_menu.tscn")
const SCREEN_SIZE: Vector2i = Vector2i(1920, 1080)
const MIN_FONT_SIZE: int = 26
const VERSION_SETTING: String = "application/config/version"


func _initialize() -> void:
	await process_frame
	root.size = SCREEN_SIZE
	await process_frame
	var menu: MainMenu = MENU_SCENE.instantiate() as MainMenu
	root.add_child(menu)
	await process_frame
	var results: Array[bool] = []
	var label: Label = menu.get_node(^"%VersionLabel") as Label
	var version: String = str(ProjectSettings.get_setting(VERSION_SETTING, ""))
	results.append(report(label.text == "v" + version,
			"the menu shows '%s' (v%s)" % [label.text, version]))
	results.append(report(label.is_visible_in_tree(), "the version is visible on the main menu"))
	var rect: Rect2 = label.get_global_rect()
	var screen := Rect2(Vector2.ZERO, Vector2(SCREEN_SIZE))
	results.append(report(screen.encloses(rect) and rect.get_center().x > screen.size.x / 2.0
			and rect.get_center().y > screen.size.y / 2.0,
			"the version sits inside the screen's bottom-right quarter (%s)" % rect))
	var font_size: int = label.get_theme_font_size(&"font_size")
	results.append(report(font_size >= MIN_FONT_SIZE,
			"the version's text is %d px (at least %d)" % [font_size, MIN_FONT_SIZE]))
	(menu.get_node(^"%OptionsButton") as Button).pressed.emit()
	await process_frame
	results.append(report(not label.is_visible_in_tree(), "the options hide the version"))
	menu.queue_free()
	await process_frame
	results.append(await _an_empty_version_shows_nothing())
	finish(results)


func _an_empty_version_shows_nothing() -> bool:
	var saved: Variant = ProjectSettings.get_setting(VERSION_SETTING, "")
	ProjectSettings.set_setting(VERSION_SETTING, "")
	var menu: MainMenu = MENU_SCENE.instantiate() as MainMenu
	root.add_child(menu)
	await process_frame
	var label: Label = menu.get_node(^"%VersionLabel") as Label
	var hidden: bool = not label.is_visible_in_tree()
	ProjectSettings.set_setting(VERSION_SETTING, saved)
	menu.queue_free()
	await process_frame
	return report(hidden, "with no version, the menu shows no stray 'v'")
