class_name SaveIndicator
extends CanvasLayer

## The word in the corner of the screen that says the game was saved.

const DotsLabelScript := preload("res://scenes/screens/dots_label.gd")

## Seconds it takes to fade in, and again to fade out.
@export_range(0.0, 2.0, 0.05, "suffix:s") var fade_time: float = 0.25
## Seconds it stays on screen, so it reads even though saving is over at once.
@export_range(0.0, 10.0, 0.1, "suffix:s") var hold_time: float = 1.5
@export_range(0.1, 2.0, 0.05, "suffix:s") var dot_time: float = 0.4
@export_range(1, 6, 1) var most_dots: int = 3

var _tween: Tween = null

@onready var _label: DotsLabelScript = %Label


func _ready() -> void:
	_label.dot_time = dot_time
	_label.most_dots = most_dots
	_label.modulate.a = 0.0
	_label.set_process(false)


## Starts over if it was already showing.
func show_saved() -> void:
	if _tween != null:
		_tween.kill()
	_label.restart()
	_tween = create_tween()
	_tween.tween_property(_label, ^"modulate:a", 1.0, fade_time)
	_tween.tween_interval(hold_time)
	_tween.tween_property(_label, ^"modulate:a", 0.0, fade_time)
	_tween.tween_callback(_label.set_process.bind(false))


## True while it can be seen, for the tests.
func is_showing() -> bool:
	return _label.modulate.a > 0.0
