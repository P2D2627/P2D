extends "res://tests/support/player_test.gd"

const Main = preload("res://main.gd")
const PRESETS_PATH: String = "res://export_presets.cfg"
const WINDOWS_PRESET: String = "Windows Desktop"
const USER_DIR_NAME: String = "P2D"
const REQUIRED_OPTIONS: PackedStringArray = [
	"application/company_name",
	"application/product_name",
	"application/file_description",
]
const TEST_FILES: PackedStringArray = [
	"tests/test_build_settings.gd",
	"tests/measures/measure_demon.gd",
	"tests/support/player_test.gd",
]
const PROTOTYPE_FILES: PackedStringArray = [
	"assets/audio/music/lust_theme_prototype.mp3",
]
const BUILDER_FILES: PackedStringArray = [
	"scenes/levels/lust/builders/build_level1.gd",
	"scenes/screens/builders/build_menu_art.gd",
]
const FILE_LOGGING_SETTING: String = "debug/file_logging/enable_file_logging"
const LOG_PATH_SETTING: String = "debug/file_logging/log_path"
const LOG_PATH: String = "user://logs/godot.log"
const MAIN_SCENE_SETTING: String = "application/run/main_scene"
const AUTOLOAD_PREFIX: String = "autoload/"


func _initialize() -> void:
	var results: Array[bool] = []
	_check_version(results)
	_check_user_dir(results)
	_check_file_logging(results)
	_check_windows_preset(results)
	finish(results)


func _check_version(results: Array[bool]) -> void:
	var version: String = str(ProjectSettings.get_setting("application/config/version", ""))
	var semver := RegEx.create_from_string("^\\d+\\.\\d+\\.\\d+$")
	results.append(report(semver.search(version) != null,
			"application/config/version is '%s' (major.minor.patch)" % version))


func _check_user_dir(results: Array[bool]) -> void:
	var custom: bool = ProjectSettings.get_setting("application/config/use_custom_user_dir", false)
	var dir_name: String = str(ProjectSettings.get_setting("application/config/custom_user_dir_name", ""))
	results.append(report(custom and dir_name == USER_DIR_NAME,
			"user data dir is custom (%s) and named '%s' (%s)" % [custom, dir_name, USER_DIR_NAME]))
	var user_dir: String = OS.get_user_data_dir().replace("\\", "/")
	var expected: String = OS.get_data_dir().replace("\\", "/").path_join(USER_DIR_NAME)
	results.append(report(user_dir == expected,
			"user:// resolves to %s (%s), outside Godot's app_userdata" % [user_dir, expected]))


func _check_file_logging(results: Array[bool]) -> void:
	results.append(report(ProjectSettings.get_setting_with_override(FILE_LOGGING_SETTING) == true,
			"the game writes a log file on PC (%s)" % FILE_LOGGING_SETTING))
	var log_path: String = str(ProjectSettings.get_setting_with_override(LOG_PATH_SETTING))
	results.append(report(log_path == LOG_PATH, "the log goes to %s (%s)" % [log_path, LOG_PATH]))


func _check_windows_preset(results: Array[bool]) -> void:
	var presets := ConfigFile.new()
	var error: Error = presets.load(PRESETS_PATH)
	results.append(report(error == OK, "%s loads (error %d)" % [PRESETS_PATH, error]))
	if error != OK:
		return
	var section: String = _section_of(presets, WINDOWS_PRESET)
	results.append(report(not section.is_empty(), "preset '%s' exists" % WINDOWS_PRESET))
	if section.is_empty():
		return
	var options: String = section + ".options"
	results.append(report(presets.get_value(options, "binary_format/architecture", "") == "x86_64",
			"architecture is x86_64"))
	results.append(report(presets.get_value(options, "binary_format/embed_pck", true) == false,
			"the PCK sits beside the executable, not inside it"))
	var filters: PackedStringArray = str(presets.get_value(section, "exclude_filter", "")).split(",", false)
	for kept_out: String in TEST_FILES + PROTOTYPE_FILES + BUILDER_FILES:
		results.append(report(_excluded(kept_out, filters), "%s stays out of the export" % kept_out))
	_check_game_dependencies(filters, results)
	var features: PackedStringArray = str(presets.get_value(section, "custom_features", "")).split(",", false)
	var tagged: bool = false
	for feature: String in features:
		tagged = tagged or feature.strip_edges() == Main.FIRST_LEVEL_ONLY_FEATURE
	results.append(report(tagged, "the build carries the '%s' feature, so it ends after level 1"
			% Main.FIRST_LEVEL_ONLY_FEATURE))
	for option: String in REQUIRED_OPTIONS:
		var value: String = str(presets.get_value(options, option, ""))
		results.append(report(not value.is_empty(), "%s is set ('%s')" % [option, value]))


func _check_game_dependencies(filters: PackedStringArray, results: Array[bool]) -> void:
	var found: Dictionary = {}
	for root: String in _game_roots():
		_collect_dependencies(root, found)
	var cut: PackedStringArray = []
	for path: String in found:
		if _excluded(path.trim_prefix("res://"), filters):
			cut.append(path)
	results.append(report(found.size() > 1 and cut.is_empty(),
			"none of the %d resources the game depends on is excluded (excluded: %s)"
			% [found.size(), ", ".join(cut)]))


func _game_roots() -> PackedStringArray:
	var roots: PackedStringArray = [str(ProjectSettings.get_setting(MAIN_SCENE_SETTING, ""))]
	for property: Dictionary in ProjectSettings.get_property_list():
		var setting: String = property["name"]
		if setting.begins_with(AUTOLOAD_PREFIX):
			roots.append(_resolved(str(ProjectSettings.get_setting(setting)).trim_prefix("*")))
	return roots


func _collect_dependencies(path: String, found: Dictionary) -> void:
	if path.is_empty() or found.has(path):
		return
	found[path] = true
	for dependency: String in ResourceLoader.get_dependencies(path):
		var target: String = dependency.get_slice("::", 2)
		if target.is_empty():
			target = dependency.get_slice("::", 0)
		_collect_dependencies(_resolved(target), found)


func _resolved(path: String) -> String:
	if not path.begins_with("uid://"):
		return path
	var id: int = ResourceUID.text_to_id(path)
	return ResourceUID.get_id_path(id) if ResourceUID.has_id(id) else ""


func _excluded(path: String, filters: PackedStringArray) -> bool:
	for filter: String in filters:
		if path.matchn(filter.strip_edges()):
			return true
	return false


func _section_of(presets: ConfigFile, preset_name: String) -> String:
	for section: String in presets.get_sections():
		if section.ends_with(".options"):
			continue
		if presets.get_value(section, "name", "") == preset_name:
			return section
	return ""
