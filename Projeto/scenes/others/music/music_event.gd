@tool
class_name MusicEvent
extends Node

## Watches for something in the level and gives it a name the music's rules can use.

const GROUP: StringName = &"music_events"

## The name, the same as in the rules. Two nodes may share one: it is on while either is.
@export var event: StringName = &"":
	set(value):
		event = value
		update_configuration_warnings()

## Seconds it stays on after what it watches is over.
var _hold_left: float = 0.0
var _active: bool = false


func _enter_tree() -> void:
	add_to_group(GROUP)


func _get_configuration_warnings() -> PackedStringArray:
	return PackedStringArray(["Give the Event a name."]) if event.is_empty() else PackedStringArray()


func is_active() -> bool:
	return _active


## Called by the MusicPlayer on each of its frames, with the length of the song's bar, 0 with no song.
func step(delta: float, bar_length: float) -> void:
	if _is_happening(delta, bar_length):
		_active = true
		_hold_left = _hold_time()
	elif _active:
		_hold_left -= delta
		_active = _hold_left > 0.0


## For the kinds of event: whether it happens now.
func _is_happening(_delta: float, _bar_length: float) -> bool:
	return false


func _hold_time() -> float:
	return 0.0


## The level it is in, or the root of the scene it runs in when that is no level.
func _find_scene() -> Node:
	for node: Node in get_tree().get_nodes_in_group(Level.GROUP):
		if node.is_ancestor_of(self):
			return node
	return owner if owner != null else get_parent()
