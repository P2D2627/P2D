extends Resource

const MapIconLayer := preload("res://scenes/screens/level_map/map_icon_layer.gd")

@export var label: String = ""
@export_range(0.0, 1.0, 0.01) var lift: float = 0.5
@export var layers: Array[MapIconLayer] = []


func draw_on(canvas: CanvasItem, icon_size: float) -> void:
	for layer: MapIconLayer in layers:
		layer.draw_on(canvas, icon_size)
