extends "res://tests/support/player_test.gd"

const ICON_SETTING: String = "application/config/icon"
const NATIVE_ICON_SETTING: String = "application/config/windows_native_icon"
const PRESETS_PATH: String = "res://export_presets.cfg"
const PRESET_NAME: String = "Windows Desktop"
const PRESET_ICON_OPTION: String = "application/icon"
const ENGINE_ICON_SIZES: Array[int] = [16, 32, 48, 64, 128, 256]
const ICO_HEADER_SIZE: int = 6
const ICO_ENTRY_SIZE: int = 16
const ICO_TYPE_ICON: int = 1
const ICO_ZERO_BYTE_SIZE: int = 256


func _initialize() -> void:
	var results: Array[bool] = []
	var icon: String = str(ProjectSettings.get_setting(ICON_SETTING, ""))
	results.append(report(ResourceLoader.exists(icon), "the project icon (%s) loads" % icon))
	var native: String = str(ProjectSettings.get_setting(NATIVE_ICON_SETTING, ""))
	results.append(report(native.get_extension() == "ico" and FileAccess.file_exists(native),
			"the window icon (%s) is an .ico in the project" % native))
	var sizes: Array[int] = _square_sizes(FileAccess.get_file_as_bytes(native))
	for size: int in ENGINE_ICON_SIZES:
		results.append(report(size in sizes, "the window icon has a %d px image" % size))
	var preset_icon: String = _preset_option(PRESET_ICON_OPTION)
	results.append(report(preset_icon.is_empty() or preset_icon == native,
			"the executable uses the window icon (preset icon: '%s')" % preset_icon))
	finish(results)


func _square_sizes(ico: PackedByteArray) -> Array[int]:
	var sizes: Array[int] = []
	if ico.size() < ICO_HEADER_SIZE or ico.decode_u16(2) != ICO_TYPE_ICON:
		return sizes
	for i: int in ico.decode_u16(4):
		var entry: int = ICO_HEADER_SIZE + i * ICO_ENTRY_SIZE
		if entry + ICO_ENTRY_SIZE > ico.size():
			break
		var width: int = ico[entry] if ico[entry] > 0 else ICO_ZERO_BYTE_SIZE
		var height: int = ico[entry + 1] if ico[entry + 1] > 0 else ICO_ZERO_BYTE_SIZE
		if width == height:
			sizes.append(width)
	return sizes


func _preset_option(option: String) -> String:
	var presets := ConfigFile.new()
	if presets.load(PRESETS_PATH) != OK:
		return ""
	for section: String in presets.get_sections():
		if str(presets.get_value(section, "name", "")) == PRESET_NAME:
			return str(presets.get_value(section + ".options", option, ""))
	return ""
