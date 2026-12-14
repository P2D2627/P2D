class_name DemonAnimation
extends Node

## Plays the dog's drawing for the demon's state, as PlayerAnimation does for the man's.

enum Pose { IDLE, WALK, RUN, LEAP, RISE, FALL, LAND }

const IDLE: StringName = &"idle"
const WALK: StringName = &"walk"
const RUN: StringName = &"run"
## States in which the demon stands, whatever moves it, such as a pack's push.
const STANDING_STATES: Array[Demon.State] = [Demon.State.IDLE, Demon.State.ALERT,
		Demon.State.WARNING, Demon.State.REPELLED, Demon.State.STUNNED, Demon.State.GRAB,
		Demon.State.CHARMED]
## States in which it leaps or is thrown, on the floor or not.
const LEAPING_STATES: Array[Demon.State] = [Demon.State.LUNGE, Demon.State.THROWN,
		Demon.State.JUMP, Demon.State.DROP]

@export var demon: Demon
@export var sprite: AnimatedSprite2D
## Least speed across on the floor for the walk in a moving state; below it, the demon stands.
@export_range(0.0, 200.0, 1.0, "suffix:px/s") var run_min_speed: float = 20.0
## Least speed across on the floor for the run; below it, down to Run Min Speed, the demon walks.
@export_range(0.0, 2000.0, 10.0, "suffix:px/s") var walk_max_speed: float = 250.0
## How far the demon runs in one loop of the run's frames.
@export_range(20.0, 2000.0, 10.0, "suffix:px") var stride_length: float = 260.0
## How far the demon walks in one loop of the walk's frames, two steps of each pair of legs.
@export_range(20.0, 2000.0, 10.0, "suffix:px") var walk_stride_length: float = 180.0
@export_group("Leap")
@export_range(0, 7, 1, "or_greater") var rise_frame: int = 3
@export_range(0, 7, 1, "or_greater") var top_frame: int = 5
@export_range(0, 7, 1, "or_greater") var fall_frame: int = 6
@export_range(0, 7, 1, "or_greater") var land_frame: int = 7
@export_range(0.0, 1000.0, 10.0, "suffix:px/s") var top_band: float = 120.0
@export_range(0.0, 1.0, 0.01, "suffix:s") var land_time: float = 0.1

var _falling: bool = false
var _landing_left: float = 0.0


func _ready() -> void:
	assert(demon != null, "DemonAnimation: assign the Demon to Demon.")
	assert(sprite != null, "DemonAnimation: assign the AnimatedSprite2D to Sprite.")


func _process(delta: float) -> void:
	sprite.flip_h = demon.get_facing() < 0.0
	if demon.get_state() == Demon.State.CHARMED:
		if sprite.is_playing():
			sprite.pause()
		return
	var speed: float = demon.velocity.x
	var on_floor: bool = demon.is_on_floor()
	_landing_left = maxf(_landing_left - delta, 0.0)
	if on_floor and _falling:
		_landing_left = land_time
	_falling = not on_floor and demon.velocity.y > top_band
	match pose_for(demon.get_state(), on_floor, speed, run_min_speed, walk_max_speed,
			demon.velocity.y, top_band, not is_zero_approx(_landing_left)):
		Pose.RUN:
			_play_in_pace(RUN, speed, stride_length)
		Pose.WALK:
			_play_in_pace(WALK, speed, walk_stride_length)
		Pose.RISE:
			_show_still(RUN, rise_frame)
		Pose.LEAP:
			_show_still(RUN, top_frame)
		Pose.FALL:
			_show_still(RUN, fall_frame)
		Pose.LAND:
			_show_still(RUN, land_frame)
		Pose.IDLE:
			if sprite.animation != IDLE or not sprite.is_playing():
				sprite.play(IDLE)
			sprite.speed_scale = 1.0


## The pose for a state, being on the floor or not, and a speed across, + or -.
static func pose_for(state: Demon.State, on_floor: bool, speed: float, min_speed: float,
		run_from: float, fall_speed: float = 0.0, band: float = 0.0,
		landing: bool = false) -> Pose:
	if not on_floor:
		if fall_speed < -band:
			return Pose.RISE
		return Pose.FALL if fall_speed > band else Pose.LEAP
	if landing and (state in LEAPING_STATES or absf(speed) < min_speed):
		return Pose.LAND
	if state in STANDING_STATES:
		return Pose.IDLE
	if absf(speed) >= run_from:
		return Pose.RUN
	return Pose.WALK if absf(speed) >= min_speed else Pose.IDLE


## The Sprite's speed_scale that plays frame_count frames for every stride px moved at speed px/s.
static func run_speed_scale(speed: float, stride: float, frame_count: int, fps: float) -> float:
	return absf(speed) / stride * frame_count / fps


## Plays animation at the pace of speed: one loop of its frames every stride px.
func _play_in_pace(animation: StringName, speed: float, stride: float) -> void:
	if sprite.animation != animation or not sprite.is_playing():
		sprite.play(animation)
	sprite.speed_scale = run_speed_scale(speed, stride,
			sprite.sprite_frames.get_frame_count(animation),
			sprite.sprite_frames.get_animation_speed(animation))


## Shows one frame of animation and holds it.
func _show_still(animation: StringName, frame: int) -> void:
	if sprite.animation != animation or sprite.is_playing():
		sprite.play(animation)
		sprite.pause()
	sprite.speed_scale = 1.0
	if sprite.frame != frame:
		sprite.frame = frame
