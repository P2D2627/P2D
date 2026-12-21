class_name ImpAnimation
extends Node

## The imp's drawing: walks while it moves, stands on its idle, and strikes when it argues, snatches or has the man at hand.

const WALK: StringName = &"walk"
const IDLE: StringName = &"idle"
const ATTACK: StringName = &"attack"
## Below this speed, in px/s, it stands.
const STANDING_SPEED: float = 1.0

@export var imp: Imp
@export var body: AnimatedSprite2D
## What the code shows while the bag holds something; its child is the walk with the bag.
@export var bag: CanvasItem
@export var bag_body: AnimatedSprite2D
## The walk plays this many times faster for each speed_for_normal px/s the imp goes.
@export_range(10.0, 400.0, 10.0, "suffix:px/s") var speed_for_normal: float = 210.0
@export_range(0.2, 3.0, 0.05) var fastest: float = 2.5
@export_range(0.2, 3.0, 0.05) var slowest: float = 0.6

## How near the man, in px between their middles, a chasing imp lifts its arm.
@export_range(0.0, 400.0, 5.0, "suffix:px") var strike_distance: float = 170.0
## The attack frame a strike starts on: past the wind-up, as the man is already at hand.
@export_range(0, 4) var strike_frame: int = 2


func _ready() -> void:
	assert(imp != null and body != null and bag != null and bag_body != null, "ImpAnimation: assign its nodes.")
	_stand()


func _process(_delta: float) -> void:
	if _is_striking():
		if body.animation != ATTACK:
			body.speed_scale = 1.0
			body.play(ATTACK)
			body.frame = strike_frame
		_show(false)
		return
	var state: Imp.State = imp.get_state()
	var moving: bool = (absf(imp.velocity.x) > STANDING_SPEED and imp.is_on_floor()
			and state != Imp.State.CHARMED and state != Imp.State.THROWN and state != Imp.State.STUNNED)
	if moving:
		body.speed_scale = clampf(absf(imp.velocity.x) / speed_for_normal, slowest, fastest)
		if not body.is_playing() or body.animation != WALK:
			body.play(WALK)
	elif body.is_playing() or body.animation != IDLE:
		_stand()
	# One animation and frame for both drawings: the bag comes and goes with no jump in the step.
	if bag_body.animation != body.animation:
		bag_body.animation = body.animation
	bag_body.frame = body.frame
	_show(true)


func _show(walking: bool) -> void:
	bag_body.visible = walking
	body.visible = not (walking and bag.visible)


func _stand() -> void:
	body.stop()
	body.speed_scale = 1.0
	body.animation = IDLE
	body.frame = 0
	bag_body.animation = IDLE
	bag_body.frame = 0


func _is_striking() -> bool:
	match imp.get_state():
		Imp.State.SNATCH, Imp.State.ARGUE:
			return true
		Imp.State.CHASE, Imp.State.FURIOUS:
			return imp.sees_the_man() and absf(imp.get_man_x() - imp.global_position.x) <= strike_distance
	return false
