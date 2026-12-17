extends Node2D

const MapIcon := preload("res://scenes/screens/level_map/map_icon.gd")

@export var icon: MapIcon:
	set(value):
		icon = value
		queue_redraw()
@export_range(6.0, 80.0, 0.5, "suffix:px") var icon_size: float = 21.0:
	set(value):
		if value != icon_size:
			icon_size = value
			queue_redraw()


func _draw() -> void:
	if icon != null:
		icon.draw_on(self, icon_size)
