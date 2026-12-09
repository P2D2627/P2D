extends "res://tests/support/player_test.gd"

const BALLOON_SCENE: PackedScene = preload("res://scenes/screens/dialogue_balloon.tscn")
const LINES: String = """~ start
Velvet: The first line, long enough to be still typing when the first tap comes, and then some more.
Velvet: The second line.
Velvet: The third line.
Velvet: The fourth line.
=> END
"""
const NEXT: StringName = &"jump"
const LINE_FRAMES: int = 120
const DOUBLE_TAP_GAP_FRAMES: int = 6
const PAST_THE_GUARD_FRAMES: int = 30


func _initialize() -> void:
	await process_frame
	var dialogue: DialogueResource = root.get_node(^"DialogueManager").call(&"create_resource_from_text", LINES)
	var balloon: DialogueBalloon = BALLOON_SCENE.instantiate()
	balloon.next_action = NEXT
	balloon.skip_action = NEXT
	root.add_child(balloon)
	balloon.start(dialogue, "start")
	var label: DialogueLabel = balloon.get_node(^"%DialogueLabel") as DialogueLabel
	var arrow: CanvasItem = balloon.get_node(^"%Progress") as CanvasItem
	var typing: bool = await wait_until(func() -> bool: return balloon.dialogue_line != null and label.is_typing,
			LINE_FRAMES)
	await _tap(NEXT)
	var whole: bool = not label.is_typing and _on_first(balloon)
	await wait_frames(DOUBLE_TAP_GAP_FRAMES)
	var arrow_waits: bool = not arrow.visible
	await _tap(NEXT)
	var held_back: bool = _on_first(balloon)
	await wait_frames(PAST_THE_GUARD_FRAMES)
	var arrow_after: bool = arrow.visible
	await _tap(NEXT)
	var went_on: bool = await wait_until(_on_second.bind(balloon), LINE_FRAMES)
	if is_instance_valid(balloon):
		balloon.queue_free()
	await wait_frames(2)
	finish([report(typing and whole and held_back and went_on,
			("typing at first %s; a tap shows the line whole %s; a second tap %d frames later does not go "
			+ "on %s; a tap half a second later goes on %s")
			% [typing, whole, DOUBLE_TAP_GAP_FRAMES, held_back, went_on]),
			report(arrow_waits and arrow_after,
			"the arrow to go on hides while a tap does not count %s and shows after %s"
			% [arrow_waits, arrow_after])])


static func _on_first(balloon: DialogueBalloon) -> bool:
	return balloon.dialogue_line != null and balloon.dialogue_line.text.begins_with("The first line")


static func _on_second(balloon: DialogueBalloon) -> bool:
	return balloon.dialogue_line != null and balloon.dialogue_line.text == "The second line."


func _tap(action: StringName) -> void:
	var key: InputEventKey = InputMap.action_get_events(action)[0] as InputEventKey
	for pressed: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.physical_keycode = key.physical_keycode
		event.keycode = key.keycode
		event.pressed = pressed
		Input.parse_input_event(event)
		await wait_frames(2)
