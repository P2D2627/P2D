extends Resource

const PRECISION: float = 100.0
const SMOOTH_EDGE: float = 1.0

@export var color: Color = Color.WHITE
@export var points: PackedVector2Array = PackedVector2Array():
	set(value):
		points = value
		_shape.clear()
@export_range(-0.3, 0.3, 0.005) var grow: float = 0.0:
	set(value):
		grow = value
		_shape.clear()
@export_range(0.0, 0.4, 0.005) var line_width: float = 0.0

var _shape: PackedVector2Array = PackedVector2Array()


func draw_on(canvas: CanvasItem, icon_size: float) -> void:
	if line_width > 0.0:
		canvas.draw_polyline(_sized(points, icon_size), color, line_width * icon_size, true)
		return
	var shape: PackedVector2Array = _sized(get_shape(), icon_size)
	if shape.size() < 3:
		return
	canvas.draw_colored_polygon(shape, color)
	shape.append(shape[0])
	canvas.draw_polyline(shape, color, SMOOTH_EDGE, true)


func get_shape() -> PackedVector2Array:
	if _shape.is_empty():
		_shape = points if is_zero_approx(grow) else _grown()
	return _shape


func _grown() -> PackedVector2Array:
	var biggest: PackedVector2Array = PackedVector2Array()
	for shape: PackedVector2Array in Geometry2D.offset_polygon(_sized(points, PRECISION), grow * PRECISION,
			Geometry2D.JOIN_ROUND):
		if shape.size() > biggest.size():
			biggest = shape
	return _sized(biggest, 1.0 / PRECISION)


func _sized(shape: PackedVector2Array, factor: float) -> PackedVector2Array:
	return Transform2D(0.0, Vector2.ONE * factor, 0.0, Vector2.ZERO) * shape
