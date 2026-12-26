extends RefCounted

const LevelStretches := preload("res://scenes/others/path_cover/level_stretches.gd")
const StretchReach := preload("res://scenes/others/path_cover/stretch_reach.gd")

var shown: Dictionary[int, bool] = {}

var _stretches: LevelStretches
var _links: Array[PackedInt32Array] = []


func _init(stretches: LevelStretches) -> void:
	_stretches = stretches
	_links.resize(stretches.count + 1)
	for index: int in range(0, stretches.links.size(), 2):
		_links[stretches.links[index]].append(stretches.links[index + 1])
		_links[stretches.links[index + 1]].append(stretches.links[index])


func look_from(cells: Array[Vector2i], shut: Dictionary[int, bool]) -> void:
	var seen: Dictionary[int, bool] = {}
	for cell: Vector2i in cells:
		seen.merge(_seen_from(cell, shut))
	shown = seen


func side_of_gate(index: int, from: Vector2i) -> Vector2i:
	var steps: PackedInt32Array = _steps_from(_stretches.label_at(from))
	var side: Vector2i = _stretches.gates[index].position
	var fewest: int = steps.size() + 1
	for cell: Vector2i in _cells_beside(_stretches.gates[index]):
		var label: int = _stretches.label_at(cell)
		if label > 0 and label != _stretches.gate_labels[index] and steps[label] < fewest:
			fewest = steps[label]
			side = cell
	return side


func _steps_from(label: int) -> PackedInt32Array:
	var steps: PackedInt32Array = PackedInt32Array()
	steps.resize(_links.size())
	steps.fill(steps.size())
	steps[label] = 0
	var reached: PackedInt32Array = PackedInt32Array([label])
	var next: int = 0
	while next < reached.size():
		var at: int = reached[next]
		next += 1
		for linked: int in _links[at]:
			if steps[linked] == steps.size():
				steps[linked] = steps[at] + 1
				reached.append(linked)
	return steps


func _cells_beside(gate: Rect2i) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for y: int in range(gate.end.y - 1, gate.position.y - 1, -1):
		cells.append(Vector2i(gate.position.x - 1, y))
		cells.append(Vector2i(gate.end.x, y))
	for x: int in range(gate.position.x, gate.end.x):
		cells.append(Vector2i(x, gate.position.y - 1))
		cells.append(Vector2i(x, gate.end.y))
	return cells


func _seen_from(cell: Vector2i, shut: Dictionary[int, bool]) -> Dictionary[int, bool]:
	var near: Dictionary[int, bool] = {}
	for entry: int in _stretches.near_to(cell):
		var label: int = StretchReach.label_of(entry)
		if StretchReach.opens(entry) or shown.has(label):
			near[label] = true
	var own: int = _stretches.label_at(cell)
	var seen: Dictionary[int, bool] = {own: true}
	var to_visit: PackedInt32Array = PackedInt32Array([own])
	while not to_visit.is_empty():
		var at: int = to_visit[-1]
		to_visit.resize(to_visit.size() - 1)
		if shut.has(at) and at != own:
			continue
		for next: int in _links[at]:
			if near.has(next) and not seen.has(next):
				seen[next] = true
				to_visit.append(next)
	return seen
