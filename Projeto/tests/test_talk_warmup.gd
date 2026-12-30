extends "res://tests/support/menu_test.gd"

const TalkWarmup = preload("res://scenes/screens/talk_warmup.gd")
const BALLOON_SCENE: PackedScene = preload("res://scenes/screens/dialogue_balloon.tscn")
const DIALOGUE_DIR: String = "res://dialogue/"
const ROOM_PATH: String = "res://scenes/levels/test_room/test_room.tscn"
const LINES: String = """~ start
Velvet: Hello, my friend, a little too lost.
=> END
"""
const LINE_FRAMES: int = 120
const CLOSE_FRAMES: int = 2

var _balloons_added: int = 0
var _behind_black: bool = false
var _main: Node


class Watcher extends Node:
	var heard: Array[String] = []

	func _init() -> void:
		add_to_group(DialogueBalloon.TALK_WATCHERS)

	func talk_began(_balloon: DialogueBalloon, _talker: Node) -> void:
		heard.append("began")

	func talk_finished(_balloon: DialogueBalloon) -> void:
		heard.append("finished")


func _initialize() -> void:
	await process_frame
	node_added.connect(_count_balloon)
	var results: Array[bool] = []
	results.append(report(LetterVoice._made != null, "the letters' sound is made before any balloon opens"))
	results.append_array(await _the_game_rehearses_once_behind_the_black())
	TalkWarmup._done = false
	results.append_array(_the_first_run_rehearses_one_balloon_unheard())
	results.append(_the_scripts_find_their_letters_cut())
	results.append(_a_second_run_rehearses_nothing())
	results.append(await _the_first_talk_is_heard_as_ever())
	await wait_for_the_sounds_to_stop()
	finish(results)


func _the_game_rehearses_once_behind_the_black() -> Array[bool]:
	var switched_off: int = await _rehearsals_entering_a_level(false)
	var first: int = await _rehearsals_entering_a_level(true)
	var behind_black: bool = _behind_black
	var second: int = await _rehearsals_entering_a_level(true)
	return [
		report(switched_off == 0, "with Warm Shaders off the game rehearses %d balloons (expected 0)" % switched_off),
		report(first == 1 and behind_black, ("entering the first level the game rehearses %d balloon (expected 1),"
				+ " on a black screen with the level stopped %s") % [first, behind_black]),
		report(second == 0, "entering another level it rehearses %d (expected 0)" % second),
	]


func _rehearsals_entering_a_level(warms: bool) -> int:
	var room: LevelEntry = LevelEntry.new()
	room.title = "Test room"
	room.scene = load(ROOM_PATH) as PackedScene
	var levels: Array[LevelEntry] = [room]
	_main = await new_main(levels)
	_main.set(&"warm_shaders", warms)
	_balloons_added = 0
	await tap(KEY_ENTER)
	await tap(KEY_ENTER)
	await wait_for_the_change(_main)
	var entered: bool = levels_in(_main) == 1
	await remove_main(_main)
	_main = null
	return _balloons_added if entered else NEVER_REACHED


func _the_first_run_rehearses_one_balloon_unheard() -> Array[bool]:
	var shown: CanvasLayer = _hud(true)
	var hidden: CanvasLayer = _hud(false)
	var changes: Array[CanvasLayer] = []
	for hud: CanvasLayer in [shown, hidden]:
		hud.visibility_changed.connect(func() -> void: changes.append(hud))
	var watcher: Watcher = Watcher.new()
	root.add_child(watcher)
	var before: Array[int] = _what_a_balloon_could_leave()
	_balloons_added = 0
	TalkWarmup.run(root)
	var after: Array[int] = _what_a_balloon_could_leave()
	var results: Array[bool] = [
		report(_balloons_added == 1, "the first run puts %d balloon in the tree (expected 1)" % _balloons_added),
		report(changes.is_empty() and shown.visible and not hidden.visible and watcher.heard.is_empty(),
				"nothing hides or shows for it (%d changes) and the watchers hear %s" % [changes.size(), watcher.heard]),
		report(after == before, "nodes, orphans and connections are %s before it and %s after" % [before, after]),
	]
	for node: Node in [shown, hidden, watcher]:
		node.free()
	return results


func _the_scripts_find_their_letters_cut() -> bool:
	var balloon: DialogueBalloon = BALLOON_SCENE.instantiate()
	root.add_child(balloon)
	var label: TypingLabel = balloon.get_node(^"%DialogueLabel") as TypingLabel
	var text: String = _every_line()
	var ready: int = 0
	var missing: int = 0
	var font: Font = label.get_theme_font(&"normal_font")
	for size: int in range(balloon.min_text_size, balloon.max_text_size + 1):
		var cut: int = _letters_cut(font, size)
		font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size)
		ready += cut
		missing += _letters_cut(font, size) - cut
	balloon.free()
	var unlisted: Dictionary[String, bool] = {}
	for letter: String in text:
		if not TalkWarmup.LETTERS.contains(letter) and letter != "\n":
			unlisted[letter] = true
	return report(ready > 0 and missing == 0 and unlisted.is_empty(),
			("every line of the scripts, %d characters, finds its letters cut at the size it is measured in: %d ready,"
			+ " %d missing; characters out of LETTERS: %s") % [text.length(), ready, missing, unlisted.keys()])


func _a_second_run_rehearses_nothing() -> bool:
	_balloons_added = 0
	TalkWarmup.run(root)
	return report(_balloons_added == 0, "a second run puts %d balloons in the tree (expected 0)" % _balloons_added)


func _the_first_talk_is_heard_as_ever() -> bool:
	var hud: CanvasLayer = _hud(true)
	var watcher: Watcher = Watcher.new()
	root.add_child(watcher)
	var dialogue: DialogueResource = root.get_node(^"DialogueManager").call(&"create_resource_from_text", LINES)
	var balloon: DialogueBalloon = BALLOON_SCENE.instantiate()
	root.add_child(balloon)
	balloon.start(dialogue, "start")
	var label: TypingLabel = balloon.get_node(^"%DialogueLabel") as TypingLabel
	await wait_until(func() -> bool: return balloon.dialogue_line != null and label.is_typing, LINE_FRAMES)
	var typing: bool = label.is_typing
	var hid: bool = not hud.visible
	balloon.queue_free()
	await wait_frames(CLOSE_FRAMES)
	var told: bool = watcher.heard == ["began", "finished"]
	var back: bool = hud.visible
	hud.free()
	watcher.free()
	return report(typing and hid and told and back,
			"the first talk types its line %s, hides the HUD %s, tells the watchers %s and shows the HUD again %s"
			% [typing, hid, told, back])


func _count_balloon(node: Node) -> void:
	if not node is DialogueBalloon or not (node as DialogueBalloon).rehearses:
		return
	_balloons_added += 1
	if _main != null:
		_behind_black = ((_main.get_node(^"%Fade") as ColorRect).color.a == 1.0
				and _main.get_node(^"%LevelSlot").process_mode == Node.PROCESS_MODE_DISABLED)


func _hud(shows: bool) -> CanvasLayer:
	var hud: CanvasLayer = CanvasLayer.new()
	hud.visible = shows
	hud.add_to_group(DialogueBalloon.HIDDEN_DURING_DIALOGUE)
	root.add_child(hud)
	return hud


func _what_a_balloon_could_leave() -> Array[int]:
	return [get_node_count(), int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)),
			(root.get_node(^"DialogueManager").get(&"mutated") as Signal).get_connections().size(),
			(root.get_node(^"Settings") as GameSettings).option_changed.get_connections().size()]


func _every_line() -> String:
	var markup: RegEx = RegEx.create_from_string("\\[[^\\]]*\\]|\\{\\{.*?\\}\\}")
	var lines: PackedStringArray = []
	for file: String in ResourceLoader.list_directory(DIALOGUE_DIR):
		if file.get_extension() != "dialogue":
			continue
		var script: DialogueResource = load(DIALOGUE_DIR + file) as DialogueResource
		for line: Dictionary in script.lines.values():
			lines.append(markup.sub(line.get("text", ""), "", true))
	return "\n".join(lines)


func _letters_cut(font: Font, size: int) -> int:
	var server: TextServer = TextServerManager.get_primary_interface()
	var letters: int = 0
	for rid: RID in font.get_rids():
		letters += server.font_get_glyph_list(rid, Vector2i(size, 0)).size()
	return letters
