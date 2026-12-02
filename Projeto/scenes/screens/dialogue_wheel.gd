class_name DialogueWheel
extends Control

## The answers to a line, on up to four platforms under the dialogue box, in the order the lines give
## them: 1 top left, 2 top right, 3 bottom left, 4 bottom right. With three, the third, alone in the
## bottom row, sits in its middle, under its link. With more than four, the first three
## and the last show, so a way out the lines put last is always on the wheel; the ones between come
## in as the ones before are asked and hidden (ADR 0079). Each text sits centred above its platform, in
## both rows, as the art was drawn, all at one size (ADR 0078). Each place has its own
## link, a branch of the ornament under the box that points towards it; the top ones stop short of
## their platforms, moved out to make room for the texts. The third's comes in two drawings: with
## four answers, a branch drawn to join the fourth's; with three, a straight stem down to the middle.
## Everything is drawn white with a black outline, to read on any background.
## The player holds the left stick, or the movement keys, towards one and confirms with Next Action,
## as the X on a PS5 pad; the mouse does nothing here. Left alone, the stick back in the middle,
## nothing is pointed at and Next Action does nothing, so a stray press never answers. Pointing:
## left or right alone picks the top row, down and a side the bottom one, and, with three answers,
## down alone or with either side the third, the only one below. The answer pointed at grows, about its centre, and its
## platform and link show inverted, the link drawn over the other links, and a soft dark shadow, with
## no edge, shows behind its text. Its text keeps the white with a black outline of the others: inverted, black text
## read worse against the level behind. The whole wheel hangs behind the dialogue box. The wheel never
## suggests an answer. It only shows and says which was chosen; the balloon goes on from there.

## He confirmed the answer response.
signal response_selected(response: DialogueResponse)
## He pointed at another answer, by its index; the stick back in the middle, pointing at nothing,
## says nothing. The balloon answers it with the menus' click and pulse (#284).
signal pointed(index: int)

## How many answers the wheel has room for; with more, the last takes the last place.
const SLOTS: int = 4
## Answers per row.
const COLUMNS: int = 2
## How far apart, in the mist's noise, one place's plate reads from the next.
const MIST_SEED_STEP: Vector2 = Vector2(37.1, 19.7)
## The autoload with the player's options.
const SETTINGS_PATH: NodePath = ^"/root/Settings"

## Confirms the answer pointed at.
@export var next_action: StringName = &"ui_accept"
@export_group("Aim")
@export var aim_left: StringName = &"move_left"
@export var aim_right: StringName = &"move_right"
@export var aim_up: StringName = &"move_up"
@export var aim_down: StringName = &"move_down"
## How far the stick goes before it points, from 0 (resting) to 1 (all the way).
@export_range(0.1, 0.9, 0.05) var aim_deadzone: float = 0.5
## How much of the stick's push must go along an axis for that axis to count, as a part of its
## length: under this, pushing left with a little down is still just left.
@export_range(0.1, 0.7, 0.01) var aim_axis_share: float = 0.38
## How much further back the stick must come before the answer pointed at lets go, as a part of its
## length: past the deadzone's edge or the line between two answers. Without it, a stick resting on
## a line flips the answer each frame, and the highlight, the click and the pulse with it (#284).
@export_range(0.0, 0.3, 0.01) var aim_release_margin: float = 0.12
@export_group("Text")
## The answers' text size, one for all on show: the largest at which every one fits its box in Max
## Text Lines lines.
@export_range(12, 48, 1, "suffix:px") var max_font_size: int = 26
## The smallest it may shrink to; below this, the text is cut with an ellipsis.
@export_range(12, 48, 1, "suffix:px") var min_font_size: int = 18
@export_range(1, 4, 1) var max_text_lines: int = 2
## The answers' typeface, set on every answer's text.
@export var answer_font: Font
@export_group("Pointing")
## How much the answer pointed at grows, platform and text, about its centre.
@export_range(1.0, 1.3, 0.01) var pointed_scale: float = 1.1
## Seconds an answer takes to grow when pointed at, or to shrink back.
@export_range(0.0, 0.3, 0.01, "suffix:s") var grow_time: float = 0.08
## What shows behind the text of the answer pointed at, hugging its lines: a sign besides the growing,
## which also lifts the text off the level behind. A dark mist with no edge, drawn by this shader
## (soft_shadow.gdshader): Plate Darkness all over the plate, thinning out as smoke up to Plate Feather
## past it. With none, the plate is a plain box, Plate Darkness all over.
@export var plate_shader: Shader
## Room the plate leaves around the text's lines, in pixels.
@export var plate_padding: Vector2 = Vector2(18.0, 6.0)
## How dark the plate is, all over it, under the text's lines and Plate Padding.
@export_range(0.0, 1.0, 0.05) var plate_darkness: float = 0.7
## The furthest the mist reaches past the plate, in pixels: it has no edge, only this fade.
@export_range(0.0, 100.0, 1.0, "suffix:px") var plate_feather: float = 56.0
## How round the plate's dark core is at its corners, in pixels: at most as round as still holds the
## corners of the text's lines (with the padding now, 38.7 px). A one-line plate has half circles for ends.
@export_range(0.0, 64.0, 1.0, "suffix:px") var plate_corner: float = 64.0
## The width of the mist's puffs, in pixels.
@export_range(4.0, 200.0, 1.0, "suffix:px") var plate_grain: float = 70.0
## How uneven the mist's outline is, from 0, an even fade all round, to 1: how far it swells out where
## the mist is thick and how much it wavers.
@export_range(0.0, 1.0, 0.05) var plate_ragged: float = 1.0
## How fast the mist's puffs drift, curling as they rise up and to the left: at about 1.4 pixels per
## second of play for each unit (11.2 at 8; the shader's RISE). 0 holds them still, as the player's
## Reduce motion option on or Background motion option off do.
@export_range(0.0, 60.0, 1.0) var plate_drift: float = 8.0
@export_group("Parts")
## The four places, in answer order; each holds a Platform and a Text.
@export var slots: Array[Control] = []
## The link pointing towards each place when all four show, in the same order; the third's and the
## fourth's are drawn to join each other.
@export var links: Array[CanvasItem] = []
## The third place's link when it is the last: a straight stem down from the ornament. The third then
## sits centred under it, in the middle of the bottom row. A nine-patch scaled as the other links' art,
## so only its straight part stretches and its tip keeps the art's shape; a negative scale flips it.
@export var link_3_alone: Control
## What every drawing of the wheel is drawn with; each gets its own copy, to light on its own.
@export var art_material: ShaderMaterial

## The answers on show, as the dialogue line gives them, less the ones not allowed, as the questions
## already asked.
var responses: Array = []:
	set(value):
		responses = value.filter(func(response: DialogueResponse) -> bool: return response.is_allowed)
		if is_node_ready():
			_build()
## The index of the answer pointed at, or -1 while nothing is.
var selected: int = -1

## The answers on the places, in their order: all of responses, or, with more than the places, the
## first ones and the last.
var _shown: Array = []
var _count: int = 0
## The grow or shrink each place is going through, if any, and the size it goes to.
var _growths: Dictionary[Control, Tween] = {}
var _grow_targets: Dictionary[Control, float] = {}
## Each place's plate, in the places' order.
var _plates: Array[Control] = []
## Each plate's mist, in the places' order; null with no Plate Shader.
var _mists: Array[ShaderMaterial] = []
## The seconds of play a plate has shown, the mist's own clock: it stops with the game, where the
## shader's TIME would run through the pause.
var _mist_time: float = 0.0
## Where each place sits in the scene, in the places' order: its own place, as with four answers.
var _own_places: Array[Vector2] = []
## The autoload Settings, with the player's motion options; null without it, as in a scene run alone.
var _settings: GameSettings


func _ready() -> void:
	_settings = get_node_or_null(SETTINGS_PATH) as GameSettings
	for part: CanvasItem in _drawings():
		part.material = art_material.duplicate()
	for slot: Control in slots:
		_own_places.append(slot.position)
		slot.pivot_offset = slot.size / 2.0
		var label: Label = slot.get_node(^"Text") as Label
		label.max_lines_visible = max_text_lines
		if answer_font != null:
			label.add_theme_font_override(&"font", answer_font)
		_plates.append(_add_plate(slot))
	_build()


func _process(delta: float) -> void:
	if not is_visible_in_tree() or _count == 0:
		return
	point(Input.get_vector(aim_left, aim_right, aim_up, aim_down))
	if selected >= 0 and _mists[selected] != null:
		if not _holds_mist_still():
			_mist_time += delta
		# Told even while the clock holds: an answer pointed at again takes the clock's phase, hidden
		# until then, and so runs on from there once the clock runs again, with no jump.
		_mists[selected].set_shader_parameter(&"phase", _mist_time)


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or _count == 0 or selected < 0:
		return
	if event.is_action_pressed(next_action) and not event.is_echo():
		get_viewport().set_input_as_handled()
		response_selected.emit(_shown[selected])


## Points where aim goes, a direction like the stick's, as it is now: in the middle, or towards no
## answer, nothing is pointed at. The answer pointed at holds while aim is still within its Aim
## Release Margin.
func point(aim: Vector2) -> void:
	var index: int = answer_towards(aim)
	if index != selected and selected >= 0 and _still_towards(aim, selected):
		return
	if index != selected:
		selected = index
		_refresh()
		if index >= 0:
			pointed.emit(index)


## The answer aim points at, or -1. Up alone, or towards an empty place, points at none. With three
## answers, the lower half points at the third, which sits alone in the middle of the bottom row.
func answer_towards(aim: Vector2) -> int:
	if aim.length() < aim_deadzone:
		return -1
	var share: float = aim.length() * aim_axis_share
	var row: int = 1 if aim.y > share else 0
	if row == 1 and _count == COLUMNS + 1:
		return COLUMNS
	var index: int = -1
	if aim.x < -share:
		index = row * COLUMNS
	elif aim.x > share:
		index = row * COLUMNS + 1
	return index if index < _count else -1


## Confirms the answer pointed at, as Next Action does; nothing if none is.
func confirm() -> void:
	if selected >= 0 and selected < _count:
		response_selected.emit(_shown[selected])


## The rect all the places and their texts take on the screen, shown or not, each at its own place and
## at rest, never grown by pointing: what stays clear of the answers does not depend on how many there
## are, nor on which is pointed at.
func get_slots_rect() -> Rect2:
	var rect: Rect2 = Rect2()
	for index: int in slots.size():
		var slot: Control = slots[index]
		var text: Control = slot.get_node(^"Text") as Control
		var place: Vector2 = _own_places[index] if index < _own_places.size() else slot.position
		var area: Rect2 = Rect2(place, slot.size).merge(Rect2(place + text.position, text.size))
		rect = area if index == 0 else rect.merge(area)
	return get_global_transform() * rect


## Whether aim still points at index with the margin in its favour: answer_towards' rules, with the
## deadzone and each line moved back by Aim Release Margin.
func _still_towards(aim: Vector2, index: int) -> bool:
	var length: float = aim.length()
	if length < aim_deadzone - aim_release_margin:
		return false
	var share: float = length * aim_axis_share
	var slack: float = length * aim_release_margin
	var row_held: bool = aim.y > share - slack if index >= COLUMNS else aim.y <= share + slack
	var column_held: bool
	if index == COLUMNS and _count == COLUMNS + 1:
		column_held = true
	elif index % COLUMNS == 0:
		column_held = aim.x < -share + slack
	else:
		column_held = aim.x > share - slack
	return row_held and column_held


func _build() -> void:
	var room: int = mini(slots.size(), SLOTS)
	_shown = responses.duplicate()
	if _shown.size() > room and room > 0:
		_shown = responses.slice(0, room - 1)
		_shown.append(responses.back())
	_count = mini(_shown.size(), room)
	var labels: Array[Label] = []
	for i: int in slots.size():
		var shown: bool = i < _count
		slots[i].visible = shown
		if shown:
			var label: Label = slots[i].get_node(^"Text") as Label
			label.text = (_shown[i] as DialogueResponse).text
			labels.append(label)
	_fit_texts(labels)
	for i: int in links.size():
		links[i].visible = i < _count and not (i == COLUMNS and _count == COLUMNS + 1)
	link_3_alone.visible = _count == COLUMNS + 1
	_place_the_third()
	# New answers come in at their size, never shrinking from the last pointed at.
	for slot: Control in slots:
		_grow(slot, 1.0, true)
	selected = -1
	_refresh()


## Puts the third place centred under its link when it is the last, in the middle of the bottom row,
## and back at its own place when the fourth shows beside it.
func _place_the_third() -> void:
	if slots.size() <= COLUMNS or _own_places.size() <= COLUMNS:
		return
	var third: Control = slots[COLUMNS]
	if _count == COLUMNS + 1:
		var stem: Rect2 = link_3_alone.get_transform() * Rect2(Vector2.ZERO, link_3_alone.size)
		third.position = Vector2(stem.get_center().x - third.size.x / 2.0, _own_places[COLUMNS].y)
	else:
		third.position = _own_places[COLUMNS]


## Writes every label, in the places' order, at one size: the largest at which each fits its box, in
## width and height, in Max Text Lines lines, down to Min Font Size. One size, so no answer looks less
## than the others; the box's height, so the wheel ends where its boxes do and the talk's shot can
## count on it. Then fits each plate to its label's lines.
func _fit_texts(labels: Array[Label]) -> void:
	var font_size: int = max_font_size
	for label: Label in labels:
		while font_size > min_font_size and (_lines_at(label, font_size) > max_text_lines
				or _text_block(label, font_size).y > label.size.y):
			font_size -= 1
	for i: int in labels.size():
		labels[i].add_theme_font_size_override(&"font_size", font_size)
		_fit_plate(_plates[i], labels[i], font_size)


## How many lines label's text takes across its box at font_size.
func _lines_at(label: Label, font_size: int) -> int:
	var font: Font = label.get_theme_font(&"font")
	return roundi(font.get_multiline_string_size(label.text, HORIZONTAL_ALIGNMENT_CENTER, label.size.x,
			font_size, -1, _breaks_of(label)).y / font.get_height(font_size))


## Where label breaks its lines, as its Autowrap Mode and Autowrap Trim Flags have it, so the wheel
## measures the lines the label draws: smart wrapping also breaks inside a word wider than the box.
static func _breaks_of(label: Label) -> int:
	var breaks: int = TextServer.BREAK_MANDATORY | label.autowrap_trim_flags
	match label.autowrap_mode:
		TextServer.AUTOWRAP_WORD_SMART:
			breaks |= TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
		TextServer.AUTOWRAP_WORD:
			breaks |= TextServer.BREAK_WORD_BOUND
		TextServer.AUTOWRAP_ARBITRARY:
			breaks |= TextServer.BREAK_GRAPHEME_BOUND
	return breaks


## A hidden plate on slot, behind its platform and its text. The plate holds the text's lines and
## draws nothing itself; its Shadow, Plate Feather bigger on every side, draws it.
func _add_plate(slot: Control) -> Control:
	var plate: Control = Control.new()
	plate.name = "Plate"
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shadow: ColorRect = ColorRect.new()
	shadow.name = "Shadow"
	shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var material: ShaderMaterial = null
	if plate_shader != null:
		material = ShaderMaterial.new()
		material.shader = plate_shader
		# Each place reads the mist's noise somewhere else, so no two answers look alike.
		material.set_shader_parameter(&"seed", MIST_SEED_STEP * float(_plates.size() + 1))
		material.set_shader_parameter(&"phase", _mist_time)
		shadow.material = material
	_mists.append(material)
	plate.add_child(shadow)
	plate.hide()
	slot.add_child(plate)
	slot.move_child(plate, 0)
	return plate


## The room label's text takes in its box at font_size, in up to Max Text Lines lines: its widest
## line, and its lines' height with the label's line spacing between them.
func _text_block(label: Label, font_size: int) -> Vector2:
	var font: Font = label.get_theme_font(&"font")
	var block: Vector2 = font.get_multiline_string_size(label.text, HORIZONTAL_ALIGNMENT_CENTER, label.size.x,
			font_size, max_text_lines, _breaks_of(label))
	var lines: int = roundi(block.y / font.get_height(font_size))
	return Vector2(block.x, block.y + maxi(lines - 1, 0) * label.get_theme_constant(&"line_spacing"))


## Puts plate behind label's lines at font_size, Plate Padding around them, where the label's
## alignment puts them, and its shadow Plate Feather past it on every side, with the plate settings as
## they are now, so a value tuned in Remote moves the rect and the fade together. With no shader, the
## shadow is a plain box over the plate alone, never the ColorRect's own white.
func _fit_plate(plate: Control, label: Label, font_size: int) -> void:
	var lines: Vector2 = _text_block(label, font_size)
	var top: float = label.position.y
	if label.vertical_alignment == VERTICAL_ALIGNMENT_BOTTOM:
		top += label.size.y - lines.y
	plate.position = Vector2(label.position.x + (label.size.x - lines.x) / 2.0, top) - plate_padding
	plate.size = lines + plate_padding * 2.0
	var shadow: ColorRect = plate.get_node(^"Shadow") as ColorRect
	var material: ShaderMaterial = shadow.material as ShaderMaterial
	var feather: float = plate_feather if material != null else 0.0
	shadow.position = -Vector2.ONE * feather
	shadow.size = plate.size + Vector2.ONE * feather * 2.0
	shadow.color = Color(Color.BLACK, plate_darkness)
	if material != null:
		material.set_shader_parameter(&"size", shadow.size)
		material.set_shader_parameter(&"feather", plate_feather)
		material.set_shader_parameter(&"darkness", plate_darkness)
		material.set_shader_parameter(&"corner", minf(plate_corner, _roundest_corner()))
		material.set_shader_parameter(&"grain", plate_grain)
		material.set_shader_parameter(&"ragged", plate_ragged)
		material.set_shader_parameter(&"drift", plate_drift)


## The roundest the plate's corners can be and still hold the corners of the text's lines, which sit
## Plate Padding in from them: a corner of this radius passes through them (x + y + √(2xy)), so the
## mist under the text is never less than Plate Darkness.
func _roundest_corner() -> float:
	return plate_padding.x + plate_padding.y + sqrt(2.0 * plate_padding.x * plate_padding.y)


## Whether the drawing part shows lit, as the wheel shows it now.
func is_lit(part: CanvasItem) -> bool:
	return (part.material as ShaderMaterial).get_shader_parameter(&"lit") == true


## The link the answer at index hangs from, as the wheel shows it now.
func link_of(index: int) -> CanvasItem:
	return link_3_alone if index == COLUMNS and _count == COLUMNS + 1 else links[index]


func _drawings() -> Array[CanvasItem]:
	var drawings: Array[CanvasItem] = []
	drawings.append_array(links)
	drawings.append(link_3_alone)
	for slot: Control in slots:
		drawings.append(slot.get_node(^"Platform") as CanvasItem)
	return drawings


func _light(part: CanvasItem, lit: bool) -> void:
	(part.material as ShaderMaterial).set_shader_parameter(&"lit", lit)


## Draws link over the other links, so a stem two links share shows lit. It moves among the wheel's
## children rather than up in z, which would put it over the box the wheel hangs behind.
func _bring_forward(link: CanvasItem) -> void:
	var last: int = link_3_alone.get_index()
	for other: CanvasItem in links:
		last = maxi(last, other.get_index())
	move_child(link, last)


func _refresh() -> void:
	for link: CanvasItem in links:
		_light(link, false)
	_light(link_3_alone, false)
	if selected >= 0:
		_light(link_of(selected), true)
		_bring_forward(link_of(selected))
	for i: int in slots.size():
		var on: bool = i == selected
		_light(slots[i].get_node(^"Platform") as CanvasItem, on)
		_plates[i].visible = on
		_grow(slots[i], pointed_scale if on else 1.0)


## Takes slot to factor times its size, over Grow Time, or at once when told to or when not in the
## tree. A slot already growing towards factor goes on as it was.
func _grow(slot: Control, factor: float, at_once: bool = false) -> void:
	var running: Tween = _growths.get(slot)
	if running != null and running.is_valid():
		if not at_once and is_equal_approx(_grow_targets.get(slot, 1.0), factor):
			return
		running.kill()
	_growths.erase(slot)
	_grow_targets[slot] = factor
	var target: Vector2 = Vector2.ONE * factor
	if at_once or grow_time <= 0.0 or not is_inside_tree():
		slot.scale = target
	elif not slot.scale.is_equal_approx(target):
		var tween: Tween = create_tween()
		tween.tween_property(slot, ^"scale", target, grow_time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_growths[slot] = tween


## True if the player asked for less motion, with Reduce motion on or Background motion off: the mist then
## holds as it is, still as dark under the text. Read at each use, so a change in the pause counts at once.
func _holds_mist_still() -> bool:
	return _settings != null and (_settings.is_reduce_motion_on() or not _settings.is_background_motion_on())
