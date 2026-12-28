extends Resource

const TEXELS: int = 4
const MOST_STRETCHES: int = 511
const AMOUNT_BITS: int = 7
const FULL_AMOUNT: int = (1 << AMOUNT_BITS) - 1

@export var key: int = 0
@export var size: Vector2i = Vector2i.ZERO
@export var count: int = 0
@export var labels: PackedInt32Array = PackedInt32Array()
@export var links: PackedInt32Array = PackedInt32Array()
@export var gates: Array[Rect2i] = []
@export var gate_labels: PackedInt32Array = PackedInt32Array()
@export var near_starts: PackedInt32Array = PackedInt32Array()
@export var near: PackedInt32Array = PackedInt32Array()
@export var picture: ImageTexture


static func key_of(rock: PackedByteArray, grid_size: Vector2i, gate_cells: Array[Rect2i]) -> int:
	return hash([rock, grid_size, gate_cells])


static func gates_in(level: Node) -> Array[Gate]:
	var found: Array[Gate] = []
	for node: Node in level.find_children("*", "AnimatableBody2D", true, false):
		if node is Gate:
			found.append(node as Gate)
	return found


static func cells_of(level_gates: Array[Gate], rocks: RockMap) -> Array[Rect2i]:
	var tile: Vector2 = Vector2(rocks.tiles.tile_set.tile_size)
	var found: Array[Rect2i] = []
	for gate: Gate in level_gates:
		var rect: Rect2 = gate.shut_rect()
		found.append(Rect2i(rocks.cell_at(rect.position + tile / 2.0) - rocks.origin, Vector2i((rect.size / tile).round())))
	return found


static func texel_of(label: int, amount: int) -> Vector2i:
	return Vector2i(label & 0xff, ((label >> 8) << AMOUNT_BITS) | amount)


func label_at(cell: Vector2i) -> int:
	if cell.x < 0 or cell.y < 0 or cell.x >= size.x or cell.y >= size.y:
		return 0
	return labels[cell.y * size.x + cell.x]


func near_to(cell: Vector2i) -> PackedInt32Array:
	var start: int = near_starts[cell.y * size.x + cell.x]
	return near.slice(start + 1, start + 1 + near[start])


func gate_label(gate: Rect2i) -> int:
	var index: int = gates.find(gate)
	return gate_labels[index] if index >= 0 else 0
