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
