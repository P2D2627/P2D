class_name Devourable
extends Area2D

## Marks a demon the man can eat with the demon's stomach: for now only the imps of level 3.

## Eaten this physics frame, just before Target goes.
signal devoured

## What goes when eaten.
@export var target: Node2D


func _ready() -> void:
	assert(target != null, "Devourable: assign the node that is eaten to Target.")


## Says devoured and takes Target out of the level; dying brings it back with the level.
func devour() -> void:
	if target.is_queued_for_deletion():
		return
	devoured.emit()
	target.queue_free()
