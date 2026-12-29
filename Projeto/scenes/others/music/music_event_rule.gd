@tool
class_name MusicEventRule
extends Resource

## What one event does to the stems while it lasts. It always fades them.

enum Timing { INSTANT, NEXT_BEAT, NEXT_BAR }
enum Change { KEEP, ADD, REMOVE }

const STEM_PREFIX: String = "stems/"

## The event's name, the same as in the MusicEvent node or in the code that starts it.
@export var event: StringName = &""
## When the stems start to change, as the event starts and as it ends. In time in every case.
@export var timing: Timing = Timing.INSTANT
@export_range(0.0, 10.0, 0.05, "suffix:s") var fade_time: float = 0.5
## The stems it adds and removes, set by the lists under Stems.
@export_storage var adds: PackedStringArray = PackedStringArray()
@export_storage var removes: PackedStringArray = PackedStringArray()

## The stems to choose from, those of the song it is for.
var _stem_names: PackedStringArray = PackedStringArray()


func _get_property_list() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	for stem_name: String in _stem_names:
		list.append({
			"name": STEM_PREFIX + stem_name, "type": TYPE_INT, "usage": PROPERTY_USAGE_EDITOR,
			"hint": PROPERTY_HINT_ENUM, "hint_string": "Keep,Add,Remove",
		})
	return list


func _get(property: StringName) -> Variant:
	if not property.begins_with(STEM_PREFIX):
		return null
	return change_of(property.trim_prefix(STEM_PREFIX))


func _set(property: StringName, value: Variant) -> bool:
	if not property.begins_with(STEM_PREFIX):
		return false
	set_change(property.trim_prefix(STEM_PREFIX), value as Change)
	return true


func change_of(stem_name: String) -> Change:
	if adds.has(stem_name):
		return Change.ADD
	return Change.REMOVE if removes.has(stem_name) else Change.KEEP


func set_change(stem_name: String, change: Change) -> void:
	# Copies, so no other rule that shares the array changes with it.
	adds = _with(adds, stem_name, change == Change.ADD)
	removes = _with(removes, stem_name, change == Change.REMOVE)
	emit_changed()


func set_stem_names(names: PackedStringArray) -> void:
	if names == _stem_names:
		return
	_stem_names = names.duplicate()
	notify_property_list_changed()


static func _with(names: PackedStringArray, stem_name: String, included: bool) -> PackedStringArray:
	var result: PackedStringArray = names.duplicate()
	var at: int = result.find(stem_name)
	if included and at < 0:
		result.append(stem_name)
	elif not included and at >= 0:
		result.remove_at(at)
	return result
