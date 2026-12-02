# Test of the tutorial's hints (TutorialHints, scenes/levels/tutorial_hints.gd). A hint shows while the man
# is before it or less than Hide Margin past it; once he is farther, it fades out and stays hidden
# when he walks back. A child without a KeyPrompt is never hidden. Level 1's tutorial has the script,
# follows the level's Player, and counts its four hints: Move, Jump, WallJump and Crucifix, and not
# Velvet (TutorialDemon), who has a KeyPrompt of her own but must never fade. A caption with a
# Toggle text shows it while the crucifix's Toggle option is on, also in the band and when changed
# in the pause; level 1's and the cave's crucifix captions have one.
# Run from the repository root; the exit code is 0 on pass and 1 on fail:
# godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_tutorial_hints.gd
extends "res://tests/support/base_test.gd"

const KEY_PROMPT_SCENE: PackedScene = preload("res://scenes/levels/key_prompt.tscn")
const LEVEL_1_PATH: String = "res://scenes/levels/lust/level1.tscn"
const HINT_X: float = 1000.0
const MARGIN: float = 300.0
const FADE: float = 0.2
## Physics frames for the fade to end, with room to spare.
const FADE_FRAMES: int = 30
const LEVEL_1_HINTS: PackedStringArray = ["Move", "Jump", "WallJump", "Crucifix"]
const PROMPT_BAND_SCENE: PackedScene = preload("res://scenes/levels/prompt_band.tscn")
const CAVE_PATH: String = "res://scenes/levels/lust/LustLevel_Phase1_Cave.tscn"
## The crucifix's caption, under the level's root, in both scenes.
const CRUCIFIX_CAPTION_PATH: String = "Tutorial/Crucifix/CrucifixText"
## A hint's captions, as level 1's crucifix hint has them.
const WARNING: String = "Demon ahead!"
const HOLD_CAPTION: String = "Hold to raise the crucifix."
const TOGGLE_CAPTION: String = "Press to raise the crucifix."


func _initialize() -> void:
	# The autoloads join the tree on the first frame.
	await process_frame
	var results: Array[bool] = []
	results.append(await _a_hint_hides_once_he_is_past_it())
	results.append(await _level_1_has_the_hints())
	results.append(await _a_caption_follows_the_crucifix_toggle())
	results.append(_the_crucifix_captions_have_a_toggle_text())
	quit(1 if results.has(false) else 0)


func _a_hint_hides_once_he_is_past_it() -> bool:
	var player: Node2D = Node2D.new()
	var tutorial: TutorialHints = TutorialHints.new()
	tutorial.player = player
	tutorial.hide_margin = MARGIN
	tutorial.fade_time = FADE
	var hint: Node2D = Node2D.new()
	hint.position.x = HINT_X
	var key: KeyPrompt = KEY_PROMPT_SCENE.instantiate() as KeyPrompt
	key.action = &"jump"
	hint.add_child(key)
	tutorial.add_child(hint)
	var marker: Node2D = Node2D.new()
	marker.position.x = HINT_X
	tutorial.add_child(marker)
	root.add_child(player)
	root.add_child(tutorial)

	player.position.x = HINT_X + MARGIN - 10.0
	await _wait(FADE_FRAMES)
	var shown_before: bool = hint.visible and is_equal_approx(hint.modulate.a, 1.0)
	player.position.x = HINT_X + MARGIN + 10.0
	await _wait(FADE_FRAMES)
	var hidden_after: bool = not hint.visible and is_zero_approx(hint.modulate.a)
	player.position.x = 0.0
	await _wait(FADE_FRAMES)
	var stays_hidden: bool = not hint.visible
	var marker_shown: bool = marker.visible and is_equal_approx(marker.modulate.a, 1.0)
	var passed: bool = shown_before and hidden_after and stays_hidden and marker_shown
	_report(passed, ("hint: shown short of the margin %s, hidden past it %s, stays hidden going back %s, "
			+ "child without a KeyPrompt shown %s") % [shown_before, hidden_after, stays_hidden, marker_shown])
	tutorial.queue_free()
	player.queue_free()
	await process_frame
	return passed


func _level_1_has_the_hints() -> bool:
	var level: Node = (load(LEVEL_1_PATH) as PackedScene).instantiate()
	var tutorial: TutorialHints = level.get_node_or_null(^"Tutorial") as TutorialHints
	var names: PackedStringArray = []
	var follows_player: bool = false
	if tutorial != null:
		root.add_child(level)
		for hint: Node2D in tutorial.get_shown():
			names.append(hint.name)
		follows_player = tutorial.player == level.get_node_or_null(^"Player")
	names.sort()
	var expected: PackedStringArray = LEVEL_1_HINTS.duplicate()
	expected.sort()
	var passed: bool = tutorial != null and follows_player and names == expected
	_report(passed, "level 1: Tutorial has the script %s, follows the Player %s, hints %s" % [
			tutorial != null, follows_player, names])
	level.queue_free()
	await process_frame
	return passed


## A caption Label with the meta toggle_text shows it while the crucifix's Toggle option is on, from
## the start, and its own text once the option is off, changed in the pause; the band, which keeps
## the caption it was given, takes the new one at once, keys and all. The option goes back to its
## default.
func _a_caption_follows_the_crucifix_toggle() -> bool:
	var settings: GameSettings = root.get_node_or_null(^"Settings") as GameSettings
	if settings == null:
		_report(false, "caption and the crucifix toggle: the autoload Settings is missing")
		return false
	settings.set_crucifix_toggle(true)
	var player: Node2D = Node2D.new()
	var band: PromptBand = PROMPT_BAND_SCENE.instantiate() as PromptBand
	var tutorial: TutorialHints = TutorialHints.new()
	tutorial.player = player
	tutorial.band = band
	tutorial.min_show_time = 0.0
	var hint: Node2D = Node2D.new()
	hint.position = Vector2(HINT_X, HINT_X)
	var key: KeyPrompt = KEY_PROMPT_SCENE.instantiate() as KeyPrompt
	key.action = &"crucifix"
	hint.add_child(key)
	var warning: Label = Label.new()
	warning.text = WARNING
	hint.add_child(warning)
	var caption: Label = Label.new()
	caption.text = HOLD_CAPTION
	caption.set_meta(TutorialHints.TOGGLE_TEXT_META, TOGGLE_CAPTION)
	hint.add_child(caption)
	tutorial.add_child(hint)
	root.add_child(player)
	root.add_child(band)
	root.add_child(tutorial)
	await _wait(2)
	var at_start: String = caption.text
	var band_at_start: String = band.get_caption()
	paused = true
	settings.set_crucifix_toggle(false)
	var turned_off: String = caption.text
	var band_turned_off: String = band.get_caption()
	var keys: Array[StringName] = band.get_actions()
	paused = false
	settings.set_crucifix_toggle(GameSettings.DEFAULT_CRUCIFIX_TOGGLE)
	tutorial.queue_free()
	band.queue_free()
	player.queue_free()
	await process_frame
	var passed: bool = (at_start == TOGGLE_CAPTION and band_at_start == WARNING + " " + TOGGLE_CAPTION
			and turned_off == HOLD_CAPTION and band_turned_off == WARNING + " " + HOLD_CAPTION
			and keys.size() == 1 and keys[0] == &"crucifix")
	_report(passed, ("caption with the Toggle on: \"%s\", band \"%s\"; turned off in the pause:"
			+ " \"%s\", band \"%s\", keys %s")
			% [at_start, band_at_start, turned_off, band_turned_off, keys])
	return passed


## The crucifix's caption, in level 1 and in the cave, says Hold and carries the Toggle text, which
## says Press in its place and is otherwise the same. Read from the scenes' state, not instanced.
func _the_crucifix_captions_have_a_toggle_text() -> bool:
	var found: Array[String] = []
	var passed: bool = true
	for path: String in [LEVEL_1_PATH, CAVE_PATH]:
		var state: SceneState = (load(path) as PackedScene).get_state()
		var hold: String = ""
		var toggle: String = ""
		for node: int in state.get_node_count():
			if not String(state.get_node_path(node)).ends_with(CRUCIFIX_CAPTION_PATH):
				continue
			for property: int in state.get_node_property_count(node):
				var property_name: String = state.get_node_property_name(node, property)
				if property_name == "text":
					hold = state.get_node_property_value(node, property)
				elif property_name == "metadata/" + String(TutorialHints.TOGGLE_TEXT_META):
					toggle = state.get_node_property_value(node, property)
		passed = (passed and hold.begins_with("Hold ")
				and toggle == hold.replace("Hold ", "Press "))
		found.append("%s: \"%s\" / \"%s\"" % [path.get_file(), hold.c_escape(), toggle.c_escape()])
	_report(passed, "crucifix captions, Hold / Toggle: %s" % [found])
	return passed


func _wait(frames: int) -> void:
	for i: int in frames:
		await physics_frame


func _report(passed: bool, text: String) -> void:
	print("%s %s" % ["PASS" if passed else "FAIL", text])
