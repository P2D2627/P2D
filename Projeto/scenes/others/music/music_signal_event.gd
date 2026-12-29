@tool
class_name MusicSignalEvent
extends MusicEvent

## An event from any signal of any node: it starts on one, and ends on another or after some bars.

@export var source: Node:
	set(value):
		source = value
		notify_property_list_changed()
@export var start_signal: StringName = &""
## Empty: it lasts Bars.
@export var end_signal: StringName = &"":
	set(value):
		end_signal = value
		notify_property_list_changed()
@export_range(1, 64) var bars: int = 4

var _going: bool = false
## Whether it has just started, and the seconds left of it, when it lasts Bars.
var _started: bool = false
var _time_left: float = 0.0


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	if source == null:
		push_warning("MusicSignalEvent %s: no Source." % name)
		return
	_connect(start_signal, _on_started)
	if not end_signal.is_empty():
		_connect(end_signal, _on_ended)


func _validate_property(property: Dictionary) -> void:
	if property["name"] in ["start_signal", "end_signal"]:
		property["hint"] = PROPERTY_HINT_ENUM_SUGGESTION
		property["hint_string"] = ",".join(_signal_names())
	elif property["name"] == "bars" and not end_signal.is_empty():
		property["usage"] = PROPERTY_USAGE_STORAGE


func _is_happening(delta: float, bar_length: float) -> bool:
	if not is_instance_valid(source):
		_going = false
	if not _going or not end_signal.is_empty():
		return _going
	if _started:
		_started = false
		_time_left = bars * bar_length
	else:
		_time_left -= delta
	_going = _time_left > 0.0
	return _going


func _on_started() -> void:
	_going = true
	_started = true


func _on_ended() -> void:
	_going = false


## Whatever the signal carries is left out.
func _connect(signal_name: StringName, method: Callable) -> void:
	for info: Dictionary in source.get_signal_list():
		if info["name"] == String(signal_name):
			var carried: int = (info["args"] as Array).size()
			source.connect(signal_name, method.unbind(carried) if carried > 0 else method)
			return
	push_warning("MusicSignalEvent %s: %s has no signal %s." % [name, source.name, signal_name])


## The source's own signals first, then those every node has.
func _signal_names() -> PackedStringArray:
	var names := PackedStringArray()
	if source == null:
		return names
	var script: Script = source.get_script() as Script
	var list: Array[Dictionary] = []
	if script != null:
		list.append_array(script.get_script_signal_list())
	list.append_array(source.get_signal_list())
	for info: Dictionary in list:
		if not names.has(info["name"]):
			names.append(info["name"])
	return names
