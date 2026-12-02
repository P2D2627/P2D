# Checks where the wheel puts its answers, with four answers and with three. Each text sits centred on
# its own platform, its lines right above it, in both rows, as the wheel's art was drawn, so the eye
# pairs each text with its platform and the stick direction that picks it. At rest, no text runs into
# another answer's platform, into a link, or near another text.
# Pointed at, every answer of the three levels' lines grows in every place, at the size it gets alone:
# its platform and its plate still cover no other platform or text and no drawn pixel of another
# answer's link; its lines and platform cover none of its own link, whose tip its plate may cover. How
# far a pointed answer reaches down is checked against the talk's shot, in test_talk_framing. Every
# answer is written at one size: the largest at which the labels themselves show every line, or Min
# Font Size when none does. Max Text Lines reaches every label. Only the answer pointed at shows a dark
# plate, hugging its lines.
# Run from the repository root; the exit code is 0 on pass and 1 on fail:
# godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_wheel_layout.gd
extends "res://tests/support/player_test.gd"

const ScriptAnswers = preload("res://tests/support/script_answers.gd")
const LinkArt = preload("res://tests/support/link_art.gd")
const BALLOON_SCENE: PackedScene = preload("res://scenes/screens/dialogue_balloon.tscn")
## Four answers two lines long at the wheel's size, taken from level 1's lines; the check of the
## answers pointed at runs over the lines as they are now.
const TWO_LINES: Array[String] = ["(Say you're not weak like them)", "(Admit you might be like them)",
		"(Say you've earned a reward)", "(Ask what happened to them)"]
## Answers one short line long at any size.
const SHORT: Array[String] = ["Yes", "No"]
## An answer with a word wider than any answer's box: the label breaks inside it and needs three lines
## at every size, so it never shows whole.
const UNBREAKABLE: String = "(Antidisestablishmentarianism forever)"
## How far a text's centre may sit from its platform's, and its edge over its platform's, in pixels.
const TOLERANCE: float = 0.5
## How far above its platform's drawing a text's box may end, in pixels: further, it floats off it.
const MAX_GAP_TO_PLATFORM: float = 2.0
## Room every text keeps from the other texts, in the wheel's pixels.
const MIN_GAP: float = 24.0
## Frames for a grow or a shrink to end.
const GROW_FRAMES: int = 30
## The alpha over which a pixel of a drawing counts as drawn.
const DRAWN_ALPHA: float = 0.1
## A larger Max Text Lines than the scene's, to see it reach the labels.
const MORE_LINES: int = 3

## Each drawing's image, read once.
var _images: Dictionary[Texture2D, Image] = {}
## Each link's image as it shows, as LinkArt lays it out, by the link's name: every balloon's links are
## the scene's.
var _shown: Dictionary[StringName, Image] = {}


func _initialize() -> void:
	await process_frame
	var results: Array[bool] = []
	results.append(await _texts_sit_centred_on_their_platforms())
	results.append(await _each_row_holds_its_lines_against_its_platform())
	results.append(await _texts_keep_clear_of_the_rest_of_the_wheel(TWO_LINES))
	results.append(await _texts_keep_clear_of_the_rest_of_the_wheel(TWO_LINES.slice(0, 3)))
	results.append(await _every_answer_pointed_at_keeps_clear(DialogueWheel.SLOTS))
	results.append(await _every_answer_pointed_at_keeps_clear(DialogueWheel.COLUMNS + 1))
	results.append(await _every_answer_is_written_at_one_size())
	results.append(await _the_size_is_the_largest_at_which_every_answer_shows_whole())
	results.append(await _max_text_lines_reaches_every_label())
	results.append(await _only_the_pointed_answer_shows_a_plate())
	finish(results)


## Every text box ends where its platform's drawing starts, not inside it and at most Max Gap To Platform
## above it, in both rows.
func _texts_sit_centred_on_their_platforms() -> bool:
	var balloon: DialogueBalloon = _add_balloon()
	var wheel: DialogueWheel = balloon.get_node(^"%Wheel") as DialogueWheel
	wheel.responses = ScriptAnswers.as_responses(TWO_LINES)
	await wait_frames(2)
	var passed: bool = true
	var seen: Array[String] = []
	for index: int in TWO_LINES.size():
		var slot: Control = wheel.slots[index]
		var label: Label = slot.get_node(^"Text") as Label
		var drawn: Rect2 = _drawn_rect(slot.get_node(^"Platform") as TextureRect)
		var off_centre: float = label.position.x + label.size.x / 2.0 - slot.size.x / 2.0
		var gap: float = drawn.position.y - (label.position.y + label.size.y)
		var above: bool = gap >= -TOLERANCE and gap <= MAX_GAP_TO_PLATFORM
		var centred: bool = label.horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER and absf(off_centre) <= TOLERANCE
		passed = passed and centred and above
		seen.append("%d: %.1f px off centre, centred text %s, box from y %.1f to %.1f, platform drawn from y %.1f to %.1f"
				% [index + 1, off_centre, label.horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER,
				label.position.y, label.position.y + label.size.y, drawn.position.y, drawn.end.y])
	balloon.queue_free()
	await wait_frames(2)
	return report(passed, "each text centred on its platform and above its drawing, in both rows: %s" % [seen])


## Every row's lines sit at the bottom of their box, right above the platform, however many lines a text
## takes; pointed at, the plate runs Plate Padding past the lines' edges, as the label lays them out.
func _each_row_holds_its_lines_against_its_platform() -> bool:
	var balloon: DialogueBalloon = _add_balloon()
	var wheel: DialogueWheel = balloon.get_node(^"%Wheel") as DialogueWheel
	wheel.responses = ScriptAnswers.as_responses(TWO_LINES)
	await wait_frames(2)
	var passed: bool = true
	var seen: Array[String] = []
	for index: int in TWO_LINES.size():
		var label: Label = wheel.slots[index].get_node(^"Text") as Label
		var aligned: bool = label.vertical_alignment == VERTICAL_ALIGNMENT_BOTTOM
		wheel.point(_aim_at(wheel, index))
		await wait_frames(2)
		var plate: Control = wheel.slots[index].get_node(^"Plate") as Control
		var lines: int = label.get_visible_line_count()
		var block: float = _lines_height(label)
		var lines_top: float = label.position.y + label.size.y - block
		var top_off: float = plate.position.y - (lines_top - wheel.plate_padding.y)
		var bottom_off: float = plate.position.y + plate.size.y - (lines_top + block + wheel.plate_padding.y)
		var centre_off: float = plate.position.x + plate.size.x / 2.0 - (label.position.x + label.size.x / 2.0)
		var edges: bool = absf(top_off) <= TOLERANCE and absf(bottom_off) <= TOLERANCE and absf(centre_off) <= TOLERANCE
		passed = passed and aligned and lines == 2 and edges and wheel.selected == index
		seen.append("%d: aligned %s, %d lines, plate %.1f px off at the top, %.1f at the bottom, %.1f off centre"
				% [index + 1, aligned, lines, top_off, bottom_off, centre_off])
	balloon.queue_free()
	await wait_frames(2)
	return report(passed, "each row's lines against its platform, the plate around two lines: %s" % [seen])


## At rest, with texts' answers on the wheel.
func _texts_keep_clear_of_the_rest_of_the_wheel(texts: Array) -> bool:
	var balloon: DialogueBalloon = _add_balloon()
	var wheel: DialogueWheel = balloon.get_node(^"%Wheel") as DialogueWheel
	wheel.responses = ScriptAnswers.as_responses(texts)
	await wait_frames(2)
	var clashes: Array[String] = []
	for index: int in texts.size():
		var text: Rect2 = _text_rect(wheel, index)
		for other: int in texts.size():
			if other == index:
				continue
			var platform: Control = wheel.slots[other]
			if text.intersects(Rect2(platform.position, platform.size)):
				clashes.append("text %d on platform %d" % [index + 1, other + 1])
			if other > index and text.grow(MIN_GAP / 2.0).intersects(_text_rect(wheel, other).grow(MIN_GAP / 2.0)):
				clashes.append("texts %d and %d under %.0f px apart" % [index + 1, other + 1, MIN_GAP])
		for part: Control in _links_shown(wheel):
			if text.intersects(LinkArt.box_of(part)):
				clashes.append("text %d on %s" % [index + 1, part.name])
	balloon.queue_free()
	await wait_frames(2)
	return report(clashes.is_empty(), "%d answers at rest: no text on a platform, a link or near another text: %s"
			% [texts.size(), clashes])


## Every answer of the three levels' lines, in each place of a wheel of count answers, pointed at and
## grown: its platform and its plate, which holds its lines, cover no other answer's platform or text and
## no drawn pixel of another answer's link. Over its own link, which points at it, its platform and its
## lines stay clear, and the plate may cover the link's tip (ADR 0078). Every place holds the same text,
## so the wheel writes it at the size it gets alone, the largest it ever gets. The answers grow at once
## here; the plate's check sees them grow over Grow Time.
func _every_answer_pointed_at_keeps_clear(count: int) -> bool:
	var texts: Array[String] = ScriptAnswers.texts()
	var balloon: DialogueBalloon = _add_balloon()
	var wheel: DialogueWheel = balloon.get_node(^"%Wheel") as DialogueWheel
	wheel.grow_time = 0.0
	await wait_frames(1)
	var clashes: Array[String] = []
	var widest: float = 0.0
	var widest_text: String = ""
	for text: String in texts:
		var same: Array[String] = []
		same.resize(count)
		same.fill(text)
		wheel.responses = ScriptAnswers.as_responses(same)
		await wait_frames(1)
		for index: int in count:
			wheel.point(_aim_at(wheel, index))
			var area: Rect2 = _pointed_area(wheel, index)
			var plate: Control = wheel.slots[index].get_node(^"Plate") as Control
			if plate.size.x > widest:
				widest = plate.size.x
				widest_text = text
			var place: String = "\"%s\" in %d" % [text, index + 1]
			if wheel.selected != index or not wheel.slots[index].scale.is_equal_approx(Vector2.ONE * wheel.pointed_scale):
				clashes.append("%s not pointed at and grown" % [place])
			for other: int in count:
				if other == index:
					continue
				var platform: Control = wheel.slots[other]
				if area.intersects(Rect2(platform.position, platform.size)):
					clashes.append("%s on platform %d" % [place, other + 1])
				if area.intersects(_text_rect(wheel, other)):
					clashes.append("%s on text %d" % [place, other + 1])
			var own_parts: Array[Rect2] = [_pointed_lines(wheel, index),
					wheel.slots[index].get_transform() * Rect2(Vector2.ZERO, wheel.slots[index].size)]
			for link: Control in _links_shown(wheel):
				var own: bool = link == wheel.link_of(index)
				var parts: Array[Rect2] = own_parts.duplicate() if own else ([area] as Array[Rect2])
				for part: Rect2 in parts:
					var covered: int = _drawn_pixels_under(part, link)
					if covered > 0:
						clashes.append("%s on %d drawn pixels of %s%s" % [place, covered, link.name,
								" (its own, under its lines or platform)" if own else ""])
	balloon.queue_free()
	await wait_frames(2)
	return report(not texts.is_empty() and clashes.is_empty(),
			"%d answers of the lines, each pointed at in each of %d places: clear of the rest (widest plate %.0f px, \"%s\"): %s"
			% [texts.size(), count, widest, widest_text, clashes])


func _every_answer_is_written_at_one_size() -> bool:
	var balloon: DialogueBalloon = _add_balloon()
	var wheel: DialogueWheel = balloon.get_node(^"%Wheel") as DialogueWheel
	wheel.responses = ScriptAnswers.as_responses(TWO_LINES)
	await wait_frames(2)
	var sizes: Array[int] = []
	var whole: bool = true
	for index: int in TWO_LINES.size():
		var label: Label = wheel.slots[index].get_node(^"Text") as Label
		sizes.append(label.get_theme_font_size(&"font_size"))
		whole = whole and label.get_line_count() <= wheel.max_text_lines
	var one_size: bool = sizes.min() == sizes.max() and sizes.min() >= wheel.min_font_size
	balloon.queue_free()
	await wait_frames(2)
	return report(one_size and whole, "one size for every answer, all whole: sizes %s, whole %s" % [sizes, whole])


## Asked of the labels themselves, at each size from Max Font Size down: the size the wheel writes is
## the largest at which every label shows all its lines, or Min Font Size when none does. Short answers
## get Max Font Size; one long answer brings the short ones down with it; a word wider than the box, which
## the label breaks, leaves no size at which all show.
func _the_size_is_the_largest_at_which_every_answer_shows_whole() -> bool:
	var cases: Array[Array] = [SHORT, [TWO_LINES[0], "No"], [UNBREAKABLE, "No"], TWO_LINES]
	var passed: bool = true
	var seen: Array[String] = []
	for texts: Array in cases:
		# A fresh wheel for each, measured before any text: a label too small for its lines grows its box.
		var balloon: DialogueBalloon = _add_balloon()
		var wheel: DialogueWheel = balloon.get_node(^"%Wheel") as DialogueWheel
		await wait_frames(1)
		var box_height: float = (wheel.slots[0].get_node(^"Text") as Label).size.y
		wheel.responses = ScriptAnswers.as_responses(texts)
		await wait_frames(2)
		var labels: Array[Label] = []
		for index: int in texts.size():
			labels.append(wheel.slots[index].get_node(^"Text") as Label)
		var written: int = labels[0].get_theme_font_size(&"font_size")
		var expected: int = wheel.min_font_size
		for size: int in range(wheel.max_font_size, wheel.min_font_size - 1, -1):
			if _all_whole(labels, size, wheel.max_text_lines, box_height):
				expected = size
				break
		passed = passed and written == expected
		if texts == SHORT:
			passed = passed and written == wheel.max_font_size
		seen.append("%s: written at %d, largest whole %d" % [texts, written, expected])
		balloon.queue_free()
		await wait_frames(2)
	return report(passed, "the largest size at which every answer shows whole: %s" % [seen])


## The labels show as many lines as Max Text Lines, not the scene's own count.
func _max_text_lines_reaches_every_label() -> bool:
	var balloon: DialogueBalloon = BALLOON_SCENE.instantiate()
	var wheel: DialogueWheel = balloon.get_node(^"%Wheel") as DialogueWheel
	wheel.max_text_lines = MORE_LINES
	root.add_child(balloon)
	await wait_frames(2)
	var shown: Array[int] = []
	for slot: Control in wheel.slots:
		shown.append((slot.get_node(^"Text") as Label).max_lines_visible)
	balloon.queue_free()
	await wait_frames(2)
	return report(shown.min() == MORE_LINES and shown.max() == MORE_LINES,
			"Max Text Lines %d on every label: %s" % [MORE_LINES, shown])


func _only_the_pointed_answer_shows_a_plate() -> bool:
	var balloon: DialogueBalloon = _add_balloon()
	var wheel: DialogueWheel = balloon.get_node(^"%Wheel") as DialogueWheel
	wheel.responses = ScriptAnswers.as_responses(["Answer 1", "Answer 2", "Answer 3"])
	(balloon.get_node(^"%Balloon") as Control).show()
	wheel.show()
	await wait_frames(2)
	var none_at_rest: bool = _plates_shown(wheel).is_empty()
	Input.action_press(wheel.aim_left)
	await wait_frames(GROW_FRAMES)
	var shown: Array[int] = _plates_shown(wheel)
	var slot: Control = wheel.slots[0]
	var plate: Control = slot.get_node_or_null(^"Plate") as Control
	var label: Label = slot.get_node(^"Text") as Label
	var behind: bool = plate != null and plate.get_index() < label.get_index()
	var off_centre: float = INF if plate == null else plate.position.x + plate.size.x / 2.0 - slot.size.x / 2.0
	# "Answer 1" takes one short line: a plate hugging it is narrower and lower than the text's box.
	var hugs: bool = plate != null and plate.size.x < label.size.x and plate.size.y < label.size.y
	# Less Plate Padding, the plate is as wide as the line the label draws.
	var line_width: float = label.get_theme_font(&"font").get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT,
			-1, label.get_theme_font_size(&"font_size")).x
	var plate_lines: float = INF if plate == null else plate.size.x - wheel.plate_padding.x * 2.0
	Input.action_release(wheel.aim_left)
	await wait_frames(GROW_FRAMES)
	var none_after: bool = _plates_shown(wheel).is_empty()
	var passed: bool = (none_at_rest and shown == [0] and behind and absf(off_centre) <= TOLERANCE and hugs
			and absf(plate_lines - line_width) <= TOLERANCE and none_after)
	balloon.queue_free()
	await wait_frames(2)
	return report(passed, ("none at rest %s; pointed at 1, plates on %s, behind its text %s, %.1f px off "
			+ "centre, narrower than the text's box %s, %.1f px wide less its padding (the line: %.1f); let go, none %s")
			% [none_at_rest, shown, behind, off_centre, hugs, plate_lines, line_width, none_after])


## The places whose plate shows.
func _plates_shown(wheel: DialogueWheel) -> Array[int]:
	var shown: Array[int] = []
	for index: int in wheel.slots.size():
		var plate: CanvasItem = wheel.slots[index].get_node_or_null(^"Plate") as CanvasItem
		if plate != null and plate.visible:
			shown.append(index)
	return shown


## The box the text at index may take, in the wheel's pixels.
func _text_rect(wheel: DialogueWheel, index: int) -> Rect2:
	var slot: Control = wheel.slots[index]
	var label: Label = slot.get_node(^"Text") as Label
	return Rect2(slot.position + label.position, label.size)


## What the answer at index takes as the wheel shows it now, in the wheel's pixels: its platform, and its
## plate, which holds its lines.
func _pointed_area(wheel: DialogueWheel, index: int) -> Rect2:
	var slot: Control = wheel.slots[index]
	var plate: Control = slot.get_node(^"Plate") as Control
	return slot.get_transform() * Rect2(Vector2.ZERO, slot.size).merge(Rect2(plate.position, plate.size))


## The lines of the answer at index as the wheel shows them now, in the wheel's pixels: its plate less
## Plate Padding.
func _pointed_lines(wheel: DialogueWheel, index: int) -> Rect2:
	var slot: Control = wheel.slots[index]
	var plate: Control = slot.get_node(^"Plate") as Control
	return slot.get_transform() * Rect2(plate.position + wheel.plate_padding, plate.size - wheel.plate_padding * 2.0)


## A direction of the stick that points at the answer at index.
func _aim_at(wheel: DialogueWheel, index: int) -> Vector2:
	var aims: Array[Vector2] = [Vector2.LEFT, Vector2.RIGHT, Vector2(-1.0, 1.0).normalized(), Vector2.ONE.normalized()]
	return Vector2.DOWN if index == DialogueWheel.COLUMNS and not wheel.slots[3].visible else aims[index]


func _links_shown(wheel: DialogueWheel) -> Array[Control]:
	var shown: Array[Control] = []
	for link: CanvasItem in wheel.links + [wheel.link_3_alone]:
		if link.visible:
			shown.append(link as Control)
	return shown


## The part of part's box its texture draws on, in its parent's pixels: the image's used rect, stretched
## over the box, as the wheel's drawings are.
func _drawn_rect(part: TextureRect) -> Rect2:
	var image: Image = _image_of(part)
	var to_box: Vector2 = part.size / Vector2(image.get_size())
	var used: Rect2 = Rect2(image.get_used_rect())
	return Rect2(part.position + used.position * to_box, used.size * to_box)


## How many of the drawn pixels link shows under area, both in the wheel's pixels, as it draws them:
## flipped, stretched and scaled.
func _drawn_pixels_under(area: Rect2, link: Control) -> int:
	var box: Rect2 = LinkArt.box_of(link)
	var overlap: Rect2 = box.intersection(area)
	if not overlap.has_area():
		return 0
	if not _shown.has(link.name):
		_shown[link.name] = LinkArt.shown_image(link)
	var image: Image = _shown[link.name]
	var to_image: Vector2 = Vector2(image.get_size()) / box.size
	var first: Vector2i = Vector2i(((overlap.position - box.position) * to_image).floor())
	var last: Vector2i = Vector2i(((overlap.end - box.position) * to_image).ceil()).min(image.get_size())
	var count: int = 0
	for y: int in range(first.y, last.y):
		for x: int in range(first.x, last.x):
			if image.get_pixel(x, y).a > DRAWN_ALPHA:
				count += 1
	return count


func _image_of(part: TextureRect) -> Image:
	if not _images.has(part.texture):
		var image: Image = part.texture.get_image()
		if image.is_compressed():
			image.decompress()
		_images[part.texture] = image
	return _images[part.texture]


## The height label's shown lines take, with its line spacing between them, as the label lays them out.
func _lines_height(label: Label) -> float:
	var lines: int = label.get_visible_line_count()
	var height: float = maxf(lines - 1, 0) * label.get_theme_constant(&"line_spacing")
	for line: int in lines:
		height += label.get_line_height(line)
	return height


## Whether every label, written at font_size, shows all its lines, in at most max_lines, without growing
## past box_height.
func _all_whole(labels: Array[Label], font_size: int, max_lines: int, box_height: float) -> bool:
	var whole: bool = true
	for label: Label in labels:
		label.add_theme_font_size_override(&"font_size", font_size)
		var lines: int = label.get_line_count()
		whole = (whole and lines <= max_lines and label.get_visible_line_count() == lines
				and label.get_minimum_size().y <= box_height + TOLERANCE)
	return whole


func _add_balloon() -> DialogueBalloon:
	var balloon: DialogueBalloon = BALLOON_SCENE.instantiate()
	root.add_child(balloon)
	return balloon
