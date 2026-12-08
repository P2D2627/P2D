class_name ImpState
extends RefCounted

## One of an Imp's states, as a glutton's GluttonState.

var _imp: Imp


func _init(imp: Imp) -> void:
	_imp = imp


## The imp starts this state, right after leaving the one it was in.
func enter() -> void:
	pass


func exit() -> void:
	pass


## What the imp does in this state on a physics frame of delta seconds: after gravity pulls it.
func physics_update(_delta: float) -> void:
	pass


## What pulls the imp down in this state: the world's gravity, as a dog's DemonState.
func get_gravity() -> Vector2:
	return _imp.get_gravity()
