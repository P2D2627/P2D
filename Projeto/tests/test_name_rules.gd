# Checks NameRules on its own, the rules for the name the player gives the man on the name screen.
# The spaces at a name's ends are cut, and what is left is checked. Nothing at all, or only spaces,
# is a verdict of its own, empty, which the screen takes. A name has at most 12 characters, all
# letters of the Latin script, spaces, hyphens or apostrophes, and at least one letter: "[" would
# open a BBCode tag in the lines that say the name, "{" an expression, and a digit or a mark is no
# name. A name of hyphens, apostrophes and spaces alone has no letter, a verdict of its own, so the
# screen does not say its characters are wrong. A name someone already speaks under in the levels' lines is taken, in any case, because the
# balloon tells the man's lines by his name. The speakers come from the three .dialogue files as
# compiled, without the man's own, which is an expression. Every letter the rules accept is drawn by
# the lines' font, the theme's default. The name screen's font is checked by test_name_entry.gd. One
# character on its own, as the screen types it, is allowed if a name can have it.
# Run from the repository root; the exit code is 0 on pass and 1 on fail:
# godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_name_rules.gd
extends "res://tests/support/player_test.gd"

const Rules = preload("res://scenes/screens/name_entry/name_rules.gd")
const ScriptAnswers = preload("res://tests/support/script_answers.gd")
## Names of the levels' speakers, as the lines write them, that must be among the taken ones.
const KNOWN_SPEAKERS: Array[String] = ["Velvet", "Asmodeus", "Beelzebub", "Mammon"]
## The last code point the font check runs to: the end of Latin Extended-B.
const LAST_CODE_POINT: int = 0x024F


func _initialize() -> void:
	var results: Array[bool] = []
	results.append(_the_ends_are_cut())
	results.append(_nothing_is_empty())
	results.append(_twelve_at_most())
	results.append(_letters_spaces_hyphens_and_apostrophes_pass())
	results.append(_anything_else_is_refused())
	results.append(_no_letter_is_no_name())
	results.append(_speakers_come_from_the_lines())
	results.append(_a_speakers_name_is_taken_in_any_case())
	results.append(_every_accepted_letter_is_drawn())
	results.append(_one_character_at_a_time())
	finish(results)


func _one_character_at_a_time() -> bool:
	var rules: Rules = Rules.new()
	var wrong: Array[String] = []
	for character: String in ["a", "Q", "Ł", "ã", " ", "-", "'"]:
		if not rules.allows(character):
			wrong.append(character)
	for character: String in ["[", "{", "1", "_", ".", "\t", "", "ab", "李"]:
		if rules.allows(character):
			wrong.append(character.c_escape())
	return report(wrong.is_empty(), "one character at a time: a letter, a space, a hyphen or an apostrophe; wrong: %s"
			% [wrong])


func _the_ends_are_cut() -> bool:
	var rules: Rules = Rules.new()
	var kept: String = Rules.clean("  Ana Rita \t")
	var passed: bool = kept == "Ana Rita" and rules.check("  Ana Rita \t") == Rules.Verdict.ACCEPTED
	return report(passed, "the spaces at the ends are cut: \"%s\"" % kept)


func _nothing_is_empty() -> bool:
	var rules: Rules = Rules.new()
	var verdicts: Array = ["", " ", "   \t "].map(func(typed: String) -> int: return rules.check(typed))
	var passed: bool = verdicts.all(func(verdict: int) -> bool: return verdict == Rules.Verdict.EMPTY)
	return report(passed, "nothing, or only spaces, is empty: %s" % [verdicts])


func _twelve_at_most() -> bool:
	var rules: Rules = Rules.new()
	var twelve: int = rules.check("Abcdefghijkl")
	var thirteen: int = rules.check("Abcdefghijklm")
	var twelve_with_spaces: int = rules.check("   Abcdefghijkl   ")
	var passed: bool = (Rules.MAX_LENGTH == 12 and twelve == Rules.Verdict.ACCEPTED
			and thirteen == Rules.Verdict.TOO_LONG and twelve_with_spaces == Rules.Verdict.ACCEPTED)
	return report(passed, "12 characters pass, 13 are too long, the cut spaces do not count: %d, %d, %d"
			% [twelve, thirteen, twelve_with_spaces])


func _letters_spaces_hyphens_and_apostrophes_pass() -> bool:
	var rules: Rules = Rules.new()
	var refused: Array[String] = []
	for typed: String in ["Ana", "Mary-Jane", "O'Neil", "Ana Rita", "João", "Zoë", "Strauß", "Łukasz",
			"Ștefan", "a", "X Æ A-Xii"]:
		if rules.check(typed) != Rules.Verdict.ACCEPTED:
			refused.append(typed)
	return report(refused.is_empty(), "Latin letters, spaces, hyphens and apostrophes pass; refused: %s"
			% [refused])


func _anything_else_is_refused() -> bool:
	var rules: Rules = Rules.new()
	var let_through: Array[String] = []
	for typed: String in ["R2D2", "Ana!", "[b]Ana", "Ana[", "{{x}}", "Ana_Rita", "Ana.", "Ana\tRita",
			"Ana\nRita", "Иван", "李", "Ａna", "Ana🙂", "-!"]:
		if rules.check(typed) != Rules.Verdict.WRONG_CHARACTERS:
			let_through.append(typed.c_escape())
	return report(let_through.is_empty(), "any other character is refused; let through: %s"
			% [let_through])


## Hyphens, apostrophes and spaces with no letter are characters a name may have, but no name.
func _no_letter_is_no_name() -> bool:
	var rules: Rules = Rules.new()
	var wrong: Array[String] = []
	for typed: String in ["-", "---", "'", "' -'", "- -"]:
		if rules.check(typed) != Rules.Verdict.NO_LETTER:
			wrong.append(typed)
	return report(wrong.is_empty(), "no letter is no name; given another verdict: %s" % [wrong])


func _speakers_come_from_the_lines() -> bool:
	var speakers: PackedStringArray = Rules.speakers_of(ScriptAnswers.LEVELS)
	var missing: Array[String] = KNOWN_SPEAKERS.filter(func(speaker: String) -> bool:
			return not speakers.has(speaker))
	var expressions: Array = Array(speakers).filter(func(speaker: String) -> bool:
			return speaker.contains("{"))
	var once_each: bool = Array(speakers).all(func(speaker: String) -> bool:
			return speakers.count(speaker) == 1)
	var passed: bool = missing.is_empty() and expressions.is_empty() and once_each
	return report(passed, "the speakers come from the lines, once each, without the man's: %s" % [speakers])


func _a_speakers_name_is_taken_in_any_case() -> bool:
	var rules: Rules = Rules.new(Rules.speakers_of(ScriptAnswers.LEVELS))
	var not_taken: Array[String] = []
	for typed: String in ["Velvet", "velvet", "VELVET", "  Velvet ", "vElVeT", "Asmodeus", "mammon"]:
		if rules.check(typed) != Rules.Verdict.TAKEN:
			not_taken.append(typed)
	var near: int = rules.check("Velveta")
	var passed: bool = not_taken.is_empty() and near == Rules.Verdict.ACCEPTED
	return report(passed, "a speaker's name is taken in any case; not taken: %s; \"Velveta\" %d"
			% [not_taken, near])


func _every_accepted_letter_is_drawn() -> bool:
	var rules: Rules = Rules.new()
	var lines_font: Font = ThemeDB.fallback_font
	var not_drawn: Array[String] = []
	var accepted: int = 0
	for code_point: int in range(0x21, LAST_CODE_POINT + 1):
		var letter: String = String.chr(code_point)
		if rules.check(letter) != Rules.Verdict.ACCEPTED:
			continue
		accepted += 1
		if not lines_font.has_char(code_point):
			not_drawn.append("%s U+%04X" % [letter, code_point])
	var passed: bool = accepted > 0 and not_drawn.is_empty()
	return report(passed, "every accepted letter (%d) is drawn by the lines' font; not drawn: %s"
			% [accepted, not_drawn])
