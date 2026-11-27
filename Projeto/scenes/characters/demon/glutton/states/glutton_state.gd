class_name GluttonState
extends RefCounted

## One of a Glutton's states, as a dog's DemonState (ADR 0034): what the glutton does in it on each
## physics frame, what it sets up as it starts it and what it tidies as it leaves it. The glutton
## makes one of each in _ready and keeps them while it lives, so changing state makes nothing new.
## It changes between them only through its change_state, which emits state_changed with the
## Glutton.State that the art, the sounds and the tests read.

var _glutton: Glutton


func _init(glutton: Glutton) -> void:
	_glutton = glutton


## The glutton starts this state, right after leaving the one it was in, and before state_changed.
func enter() -> void:
	pass


## The glutton leaves this state, right before it starts the next one.
func exit() -> void:
	pass


## What the glutton does in this state on a physics frame of delta seconds: after gravity pulls it,
## and before it moves.
func physics_update(_delta: float) -> void:
	pass
