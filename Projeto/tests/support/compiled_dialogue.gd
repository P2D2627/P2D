# A .dialogue file compiled from its text as it is now, into the resource the Dialogue Manager's
# importer would save (addons/dialogue_manager/import_plugin.gd), so a test reads the lines as
# written even before the editor imports them again. A script uses it with
# const CompiledDialogue = preload("res://tests/support/compiled_dialogue.gd")
extends RefCounted


## The resource the importer would make of path, or null if its text does not compile.
static func compile(path: String) -> DialogueResource:
	var text: String = FileAccess.get_file_as_string(path)
	var result: DMCompilerResult = DMCompiler.compile_string(text, path)
	if not result.errors.is_empty():
		return null
	var resource: DialogueResource = DialogueResource.new()
	resource.using_states = result.using_states
	resource.cues = result.cues
	resource.first_cue = result.first_cue
	resource.character_names = result.character_names
	resource.lines = result.lines
	return resource
