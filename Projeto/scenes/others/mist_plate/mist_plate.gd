class_name MistPlate
extends MarginContainer

const SETTINGS_PATH: NodePath = ^"/root/Settings"

@export var shader: Shader
@export_group("Mist")
@export_range(0.0, 1.0, 0.05) var darkness: float = 0.7:
	set(value):
		darkness = value
		_tell(&"darkness", darkness)
@export_range(0.0, 100.0, 1.0, "suffix:px") var feather: float = 56.0:
	set(value):
		feather = value
		_fit_mist()
@export_range(0.0, 64.0, 1.0, "suffix:px") var corner: float = 64.0:
	set(value):
		corner = value
		_tell(&"corner", corner)
@export_range(4.0, 200.0, 1.0, "suffix:px") var grain: float = 70.0:
	set(value):
		grain = value
		_tell(&"grain", grain)
@export_range(0.0, 1.0, 0.05) var ragged: float = 1.0:
	set(value):
		ragged = value
		_tell(&"ragged", ragged)
@export_range(0.0, 60.0, 1.0, "suffix:px/s") var drift: float = 8.0:
	set(value):
		drift = value
		_tell(&"drift", drift)
@export var noise_seed: Vector2 = Vector2.ZERO:
	set(value):
		noise_seed = value
		_tell(&"seed", noise_seed)

var _mist: ColorRect
var _material: ShaderMaterial
var _phase: float = 0.0
var _settings: GameSettings


func _ready() -> void:
	assert(shader != null, "MistPlate: assign the mist's shader to Shader.")
	_settings = get_node_or_null(SETTINGS_PATH) as GameSettings
	_material = ShaderMaterial.new()
	_material.shader = shader
	_mist = ColorRect.new()
	_mist.name = "Mist"
	_mist.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mist.light_mask = 0
	_mist.material = _material
	add_child(_mist, false, Node.INTERNAL_MODE_FRONT)
	resized.connect(_fit_mist)
	sort_children.connect(_fit_mist)
	_tell(&"darkness", darkness)
	_tell(&"corner", corner)
	_tell(&"grain", grain)
	_tell(&"ragged", ragged)
	_tell(&"drift", drift)
	_tell(&"seed", noise_seed)
	_tell(&"phase", _phase)
	_fit_mist()


func _process(delta: float) -> void:
	if not is_visible_in_tree() or _holds_still():
		return
	_phase += delta
	_material.set_shader_parameter(&"phase", _phase)


func get_mist() -> ColorRect:
	return _mist


func get_core_color() -> Color:
	return Color(Color.BLACK, darkness)


func _tell(parameter: StringName, value: Variant) -> void:
	if _material != null:
		_material.set_shader_parameter(parameter, value)


func _fit_mist() -> void:
	if _mist == null:
		return
	_mist.position = -Vector2.ONE * feather
	_mist.size = size + Vector2.ONE * feather * 2.0
	_material.set_shader_parameter(&"feather", feather)
	_material.set_shader_parameter(&"size", _mist.size)


func _holds_still() -> bool:
	return _settings != null and (_settings.is_reduce_motion_on() or not _settings.is_background_motion_on())
