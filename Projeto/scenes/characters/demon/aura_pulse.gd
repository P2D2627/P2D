class_name AuraPulse
extends Node2D

const SETTINGS_PATH: NodePath = ^"/root/Settings"

@export_range(0.5, 10.0, 0.1, "suffix:s") var period: float = 2.8
@export_range(0.0, 1.0, 0.05) var faintest: float = 0.6
@export_range(0.0, 0.3, 0.01) var swell: float = 0.06
@export_range(0.0, 1.0, 0.05) var still_strength: float = 0.8

var _time: float = 0.0
var _rest_scale: Vector2 = Vector2.ONE
var _settings: GameSettings


func _ready() -> void:
	_rest_scale = scale
	_settings = get_node_or_null(SETTINGS_PATH) as GameSettings
	_show_at(still_strength)


func _process(delta: float) -> void:
	if _settings != null and _settings.is_reduce_motion_on():
		_show_at(still_strength)
		return
	_time = fmod(_time + delta, period)
	_show_at(0.5 - 0.5 * cos(TAU * _time / period))


func _show_at(breath: float) -> void:
	self_modulate.a = lerpf(faintest, 1.0, breath)
	scale = _rest_scale * (1.0 + swell * breath)
