class_name TextScaler
extends Node

const SETTINGS_PATH: NodePath = ^"/root/Settings"
const BOTTOM_CENTRE: Vector2 = Vector2(0.5, 1.0)

@export var target: CanvasItem
@export var pivot_share: Vector2 = BOTTOM_CENTRE

var _base_scale: Vector2 = Vector2.ONE
var _settings: GameSettings
var _texts: Array[Control] = []
var _shift: Vector2 = Vector2.ZERO


func _init(item: CanvasItem = null, pivot: Vector2 = BOTTOM_CENTRE) -> void:
	name = "TextScaler"
	target = item
	pivot_share = pivot


func _ready() -> void:
	if target == null:
		target = get_parent() as CanvasItem
	assert(target is Node2D or target is Control, "TextScaler: the target must be a Node2D or a Control.")
	assert(not target.get_parent() is Container, "TextScaler: a Container would put its target's scale back.")
	_base_scale = (target as Node2D).scale if target is Node2D else (target as Control).scale
	_settings = get_node_or_null(SETTINGS_PATH) as GameSettings
	if _settings != null:
		_settings.option_changed.connect(_on_option_changed)
	var control: Control = target as Control
	if control != null:
		control.resized.connect(_place_pivot)
		_place_pivot()
	else:
		_texts = _texts_under(target)
		for text: Control in _texts:
			text.resized.connect(_apply)
	_apply()


func get_text_size() -> float:
	return _settings.get_text_size() if _settings != null else GameSettings.DEFAULT_TEXT_SIZE


func _apply() -> void:
	var scale: Vector2 = _base_scale * get_text_size()
	var item: Node2D = target as Node2D
	if item == null:
		(target as Control).scale = scale
		return
	var pivot: Vector2 = _pivot_of_texts()
	var shift: Vector2 = (Transform2D(item.rotation, _base_scale, item.skew, Vector2.ZERO) * pivot
			- Transform2D(item.rotation, scale, item.skew, Vector2.ZERO) * pivot)
	item.scale = scale
	item.position += shift - _shift
	_shift = shift


func _pivot_of_texts() -> Vector2:
	if _texts.is_empty():
		return Vector2.ZERO
	var to_local: Transform2D = (target as Node2D).get_global_transform().affine_inverse()
	var rect: Rect2 = to_local * _texts[0].get_global_transform() * Rect2(Vector2.ZERO, _texts[0].size)
	for text: Control in _texts.slice(1):
		rect = rect.merge(to_local * text.get_global_transform() * Rect2(Vector2.ZERO, text.size))
	return rect.position + rect.size * pivot_share


static func _texts_under(node: Node) -> Array[Control]:
	var texts: Array[Control] = []
	for child: Node in node.get_children():
		if child is Control:
			texts.append(child as Control)
		elif child is Node2D:
			texts.append_array(_texts_under(child))
	return texts


func _place_pivot() -> void:
	var control: Control = target as Control
	control.pivot_offset = control.size * pivot_share


func _on_option_changed(section: String, key: String) -> void:
	if section == GameSettings.SECTION_ACCESSIBILITY and key == GameSettings.TEXT_SIZE_KEY:
		_apply()
