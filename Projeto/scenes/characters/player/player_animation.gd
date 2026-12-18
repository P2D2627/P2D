class_name PlayerAnimation
extends Node

## Plays the man's animation for where he is and how he moves: on the floor idle or walk.

const IDLE: StringName = &"idle"
const WALK: StringName = &"walk"
const CROSS_IDLE: StringName = &"cross_idle"
const CROSS_WALK: StringName = &"cross_walk"
const JUMP: StringName = &"jump"
const FALL: StringName = &"fall"
const WALL_SLIDE: StringName = &"wall_slide"
const HURT: StringName = &"hurt"
const ESCAPE: StringName = &"escape"
## The demon's stomach biting, once through, over the bite's or the miss's seconds.
const EAT: StringName = &"eat"
## The jump's frames, as main_character_jump draws them: crouched to push off.
const TAKE_OFF_FRAME: int = 0
const RISE_FRAME: int = 1
const APEX_FRAME: int = 2
const FALL_FRAME: int = 3
const FAST_FALL_FRAME: int = 4

@export var player: Player
@export var sprite: AnimatedSprite2D
## The crucifix he holds up.
@export var crucifix: Crucifix
## The demon's stomach: each bite plays eat.
@export var stomach: Stomach
## Least speed across on the floor for walk; below it, idle.
@export_range(0.0, 200.0, 1.0, "suffix:px/s") var walk_min_speed: float = 20.0

@export_group("Walk cycle")
## How far he runs in one step, from one planted foot to the next.
@export_range(20.0, 1000.0, 10.0, "suffix:px") var step_length: float = 220.0
## How many steps the walk's art draws in one loop, one per foot: 2 in its 12 frames.
@export_range(1, 8, 1) var steps_per_loop: int = 2
## How many of walk's frames walk is ahead of cross_walk at the same moment of the step.
@export_range(-12.0, 12.0, 0.25) var cross_walk_lead: float = 2.0

@export_group("Jump frames")
## How long the crouched frame shows after a jump off the floor.
@export_range(0.0, 0.3, 0.01, "suffix:s") var take_off_time: float = 0.05
## Up or down slower than this, after going up, he is at the top of the jump.
@export_range(0.0, 1500.0, 10.0, "suffix:px/s") var apex_speed: float = 300.0
## Falling this fast or faster, he braces for the landing.
@export_range(0.0, 3000.0, 10.0, "suffix:px/s") var fast_fall_speed: float = 900.0

@export_group("Escape")
## Where each pose of escape starts, in order, measured on the art.
@export var escape_pose_frames: Array[int] = [0, 2]

## Seconds of the take-off frame left.
var _take_off_left: float = 0.0
## True once he has gone up faster than apex_speed since he last stood on the floor.
var _rose: bool = false
## Seconds of eat left; 0 while he does not bite.
var _eat_left: float = 0.0
## The Sprite's speed_scale that plays eat once in the bite's seconds.
var _eat_speed: float = 1.0


func _ready() -> void:
	assert(player != null, "PlayerAnimation: assign the Player to Player.")
	assert(sprite != null, "PlayerAnimation: assign the AnimatedSprite2D to Sprite.")
	assert(not sprite.sprite_frames.has_animation(ESCAPE) or are_valid_pose_frames(
			escape_pose_frames, sprite.sprite_frames.get_frame_count(ESCAPE)),
			"PlayerAnimation: escape's poses must start in order, once each, within its frames.")
	# The signal also gives how late and how buffered the jump was, which the drawing does not need.
	player.jumped.connect(_on_jumped.unbind(2))
	if stomach != null and sprite.sprite_frames.has_animation(EAT):
		stomach.bit.connect(_on_bit.unbind(1))
		stomach.missed.connect(_on_missed)


func _process(delta: float) -> void:
	_take_off_left = maxf(_take_off_left - delta, 0.0)
	_eat_left = maxf(_eat_left - delta, 0.0)
	if _eat_left > 0.0 and player.get_state() != Player.State.GRABBED:
		if sprite.animation != EAT:
			sprite.play(EAT)
		sprite.speed_scale = _eat_speed
		return
	if player.get_state() == Player.State.ON_FLOOR:
		_rose = false
	elif player.velocity.y < -apex_speed:
		_rose = true
	# The jump's own frame on the floor still shows the take-off.
	var taking_off: bool = (_take_off_left > 0.0 and not player.is_knocked_back()
			and player.get_state() != Player.State.GRABBED)
	var choice: StringName = JUMP if taking_off else animation_for(player.get_state(),
			player.velocity, player.is_knocked_back(), walk_min_speed)
	if crucifix != null and crucifix.is_raised():
		choice = with_crucifix(choice)
	var animation: StringName = shown_animation(choice, sprite.sprite_frames)
	if animation == JUMP:
		_show_still(JUMP, air_frame_for(player.velocity.y, taking_off, _rose, apex_speed,
				fast_fall_speed))
	elif sprite.animation != animation or not sprite.is_playing():
		_play(animation)
	# Sliding down, he faces the wall, as pushing into it turns him.
	if animation == WALL_SLIDE and player.is_on_wall():
		sprite.flip_h = player.get_wall_normal().x < 0.0
	# cross_walk lasts as long per loop as walk, so walk's scale keeps its feet on the ground too.
	if animation == WALK or animation == CROSS_WALK:
		sprite.speed_scale = walk_speed_scale(absf(player.velocity.x))
	else:
		sprite.speed_scale = 1.0


## The animation for a state, a velocity and a knockback, whether the SpriteFrames has it or not.
static func animation_for(state: Player.State, velocity: Vector2, knocked_back: bool,
		min_walk_speed: float) -> StringName:
	if state == Player.State.GRABBED:
		return ESCAPE
	if knocked_back:
		return HURT
	match state:
		Player.State.ON_FLOOR:
			return WALK if absf(velocity.x) >= min_walk_speed else IDLE
		Player.State.ON_WALL:
			return JUMP if velocity.y < 0.0 else WALL_SLIDE
	return JUMP if velocity.y < 0.0 else FALL


## The animation that shows for animation while the crucifix is up.
static func with_crucifix(animation: StringName) -> StringName:
	match animation:
		IDLE:
			return CROSS_IDLE
		WALK:
			return CROSS_WALK
	return animation


## The animation without the crucifix that animation draws with it, or animation itself.
static func plain_of(animation: StringName) -> StringName:
	match animation:
		CROSS_IDLE:
			return IDLE
		CROSS_WALK:
			return WALK
	return animation


## What shows while an animation has no art yet: the crucifix's art shows as the same without it.
static func fallback_for(animation: StringName) -> StringName:
	match animation:
		CROSS_IDLE, CROSS_WALK:
			return plain_of(animation)
		WALL_SLIDE:
			return FALL
		FALL:
			return JUMP
	return IDLE


## The animation that shows for choice: choice itself if frames has it.
static func shown_animation(choice: StringName, frames: SpriteFrames) -> StringName:
	var animation: StringName = choice
	while animation != IDLE and not frames.has_animation(animation):
		animation = fallback_for(animation)
	return animation


## The jump's frame for a speed up or down.
static func air_frame_for(velocity_y: float, taking_off: bool, rose: bool, apex_limit: float,
		fast_fall_limit: float) -> int:
	if taking_off:
		return TAKE_OFF_FRAME
	if velocity_y < -apex_limit:
		return RISE_FRAME
	if velocity_y < apex_limit and rose:
		return APEX_FRAME
	if velocity_y < fast_fall_limit:
		return FALL_FRAME
	return FAST_FALL_FRAME


## The start of the pose after the one frame is in, for poses that start at pose_frames, in order.
static func next_pose_frame(frame: int, pose_frames: Array[int]) -> int:
	if pose_frames.is_empty():
		return frame
	var pose: int = pose_frames.size() - 1
	for index: int in pose_frames.size():
		if pose_frames[index] <= frame:
			pose = index
	return pose_frames[(pose + 1) % pose_frames.size()]


## Where an animation of to_count frames is, as frame plus progress.
static func carried_position(position: float, from_count: int, to_count: int,
		ahead_loops: float) -> float:
	return fposmod((position / from_count + ahead_loops) * to_count, to_count)


## True when pose_frames starts at least one pose and the poses start in order, once each.
static func are_valid_pose_frames(pose_frames: Array[int], frame_count: int) -> bool:
	if pose_frames.is_empty() or pose_frames[0] < 0 or pose_frames[-1] >= frame_count:
		return false
	for index: int in range(1, pose_frames.size()):
		if pose_frames[index] <= pose_frames[index - 1]:
			return false
	return true


## The Sprite's speed_scale that makes the walk play one step per step_length at speed px/s.
func walk_speed_scale(speed: float) -> float:
	var frames_per_step: float = (float(sprite.sprite_frames.get_frame_count(WALK))
			/ steps_per_loop)
	var frames_per_second: float = speed / step_length * frames_per_step
	return frames_per_second / sprite.sprite_frames.get_animation_speed(WALK)


func _play(animation: StringName) -> void:
	var from: StringName = plain_of(animation)
	var position: float = 0.0
	if (sprite.is_playing() and sprite.animation != animation
			and plain_of(sprite.animation) == from):
		from = sprite.animation
		position = sprite.frame + sprite.frame_progress
	sprite.play(animation)
	var frames: SpriteFrames = sprite.sprite_frames
	if from == animation or not frames.has_animation(from):
		return
	var at: float = carried_position(position, frames.get_frame_count(from),
			frames.get_frame_count(animation), _loops_ahead(from, animation))
	sprite.set_frame_and_progress(floori(at), at - floori(at))


## How far to runs ahead of from, in loops.
func _loops_ahead(from: StringName, to: StringName) -> float:
	if not (from == WALK and to == CROSS_WALK or from == CROSS_WALK and to == WALK):
		return 0.0
	var lead: float = cross_walk_lead / sprite.sprite_frames.get_frame_count(WALK)
	return lead if to == WALK else -lead


## Shows one frame of animation and holds it: the code picks the frame, not the clock.
func _show_still(animation: StringName, frame: int) -> void:
	if sprite.animation != animation or sprite.is_playing():
		sprite.play(animation)
		sprite.pause()
	if sprite.frame != frame:
		sprite.frame = frame


func struggle(pressed: bool = true) -> void:
	if pressed and sprite.animation == ESCAPE:
		sprite.frame = next_pose_frame(sprite.frame, escape_pose_frames)


func is_eating() -> bool:
	return _eat_left > 0.0


func _on_jumped() -> void:
	_take_off_left = take_off_time


func _on_bit() -> void:
	_start_eating(stomach.stats.bite_time)


func _on_missed() -> void:
	_start_eating(stomach.stats.miss_time)


## Plays eat from its first frame, once through in seconds.
func _start_eating(seconds: float) -> void:
	if seconds <= 0.0:
		return
	var frames: SpriteFrames = sprite.sprite_frames
	_eat_left = seconds
	_eat_speed = frames.get_frame_count(EAT) / (frames.get_animation_speed(EAT) * seconds)
	sprite.play(EAT)
	sprite.frame = 0
	sprite.speed_scale = _eat_speed
