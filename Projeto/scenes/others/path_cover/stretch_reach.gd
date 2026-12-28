extends RefCounted

const REACH: Vector2i = Vector2i(26, 20)
const DETOUR_SHARE: float = 1.5
const OPENING_SLACK: float = 8.0
const CLOSING_SLACK: float = 11.0
const STEP: int = 10000
const OPENING_WALK: int = 9 * STEP
const CLOSING_WALK: int = 12 * STEP
const DIAGONAL_STEP: int = 14142
const FAR: int = 1 << 30

var _reach: Vector2i
var _grid_width: int
var _padded: PackedInt32Array = PackedInt32Array()
var _padded_width: int
var _window_width: int
var _distances: PackedInt32Array = PackedInt32Array()


func _init(labels: PackedInt32Array, size: Vector2i, reach: Vector2i = REACH) -> void:
	_reach = reach
	_grid_width = size.x
	_window_width = 2 * reach.x + 3
	_padded_width = size.x + 2 * reach.x
	_padded = padded(labels, size, reach)
	for y: int in range(-reach.y - 1, reach.y + 2):
		for x: int in range(-reach.x - 1, reach.x + 2):
			_distances.append(x * x + y * y)


static func padded(labels: PackedInt32Array, size: Vector2i, margin: Vector2i) -> PackedInt32Array:
	var width: int = size.x + 2 * margin.x
	var around: PackedInt32Array = PackedInt32Array()
	around.resize(width * (size.y + 2 * margin.y))
	for y: int in size.y:
		var row: int = (y + margin.y) * width + margin.x
		for x: int in size.x:
			around[row + x] = labels[y * size.x + x]
	return around


static func label_of(entry: int) -> int:
	return entry >> 1


static func opens(entry: int) -> bool:
	return entry & 1 == 1


static func held(entries: PackedInt32Array, around: Array[PackedInt32Array], own: int) -> PackedInt32Array:
	var known: Dictionary[int, bool] = {own: true}
	for entry: int in entries:
		known[label_of(entry)] = true
	var all: PackedInt32Array = entries.duplicate()
	for others: PackedInt32Array in around:
		if others == entries:
			continue
		for entry: int in others:
			var label: int = label_of(entry)
			if opens(entry) and not known.has(label):
				known[label] = true
				all.append(label << 1)
	all.sort()
	return all


func touching(cell: int) -> PackedInt32Array:
	@warning_ignore("integer_division")
	var at: int = (cell / _grid_width + _reach.y) * _padded_width + cell % _grid_width + _reach.x
	var cells: PackedInt32Array = PackedInt32Array()
	for y: int in range(-1, 2):
		for x: int in range(-1, 2):
			var row: int = y * _padded_width
			if (x == 0 and y == 0) or _padded[at + row + x] == 0:
				continue
			if _padded[at + x] > 0 or _padded[at + row] > 0:
				cells.append(cell + y * _grid_width + x)
	return cells


func from(cell: int) -> PackedInt32Array:
	var window: PackedInt32Array = _window_at(cell)
	var width: int = _window_width
	var walked: PackedInt32Array = PackedInt32Array()
	walked.resize(window.size())
	walked.fill(FAR)
	var start: int = (_reach.y + 1) * width + _reach.x + 1
	var queue: PackedInt32Array = PackedInt32Array([start])
	walked[start] = 0
	var head: int = 0
	while head < queue.size():
		var at: int = queue[head]
		head += 1
		var gone: int = walked[at] + STEP
		var left: bool = window[at - 1] > 0
		var right: bool = window[at + 1] > 0
		var up: bool = window[at - width] > 0
		var down: bool = window[at + width] > 0
		if left and walked[at - 1] > gone:
			walked[at - 1] = gone
			queue.append(at - 1)
		if right and walked[at + 1] > gone:
			walked[at + 1] = gone
			queue.append(at + 1)
		if up and walked[at - width] > gone:
			walked[at - width] = gone
			queue.append(at - width)
		if down and walked[at + width] > gone:
			walked[at + width] = gone
			queue.append(at + width)
		gone += DIAGONAL_STEP - STEP
		if up and left and walked[at - width - 1] > gone and window[at - width - 1] > 0:
			walked[at - width - 1] = gone
			queue.append(at - width - 1)
		if up and right and walked[at - width + 1] > gone and window[at - width + 1] > 0:
			walked[at - width + 1] = gone
			queue.append(at - width + 1)
		if down and left and walked[at + width - 1] > gone and window[at + width - 1] > 0:
			walked[at + width - 1] = gone
			queue.append(at + width - 1)
		if down and right and walked[at + width + 1] > gone and window[at + width + 1] > 0:
			walked[at + width + 1] = gone
			queue.append(at + width + 1)
	return _entries(window, walked, queue, window[start])


func _window_at(cell: int) -> PackedInt32Array:
	@warning_ignore("integer_division")
	var top: int = cell / _grid_width
	var row: int = top * _padded_width + cell % _grid_width
	var window: PackedInt32Array = PackedInt32Array()
	window.resize(_window_width)
	for _y: int in 2 * _reach.y + 1:
		window.append(0)
		window.append_array(_padded.slice(row, row + _window_width - 2))
		window.append(0)
		row += _padded_width
	window.resize(window.size() + _window_width)
	return window


func _entries(window: PackedInt32Array, walked: PackedInt32Array, reached: PackedInt32Array, own: int) -> PackedInt32Array:
	var nearest: Dictionary[int, int] = {}
	var walks: Dictionary[int, int] = {}
	for at: int in reached:
		var label: int = window[at]
		if label == own:
			continue
		if not nearest.has(label):
			nearest[label] = at
			walks[label] = walked[at]
			continue
		walks[label] = mini(walks[label], walked[at])
		var best: int = nearest[label]
		if _distances[at] < _distances[best] or (_distances[at] == _distances[best] and walked[at] < walked[best]):
			nearest[label] = at
	var entries: PackedInt32Array = PackedInt32Array()
	for label: int in nearest:
		var at: int = nearest[label]
		var spare: float = float(walked[at]) / STEP - DETOUR_SHARE * sqrt(float(_distances[at]))
		if spare <= CLOSING_SLACK or walks[label] <= CLOSING_WALK:
			entries.append((label << 1) | int(spare <= OPENING_SLACK or walks[label] <= OPENING_WALK))
	entries.sort()
	return entries
