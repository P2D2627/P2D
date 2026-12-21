# Checks that no script gives an exported packed array a default written as a plain array: from a script that is not a
# @tool, the Godot 4.7.2 editor then drops the values set in a scene or a resource each time it saves the file, as it
# did with the credits. PackedStringArray() in place of [] keeps them.
extends "res://tests/support/player_test.gd"

const SCENES_PATH: String = "res://scenes"
const PLAIN_ARRAY_DEFAULT: String = "(?m)^@export[^\\n]*\\bvar\\s+(\\w+)\\s*:\\s*Packed\\w+Array\\s*=\\s*\\["


func _initialize() -> void:
	finish([_the_check_tells_the_two_apart(), _no_exported_packed_array_defaults_to_a_plain_array()])


func _the_check_tells_the_two_apart() -> bool:
	var pattern: RegEx = RegEx.create_from_string(PLAIN_ARRAY_DEFAULT)
	var bad: String = "@export var names: PackedStringArray = []"
	var good: String = "@export var names: PackedStringArray = PackedStringArray()"
	return report(pattern.search(bad) != null and pattern.search(good) == null,
			"The check finds a plain array and lets a packed one through")


func _no_exported_packed_array_defaults_to_a_plain_array() -> bool:
	var pattern: RegEx = RegEx.create_from_string(PLAIN_ARRAY_DEFAULT)
	var scripts: PackedStringArray = _scripts_in(SCENES_PATH)
	var found: PackedStringArray = PackedStringArray()
	for path: String in scripts:
		for hit: RegExMatch in pattern.search_all(FileAccess.get_file_as_string(path)):
			found.append("%s in %s" % [hit.get_string(1), path])
	return report(not scripts.is_empty() and found.is_empty(),
			"%d scripts, exported packed arrays the editor would empty: %s" % [scripts.size(), found])


func _scripts_in(folder: String) -> PackedStringArray:
	var scripts: PackedStringArray = PackedStringArray()
	for file: String in DirAccess.get_files_at(folder):
		if file.ends_with(".gd"):
			scripts.append(folder.path_join(file))
	for inner: String in DirAccess.get_directories_at(folder):
		scripts.append_array(_scripts_in(folder.path_join(inner)))
	return scripts
