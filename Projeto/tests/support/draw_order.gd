extends RefCounted


static func drawn_over(a: CanvasItem, b: CanvasItem) -> bool:
	var z_a: int = absolute_z(a)
	var z_b: int = absolute_z(b)
	return z_a > z_b or (z_a == z_b and a.is_greater_than(b))


static func absolute_z(item: CanvasItem) -> int:
	var z: int = item.z_index
	var current: CanvasItem = item
	while current.z_as_relative and current.get_parent() is CanvasItem:
		current = current.get_parent() as CanvasItem
		z += current.z_index
	return z
