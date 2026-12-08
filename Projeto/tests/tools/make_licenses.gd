extends SceneTree

const CreditsText = preload("res://scenes/screens/credits/credits_text.gd")
const CreditsData = preload("res://scenes/screens/credits/credits_data.gd")
const DATA_PATH: String = "res://scenes/screens/credits/credits.tres"
const PRESETS_PATH: String = "res://export_presets.cfg"
const PRESET_NAME: String = "Windows Desktop"
const FILE_NAME: String = "LICENSES.txt"


func _initialize() -> void:
	var writing: bool = OS.get_cmdline_user_args().has("--write")
	quit(0 if _run(writing) else 1)


static func text(data: CreditsData) -> String:
	return CreditsText.build(data) + "\n"


static func output_path() -> String:
	var presets := ConfigFile.new()
	if presets.load(PRESETS_PATH) != OK:
		return ""
	for section: String in presets.get_sections():
		if str(presets.get_value(section, "name", "")) != PRESET_NAME:
			continue
		var game: String = str(presets.get_value(section, "export_path", ""))
		if game.is_empty():
			return ""
		if game.is_relative_path():
			game = ProjectSettings.globalize_path("res://").path_join(game)
		return game.get_base_dir().simplify_path().path_join(FILE_NAME)
	return ""


func _run(writing: bool) -> bool:
	var data := load(DATA_PATH) as CreditsData
	if data == null:
		push_error("no credits data at %s" % DATA_PATH)
		return false
	var path: String = output_path()
	if path.is_empty():
		push_error("no export path for the '%s' preset in %s" % [PRESET_NAME, PRESETS_PATH])
		return false
	var built: String = text(data)
	if writing and not _write(path, built):
		push_error("could not write %s" % path)
		return false
	if not FileAccess.file_exists(path):
		print("%s: no file yet" % path)
		return false
	var same: bool = FileAccess.get_file_as_string(path) == built
	print("%s %s the credits text (%d lines, %d bytes)" % [path, "matches" if same else "differs from",
			built.count("\n"), built.to_utf8_buffer().size()])
	return same


func _write(path: String, built: String) -> bool:
	if DirAccess.make_dir_recursive_absolute(path.get_base_dir()) != OK:
		return false
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(built)
	file.close()
	return true
