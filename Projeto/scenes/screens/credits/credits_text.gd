extends RefCounted

const CreditsData = preload("res://scenes/screens/credits/credits_data.gd")
const CreditEntry = preload("res://scenes/screens/credits/credit_entry.gd")
const TEAM_HEADING: String = "TEAM"
const THIRD_PARTY_HEADING: String = "THIRD PARTY"
const AUTHOR_LINE: String = "by %s"
const ENGINE_HEADING: String = "GODOT ENGINE"
const ENGINE_INTRO: String = "This game uses Godot Engine, available under the following license:"
const COMPONENTS_HEADING: String = "GODOT ENGINE THIRD-PARTY COMPONENTS"
const LICENSE_TEXTS_HEADING: String = "LICENSE TEXTS"
const FREETYPE_COMPONENT: String = "The FreeType Project"
const FREETYPE_NOTICE: String = ("Portions of this software are copyright © %s The FreeType Project"
		+ " (https://freetype.org). All rights reserved.")
const SECTION_GAP: String = "\n\n\n"
const ENTRY_GAP: String = "\n\n"
const SHORT_LINE_SHARE: float = 0.6

static var _list_item: RegEx = RegEx.create_from_string(
		"^(\\(?([0-9]{1,3}|[a-zA-Z]|[ivx]{2,4})[.)]|[0-9]+(\\.[0-9]+)+\\.?|[-*o•])\\s")
static var _copyright: RegEx = RegEx.create_from_string("^(?i)(copyright|©|\\(c\\))")
static var _rule: RegEx = RegEx.create_from_string("^[=\\-_*]{3,}$")
static var _spaces: RegEx = RegEx.create_from_string("\\s+")


static func build(data: CreditsData) -> String:
	return SECTION_GAP.join([credits(data), licenses(data)])


static func credits(data: CreditsData) -> String:
	return SECTION_GAP.join([team(data), third_party(data)])


static func licenses(data: CreditsData, reflowed: bool = false) -> String:
	var titled: PackedStringArray = []
	for section: PackedStringArray in license_sections(data, reflowed):
		titled.append(section[0] + ENTRY_GAP + section[1])
	return SECTION_GAP.join(titled)


static func license_sections(data: CreditsData, reflowed: bool = false) -> Array[PackedStringArray]:
	return [PackedStringArray([ENGINE_HEADING, _engine(reflowed)]),
			PackedStringArray([COMPONENTS_HEADING, _engine_components()]),
			PackedStringArray([LICENSE_TEXTS_HEADING, _license_texts(data, reflowed)])]


static func team(data: CreditsData) -> String:
	return TEAM_HEADING + ENTRY_GAP + "\n".join(data.team)


static func third_party(data: CreditsData) -> String:
	var entries: PackedStringArray = []
	for entry: CreditEntry in data.third_party:
		entries.append("\n".join([entry.title, AUTHOR_LINE % entry.author, entry.license, entry.source]))
	return THIRD_PARTY_HEADING + ENTRY_GAP + ENTRY_GAP.join(entries)


static func reflow(text: String) -> String:
	var paragraphs: PackedStringArray = []
	var lines: PackedStringArray = []
	for line: String in text.split("\n"):
		if not line.strip_edges().is_empty():
			lines.append(line)
		elif not lines.is_empty():
			paragraphs.append(_joined(lines))
			lines.clear()
	if not lines.is_empty():
		paragraphs.append(_joined(lines))
	return ENTRY_GAP.join(paragraphs)


static func _engine(reflowed: bool) -> String:
	return ENGINE_INTRO + ENTRY_GAP + _body(Engine.get_license_text(), reflowed)


static func _engine_components() -> String:
	var entries: PackedStringArray = []
	for component: Dictionary in Engine.get_copyright_info():
		var lines: PackedStringArray = [str(component["name"])]
		for part: Dictionary in component["parts"]:
			for owner: String in part["copyright"]:
				lines.append("© " + owner)
			lines.append("License: " + str(part["license"]))
		if str(component["name"]) == FREETYPE_COMPONENT:
			lines.append(FREETYPE_NOTICE % _first_years(component))
		entries.append("\n".join(lines))
	return ENTRY_GAP.join(entries)


static func _license_texts(data: CreditsData, reflowed: bool) -> String:
	var entries: PackedStringArray = []
	for entry: CreditEntry in data.third_party:
		if entry.license_text_path.is_empty():
			continue
		var text: String = _body(FileAccess.get_file_as_string(entry.license_text_path), reflowed)
		entries.append("%s (%s)%s%s" % [entry.title, entry.license, ENTRY_GAP, text])
	var engine_licenses: Dictionary = Engine.get_license_info()
	for license: String in engine_licenses:
		entries.append(license + ENTRY_GAP + _body(str(engine_licenses[license]), reflowed))
	return SECTION_GAP.join(entries)


static func _body(text: String, reflowed: bool) -> String:
	return reflow(text) if reflowed else text.strip_edges()


static func _first_years(component: Dictionary) -> String:
	return str(component["parts"][0]["copyright"][0]).get_slice(",", 0)


static func _joined(lines: PackedStringArray) -> String:
	var width: int = 0
	for line: String in lines:
		width = maxi(width, line.strip_edges().length())
	var joined: String = ""
	var previous_ends: bool = false
	for index: int in lines.size():
		var line: String = lines[index]
		var words: String = _spaces.sub(line.strip_edges(), " ", true)
		if index == 0:
			joined = words
		elif previous_ends or _opens_a_line(line):
			joined += "\n" + words
		else:
			joined += " " + words
		previous_ends = _is_rule(line) or line.strip_edges().length() < SHORT_LINE_SHARE * width
	return joined


static func _opens_a_line(line: String) -> bool:
	var stripped: String = line.strip_edges()
	return (_list_item.search(stripped) != null or _copyright.search(stripped) != null
			or _is_rule(line))


static func _is_rule(line: String) -> bool:
	return _rule.search(line.strip_edges()) != null
