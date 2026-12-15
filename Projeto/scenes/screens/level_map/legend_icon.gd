extends Control

@export_range(6.0, 80.0, 0.5, "suffix:px") var icon_size: float = 25.0:
	set(value):
		icon_size = value
		queue_redraw()

var draw_on: Callable = Callable():
	set(value):
		draw_on = value
		queue_redraw()


func _draw() -> void:
	if draw_on.is_valid():
		draw_set_transform(size / 2.0)
		draw_on.call(self, icon_size)
