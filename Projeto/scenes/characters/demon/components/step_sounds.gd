class_name StepSounds
extends AudioStreamPlayer2D

## The steps of a demon, heard where it walks: the man's own step files, at a pitch of its own (placeholder).

## The drawing whose walk the steps follow.
@export var sprite: AnimatedSprite2D
## The animations that walk, each with the same number of frames.
@export var walk_animations: Array[StringName] = [&"walk"]
## The walk's frames where a step plays, one per foot.
@export var step_frames: Array[int] = [0, 4]
@export var sounds: Array[AudioStream] = []
## The normal pitch of its steps: below 1 is deeper than the man's, above 1 is higher.
@export_range(0.3, 2.0, 0.01) var pitch: float = 1.0
## How far each step's pitch can move from Pitch, either way.
@export_range(0.0, 0.2, 0.005) var pitch_variation: float = 0.04

var _last_frame: int = Footsteps.NOT_WALKING
var _last_foot: int = Footsteps.NO_FOOT
var _last_walk: StringName


func _ready() -> void:
	assert(sprite != null and not sounds.is_empty(), "StepSounds: assign the Sprite and the Sounds.")


func _process(_delta: float) -> void:
	var walk: StringName = sprite.animation
	if not walk_animations.has(walk) or not sprite.is_playing():
		_last_frame = Footsteps.NOT_WALKING
		_last_foot = Footsteps.NO_FOOT
		return
	if walk != _last_walk:
		_last_frame = Footsteps.NOT_WALKING
		_last_walk = walk
	var frame: int = sprite.frame
	var foot: int = Footsteps.reached_foot(_last_frame, frame, sprite.sprite_frames.get_frame_count(walk),
			step_frames)
	if Footsteps.takes_turn(foot, _last_foot, step_frames.size()):
		stream = sounds.pick_random() as AudioStream
		pitch_scale = pitch * (1.0 + randf_range(-pitch_variation, pitch_variation))
		play()
		_last_foot = foot
	_last_frame = frame
