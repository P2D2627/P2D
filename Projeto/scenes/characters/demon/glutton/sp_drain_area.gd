class_name SpDrainArea
extends Area2D

## Takes SP Per Second from the man while his body is inside it and it is Draining.

## What a death by vomit is put down to, in the run's numbers.
const VOMIT_CAUSE: StringName = &"vomit"

## SP it takes each second the man is inside it, while Draining.
@export_range(0.0, 200.0, 0.5, "suffix:SP/s") var sp_per_second: float = 0.0
## What a death in it is put down to, in the run's numbers.
@export var cause: StringName = VOMIT_CAUSE
## Off, it takes nothing, as the pour between two pours.
@export var draining: bool = true

## The man while his body is inside it.
var _man: Player = null


## Takes amount SP from the man, through Player.lose_sp(), so not in the debug cheats.
static func take_sp(man: Player, amount: float, death_cause: StringName) -> void:
	if man.is_dead():
		return
	man.lose_sp(amount)
	if man.soul_points.is_depleted():
		man.die(death_cause)


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _physics_process(delta: float) -> void:
	if draining and is_instance_valid(_man):
		take_sp(_man, sp_per_second * delta, cause)


## True while the man's body is inside it.
func has_man() -> bool:
	return is_instance_valid(_man)


func _on_body_entered(body: Node2D) -> void:
	var man: Player = body as Player
	if man != null:
		_man = man


func _on_body_exited(body: Node2D) -> void:
	if body == _man:
		_man = null
