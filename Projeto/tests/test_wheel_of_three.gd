# Checks the wheel with three answers. The third, the only one in the bottom row, sits in its middle,
# centred under its link, the stem down from the box's ornament, and in the row of the fourth; with
# four answers it goes back to its own place. Its link is a straight stem that points down at it: each
# drawn row of the link, as it shows, is centred on the place. Its tip tapers as the art does, at the
# wheel's scale, as the other links: only its straight part stretches. The stick down, alone or with either
# side, points at the third, and moving between those keeps it; left and right alone still point at
# the top row, and up alone at nothing.
# Run from the repository root; the exit code is 0 on pass and 1 on fail:
# godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_wheel_of_three.gd
extends "res://tests/support/player_test.gd"

const ScriptAnswers = preload("res://tests/support/script_answers.gd")
const LinkArt = preload("res://tests/support/link_art.gd")
const BALLOON_SCENE: PackedScene = preload("res://scenes/screens/dialogue_balloon.tscn")
const ANSWERS: Array[String] = ["Answer 1", "Answer 2", "Answer 3", "Answer 4"]
## How far the third's centre may sit from its link's, in the wheel's pixels.
const TOLERANCE: float = 0.5
## How far the middle of the bottom row may sit from the middle between the top row's platforms, and
## each drawn row of the link from the third's centre, in the wheel's pixels.
const MIDDLE_TOLERANCE: float = 3.0
## The alpha over which a pixel of a drawing counts as drawn.
const DRAWN_ALPHA: float = 0.1
## How far the stem's tip, on the screen, may differ in length from the art's at the wheel's scale, in
## the wheel's pixels.
const TIP_TOLERANCE: float = 1.0
## How much narrower than the stroke's widest a row may be and still count as past the tip, in the
## art's pixels.
const TIP_WIDTH_SLACK: int = 2
const THIRD: int = DialogueWheel.COLUMNS


func _initialize() -> void:
	await process_frame
	var results: Array[bool] = []
	results.append(await _the_third_sits_in_the_middle_under_its_link())
	results.append(await _its_link_points_straight_down_at_it())
	results.append(await _its_tip_keeps_the_wheel_scale())
	results.append(await _down_alone_or_with_a_side_points_at_it())
	finish(results)


## With three answers, the third's place is centred under its link, in the middle between the top
## row's platforms and in the bottom row; with four again, it is back where it was.
func _the_third_sits_in_the_middle_under_its_link() -> bool:
	var balloon: DialogueBalloon = _add_balloon()
	var wheel: DialogueWheel = balloon.get_node(^"%Wheel") as DialogueWheel
	wheel.responses = ScriptAnswers.as_responses(ANSWERS)
	var own_place: Vector2 = wheel.slots[THIRD].position
	wheel.responses = ScriptAnswers.as_responses(ANSWERS.slice(0, 3))
	await wait_frames(2)
	var third: Control = wheel.slots[THIRD]
	var centre: float = third.position.x + third.size.x / 2.0
	var off_link: float = centre - LinkArt.box_of(wheel.link_3_alone).get_center().x
	var top_middle: float = (wheel.slots[0].position.x + wheel.slots[1].position.x + wheel.slots[1].size.x) / 2.0
	var off_middle: float = centre - top_middle
	var in_row: bool = is_equal_approx(third.position.y, wheel.slots[3].position.y)
	wheel.responses = ScriptAnswers.as_responses(ANSWERS)
	var back: bool = wheel.slots[THIRD].position.is_equal_approx(own_place)
	balloon.queue_free()
	await wait_frames(2)
	return report(absf(off_link) <= TOLERANCE and absf(off_middle) <= MIDDLE_TOLERANCE and in_row and back,
			("With three, the third %.1f px off its link's centre, %.1f px off the top row's middle, in the bottom"
			+ " row %s; with four, back at its place %s") % [off_link, off_middle, in_row, back])


## The third's link, as it shows, is a straight stem over the third: every drawn row centred on the
## third's place, the lowest one too, where it points.
func _its_link_points_straight_down_at_it() -> bool:
	var balloon: DialogueBalloon = _add_balloon()
	var wheel: DialogueWheel = balloon.get_node(^"%Wheel") as DialogueWheel
	wheel.responses = ScriptAnswers.as_responses(ANSWERS.slice(0, 3))
	await wait_frames(2)
	var third: Control = wheel.slots[THIRD]
	var centre: float = third.position.x + third.size.x / 2.0
	var link: Control = wheel.link_3_alone
	var box: Rect2 = LinkArt.box_of(link)
	var image: Image = LinkArt.shown_image(link)
	var to_box: float = box.size.x / image.get_width()
	var worst: float = 0.0
	var lowest: int = -1
	var lowest_off: float = INF
	for y: int in image.get_height():
		var span: Vector2i = _drawn_span(image, y)
		if span.x < 0:
			continue
		var off: float = box.position.x + (span.x + span.y + 1) / 2.0 * to_box - centre
		worst = maxf(worst, absf(off))
		lowest = y
		lowest_off = off
	var shown: bool = link.visible
	balloon.queue_free()
	await wait_frames(2)
	return report(shown and lowest >= 0 and worst <= MIDDLE_TOLERANCE,
			("With three, the third's link shows %s; its drawn rows at most %.1f px off the third's centre;"
			+ " the lowest, where it points, %.1f px off") % [shown, worst, lowest_off])


## The third's stem tapers to its tip as the art does, at the wheel's scale, the four-answer links' own:
## only its straight part stretches, to reach down as far as the third's link with four answers.
func _its_tip_keeps_the_wheel_scale() -> bool:
	var balloon: DialogueBalloon = _add_balloon()
	var wheel: DialogueWheel = balloon.get_node(^"%Wheel") as DialogueWheel
	wheel.responses = ScriptAnswers.as_responses(ANSWERS.slice(0, 3))
	await wait_frames(2)
	var stem: Control = wheel.link_3_alone
	var with_four: TextureRect = wheel.links[THIRD] as TextureRect
	var wheel_scale: float = with_four.size.y / with_four.texture.get_height()
	var box: Rect2 = LinkArt.box_of(stem)
	var shown: Image = LinkArt.shown_image(stem)
	var shown_tip: float = _tip_rows(shown) * box.size.y / shown.get_height()
	var art_tip: float = _tip_rows(LinkArt.art_image(stem)) * wheel_scale
	var reach: float = box.end.y - LinkArt.box_of(with_four).end.y
	balloon.queue_free()
	await wait_frames(2)
	return report(art_tip > 0.0 and absf(shown_tip - art_tip) <= TIP_TOLERANCE and absf(reach) <= TOLERANCE,
			("The stem's tip %.1f px long, the art's at the wheel's scale (%.2f) %.1f px; its end %.1f px off"
			+ " the four-answer link's") % [shown_tip, wheel_scale, art_tip, reach])


## With three answers, down-left, down and down-right point at the third, and moving between them
## keeps it, lit with its link; left and right alone point at the top row, up alone at nothing.
func _down_alone_or_with_a_side_points_at_it() -> bool:
	var balloon: DialogueBalloon = _add_balloon()
	var wheel: DialogueWheel = balloon.get_node(^"%Wheel") as DialogueWheel
	wheel.responses = ScriptAnswers.as_responses(ANSWERS.slice(0, 3))
	await wait_frames(1)
	var down: Vector2 = Vector2.DOWN
	var down_left: Vector2 = Vector2(-1.0, 1.0).normalized()
	var down_right: Vector2 = Vector2.ONE.normalized()
	var picked: Array[int] = []
	for aim: Vector2 in [down_left, Vector2.ZERO, down, Vector2.ZERO, down_right, Vector2.ZERO]:
		wheel.point(aim)
		if aim != Vector2.ZERO:
			picked.append(wheel.selected)
	var moved: Array[int] = []
	for aim: Vector2 in [down_left, down, down_right, down_left]:
		wheel.point(aim)
		moved.append(wheel.selected)
	var lit: bool = (wheel.is_lit(wheel.link_3_alone)
			and wheel.is_lit(wheel.slots[THIRD].get_node(^"Platform") as CanvasItem))
	wheel.point(Vector2.ZERO)
	var others: Array[int] = []
	for aim: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP]:
		wheel.point(Vector2.ZERO)
		wheel.point(aim)
		others.append(wheel.selected)
	balloon.queue_free()
	await wait_frames(2)
	return report(picked == [THIRD, THIRD, THIRD] and moved == [THIRD, THIRD, THIRD, THIRD] and lit
			and others == [0, 1, -1],
			("With three: down-left, down, down-right point at %s; moving among them %s, lit with its link"
			+ " %s; left, right, up alone %s") % [picked, moved, lit, others])


## How many rows image's tip takes: from its lowest drawn row up to the first as wide as its widest, less
## Tip Width Slack.
func _tip_rows(image: Image) -> int:
	var widths: PackedInt32Array = []
	var widest: int = 0
	for y: int in image.get_height():
		var span: Vector2i = _drawn_span(image, y)
		var width: int = span.y - span.x + 1 if span.x >= 0 else 0
		widths.append(width)
		widest = maxi(widest, width)
	var rows: int = 0
	for y: int in range(image.get_height() - 1, -1, -1):
		if widths[y] == 0 and rows == 0:
			continue
		if widths[y] >= widest - TIP_WIDTH_SLACK:
			break
		rows += 1
	return rows


## The first and last drawn columns of row y of image; (-1, -1) when none is drawn.
func _drawn_span(image: Image, y: int) -> Vector2i:
	var first: int = -1
	var last: int = -1
	for x: int in image.get_width():
		if image.get_pixel(x, y).a > DRAWN_ALPHA:
			if first < 0:
				first = x
			last = x
	return Vector2i(first, last)


func _add_balloon() -> DialogueBalloon:
	var balloon: DialogueBalloon = BALLOON_SCENE.instantiate()
	root.add_child(balloon)
	return balloon
