class_name Hitbox
extends Area2D

## What causes damage, such as a demon's bite.

## Landed on hurtbox this physics frame.
signal hit_landed(hurtbox: Hurtbox)
## Its hit holds hurtbox instead of hurting it, until hold_ended.
signal hold_started(hurtbox: Hurtbox)
## What it holds has sunk this far, from 0 to 1, so what attacks sinks with it (ADR 0026).
signal hold_sink_changed(sink: float)
## Hurtbox is no longer held.
signal hold_ended(hurtbox: Hurtbox)

## What a death in its hold is put down to, in the run's numbers.
@export var cause: StringName = &""

## What the hit does, which the owner sets from its attack before activate().
var damage: float = 0.0
## Whether it kills what it lands on at once, as the biggest dog's bites do (#284).
var kills: bool = false
var knockback_distance: float = 0.0
var knockback_height: float = 0.0
var pierces_invulnerability: bool = false
## Whether it also lands through an invulnerability not started as pierceable.
var pierces_any_invulnerability: bool = false
## Which way it throws what it lands on: 0 away from it, as most hits do.
var knockback_side: float = 0.0
## Whether it grabs a man low on SP instead of hurting him; an imp's snatch never does.
var grabs: bool = true
## Asks its owner, with the body hit, if its hit can hold it where they are now; unset, it always can.
var hold_check: Callable = Callable()

var _active: bool = false
## The Hurtboxes this activation has landed on, so it lands once on each.
var _landed_on: Array[Hurtbox] = []


## Starts an activation, which can land once on each Hurtbox.
func activate() -> void:
	if _active:
		return
	_active = true
	_landed_on.clear()


func deactivate() -> void:
	_active = false


## What a death in its hold is put down to: Cause.
func get_cause() -> StringName:
	if not cause.is_empty():
		return cause
	if owner != null and not owner.scene_file_path.is_empty():
		return StringName(owner.scene_file_path.get_file().get_basename())
	return Player.UNKNOWN_CAUSE


func is_active() -> bool:
	return _active


## True while on and not yet landed on hurtbox in this activation.
func can_land_on(hurtbox: Hurtbox) -> bool:
	return _active and not _landed_on.has(hurtbox)


## Lands this activation on hurtbox and says so.
func land_on(hurtbox: Hurtbox) -> void:
	_landed_on.append(hurtbox)
	hit_landed.emit(hurtbox)


## True when its hit can hold body where the two are now.
func can_hold(body: CharacterBody2D) -> bool:
	return grabs and (not hold_check.is_valid() or hold_check.call(body))


## Its hit holds hurtbox, and says so.
func start_hold(hurtbox: Hurtbox) -> void:
	hold_started.emit(hurtbox)


## What it holds has sunk to sink, from 0 to 1, and says so.
func sink_hold(sink: float) -> void:
	hold_sink_changed.emit(sink)


## Hurtbox is free of the hold, and says so.
func end_hold(hurtbox: Hurtbox) -> void:
	hold_ended.emit(hurtbox)
