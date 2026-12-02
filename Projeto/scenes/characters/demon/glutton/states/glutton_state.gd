class_name GluttonState
extends RefCounted

## One of a Glutton's states, as a dog's DemonState (ADR 0034).

var _glutton: Glutton


func _init(glutton: Glutton) -> void:
	_glutton = glutton


## The glutton starts this state, right after leaving the one it was in, and before state_changed.
func enter() -> void:
	pass


## The glutton leaves this state, right before it starts the next one.
func exit() -> void:
	pass


## What the glutton does in this state on a physics frame of delta seconds: after gravity pulls it.
func physics_update(_delta: float) -> void:
	pass
