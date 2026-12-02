# Checks the project setting the controller's vibration needs in an exported game (#284).
extends "res://tests/support/player_test.gd"

const SETTING: String = "editor/export/convert_text_resources_to_binary"


func _initialize() -> void:
	var results: Array[bool] = []
	var value: Variant = ProjectSettings.get_setting(SETTING, true)
	results.append(report(value is bool and value == false, "%s is %s (false)" % [SETTING, value]))
	finish(results)
