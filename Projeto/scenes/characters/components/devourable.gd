class_name Devourable
extends Area2D

## Marks a demon the man can eat with the demon's stomach: for now only the imps of level 3.

## Eaten this physics frame, just before Target goes.
signal devoured

## What goes when eaten.
@export var target: Node2D

## What it left when eaten, hidden until the stomach shows it.
var leftovers: Array[Node2D] = []


func _ready() -> void:
	assert(target != null, "Devourable: assign the node that is eaten to Target.")


## Says devoured and takes Target out of the level; dying brings it back with the level.
func devour() -> void:
	if target.is_queued_for_deletion():
		return
	devoured.emit()
	target.queue_free()


## Puts what it leaves into parent hidden and still, for the stomach to show when his mouth shuts on the meal.
func leave(left: Node2D, parent: Node) -> void:
	left.visible = false
	left.process_mode = Node.PROCESS_MODE_DISABLED
	leftovers.append(left)
	parent.add_child.call_deferred(left)
