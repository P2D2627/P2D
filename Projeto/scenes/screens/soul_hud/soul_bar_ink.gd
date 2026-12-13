extends Node

const SETTINGS_PATH: NodePath = ^"/root/Settings"
const MOTION: StringName = &"motion"
const FILL_WIDTH: StringName = &"fill_width"
const GAIN_FROM: StringName = &"gain_from"
const TIP_GLOW: StringName = &"tip_glow"
const SWEEP_GATE: StringName = &"sweep_gate"

@export var back: ColorRect
@export var fill: ColorRect
@export var sparks: CPUParticles2D

@export_group("Gain")
@export_range(0.0, 1.0, 0.05) var tip_glow_at_top_rate: float = 0.6
@export_range(0.0, 1.0, 0.05) var still_tip_glow: float = 0.35
@export_range(0.05, 1.0, 0.05, "suffix:s") var gained_time: float = 0.3:
	set(value):
		gained_time = value
		if _soul_points != null:
			_size_the_ring()
@export_range(1, 64) var spark_amount: int = 10
@export_range(0.0, 1.0, 0.05) var spark_lightening: float = 0.5

@export_group("Sweep")
@export_range(0.0, 1.0, 0.05, "suffix:s") var sweep_fade_time: float = 0.25

var _soul_points: SoulPoints
var _settings: GameSettings
var _material: ShaderMaterial
var _widths: PackedFloat32Array = PackedFloat32Array()
var _next: int = 0
var _sweep_open: bool = true
var _sweep_gate: float = 1.0
var _sweep_fade: Tween


func _ready() -> void:
	_settings = get_node_or_null(SETTINGS_PATH) as GameSettings
	if _settings != null:
		_settings.option_changed.connect(_on_option_changed)
	set_physics_process(false)


func _physics_process(_delta: float) -> void:
	var width: float = _width()
	_widths[_next] = width
	_next = (_next + 1) % _widths.size()
	_refresh()
	if _soul_points.get_regen_rate() == 0.0 and _is_settled(width):
		set_physics_process(false)


func watch(soul_points: SoulPoints) -> void:
	_soul_points = soul_points
	_material = fill.material as ShaderMaterial
	_size_the_ring()
	soul_points.sp_changed.connect(_on_sp_changed)
	_on_option_changed("", "")


func get_tip_glow() -> float:
	return _material.get_shader_parameter(TIP_GLOW) if _material != null else 0.0


func get_gain_from() -> float:
	return _material.get_shader_parameter(GAIN_FROM) if _material != null else 0.0


func is_frozen() -> bool:
	return _material != null and _material.get_shader_parameter(MOTION) == 0.0


func get_sweep_gate() -> float:
	return _sweep_gate


func _size_the_ring() -> void:
	_widths.resize(ceili(gained_time * Engine.physics_ticks_per_second) + 1)
	_widths.fill(_width())
	_next = 0


func _refresh() -> void:
	var width: float = _width()
	var rate: float = _soul_points.get_regen_rate()
	var still: bool = _reduces_motion()
	_set_parameter(FILL_WIDTH, width)
	_set_parameter(GAIN_FROM, width if still else _widths[_next])
	_set_parameter(TIP_GLOW, _glow_for(rate, still))
	_spark(rate > 0.0 and not still, width)
	_gate_sweep(rate <= 0.0)


func _gate_sweep(open: bool) -> void:
	if open == _sweep_open:
		return
	_sweep_open = open
	if is_instance_valid(_sweep_fade):
		_sweep_fade.kill()
	_sweep_fade = create_tween()
	_sweep_fade.tween_method(_set_sweep_gate, _sweep_gate, 1.0 if open else 0.0, sweep_fade_time)


func _set_sweep_gate(value: float) -> void:
	_sweep_gate = value
	_set_parameter(SWEEP_GATE, value)


func _glow_for(rate: float, still: bool) -> float:
	if rate <= 0.0:
		return 0.0
	if still:
		return still_tip_glow
	var top_rate: float = _soul_points.stats.regen_top_per_second
	return tip_glow_at_top_rate * (clampf(rate / top_rate, 0.0, 1.0) if top_rate > 0.0 else 1.0)


func _spark(on: bool, width: float) -> void:
	sparks.position = back.position + Vector2(width, back.size.y / 2.0)
	if not on:
		sparks.emitting = false
		return
	var count: int = _settings.particle_amount(spark_amount) if _settings != null else spark_amount
	if sparks.amount != count:
		sparks.amount = count
	var tint: Color = fill.color.lightened(spark_lightening)
	if sparks.color != tint:
		sparks.color = tint
	if not sparks.emitting:
		sparks.emitting = true


func _width() -> float:
	var maximum: float = _soul_points.get_max_sp()
	var ratio: float = clampf(_soul_points.get_sp() / maximum, 0.0, 1.0) if maximum > 0.0 else 0.0
	return back.size.x * ratio


func _is_settled(width: float) -> bool:
	for sample: float in _widths:
		if sample != width:
			return false
	return true


func _reduces_motion() -> bool:
	return _settings != null and _settings.is_reduce_motion_on()


func _set_parameter(parameter: StringName, value: float) -> void:
	if _material != null:
		_material.set_shader_parameter(parameter, value)


func _on_sp_changed(_current: float, _maximum: float) -> void:
	_refresh()
	set_physics_process(true)


func _on_option_changed(_section: String, _key: String) -> void:
	if _soul_points == null:
		return
	_set_parameter(MOTION, 0.0 if _reduces_motion() else 1.0)
	_refresh()
	set_physics_process(true)
