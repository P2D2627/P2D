extends "res://tests/support/player_test.gd"

const BALLOON_SCENE: PackedScene = preload("res://scenes/screens/dialogue_balloon.tscn")
const ANSWERS: Array[String] = ["(Ask who she is)", "Who are you?", "  (Say nothing)  "]
const SHOWN: Array[String] = ["Ask who she is", "Who are you?", "Say nothing"]


func _initialize() -> void:
	await process_frame
	var balloon: DialogueBalloon = BALLOON_SCENE.instantiate()
	root.add_child(balloon)
	var wheel: DialogueWheel = balloon.get_node(^"%Wheel") as DialogueWheel
	var answers: Array = []
	for text: String in ANSWERS:
		var answer: DialogueResponse = DialogueResponse.new()
		answer.text = text
		answer.next_id = DMConstants.ID_END
		answers.append(answer)
	wheel.responses = answers
	var texts: Array[String] = []
	var italic: Array[bool] = []
	var right_fonts: Array[bool] = []
	for i: int in ANSWERS.size():
		var label: Label = wheel.slots[i].get_node(^"Text") as Label
		var font: Font = label.get_theme_font(&"font")
		var intent: bool = DialogueBalloon.is_intent(ANSWERS[i])
		texts.append(label.text)
		italic.append(_is_italic(font))
		right_fonts.append(font != null and font == (wheel.intent_font if intent else wheel.answer_font))
	var passed: bool = texts == SHOWN and italic == [true, false, true] and not right_fonts.has(false)
	balloon.queue_free()
	await wait_frames(2)
	finish([report(passed, "the wheel writes %s, in italics %s, Intent Font or Answer Font as each is %s"
			% [texts, italic, right_fonts])])


static func _is_italic(font: Font) -> bool:
	if font == null:
		return false
	if font.get_font_style() & TextServer.FONT_ITALIC:
		return true
	return font is FontVariation and not is_zero_approx((font as FontVariation).variation_transform.x.y)
