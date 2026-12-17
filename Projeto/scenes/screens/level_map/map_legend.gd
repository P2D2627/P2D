extends VBoxContainer

const LegendIcon := preload("res://scenes/screens/level_map/legend_icon.gd")
const MapEnemies := preload("res://scenes/screens/level_map/map_enemies.gd")
const MapIcon := preload("res://scenes/screens/level_map/map_icon.gd")
const MapMarks := preload("res://scenes/screens/level_map/map_marks.gd")

@export var enemy_name: String = "Dog"
@export_range(6.0, 80.0, 0.5, "suffix:px") var icon_size: float = 25.0
@export var icon_room: Vector2 = Vector2(42.0, 40.0)
@export_range(0, 60, 1, "suffix:px") var gap: int = 12
@export var caption_style: StringName = &"MapLegendName"


func list(marks: MapMarks, enemies: MapEnemies) -> void:
	for row: Node in get_children():
		remove_child(row)
		row.queue_free()
	for icon: MapIcon in marks.seen_icons():
		_add(icon.label, icon.draw_on)
	if enemies.has_any_in_sight():
		_add(enemy_name, enemies.draw_on)


func get_names() -> PackedStringArray:
	var names: PackedStringArray = []
	for row: Node in get_children():
		names.append((row.get_child(1) as Label).text)
	return names


func _add(title: String, draw_on: Callable) -> void:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override(&"separation", gap)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var icon: LegendIcon = LegendIcon.new()
	icon.icon_size = icon_size
	icon.draw_on = draw_on
	icon.custom_minimum_size = icon_room
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(icon)
	var caption: Label = Label.new()
	caption.theme_type_variation = caption_style
	caption.text = title
	row.add_child(caption)
	add_child(row)
