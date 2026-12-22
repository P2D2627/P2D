extends "res://tests/support/player_test.gd"

const BALLOON_SCENE: PackedScene = preload("res://scenes/screens/dialogue_balloon.tscn")
const SCRIPTS: Array[DialogueResource] = [preload("res://dialogue/lust.dialogue"),
		preload("res://dialogue/gluttony.dialogue"), preload("res://dialogue/greed.dialogue")]
const LINES: String = """~ start
Velvet: Hello, my friend, a little too lost.
Asmodeus: Hello, darling, we finally meet.
Crumb: I am a demon of convenient size, and I have no picture yet.
=> END

~ skipped
Velvet: A line long enough to be still typing when the hold skips it, and then some more words after that.
set locals.asked = true
- Stay
- Go
=> END
"""
const LINE_FRAMES: int = 120
const HEARD_FRAMES: int = 60
const SETTLE_FRAMES: int = 60
const MOVED: float = 1.02
const SLOWEST_STEP: float = 0.05
const QUICKEST_STEP: float = 0.028

var _settings: GameSettings


func _initialize() -> void:
	await process_frame
	_settings = root.get_node(^"Settings") as GameSettings
	var was_reduced: bool = _settings.is_reduce_motion_on()
	var results: Array[bool] = []
	_settings.set_reduce_motion(false)
	results.append(await _each_speaker_has_a_pace_and_a_pitch())
	results.append(await _every_name_in_the_scripts_has_both())
	results.append(await _who_speaks_moves_and_rests())
	results.append(await _a_skip_leaves_nothing_typing())
	results.append(await _reduce_motion_holds_the_line_on_show())
	_settings.set_reduce_motion(was_reduced)
	await wait_for_the_sounds_to_stop()
	finish(results)


func _each_speaker_has_a_pace_and_a_pitch() -> bool:
	var balloon: DialogueBalloon = await _open("start")
	var label: TypingLabel = balloon.get_node(^"%DialogueLabel") as TypingLabel
	var voice: LetterVoice = balloon.get_node(^"%LetterVoice") as LetterVoice
	var heard: Array[float] = []
	voice.said.connect(func(pitch: float) -> void: heard.append(pitch))
	var velvet_step: float = label.seconds_per_step / label.pace
	var velvet_pitch: float = voice.speaker_pitch
	var same_words: bool = label.get_parsed_text() == "Hello, my friend, a little too lost."
	await wait_frames(HEARD_FRAMES)
	await _go_on(balloon)
	var asmodeus_step: float = label.seconds_per_step / label.pace
	var asmodeus_pitch: float = voice.speaker_pitch
	var in_range: bool = velvet_step >= QUICKEST_STEP and asmodeus_step <= SLOWEST_STEP
	var on_the_menus_bus: bool = voice.bus == MenuFeedback.BUS
	await _close(balloon)
	return report(in_range and velvet_step < asmodeus_step and velvet_pitch > asmodeus_pitch and heard.size() > 3
			and same_words and on_the_menus_bus,
			("Velvet types a letter every %.3f s at a pitch of %.2f and Asmodeus every %.3f s at %.2f; %d sounds in "
			+ "a second; the words stay the same %s; on the Interface bus %s") % [velvet_step, velvet_pitch,
			asmodeus_step, asmodeus_pitch, heard.size(), same_words, on_the_menus_bus])


func _every_name_in_the_scripts_has_both() -> bool:
	var balloon: DialogueBalloon = await _open("start")
	var voice: LetterVoice = balloon.get_node(^"%LetterVoice") as LetterVoice
	var names: Dictionary[String, bool] = {}
	for script: DialogueResource in SCRIPTS:
		for speaker: String in script.character_names:
			if not speaker.is_empty() and not speaker.begins_with("{{"):
				names[speaker] = balloon.speaker_paces.has(speaker) and voice.pitches.has(speaker)
	await _close(balloon)
	return report(names.size() >= 7 and not names.values().has(false),
			"each name in the scripts has a pace and a pitch: %s" % names)


func _who_speaks_moves_and_rests() -> bool:
	var balloon: DialogueBalloon = await _open("start")
	var picture: Control = balloon.get_node(^"%Portrait") as Control
	var pop: Control = balloon.get_node(^"%PortraitPop") as Control
	var stand_in: Control = balloon.get_node(^"%PortraitStandIn") as Control
	var velvet: float = await _tallest(picture)
	var together: bool = is_equal_approx(picture.scale.y, pop.scale.y)
	(balloon.get_node(^"%DialogueLabel") as TypingLabel).skip_typing()
	await wait_frames(SETTLE_FRAMES)
	var rests: bool = is_equal_approx(picture.scale.y, 1.0)
	await _go_on(balloon)
	await _go_on(balloon)
	var crumb: float = await _tallest(stand_in)
	var stands_in: bool = stand_in.visible
	await _close(balloon)
	return report(velvet > MOVED and together and rests and crumb > MOVED and stands_in,
			"Velvet grows to %.3f, both pictures alike %s, and rests after %s; Crumb's stand-in grows to %.3f"
			% [velvet, together, rests, crumb])


func _a_skip_leaves_nothing_typing() -> bool:
	var balloon: DialogueBalloon = await _open("skipped")
	var label: TypingLabel = balloon.get_node(^"%DialogueLabel") as TypingLabel
	var voice: LetterVoice = balloon.get_node(^"%LetterVoice") as LetterVoice
	await wait_frames(10)
	var was_typing: bool = label.is_typing and not balloon.is_at_a_choice()
	await balloon.skip_to_the_next_choice()
	var after: Array[float] = []
	voice.said.connect(func(pitch: float) -> void: after.append(pitch))
	var typing: bool = label.is_typing
	await wait_frames(HEARD_FRAMES)
	var at_choice: bool = balloon.is_at_a_choice() and not balloon.is_waiting_for_input
	await _close(balloon)
	return report(was_typing and at_choice and not typing and after.is_empty(),
			"a skip in the middle of a line reaches the answers %s, still typing %s, %d sounds after it"
			% [at_choice, typing, after.size()])


func _reduce_motion_holds_the_line_on_show() -> bool:
	var balloon: DialogueBalloon = await _open("start")
	var label: TypingLabel = balloon.get_node(^"%DialogueLabel") as TypingLabel
	var picture: Control = balloon.get_node(^"%Portrait") as Control
	var before: bool = label.still
	_settings.set_reduce_motion(true)
	var held: bool = label.still
	await wait_frames(HEARD_FRAMES / 2)
	var later: float = await _tallest(picture)
	await _close(balloon)
	balloon = await _open("start")
	picture = balloon.get_node(^"%Portrait") as Control
	var fresh: float = await _tallest(picture)
	await _close(balloon)
	return report(not before and held and later < 1.001 and fresh == 1.0,
			"Reduce Motion holds the line on show %s, the portrait at %.3f, and at %.3f in a new talk"
			% [held, later, fresh])


func _tallest(picture: Control) -> float:
	var tallest: float = picture.scale.y
	for _frame: int in SETTLE_FRAMES:
		await process_frame
		tallest = maxf(tallest, picture.scale.y)
	return tallest


func _go_on(balloon: DialogueBalloon) -> void:
	(balloon.get_node(^"%DialogueLabel") as TypingLabel).skip_typing()
	await balloon.next(balloon.dialogue_line.next_id)


func _open(cue: String) -> DialogueBalloon:
	var dialogue: DialogueResource = root.get_node(^"DialogueManager").call(&"create_resource_from_text", LINES)
	var balloon: DialogueBalloon = BALLOON_SCENE.instantiate()
	root.add_child(balloon)
	balloon.start(dialogue, cue)
	var label: DialogueLabel = balloon.get_node(^"%DialogueLabel") as DialogueLabel
	await wait_until(func() -> bool: return balloon.dialogue_line != null and label.is_typing, LINE_FRAMES)
	return balloon


func _close(balloon: DialogueBalloon) -> void:
	if is_instance_valid(balloon):
		balloon.queue_free()
	await wait_frames(2)
