class_name NameRules
extends RefCounted

## What the player may call the man, on the name screen. The spaces at a name's ends are cut; what is
## left has at most Max Length characters, all letters of the Latin script, spaces, hyphens or
## apostrophes, with at least one letter, and is not the name of anyone who speaks in the levels'
## lines, in any case. Nothing at all is a verdict of its own, Empty: the screen takes it and Velvet
## asks again. The rules know nothing of the screen nor of the game's state.

enum Verdict {
	## A name the man can take.
	ACCEPTED,
	## Nothing, or only spaces.
	EMPTY,
	## More characters than Max Length.
	TOO_LONG,
	## A character that is not a Latin letter, a space, a hyphen or an apostrophe.
	WRONG_CHARACTERS,
	## Only hyphens, apostrophes and spaces: characters a name may have, but no letter.
	NO_LETTER,
	## The name of someone who speaks in the levels' lines, in any case. The balloon tells the man's
	## lines by his name, so a speaker's name would make her lines his.
	TAKEN,
}

## The most characters a name can have, spaces, hyphens and apostrophes included.
const MAX_LENGTH: int = 12
## A name's characters: letters up to the end of Latin Extended-B (U+024F), which covers the
## languages written in the Latin script and which the lines' font draws, spaces, hyphens and
## apostrophes. Not "[", which would open a BBCode tag in the lines that say the name, nor "{", which
## would open an expression.
const ALLOWED_PATTERN: String = "^(?:(?=\\p{L})[\\x{41}-\\x{24F}]|[ '\\-])+$"
## At least one letter, so a hyphen or an apostrophe alone is no name.
const LETTER_PATTERN: String = "\\p{L}"

## The taken names, in lower case.
var _taken: PackedStringArray = []
var _allowed: RegEx = RegEx.create_from_string(ALLOWED_PATTERN)
var _letter: RegEx = RegEx.create_from_string(LETTER_PATTERN)


## taken: the names no one may take, as the lines write them; case does not count.
func _init(taken: PackedStringArray = PackedStringArray()) -> void:
	for speaker: String in taken:
		_taken.append(speaker.to_lower())


## The name as it is kept: without the spaces at its ends.
static func clean(typed: String) -> String:
	return typed.strip_edges()


## What the rules say of a name as it was typed, before its ends are cut.
func check(typed: String) -> Verdict:
	var kept: String = clean(typed)
	if kept.is_empty():
		return Verdict.EMPTY
	if kept.length() > MAX_LENGTH:
		return Verdict.TOO_LONG
	if _allowed.search(kept) == null:
		return Verdict.WRONG_CHARACTERS
	if _letter.search(kept) == null:
		return Verdict.NO_LETTER
	if _taken.has(kept.to_lower()):
		return Verdict.TAKEN
	return Verdict.ACCEPTED


## Whether a name can have this one character, as the screen types it: a letter, a space, a hyphen
## or an apostrophe.
func allows(character: String) -> bool:
	return character.length() == 1 and _allowed.search(character) != null


## Everyone who speaks in the dialogues, as the lines write them, once each, in the order the files
## give them. The man's lines are said by {{GameState.player_name}}, an expression and not a name, so
## any speaker with an expression in it is left out.
static func speakers_of(dialogues: Array[DialogueResource]) -> PackedStringArray:
	var speakers: PackedStringArray = []
	for dialogue: DialogueResource in dialogues:
		for speaker: String in dialogue.character_names:
			if not speaker.contains("{{") and not speakers.has(speaker):
				speakers.append(speaker)
	return speakers
