class_name DemonPlaceholder
extends Polygon2D

## The demon's stand-in until its art arrives.

## The demon's art, beside the rectangle, never under it: it takes the rectangle's tint.
@export var art: Node2D

## The colour while the demon warns of a lunge: much lighter than the rectangle's own.
@export var warning_color: Color = Color(1.0, 0.6, 0.25)
## The rectangle's height while the demon warns of a lunge, as a fraction of its own.
@export_range(0.1, 1.0, 0.05) var warning_squash: float = 0.7
## The colour while the demon warns of a bite.
@export var bite_warning_color: Color = Color(1.0, 0.85, 0.4)
## The rectangle's size while the demon warns of a bite, as a fraction of its own.
@export var bite_warning_scale: Vector2 = Vector2(1.3, 0.9)
## The rectangle's size while the demon lies stunned, as a fraction of its own: flat and wide.
@export var stunned_scale: Vector2 = Vector2(1.4, 0.45)
## The colour while the demon lies stunned: darker than the rectangle's own.
@export var stunned_color: Color = Color(0.32, 0.08, 0.11)
@export var charmed_color: Color = Color(1.0, 0.45, 0.75)
## The rectangle's Z Index while the demon warns of an attack and while it lunges.
@export var attack_z_index: int = 1
## The rectangle's Z Index while the demon holds the man: above his.
@export var grab_z_index: int = 1
## Px the rectangle hops up as the demon barks at a man out of its reach.
@export_range(0.0, 96.0, 1.0, "suffix:px") var bark_hop_height: float = 8.0
## Px the rectangle hops up where the demon hops at a wall or the end of its floor.
@export_range(0.0, 96.0, 1.0, "suffix:px") var wall_hop_height: float = 24.0
## Seconds a hop takes, up and back down.
@export_range(0.05, 1.0, 0.05, "suffix:s") var hop_time: float = 0.3
## The rectangle's size as the demon takes off, as a fraction of its own: taller and narrower.
@export var take_off_scale: Vector2 = Vector2(0.8, 1.25)
## The rectangle's size as the demon lands, as a fraction of its own: wider and lower.
@export var land_scale: Vector2 = Vector2(1.25, 0.75)
## Seconds the rectangle takes to go back to its own size after the take-off or the landing.
@export_range(0.05, 1.0, 0.01, "suffix:s") var leap_settle_time: float = 0.2

@export_group("Tints")
## What the colours do to the art under the rectangle, through Modulate.
@export var warning_tint: Color = Color(1.35, 1.25, 1.1)
@export var bite_warning_tint: Color = Color(1.4, 1.35, 1.0)
@export var stunned_tint: Color = Color(0.45, 0.45, 0.5)
@export var charmed_tint: Color = Color(1.35, 0.8, 1.15)

@onready var _rest_color: Color = color
@onready var _rest_z_index: int = z_index
@onready var _rest_position: Vector2 = position
@onready var _art_rest_y: float = art.position.y if art != null else 0.0

var _hop: Tween
var _leap: Tween


## Art takes the rectangle's tint, hop and Z Index, on every frame drawn.
func _process(_delta: float) -> void:
	if art == null:
		return
	art.modulate = modulate
	art.z_index = z_index
	art.position.y = _art_rest_y + position.y - _rest_position.y


## Flat and dark while stunned, back in its own shape and colour once the warning or the stun is.
func _on_demon_state_changed(_previous: Demon.State, current: Demon.State) -> void:
	_end_hop()
	if _leap != null and _leap.is_valid():
		_leap.kill()
	match current:
		Demon.State.WARNING, Demon.State.LUNGE:
			z_index = attack_z_index
		Demon.State.GRAB:
			z_index = grab_z_index
		_:
			z_index = _rest_z_index
	if current == Demon.State.STUNNED:
		color = stunned_color
		modulate = stunned_tint
		scale = stunned_scale
	elif current == Demon.State.CHARMED:
		color = charmed_color
		modulate = charmed_tint
		scale = Vector2.ONE
	elif current != Demon.State.WARNING:
		color = _rest_color
		modulate = Color.WHITE
		scale = Vector2.ONE


func _on_demon_warning_started(attack: DemonAttack) -> void:
	if attack.animation == &"bite":
		color = bite_warning_color
		modulate = bite_warning_tint
		scale = bite_warning_scale
	else:
		color = warning_color
		modulate = warning_tint
		scale = Vector2(1.0, warning_squash)


## Hops up and back down, on the physics frames, as the body moves.
func _on_demon_barked(hops: bool) -> void:
	_end_hop()
	var top: float = _rest_position.y - (wall_hop_height if hops else bark_hop_height)
	_hop = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_hop.tween_property(self, ^"position:y", top, hop_time / 2.0) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_hop.tween_property(self, ^"position:y", _rest_position.y, hop_time / 2.0) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


func _on_demon_took_off() -> void:
	_settle_from(take_off_scale)


func _on_demon_landed() -> void:
	_settle_from(land_scale)


## Takes from_scale at once and goes back to its own size over Leap Settle Time.
func _settle_from(from_scale: Vector2) -> void:
	if _leap != null and _leap.is_valid():
		_leap.kill()
	scale = from_scale
	_leap = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_leap.tween_property(self, ^"scale", Vector2.ONE, leap_settle_time) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


## Back at rest at once, with no interpolation from the hop's height.
func _end_hop() -> void:
	if _hop == null or not _hop.is_valid():
		return
	_hop.kill()
	position = _rest_position
	reset_physics_interpolation()
