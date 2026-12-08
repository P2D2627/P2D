extends "res://tests/support/player_test.gd"

const MakeLicenses = preload("res://tests/tools/make_licenses.gd")
const CreditsText = preload("res://scenes/screens/credits/credits_text.gd")
const CreditsData = preload("res://scenes/screens/credits/credits_data.gd")
const CreditEntry = preload("res://scenes/screens/credits/credit_entry.gd")
const DATA_PATH: String = "res://scenes/screens/credits/credits.tres"


func _initialize() -> void:
	var results: Array[bool] = []
	var data := load(DATA_PATH) as CreditsData
	results.append(report(data != null, "%s loads as credits data" % DATA_PATH))
	if data == null:
		finish(results)
		return
	var text: String = MakeLicenses.text(data)
	_every_line_ends_with_a_line_feed(text, results)
	_the_credits_come_first(data, text, results)
	_license_files_keep_their_own_lines(data, text, results)
	_engine_licenses_keep_their_own_lines(text, results)
	_the_file_goes_beside_the_exported_game(results)
	finish(results)


func _the_file_goes_beside_the_exported_game(results: Array[bool]) -> void:
	var path: String = MakeLicenses.output_path()
	results.append(report(path.is_absolute_path() and path.ends_with("/export/windows/LICENSES.txt"),
			"the file goes beside the exported game: %s" % path))


func _every_line_ends_with_a_line_feed(text: String, results: Array[bool]) -> void:
	results.append(report(not text.contains("\r"),
			"no carriage returns (%d found)" % text.count("\r")))
	results.append(report(text.ends_with("\n") and not text.ends_with("\n\n"),
			"the text ends with one line feed"))


func _the_credits_come_first(data: CreditsData, text: String, results: Array[bool]) -> void:
	results.append(report(text.begins_with(CreditsText.credits(data)),
			"the text opens with the team and the third-party work"))


func _license_files_keep_their_own_lines(data: CreditsData, text: String,
		results: Array[bool]) -> void:
	var checked: int = 0
	for entry: CreditEntry in data.third_party:
		if entry.license_text_path.is_empty():
			continue
		checked += 1
		var license_text: String = FileAccess.get_file_as_string(entry.license_text_path).strip_edges()
		results.append(report(license_text.count("\n") > 0 and text.contains(license_text),
				"%s is in full, with its %d lines as the file breaks them"
				% [entry.license_text_path, license_text.count("\n") + 1]))
	results.append(report(checked > 0, "%d license files checked" % checked))


func _engine_licenses_keep_their_own_lines(text: String, results: Array[bool]) -> void:
	results.append(report(text.contains(Engine.get_license_text().strip_edges()),
			"the Godot license is in full, with its own lines"))
	var licenses: Dictionary = Engine.get_license_info()
	var missing: PackedStringArray = []
	for license: String in licenses:
		if not text.contains(str(licenses[license]).strip_edges()):
			missing.append(license)
	results.append(report(missing.is_empty(),
			"all %d engine license texts are in full, with their own lines (missing: %s)"
			% [licenses.size(), ", ".join(missing)]))
