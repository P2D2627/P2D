extends RefCounted

const MapDiscovery := preload("res://scenes/screens/level_map/map_discovery.gd")

var _saved: Dictionary = {}
var _open: MapDiscovery = null
var _open_id: String = ""


func open(id: StringName, rocks: RockMap, reach: int = MapDiscovery.DEFAULT_REACH,
		fade: int = MapDiscovery.DEFAULT_FADE) -> MapDiscovery:
	_put_away()
	_open = MapDiscovery.new(rocks, reach, fade)
	_open_id = String(id)
	var saved: Variant = _saved.get(_open_id)
	if saved is Dictionary:
		_open.from_save(saved)
	return _open


func to_save() -> Dictionary:
	_put_away()
	return _saved.duplicate()


func from_save(saved: Dictionary) -> void:
	reset()
	for id: Variant in saved:
		if id is String and saved[id] is Dictionary:
			_saved[id] = saved[id]


func reset() -> void:
	_saved = {}
	_open = null
	_open_id = ""


func _put_away() -> void:
	if _open != null:
		_saved[_open_id] = _open.to_save()
