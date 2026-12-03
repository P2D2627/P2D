class_name CharmedLook
extends Sprite2D

const SETTINGS_PATH: NodePath = ^"/root/Settings"
const MIN_SCALE: float = 0.001
const PROCESS_PRIORITY_AFTER_ANIMATION: int = 1
const MIN_DISSOLVE_SPAN: float = 0.001


class Wisp:
	var sprite: Sprite2D
	var origin: Vector2 = Vector2.ZERO
	var direction: Vector2 = Vector2.UP
	var speed: float = 0.0
	var size: float = 1.0
	var lifetime: float = 1.0
	var age: float = -1.0


@export var demon: DemonBase
@export var body_material: ShaderMaterial

@export_group("Colors")
@export var body_color: Color = Color(0.35, 0.08, 0.25)
@export var core_color: Color = Color(0.96, 0.86, 1.0)
@export var halo_color: Color = Color(0.62, 0.42, 1.0)
@export_range(0.0, 1.0, 0.05) var still_brightness: float = 0.85

@export_group("Body")
@export_range(0.0, 1.0, 0.05) var shade_floor: float = 0.35
@export_range(0.0, 2.0, 0.05) var shade_top: float = 1.0
@export_range(8.0, 120.0, 1.0, "suffix:px") var band_period: float = 30.0
@export_range(0.0, 1.0, 0.01) var band_width: float = 0.28
@export_range(0.0, 1.0, 0.05) var band_core: float = 0.4
@export_range(0.0, 1.0, 0.05) var band_strength: float = 0.85
@export_range(0.0, 120.0, 1.0, "suffix:px/s") var band_speed: float = 14.0
@export_range(0.0, 32.0, 0.5, "suffix:px") var band_wobble: float = 6.0

@export_group("Fade")
@export_range(0.25, 4.0, 0.05, "suffix:s") var dissolve_time: float = 1.5
@export_range(0.05, 1.0, 0.05, "suffix:s") var cut_time: float = 0.3
@export_range(0.0, 1.0, 0.05) var cut_noise: float = 0.35
@export_range(0.0, 0.5, 0.01) var edge_width: float = 0.06

@export_group("Wisps")
@export var wisp_material: ShaderMaterial
@export var wisp_texture: Texture2D
@export_range(0, 16, 1) var wisp_amount: int = 6
@export var wisp_gap: Vector2 = Vector2(0.12, 0.24)
@export var wisp_length: Vector2 = Vector2(16.0, 28.0)
@export var wisp_speed: Vector2 = Vector2(36.0, 64.0)
@export var wisp_lifetime: Vector2 = Vector2(0.6, 1.0)
@export_range(0.0, 60.0, 1.0, "suffix:°") var wisp_tilt: float = 18.0
@export_range(0.0, 1.0, 0.05) var wisp_spread: float = 0.8
@export_range(0.0, 1.0, 0.05) var wisp_depth: float = 0.4
@export_range(0.0, 1.0, 0.05) var wisp_thinning: float = 0.5
@export_range(1.0, 60.0, 1.0, "suffix:fps") var ink_fps: float = 20.0

var _settings: GameSettings
var _sprite: AnimatedSprite2D
var _body_material: ShaderMaterial
var _wisp_material: ShaderMaterial
var _wisps: Array[Wisp] = []
var _calm: bool = false
var _brightness: float = 1.0
var _band_time: float = 0.0
var _dissolve: float = 0.0
var _dissolve_span: float = 1.0
var _wisp_wait: float = 0.0
var _px: float = 1.0

@onready var _wisp_layer: Node2D = %Wisps


func _ready() -> void:
	_sprite = get_parent() as AnimatedSprite2D
	assert(demon != null, "CharmedLook: assign the demon it shows to Demon.")
	assert(_sprite != null, "CharmedLook: make it a child of the demon's AnimatedSprite2D.")
	assert(body_material != null, "CharmedLook: assign a ShaderMaterial with charmed_look.gdshader to Body Material.")
	assert(wisp_material != null, "CharmedLook: assign the wisps' ShaderMaterial to Wisp Material.")
	assert(wisp_texture != null, "CharmedLook: assign the wisps' quad to Wisp Texture.")
	_settings = get_node_or_null(SETTINGS_PATH) as GameSettings
	_body_material = body_material.duplicate() as ShaderMaterial
	_wisp_material = wisp_material.duplicate() as ShaderMaterial
	process_priority = PROCESS_PRIORITY_AFTER_ANIMATION
	_wisp_layer.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	demon.charm_started.connect(_start)
	_hide()
	set_process(false)


func _process(delta: float) -> void:
	_copy_frame()
	if demon.is_charmed():
		_dissolve = maxf(_dissolve, 1.0 - demon.get_charm_left() / _dissolve_span)
	else:
		_dissolve = minf(_dissolve + delta / cut_time, 1.0)
	if not _calm:
		_band_time += delta
		if _dissolve <= 0.0:
			_spawn_wisp(delta)
	var wisps_out: bool = false
	for wisp: Wisp in _wisps:
		if wisp.age >= 0.0:
			_move(wisp, delta)
			wisps_out = wisps_out or wisp.age >= 0.0
	if _dissolve >= 1.0 and not wisps_out:
		_hide()
		set_process(false)
		return
	_body_material.set_shader_parameter(&"dissolve", _dissolve)
	_body_material.set_shader_parameter(&"band_time", _band_time)


func _start() -> void:
	while _wisps.size() < wisp_amount:
		_wisps.append(_make_wisp())
	material = _body_material
	_calm = _settings != null and _settings.is_reduce_motion_on()
	var flashes: float = _settings.get_flashes() if _settings != null else 1.0
	_brightness = lerpf(still_brightness, 1.0, flashes)
	_px = 1.0 / maxf(absf(global_scale.y), MIN_SCALE)
	_dissolve_span = maxf(minf(dissolve_time, demon.get_charm_left()), MIN_DISSOLVE_SPAN)
	_dissolve = 0.0
	_band_time = 0.0
	_wisp_wait = 0.0
	centered = _sprite.centered
	offset = _sprite.offset
	flip_v = _sprite.flip_v
	_copy_frame()
	_apply_look()
	var rect: Rect2 = get_rect()
	_body_material.set_shader_parameter(&"span_px", Vector2(rect.position.y, rect.size.y) / _px)
	_body_material.set_shader_parameter(&"seed", randf())
	_body_material.set_shader_parameter(&"dissolve", _dissolve)
	_body_material.set_shader_parameter(&"band_time", _band_time)
	visible = true
	set_process(true)


func _apply_look() -> void:
	_body_material.set_shader_parameter(&"body_color", body_color)
	_body_material.set_shader_parameter(&"core_color", core_color)
	_body_material.set_shader_parameter(&"halo_color", halo_color)
	_body_material.set_shader_parameter(&"shade_floor", shade_floor)
	_body_material.set_shader_parameter(&"shade_top", shade_top)
	_body_material.set_shader_parameter(&"band_period_px", band_period)
	_body_material.set_shader_parameter(&"band_width", band_width)
	_body_material.set_shader_parameter(&"band_core", band_core)
	_body_material.set_shader_parameter(&"band_strength", band_strength)
	_body_material.set_shader_parameter(&"band_speed_px", band_speed)
	_body_material.set_shader_parameter(&"band_wobble_px", band_wobble)
	_body_material.set_shader_parameter(&"cut_noise", cut_noise)
	_body_material.set_shader_parameter(&"edge_width", edge_width)
	_body_material.set_shader_parameter(&"brightness", _brightness)
	_wisp_material.set_shader_parameter(&"ink_color", halo_color)


func _copy_frame() -> void:
	texture = _sprite.sprite_frames.get_frame_texture(_sprite.animation, _sprite.frame)
	if flip_h != _sprite.flip_h:
		flip_h = _sprite.flip_h


func _hide() -> void:
	visible = false
	for wisp: Wisp in _wisps:
		wisp.sprite.queue_free()
	_wisps.clear()


func _spawn_wisp(delta: float) -> void:
	_wisp_wait -= delta
	if _wisp_wait > 0.0:
		return
	_wisp_wait = randf_range(wisp_gap.x, wisp_gap.y)
	for wisp: Wisp in _wisps:
		if wisp.age < 0.0:
			_launch(wisp)
			return


func _launch(wisp: Wisp) -> void:
	var center: Vector2 = to_local(demon.get_box_center())
	var half: Vector2 = demon.get_half_size() * _px
	wisp.origin = center + Vector2(randf_range(-half.x, half.x) * wisp_spread,
			-half.y + randf_range(0.0, 2.0 * half.y * wisp_depth))
	wisp.direction = Vector2.UP.rotated(deg_to_rad(randf_range(-wisp_tilt, wisp_tilt)))
	wisp.speed = randf_range(wisp_speed.x, wisp_speed.y) * _px
	wisp.size = randf_range(wisp_length.x, wisp_length.y) * _px / float(wisp_texture.get_height())
	wisp.lifetime = randf_range(wisp_lifetime.x, wisp_lifetime.y)
	wisp.age = 0.0
	wisp.sprite.modulate = Color(core_color.r * _brightness, core_color.g * _brightness,
			core_color.b * _brightness)
	wisp.sprite.set_instance_shader_parameter(&"seed", randf())
	wisp.sprite.visible = true
	_move(wisp, 0.0)


func _move(wisp: Wisp, delta: float) -> void:
	wisp.age += delta
	if wisp.age >= wisp.lifetime:
		wisp.age = -1.0
		wisp.sprite.visible = false
		return
	var t: float = floorf(wisp.age * ink_fps) / ink_fps
	var share: float = t / wisp.lifetime
	wisp.sprite.position = wisp.origin + wisp.direction * wisp.speed * t
	wisp.sprite.rotation = wisp.direction.angle() + PI * 0.5
	wisp.sprite.scale = Vector2(wisp.size * (1.0 - wisp_thinning * share), wisp.size)
	wisp.sprite.set_instance_shader_parameter(&"life_share", share)


func _make_wisp() -> Wisp:
	var wisp: Wisp = Wisp.new()
	wisp.sprite = Sprite2D.new()
	wisp.sprite.texture = wisp_texture
	wisp.sprite.material = _wisp_material
	wisp.sprite.visible = false
	_wisp_layer.add_child(wisp.sprite)
	return wisp
