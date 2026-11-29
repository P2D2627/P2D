class_name SpDrainArea
extends Area2D

## Takes SP Per Second from the man while his body is inside it and it is Draining, as the
## glutton's puddle and pour do (S3.28), and kills him once his SP runs out in it, the death put
## down to Cause, as brambles do (Snag): a vomit never grabs, so nothing else would end him.
## take_sp() does the same for a single hit, as the spit's. It looks for the man's body on the
## player layer and goes on the enemy_hitbox layer, as what hurts does; the man's Hurtbox, which
## looks there, only takes a Hitbox, so it never counts it. Nothing goes through his HitReaction,
## which grabs him when his SP is low.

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


## Takes amount SP from the man, through Player.lose_sp(), so not in the debug cheats, and kills him
## of death_cause if that runs his SP out. A dead man is left as he is.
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
