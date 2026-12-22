class_name TalkingPortrait
extends Node

const REST: float = 0.001

@export var pictures: Array[Control] = []
@export_range(0.0, 0.2, 0.005) var stretch: float = 0.035
@export_range(0.05, 1.0, 0.01, "suffix:s") var beat_time: float = 0.3
@export_range(0.0, 0.5, 0.01, "suffix:s") var hold_time: float = 0.12
@export_range(1.0, 40.0, 0.5) var sharpness: float = 14.0

var still: bool = false

var _left: float = 0.0
var _strength: float = 0.0
var _phase: float = 0.0


func _process(delta: float) -> void:
	_left = maxf(_left - delta, 0.0)
	var goal: float = 1.0 if _left > 0.0 and not still else 0.0
	if goal == 0.0 and _strength == 0.0:
		return
	_strength = lerpf(_strength, goal, 1.0 - exp(-sharpness * delta))
	if goal == 0.0 and _strength < REST:
		_strength = 0.0
		_phase = 0.0
	_phase = fmod(_phase + delta / beat_time, 1.0)
	_stretch_to(1.0 + stretch * _strength * (1.0 - cos(TAU * _phase)) / 2.0)


func beat() -> void:
	_left = hold_time


func _stretch_to(height: float) -> void:
	for picture: Control in pictures:
		picture.pivot_offset = Vector2(picture.size.x / 2.0, picture.size.y)
		picture.scale.y = height
