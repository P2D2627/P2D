class_name TypingLabel
extends "res://addons/dialogue_manager/nodes/dialogue_label/dialogue_label.gd"

signal voiced(letter: String)

const Entrance := preload("res://scenes/screens/letter_entrance.gd")
const SENTENCE_ENDS: String = ".?!…"
const CLAUSE_ENDS: String = ",;:"
const CLOSING_QUOTES: String = "\"”’"
const GESTURE_END: String = ")"
const GESTURE_PATTERN: String = "\\([^)]*\\)"
const ITALIC_GESTURE_PATTERN: String = "\\[i\\]\\([^)]*\\)\\[/i\\]"
const SHOUT_PATTERN: String = "\\S+!"
const INSTANT_SPEED: float = 100000.0
const SLOWEST_PACE: float = 0.1

@export_group("Pauses")
@export_range(0.0, 1.0, 0.01, "suffix:s") var clause_pause: float = 0.22
@export_range(0.0, 1.5, 0.01, "suffix:s") var sentence_pause: float = 0.36
@export_range(0.0, 1.5, 0.01, "suffix:s") var trail_pause: float = 0.5
@export_range(0.0, 1.5, 0.01, "suffix:s") var gesture_pause: float = 0.3
@export_group("Letters")
@export_range(0.0, 0.6, 0.01, "suffix:s") var entrance_time: float = 0.18
@export_range(0.0, 60.0, 1.0, "suffix:px") var entrance_rise: float = 12.0
@export_range(0.0, 60.0, 1.0, "suffix:px") var shout_rise: float = 26.0
@export var gesture_color: Color = Color(1.0, 1.0, 1.0, 0.6)

var pace: float = 1.0:
	set(value):
		pace = maxf(value, SLOWEST_PACE)
var still: bool = false:
	set(value):
		still = value
		_entrance.still = value

var _entrance: Entrance = Entrance.new()
var _line: String = ""
var _gestures: Array[Vector2i] = []


func _ready() -> void:
	pause_at_characters = SENTENCE_ENDS + CLAUSE_ENDS + CLOSING_QUOTES + GESTURE_END
	skip_pause_at_character_if_followed_by = GESTURE_END + CLOSING_QUOTES
	install_effect(_entrance)
	spoke.connect(_on_spoke)


func _process(delta: float) -> void:
	_entrance.advance(delta)
	super(delta)


func is_in_gesture(index: int) -> bool:
	for gesture: Vector2i in _gestures:
		if index >= gesture.x and index < gesture.y:
			return true
	return false


func get_pause_after(count: int) -> float:
	if count <= 0 or count >= _line.length():
		return 0.0
	var last: String = _line[count - 1]
	var next: String = _line[count]
	if last == GESTURE_END and is_in_gesture(count - 1):
		return gesture_pause
	if is_in_gesture(count - 1) or not next.strip_edges().is_empty():
		return 0.0
	if last in CLOSING_QUOTES and count > 1 and _line[count - 2] in SENTENCE_ENDS:
		return sentence_pause
	if last == "…" or (last == "." and count > 1 and _line[count - 2] == "."):
		return trail_pause
	if last in SENTENCE_ENDS:
		return sentence_pause
	return clause_pause if last in CLAUSE_ENDS else 0.0


func _update_text() -> void:
	super()
	text = Entrance.wrap(_with_dim_gestures(text))
	_line = get_parsed_text()
	_gestures = _find_ranges(GESTURE_PATTERN)
	_entrance.time = entrance_time
	_entrance.rise = entrance_rise
	_entrance.shout_rise = shout_rise
	_entrance.begin(_find_ranges(SHOUT_PATTERN))


func _type_next(delta: float, seconds_needed: float) -> void:
	_waiting_seconds = 0.0
	seconds_per_pause_step = get_pause_after(visible_characters) / pace
	super(delta, seconds_needed)


func _get_speed(at_index: int) -> float:
	if is_in_gesture(at_index - 1):
		return INSTANT_SPEED
	return super(at_index) * pace


func _with_dim_gestures(line: String) -> String:
	var dim: String = "[color=#%s]$0[/color]" % gesture_color.to_html()
	return RegEx.create_from_string(ITALIC_GESTURE_PATTERN).sub(line, dim, true)


func _find_ranges(pattern: String) -> Array[Vector2i]:
	var ranges: Array[Vector2i] = []
	for found: RegExMatch in RegEx.create_from_string(pattern).search_all(_line):
		ranges.append(Vector2i(found.get_start(), found.get_end()))
	return ranges


func _on_spoke(letter: String, letter_index: int, _speed: float) -> void:
	_entrance.show_letter(letter_index)
	var is_sounded: bool = letter.to_upper() != letter.to_lower() or letter.is_valid_int()
	if is_sounded and not is_in_gesture(letter_index):
		voiced.emit(letter)
