@tool
class_name MusicChaseEvent
extends MusicEvent

## On while a demon of the level is after the man.

const DOG_STATES: Array[Demon.State] = [
	Demon.State.CHASE, Demon.State.WARNING, Demon.State.LUNGE, Demon.State.GRAB,
]
const IMP_STATES: Array[Imp.State] = [Imp.State.CHASE, Imp.State.SNATCH, Imp.State.FURIOUS]

@export var dogs: bool = true
@export var imps: bool = true
## How long it stays on after the last one gives up, so it does not come and go.
@export_range(0.0, 20.0, 0.1, "suffix:s") var hold_time: float = 3.0

var _dogs: Array[Demon] = []
var _imps: Array[Imp] = []
var _found: bool = false


func _is_happening(_delta: float, _bar_length: float) -> bool:
	if not _found:
		_find_them()
	if dogs:
		for dog: Demon in _dogs:
			if is_instance_valid(dog) and DOG_STATES.has(dog.get_state()):
				return true
	if imps:
		for imp: Imp in _imps:
			if is_instance_valid(imp) and IMP_STATES.has(imp.get_state()):
				return true
	return false


func _hold_time() -> float:
	return hold_time


## Once, on the first frame: no level makes demons later.
func _find_them() -> void:
	_found = true
	for node: Node in _find_scene().find_children("*", "CharacterBody2D", true, false):
		if node is Demon:
			_dogs.append(node as Demon)
		elif node is Imp:
			_imps.append(node as Imp)
