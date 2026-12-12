extends Node

const SETTINGS_PATH: NodePath = ^"/root/Settings"
const JOLT_STEPS: float = 3.0
const FILL_EDGE: StringName = &"fill_edge"

@export var soul_hud: CanvasLayer
@export var back: ColorRect
@export var fill: ColorRect
@export var trail: ColorRect
@export var glint: ColorRect
@export var burst: CPUParticles2D
@export var tip_burst: CPUParticles2D
@export var trail_burn: ShaderMaterial

@export_group("Hit")
@export_range(0.34, 2.0, 0.01, "suffix:s") var hit_gap: float = 0.4
@export_range(0.0, 2.0, 0.05, "suffix:s") var trail_hold: float = 0.4
@export_range(0.05, 2.0, 0.05, "suffix:s") var trail_drain: float = 0.4
@export var flash_color: Color = Color(1.8, 1.8, 1.8)
@export_range(0.02, 0.5, 0.01, "suffix:s") var flash_time: float = 0.12
@export_range(0.0, 20.0, 0.5, "suffix:px") var jolt_distance: float = 5.0
@export_range(0.05, 0.5, 0.01, "suffix:s") var jolt_time: float = 0.15
@export_range(0.0, 1.0, 0.05) var jolt_rebound: float = 0.5
@export_range(1, 64) var burst_amount: int = 4

@export_group("Low")
@export var low_color: Color = Color("1a86a6")
@export_range(0.0, 0.1, 0.01) var low_dip: float = 0.08
@export_range(0.2, 3.0, 0.1, "suffix:Hz") var low_rate: float = 1.0

@export_group("Full")
@export_range(0.1, 1.0, 0.05, "suffix:s") var glint_time: float = 0.3
@export_range(1, 64) var tip_burst_amount: int = 10

var _soul_points: SoulPoints
var _settings: GameSettings
var _normal_color: Color
var _was_full: bool = true
var _burning: bool = false
var _next_flash_frame: int = 0
var _trail_tween: Tween
var _flash: Tween
var _jolt: Tween
var _pulse: Tween
var _sweep: Tween


func _ready() -> void:
	_settings = get_node_or_null(SETTINGS_PATH) as GameSettings
	if _settings != null:
		_settings.option_changed.connect(_on_option_changed)


func watch(soul_points: SoulPoints) -> void:
	_soul_points = soul_points
	_normal_color = fill.color
	trail.size.x = fill.size.x
	glint.hide()
	_was_full = soul_points.get_sp() >= soul_points.get_max_sp()
	soul_points.damaged.connect(_on_damaged)
	soul_points.sp_changed.connect(_on_sp_changed)
	soul_points.low_changed.connect(_on_low_changed)
	fill.resized.connect(_on_fill_resized)
	_on_low_changed(soul_points.is_low())
	_on_fill_resized()


func reduces_motion() -> bool:
	return _settings != null and _settings.is_reduce_motion_on()


func flash_strength() -> float:
	return _settings.get_flashes() if _settings != null else GameSettings.DEFAULT_FLASHES


func claim_flash() -> bool:
	var frame: int = Engine.get_physics_frames()
	if frame < _next_flash_frame:
		return false
	_next_flash_frame = frame + ceili(hit_gap * Engine.physics_ticks_per_second)
	return true


func emit_from(particles: CPUParticles2D, amount: int) -> void:
	var count: int = _settings.particle_amount(amount) if _settings != null else amount
	if particles.amount != count:
		particles.amount = count
	particles.restart()


func _ratio() -> float:
	var maximum: float = _soul_points.get_max_sp()
	return clampf(_soul_points.get_sp() / maximum, 0.0, 1.0) if maximum > 0.0 else 0.0


func _on_damaged(_amount: float) -> void:
	var before: float = fill.size.x
	var after: float = back.size.x * _ratio()
	var bar_lost: bool = after < before and not is_equal_approx(after, before)
	if bar_lost:
		trail.size.x = maxf(trail.size.x, before)
		_drain_trail(after)
	if not claim_flash():
		return
	if bar_lost:
		_flash_fill()
	if reduces_motion():
		return
	_jolt_layer()
	if bar_lost:
		_burst_between(after, before)


func _drain_trail(to: float) -> void:
	if is_instance_valid(_trail_tween):
		_trail_tween.kill()
	_burn_trail(false)
	_trail_tween = create_tween()
	_trail_tween.tween_interval(trail_hold)
	_trail_tween.tween_callback(_burn_trail.bind(true))
	_trail_tween.tween_property(trail, ^"size:x", to, trail_drain).set_trans(Tween.TRANS_SINE) \
			.set_ease(Tween.EASE_IN_OUT)
	_trail_tween.tween_callback(_burn_trail.bind(false))


func _burn_trail(on: bool) -> void:
	_burning = on
	_show_burn()


func _show_burn() -> void:
	trail.material = trail_burn if _burning and not reduces_motion() else null


func _flash_fill() -> void:
	if is_instance_valid(_flash):
		_flash.kill()
	fill.modulate = flash_color
	_flash = create_tween()
	_flash.tween_property(fill, ^"modulate", Color.WHITE, flash_time)


func _jolt_layer() -> void:
	if is_instance_valid(_jolt):
		_jolt.kill()
	var step: float = jolt_time / JOLT_STEPS
	_jolt = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_jolt.tween_property(soul_hud, ^"offset", Vector2(jolt_distance, 0.0), step)
	_jolt.tween_property(soul_hud, ^"offset", Vector2(-jolt_distance * jolt_rebound, 0.0), step)
	_jolt.tween_property(soul_hud, ^"offset", Vector2.ZERO, step)


func _burst_between(from_x: float, to_x: float) -> void:
	var width: float = to_x - from_x
	if width <= 0.0:
		return
	burst.position = back.position + Vector2(from_x + width / 2.0, back.size.y / 2.0)
	burst.emission_rect_extents = Vector2(width / 2.0, back.size.y / 2.0)
	emit_from(burst, burst_amount)


func _on_sp_changed(current: float, maximum: float) -> void:
	var full: bool = current >= maximum
	if full and not _was_full:
		_glint()
	_was_full = full


func _glint() -> void:
	if reduces_motion():
		if claim_flash():
			_flash_fill()
		return
	if is_instance_valid(_sweep):
		_sweep.kill()
	glint.size.y = back.size.y
	glint.position = back.position
	glint.show()
	_sweep = create_tween()
	_sweep.tween_property(glint, ^"position:x", back.position.x + back.size.x - glint.size.x, glint_time)
	_sweep.tween_callback(glint.hide)
	tip_burst.position = back.position + Vector2(back.size.x, back.size.y / 2.0)
	emit_from(tip_burst, tip_burst_amount)


func _on_fill_resized() -> void:
	if trail_burn != null:
		trail_burn.set_shader_parameter(FILL_EDGE, fill.position.x + fill.size.x - trail.position.x)


func _on_low_changed(is_low: bool) -> void:
	fill.color = low_color if is_low else _normal_color
	_refresh_pulse()


func _refresh_pulse() -> void:
	if is_instance_valid(_pulse):
		_pulse.kill()
	fill.self_modulate = Color.WHITE
	if _soul_points == null or not _soul_points.is_low() or reduces_motion():
		return
	var half: float = 1.0 / low_rate / 2.0
	_pulse = create_tween().set_loops().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_pulse.tween_property(fill, ^"self_modulate", Color.WHITE.darkened(low_dip), half)
	_pulse.tween_property(fill, ^"self_modulate", Color.WHITE, half)


func _on_option_changed(_section: String, _key: String) -> void:
	_show_burn()
	_refresh_pulse()
