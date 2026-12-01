# Checks that the game plays the lines as written. The game loads each .dialogue file as the editor
# last imported it, and the editor imports it again only when it sees the file change: a file
# changed with the editor closed, or by a pull, keeps its old lines in the game, and the tests that
# load it check the old lines too. The importer keeps no copy of the text unless an option of the
# plugin is on, so this compiles each file's text as it is now and asks for the same lines, cues,
# first cue, speakers and states as the import. On a fail, open the project in the editor and let
# it import.
# Run from the repository root; the exit code is 0 on pass and 1 on fail:
# godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_dialogue_imported.gd
extends "res://tests/support/player_test.gd"

const CompiledDialogue = preload("res://tests/support/compiled_dialogue.gd")
const DIALOGUE_FOLDER: String = "res://dialogue/"
const DIALOGUE_EXTENSION: String = "dialogue"
## How many of the lines that differ a fail names.
const LINES_NAMED: int = 5


func _initialize() -> void:
	var results: Array[bool] = []
	var files: PackedStringArray = []
	for file_name: String in DirAccess.get_files_at(DIALOGUE_FOLDER):
		if file_name.get_extension() == DIALOGUE_EXTENSION:
			files.append(file_name)
	results.append(report(not files.is_empty(), "%d dialogue files found" % files.size()))
	for file_name: String in files:
		results.append(_the_import_says_what_the_text_says(DIALOGUE_FOLDER + file_name))
	finish(results)


func _the_import_says_what_the_text_says(path: String) -> bool:
	var written: DialogueResource = CompiledDialogue.compile(path)
	var imported: DialogueResource = load(path) as DialogueResource
	if written == null or imported == null:
		return report(false, ("%s: compiled %s, imported %s (a text that does not compile: "
				+ "test_dialogue_compiles says where; a file never imported: open the editor)")
				% [path, written != null, imported != null])
	var differ: Array[String] = []
	for field: String in ["cues", "first_cue", "character_names", "using_states"]:
		if written.get(field) != imported.get(field):
			differ.append(field)
	var lines: Array[int] = _lines_that_differ(written.lines, imported.lines)
	return report(differ.is_empty() and lines.is_empty(),
			("%s: the import says what the text says (differ: %s; lines %s, %d in all; if "
			+ "any, open the editor so it imports the file again)")
			% [path, differ, lines.slice(0, LINES_NAMED), lines.size()])


## The lines of the file, counted from 1, that one of written and imported has and the other lacks
## or has otherwise, in order.
func _lines_that_differ(written: Dictionary, imported: Dictionary) -> Array[int]:
	var ids: Dictionary = written.duplicate()
	ids.merge(imported)
	var lines: Array[int] = []
	for id: Variant in ids:
		if not written.has(id) or not imported.has(id) or written[id] != imported[id]:
			# The compiler's ids count lines from 0.
			lines.append(str(id).to_int() + 1)
	lines.sort()
	return lines
