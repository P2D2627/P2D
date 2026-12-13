# Test of the tutorial's hints (TutorialHints, scenes/levels/tutorial_hints.gd).
extends "res://tests/support/base_test.gd"

const KEY_PROMPT_SCENE: PackedScene = preload("res://scenes/levels/key_prompt.tscn")
const LEVEL_1_PATH: String = "res://scenes/levels/lust/level1.tscn"
const HINT_X: float = 1000.0
const MARGIN: float = 300.0
const FADE: float = 0.2
## Physics frames for the fade to end, with room to spare.
const FADE_FRAMES: int = 30
const LEVEL_1_HINTS: PackedStringArray = ["Move", "Jump", "HoldJump", "WallJump", "Crucifix"]
const PROMPT_BAND_SCENE: PackedScene = preload("res://scenes/levels/prompt_band.tscn")
const CAVE_PATH: String = "res://scenes/levels/lust/LustLevel_Phase1_Cave.tscn"
## The crucifix's caption, under the level's root, in both scenes.
const CRUCIFIX_CAPTION_PATH: String = "Tutorial/Crucifix/CrucifixText"
## A hint's captions, as level 1's crucifix hint has them.
const WARNING: String = "Demon ahead!"
const HOLD_CAPTION: String = "Hold to raise the crucifix."
const TOGGLE_CAPTION: String = "Press to raise the crucifix."
const StandIn = preload("res://tests/support/stand_in_input.gd")
const VELVET_MET: StringName = &"velvet_met"
const SCREEN: Vector2i = Vector2i(1920, 1080)
const RUN_CAPTIONS: Array[String] = ["Move", "Jump", "Hold to jump higher"]
const BLOCK_FACES: Array[float] = [480.0, 912.0, 1344.0]
const LAST_BLOCK_TOP: float = 17328.0
const HALF_WIDTH: float = 24.0
const TAKE_OFF: float = 30.0
const ON_TOP: float = 2.0
const RUN_END_X: float = 1500.0
const RUN_FRAMES: int = 600
const SETTLE_FRAMES: int = 30
const HELD_BAND_FRAMES: int = 300


func _initialize() -> void:
	# The autoloads join the tree on the first frame.
	await process_frame
	var results: Array[bool] = []
	results.append(await _a_hint_hides_once_he_is_past_it())
	results.append(await _level_1_has_the_hints())
	results.append(await _a_caption_follows_the_crucifix_toggle())
	results.append(_the_crucifix_captions_have_a_toggle_text())
	results.append(await _a_run_through_level_1_shows_every_hint_in_order(0))
	results.append(await _a_run_through_level_1_shows_every_hint_in_order(HELD_BAND_FRAMES))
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


## A caption Label with the meta toggle_text shows it while the crucifix's Toggle option is on.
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


## The crucifix's caption, in level 1 and in the cave, says Hold and carries the Toggle text.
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


func _a_run_through_level_1_shows_every_hint_in_order(held_frames: int) -> bool:
	var progress: GameProgress = root.get_node(^"GameState") as GameProgress
	progress.mark_event(VELVET_MET)
	root.size = SCREEN
	await process_frame
	var level: Node = (load(LEVEL_1_PATH) as PackedScene).instantiate()
	root.add_child(level)
	var player: Player = level.get_node(^"Player") as Player
	var stand_in: StandIn = StandIn.new()
	player.add_child(stand_in)
	player.input = stand_in
	var band: PromptBand = (level.get_node(^"Tutorial") as TutorialHints).band
	await _wait(SETTLE_FRAMES)
	if held_frames > 0:
		band.set_held(true)
		await _wait(held_frames)
		band.set_held(false)
	stand_in.run_direction = 1.0
	stand_in.hold_jump = true
	var captions: Array[String] = []
	var seen: Array[String] = []
	var faces_left: Array[float] = BLOCK_FACES.duplicate()
	var jump_before_second: bool = false
	var hold_before_last: bool = false
	var on_last: bool = false
	for frame: int in RUN_FRAMES:
		await physics_frame
		var feet: Vector2 = player.global_position
		if band.is_showing() and (captions.is_empty() or captions.back() != band.get_caption()):
			captions.append(band.get_caption())
			seen.append("%s at x %.0f, %.2f s"
					% [band.get_caption(), feet.x, float(frame) / Engine.physics_ticks_per_second])
		if not player.is_on_floor():
			continue
		if not faces_left.is_empty() and feet.x >= faces_left[0] - HALF_WIDTH - TAKE_OFF:
			if faces_left.size() == 2:
				jump_before_second = captions.has(RUN_CAPTIONS[1])
			elif faces_left.size() == 1:
				hold_before_last = captions.has(RUN_CAPTIONS[2])
			stand_in.press_jump()
			faces_left.pop_front()
		on_last = on_last or absf(feet.y - LAST_BLOCK_TOP) <= ON_TOP
		if feet.x > RUN_END_X:
			break
	level.queue_free()
	progress.forget_event(VELVET_MET)
	await process_frame
	var passed: bool = captions == RUN_CAPTIONS and jump_before_second and hold_before_last and on_last
	_report(passed, ("level 1, a run from where he wakes, after the band was held %d frames: band %s "
			+ "(expected %s); Jump shown before he jumps at the 3-tile block %s, Hold to jump higher before "
			+ "he jumps at the 5-tile block %s, climbed the 5-tile block %s")
			% [held_frames, seen, RUN_CAPTIONS, jump_before_second, hold_before_last, on_last])
	return passed


func _wait(frames: int) -> void:
	for i: int in frames:
		await physics_frame


func _report(passed: bool, text: String) -> void:
	print("%s %s" % ["PASS" if passed else "FAIL", text])
