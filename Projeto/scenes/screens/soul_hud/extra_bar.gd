extends Control

## The extra SP from eating a demon, apart from the soul bar and at its scale: shown only while there are any.

## What is left, and what is spent, in the glutton's orange ramp.
@export var lit_color: Color = Color("ff8949")
@export var spent_color: Color = Color("311104")
## Px of gap between the soul bar's end and this bar, so their frames do not touch.
@export_range(0.0, 200.0, 1.0, "suffix:px") var gap: float = 90.0

@onready var _back: ColorRect = $Back
@onready var _fill: ColorRect = $Fill


func _ready() -> void:
	position.x += gap
	_back.color = spent_color
	_fill.color = lit_color
	hide()


## Follows soul_points' extra SP, as long as the soul bar's bar_width is for its Max SP.
func watch(soul_points: SoulPoints, bar_width: float) -> void:
	var stats: SoulPointsStats = soul_points.stats
	size.x = bar_width * stats.extra_max / stats.max_sp if stats.max_sp > 0.0 else 0.0
	_back.size = size
	_fill.size.y = size.y
	soul_points.extra_changed.connect(_on_extra_changed)
	_on_extra_changed(soul_points.get_extra(), stats.extra_max)


## The share of it still lit, from 0 to 1.
func get_fill_ratio() -> float:
	return _fill.size.x / size.x if size.x > 0.0 else 0.0


func _on_extra_changed(current: float, maximum: float) -> void:
	visible = current > 0.0
	_fill.size.x = size.x * clampf(current / maximum, 0.0, 1.0) if maximum > 0.0 else 0.0
	# The soul bar's ink, at this bar's width: it boils as far as the fill goes.
	var ink := _fill.material as ShaderMaterial
	if ink != null:
		ink.set_shader_parameter(&"fill_width", _fill.size.x)
		ink.set_shader_parameter(&"gain_from", _fill.size.x)
