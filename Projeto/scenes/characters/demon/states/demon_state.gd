class_name DemonState
extends RefCounted

## One of a Demon's states (ADR 0034): what the demon does in it on each physics frame.

var _demon: Demon


func _init(demon: Demon) -> void:
	_demon = demon


## The demon starts this state, right after leaving the one it was in, and before state_changed.
func enter() -> void:
	pass


## The demon leaves this state, right before it starts the next one.
func exit() -> void:
	pass


## What the demon does in this state on a physics frame of delta seconds.
func physics_update(_delta: float) -> void:
	pass


## What pulls the demon down in this state while it is in the air: the world's gravity.
func get_gravity() -> Vector2:
	return _demon.get_gravity()


## True while an attack in this state can land, so the demon's Hitbox is on.
func can_land_hit() -> bool:
	return false
