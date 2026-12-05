class_name SaveIndicator
extends CanvasLayer

## The word in the corner of the screen that says the game was saved.

## Seconds it takes to fade in, and again to fade out.
@export_range(0.0, 2.0, 0.05, "suffix:s") var fade_time: float = 0.25
## Seconds it stays on screen, so it reads even though saving is over at once.
@export_range(0.0, 10.0, 0.1, "suffix:s") var hold_time: float = 1.5
@export_range(0.1, 2.0, 0.05, "suffix:s") var dot_time: float = 0.4
@export_range(1, 6, 1) var most_dots: int = 3

var _tween: Tween = null
var _word: String = ""
var _shown_time: float = 0.0

@onready var _label: Label = %Label


func _ready() -> void:
	_label.modulate.a = 0.0
	_word = _label.text.rstrip(".")
	set_process(false)


func _process(delta: float) -> void:
	_shown_time += delta
	_show_dots()


## Starts over if it was already showing.
func show_saved() -> void:
	if _tween != null:
		_tween.kill()
	_shown_time = 0.0
	_show_dots()
	set_process(true)
	_tween = create_tween()
	_tween.tween_property(_label, ^"modulate:a", 1.0, fade_time)
	_tween.tween_interval(hold_time)
	_tween.tween_property(_label, ^"modulate:a", 0.0, fade_time)
	_tween.tween_callback(set_process.bind(false))


## True while it can be seen, for the tests.
func is_showing() -> bool:
	return _label.modulate.a > 0.0


func _show_dots() -> void:
	var dots: int = 1 + int(_shown_time / dot_time) % most_dots
	_label.text = _word + ".".repeat(dots)
