class_name BrightnessCalibration
extends Control

const SETTINGS_PATH: NodePath = ^"/root/Settings"
const ROOM_PATH: String = "res://assets/sprites/backgrounds/level1_cave_map.png"
const ABOVE_THE_MENU_HAZE: int = 2
const CROSS_SHARES: Array[float] = [1.0 / 3.0, 2.0 / 3.0]
const ARM_SPAN: float = 0.7
const ARM_DROP: float = 0.22

@export var panel_size: Vector2 = Vector2(560.0, 150.0)
@export var room_centre: Vector2 = Vector2(1825.0, 1100.0)
@export_range(16.0, 2226.0, 1.0, "suffix:px") var room_width: float = 480.0
@export_range(0.0, 1.0, 0.01) var detail_value: float = 0.3
@export_range(0.0, 1.0, 0.01) var shadow_value: float = 0.12
@export_range(0.05, 0.5, 0.01) var cross_share: float = 0.6
@export_range(0.05, 0.5, 0.01) var bar_share: float = 0.22

var _settings: GameSettings
var _room: Texture2D


func _ready() -> void:
	custom_minimum_size = panel_size
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = ABOVE_THE_MENU_HAZE
	_settings = get_node_or_null(SETTINGS_PATH) as GameSettings
	if _settings != null:
		_settings.option_changed.connect(_on_option_changed)


func _draw() -> void:
	if _room == null:
		_room = load(ROOM_PATH) as Texture2D
		if _room == null:
			return
	var half: Vector2 = Vector2(size.x / 2.0, size.y)
	draw_texture_rect_region(_room, Rect2(Vector2.ZERO, half), _room_region(half), get_darkness())
	draw_rect(Rect2(Vector2(half.x, 0.0), half), get_patch_color())
	var centres: Array[Vector2] = get_cross_centres()
	_draw_cross(centres[0], get_visible_cross_color())
	_draw_cross(centres[1], Color.BLACK)


func get_darkness() -> Color:
	return _settings.get_darkness() if _settings != null else GameSettings.darkness_at(GameSettings.DEFAULT_AMBIENT)


func get_cross_centres() -> Array[Vector2]:
	var centres: Array[Vector2] = []
	for share: float in CROSS_SHARES:
		centres.append(Vector2(size.x / 2.0 * (1.0 + share), size.y / 2.0))
	return centres


func get_patch_color() -> Color:
	return _tone(shadow_value)


func get_visible_cross_color() -> Color:
	return _tone(detail_value)


func _tone(value: float) -> Color:
	var dark: Color = get_darkness()
	return Color(dark.r * value, dark.g * value, dark.b * value)


func _room_region(shown: Vector2) -> Rect2:
	var room: Vector2 = _room.get_size()
	var cut: Vector2 = Vector2(room_width, room_width * shown.y / shown.x).min(room)
	var corner: Vector2 = (room_centre - cut / 2.0).clamp(Vector2.ZERO, room - cut)
	return Rect2(corner, cut)


func _draw_cross(centre: Vector2, colour: Color) -> void:
	var tall: float = size.y * cross_share
	var bar: float = tall * bar_share
	draw_rect(Rect2(centre.x - bar / 2.0, centre.y - tall / 2.0, bar, tall), colour)
	draw_rect(Rect2(centre.x - tall * ARM_SPAN / 2.0, centre.y - tall * ARM_DROP, tall * ARM_SPAN, bar), colour)


func _on_option_changed(section: String, key: String) -> void:
	if section == GameSettings.SECTION_DISPLAY and key == GameSettings.BRIGHTNESS_KEY:
		queue_redraw()
