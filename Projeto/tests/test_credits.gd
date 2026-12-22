extends "res://tests/support/player_test.gd"

const CreditsText = preload("res://scenes/screens/credits/credits_text.gd")
const CreditsData = preload("res://scenes/screens/credits/credits_data.gd")
const CreditEntry = preload("res://scenes/screens/credits/credit_entry.gd")
const DATA_PATH: String = "res://scenes/screens/credits/credits.tres"
const ADDONS_DIR: String = "res://addons"
const FONT_EXTENSIONS: PackedStringArray = ["ttf", "otf", "woff", "woff2"]
const LICENSES_THAT_SHIP_THEIR_TEXT: PackedStringArray = ["MIT", "Open Font License"]
const SKIPPED_DIRS: PackedStringArray = ["res://.godot", "res://tests"]
const ICON_SETTINGS: PackedStringArray = ["application/config/icon",
		"application/config/windows_native_icon"]
const TEAM_ICONS: PackedStringArray = ["res://assets/icon/o_deus_256.png",
		"res://assets/icon/o_deus.ico"]
const PRESETS_PATH: String = "res://export_presets.cfg"
const PRESET_NAME: String = "Windows Desktop"
const FREETYPE_COMPONENT: String = "The FreeType Project"
const FREETYPE_NOTICE: String = ("Portions of this software are copyright © %s The FreeType Project"
		+ " (https://freetype.org). All rights reserved.")


func _initialize() -> void:
	var results: Array[bool] = []
	var data := load(DATA_PATH) as CreditsData
	results.append(report(data != null, "%s loads as credits data" % DATA_PATH))
	if data == null:
		finish(results)
		return
	var text: String = CreditsText.build(data)
	var credits: String = CreditsText.credits(data)
	_the_team_is_named(data, credits, results)
	_every_third_party_entry_is_in_the_credits(data, credits, results)
	_licenses_that_ask_for_their_text_carry_it(data, text, results)
	_the_engine_license_and_its_components_are_in_the_text(text, results)
	_the_freetype_notice_names_its_years(text, results)
	_every_license_text_is_packed_by_the_export(data, results)
	_every_font_is_credited(data, results)
	_every_addon_is_credited_with_its_license_text(data, results)
	_the_project_icons_are_credited(data, results)
	finish(results)


func _the_team_is_named(data: CreditsData, credits: String, results: Array[bool]) -> void:
	results.append(report(not data.team.is_empty(), "the team has %d names" % data.team.size()))
	for name: String in data.team:
		results.append(report(credits.contains(name), "the credits name %s" % name))


func _every_third_party_entry_is_in_the_credits(data: CreditsData, credits: String,
		results: Array[bool]) -> void:
	for entry: CreditEntry in data.third_party:
		var fields: Array = [entry.title, entry.author, entry.license, entry.source]
		results.append(report(not fields.has("") and credits.contains("%s\nby %s\n%s\n%s" % fields),
				"'%s' shows its title, author, license and source together in the credits"
				% entry.title))


func _licenses_that_ask_for_their_text_carry_it(data: CreditsData, text: String,
		results: Array[bool]) -> void:
	for entry: CreditEntry in data.third_party:
		var asks: bool = false
		for license: String in LICENSES_THAT_SHIP_THEIR_TEXT:
			asks = asks or entry.license.contains(license)
		if asks:
			results.append(report(not entry.license_text_path.is_empty(),
					"'%s' (%s) points to its license text" % [entry.title, entry.license]))
		if entry.license_text_path.is_empty():
			continue
		var license_text: String = FileAccess.get_file_as_string(entry.license_text_path).strip_edges()
		results.append(report(not license_text.is_empty() and text.contains(license_text),
				"the full text of %s is in the credits" % entry.license_text_path))


func _the_engine_license_and_its_components_are_in_the_text(text: String,
		results: Array[bool]) -> void:
	results.append(report(text.contains(Engine.get_license_text().strip_edges()),
			"the Godot license text is in the credits"))
	var components: Array[Dictionary] = Engine.get_copyright_info()
	var missing_components: PackedStringArray = []
	for component: Dictionary in components:
		if not text.contains(str(component["name"])):
			missing_components.append(str(component["name"]))
	results.append(report(missing_components.is_empty(),
			"all %d engine components are named (missing: %s)"
			% [components.size(), ", ".join(missing_components)]))
	var licenses: Dictionary = Engine.get_license_info()
	var missing_licenses: PackedStringArray = []
	for license: String in licenses:
		if not text.contains(str(licenses[license]).strip_edges()):
			missing_licenses.append(license)
	results.append(report(missing_licenses.is_empty(),
			"all %d engine license texts are in full (missing: %s)"
			% [licenses.size(), ", ".join(missing_licenses)]))


func _the_freetype_notice_names_its_years(text: String, results: Array[bool]) -> void:
	var years := RegEx.create_from_string("^[0-9]{4}(-[0-9]{4})?")
	var found: RegExMatch = null
	for component: Dictionary in Engine.get_copyright_info():
		if str(component["name"]) == FREETYPE_COMPONENT:
			found = years.search(str(component["parts"][0]["copyright"][0]))
	results.append(report(found != null, "the engine gives the years of %s" % FREETYPE_COMPONENT))
	if found == null:
		return
	results.append(report(text.contains(FREETYPE_NOTICE % found.get_string()),
			"the licenses carry the FreeType notice with its years (%s)" % found.get_string()))


func _every_license_text_is_packed_by_the_export(data: CreditsData, results: Array[bool]) -> void:
	var patterns: PackedStringArray = _include_patterns()
	results.append(report(not patterns.is_empty(),
			"the '%s' preset has an include filter" % PRESET_NAME))
	for entry: CreditEntry in data.third_party:
		if entry.license_text_path.is_empty():
			continue
		var path: String = entry.license_text_path
		var packed: bool = false
		for pattern: String in patterns:
			packed = packed or path.match(pattern) or path.trim_prefix("res://").match(pattern)
		results.append(report(packed, "%s is packed by the export's include filter" % path))


func _include_patterns() -> PackedStringArray:
	var patterns: PackedStringArray = []
	var presets := ConfigFile.new()
	if presets.load(PRESETS_PATH) != OK:
		return patterns
	for section: String in presets.get_sections():
		if str(presets.get_value(section, "name", "")) != PRESET_NAME:
			continue
		for pattern: String in str(presets.get_value(section, "include_filter", "")).split(","):
			if not pattern.strip_edges().is_empty():
				patterns.append(pattern.strip_edges())
	return patterns


func _every_font_is_credited(data: CreditsData, results: Array[bool]) -> void:
	var fonts: PackedStringArray = []
	_collect_files("res://", FONT_EXTENSIONS, fonts)
	results.append(report(not fonts.is_empty(), "the project has %d font files" % fonts.size()))
	for font: String in fonts:
		results.append(report(_covering_entry(data, font) != null, "%s is credited" % font))


func _every_addon_is_credited_with_its_license_text(data: CreditsData,
		results: Array[bool]) -> void:
	for addon: String in DirAccess.get_directories_at(ADDONS_DIR):
		var addon_dir: String = ADDONS_DIR.path_join(addon) + "/"
		var entry: CreditEntry = _covering_entry(data, addon_dir)
		results.append(report(entry != null and not entry.license_text_path.is_empty(),
				"%s is credited with its license text" % addon_dir))


func _the_project_icons_are_credited(data: CreditsData, results: Array[bool]) -> void:
	for setting: String in ICON_SETTINGS:
		var icon: String = str(ProjectSettings.get_setting(setting, ""))
		results.append(report(icon.is_empty() or icon in TEAM_ICONS
				or _covering_entry(data, icon) != null,
				"%s (%s) is the team's own art or is credited" % [setting, icon]))


func _covering_entry(data: CreditsData, path: String) -> CreditEntry:
	for entry: CreditEntry in data.third_party:
		for pattern: String in entry.covers:
			if path.match(pattern):
				return entry
	return null


func _collect_files(dir: String, extensions: PackedStringArray, found: PackedStringArray) -> void:
	if SKIPPED_DIRS.has(dir.trim_suffix("/")):
		return
	for file: String in DirAccess.get_files_at(dir):
		if extensions.has(file.get_extension().to_lower()):
			found.append(dir.path_join(file))
	for sub: String in DirAccess.get_directories_at(dir):
		if not sub.begins_with("."):
			_collect_files(dir.path_join(sub), extensions, found)
