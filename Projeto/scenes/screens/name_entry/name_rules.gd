class_name NameRules
extends RefCounted

## What the player may call the man, on the name screen.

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
	## The name of someone who speaks in the levels' lines, in any case.
	TAKEN,
}

## The most characters a name can have, spaces, hyphens and apostrophes included.
const MAX_LENGTH: int = 12
## A name's characters: letters up to the end of Latin Extended-B (U+024F).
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


## Whether a name can have this one character, as the screen types it: a letter, a space.
func allows(character: String) -> bool:
	return character.length() == 1 and _allowed.search(character) != null


## Everyone who speaks in the dialogues, as the lines write them, once each.
static func speakers_of(dialogues: Array[DialogueResource]) -> PackedStringArray:
	var speakers: PackedStringArray = []
	for dialogue: DialogueResource in dialogues:
		for speaker: String in dialogue.character_names:
			if not speaker.contains("{{") and not speakers.has(speaker):
				speakers.append(speaker)
	return speakers
