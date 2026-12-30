class_name HitReaction
extends Node

## What a demon's hit does to the man (ADR 0021), heard from his Hurtbox.

## A hit that grabs instead of hurting, from the Hitbox that landed it.
signal grab_hit(hitbox: Hitbox)

## SP left to the man by a hit that would hold him, but not where they are.
const LEAST_SP_LEFT: float = 1.0

@export var player: Player
@export var hurtbox: Hurtbox
## Seconds after a hit in which no other hit lands, so two demons together take SP once.
@export_range(0.0, 3.0, 0.05, "suffix:s") var invulnerable_time: float = 1.0

## True from hold() until release().
var _held: bool = false


func _ready() -> void:
	assert(player != null, "HitReaction: assign the Player to Player.")
	assert(hurtbox != null, "HitReaction: assign the player's Hurtbox to Hurtbox.")
	hurtbox.hit_received.connect(_on_hurtbox_hit_received)


func _on_hurtbox_hit_received(hitbox: Hitbox) -> void:
	if player.noclip:
		return
	if hitbox.kills:
		player.die(hitbox.get_cause())
		return
	var soul_points: SoulPoints = player.soul_points
	var damage: float = hitbox.damage
	if hitbox.grabs and (_held or soul_points.is_low() or hitbox.damage >= soul_points.get_sp() + soul_points.get_extra()):
		if hitbox.can_hold(player):
			grab_hit.emit(hitbox)
			return
		if _held:
			return
		# It would hold him but can't here: it hurts and throws him, and leaves him alive.
		damage = clampf(soul_points.get_sp() + soul_points.get_extra() - LEAST_SP_LEFT, 0.0, damage)
	player.lose_sp(damage)
	# A hit that never grabs (the imp's snatch) kills him itself once his SP run out.
	if soul_points.is_depleted():
		player.die(hitbox.get_cause())
		return
	player.knock_back(_throw_side(hitbox), hitbox.knockback_distance, hitbox.knockback_height)
	hurtbox.start_invulnerability(invulnerable_time, true)


## A demon holds the man: until release(), every hit grabs.
func hold() -> void:
	_held = true


## The man is free: a hit hurts or grabs by his SP again.
func release() -> void:
	_held = false


## The way the hit throws the man: the Hitbox's Knockback Side when it sets one (ADR 0056).
func _throw_side(hitbox: Hitbox) -> float:
	if hitbox.knockback_side != 0.0:
		return signf(hitbox.knockback_side)
	return 1.0 if player.global_position.x >= hitbox.global_position.x else -1.0
