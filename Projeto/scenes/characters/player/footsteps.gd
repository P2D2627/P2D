class_name Footsteps
extends AudioStreamPlayer

## The man's footsteps. A step plays each time the walk reaches one of Step Frames, so the sound
## lands with the drawing: the walk keeps pace with the ground (see PlayerAnimation) and the steps
## keep pace with the walk. Each step is one of the files of the set Double Layer picks, at random,
## with its pitch moved up to Pitch Variation either way.
##
## With the crucifix up he walks in cross_walk, whose steps play on Cross Step Frames. Raising or
## lowering it mid-stride swaps the two walks at the same moment of the step, but their art plants
## the feet a third of a frame apart, so a foot just heard in one can come again in the other. The
## feet take turns: a step plays only for the foot after the one heard last, so each foot planted is
## heard once.
##
## A plain AudioStreamPlayer, not a 2D one: the steps are the man's own, with no panning and no
## distance. Their volume is this node's Volume dB. It plays an AudioStreamPolyphonic, so a step's
## tail goes on under the next one and each step keeps its own pitch. It plays only while steps
## sound: the first step starts it, and it stops once the last step's file is over, so a run that
## quits standing still leaves nothing playing.

## A step was heard: stream is its file and pitch_scale its pitch. Dust or a camera bob can follow
## it.
signal step_played(stream: AudioStream, pitch_scale: float)

## What _last_frame holds while the walk is not playing.
const NOT_WALKING: int = -1
## No foot: none reached, or none heard since the walk started. The same as Array.find() gives for
## a frame that is not a step frame.
const NO_FOOT: int = -1

## The drawing whose walk the steps follow.
@export var sprite: AnimatedSprite2D
## The walk's name in the Sprite's SpriteFrames.
@export var walk_animation: StringName = &"walk"
## The walk's frames where a step plays, counted from 0, as the Sprite's Frame. 3 and 9 are the
## widest strides of the 12-frame walk, one per foot. Read on every frame, so it can be changed
## while the game runs (Remote tab); the next step frame reached after a change always plays.
@export var step_frames: Array[int] = [3, 9]:
	set(value):
		step_frames = value
		_last_foot = NO_FOOT
## The walk with the crucifix up, in the Sprite's SpriteFrames.
@export var cross_walk_animation: StringName = &"cross_walk"
## cross_walk's frames where a step plays, one per foot, in the order of Step Frames: the foot walk
## plants on 3 first, then the one on 9. Its art plants them on 1 and 5, as PlayerAnimation's Cross
## Walk Lead pairs them; a lead that pairs them the other way needs [5, 1]. Read on every frame, as
## Step Frames.
@export var cross_step_frames: Array[int] = [1, 5]:
	set(value):
		cross_step_frames = value
		_last_foot = NO_FOOT

@export_group("Sounds")
## On: the double steps, the front of the foot and then the heel on the floor (the _d files). Off:
## the single steps. Read on every step, so it can be changed while the game runs.
@export var double_layer: bool = false
## The single steps, one impact each.
@export var single_sounds: Array[AudioStream] = []
## The double steps, the front of the foot and then the heel.
@export var double_sounds: Array[AudioStream] = []
## How far each step's pitch can move from the normal, either way: 0.04 is 4% up or down.
@export_range(0.0, 0.2, 0.005) var pitch_variation: float = 0.04
## Steps that can sound at once. A file lasts up to 0.7 s and a step comes every 0.37 s at top
## speed, so two overlap; a step past Voices is not heard.
@export_range(1, 8, 1) var voices: int = 4

## The walk frame shown on the last frame, NOT_WALKING while no walk was playing.
var _last_frame: int = NOT_WALKING
## The walk _last_frame is a frame of.
var _last_walk: StringName
## The foot of the last step heard, as its place in its walk's step frames; NO_FOOT since no walk
## was playing or the step frames changed.
var _last_foot: int = NO_FOOT
## The voices of the AudioStreamPolyphonic this node plays, null while it is stopped.
var _playback: AudioStreamPlaybackPolyphonic
## Seconds since the last step.
var _since_last_step: float = 0.0
## The longest file of both sets, in seconds at its own pitch.
var _longest_file: float = 0.0


func _ready() -> void:
	assert(sprite != null, "Footsteps: assign the AnimatedSprite2D to Sprite.")
	assert(not single_sounds.is_empty(), "Footsteps: add the single steps to Single Sounds.")
	assert(not double_sounds.is_empty(), "Footsteps: add the double steps to Double Sounds.")
	var polyphonic: AudioStreamPolyphonic = AudioStreamPolyphonic.new()
	polyphonic.polyphony = voices
	stream = polyphonic
	for sound: AudioStream in single_sounds + double_sounds:
		_longest_file = maxf(_longest_file, sound.get_length())


## Runs after PlayerAnimation, which comes before it in the player, so it reads the frame this
## frame shows.
func _process(delta: float) -> void:
	_since_last_step += delta
	# The lowest pitch plays a file slowest, so its end comes latest.
	if _playback != null and _since_last_step > _longest_file / (1.0 - pitch_variation):
		stop()
		_playback = null
	var walk: StringName = sprite.animation
	if (walk != walk_animation and walk != cross_walk_animation) or not sprite.is_playing():
		_last_frame = NOT_WALKING
		_last_foot = NO_FOOT
		return
	# Swapped from the other walk, the last frame is one of its frames: the walk starts over, and
	# the foot heard last keeps the same foot from playing again.
	if walk != _last_walk:
		_last_frame = NOT_WALKING
		_last_walk = walk
	var steps: Array[int] = step_frames if walk == walk_animation else cross_step_frames
	var frame: int = sprite.frame
	var foot: int = reached_foot(_last_frame, frame, sprite.sprite_frames.get_frame_count(walk),
			steps)
	if takes_turn(foot, _last_foot, steps.size()):
		play_step()
		_last_foot = foot
	_last_frame = frame


## The foot, as its place in steps, of the last step frame reached going from last_frame to frame,
## forwards in a loop of frame_count frames, also when a slow frame skipped over it; NO_FOOT when
## none is. A hitch that skips both feet gives the later one, so the next foot still takes its turn.
## From NOT_WALKING, frame's own foot if it is a step frame: starting the walk on one counts as
## reaching it. Staying on a frame reaches nothing.
static func reached_foot(last_frame: int, frame: int, frame_count: int,
		steps: Array[int]) -> int:
	if last_frame == NOT_WALKING:
		return steps.find(frame)
	var foot: int = NO_FOOT
	var passed: int = posmod(frame - last_frame, frame_count)
	for offset: int in range(1, passed + 1):
		var reached: int = steps.find(posmod(last_frame + offset, frame_count))
		if reached != NO_FOOT:
			foot = reached
	return foot


## True when a step reached on foot plays: one was reached, and it is not last_foot, the foot heard
## last, as feet take turns. With fewer than two feet, a loop with one step frame, it always does.
static func takes_turn(foot: int, last_foot: int, feet: int) -> bool:
	return foot != NO_FOOT and (foot != last_foot or feet < 2)


## Plays one step now: a file of the set Double Layer picks, at random, at a pitch within Pitch
## Variation. Gives back its voice, AudioStreamPlaybackPolyphonic.INVALID_ID when all Voices are
## taken.
func play_step() -> int:
	if _playback == null:
		play()
		_playback = get_stream_playback() as AudioStreamPlaybackPolyphonic
	_since_last_step = 0.0
	var sounds: Array[AudioStream] = double_sounds if double_layer else single_sounds
	var step: AudioStream = sounds.pick_random() as AudioStream
	var pitch: float = 1.0 + randf_range(-pitch_variation, pitch_variation)
	# The bus only counts for sample playback, as on the web; it is this node's own, so the steps
	# keep to it either way.
	var voice: int = _playback.play_stream(step, 0.0, 0.0, pitch,
			AudioServer.PLAYBACK_TYPE_DEFAULT, bus)
	step_played.emit(step, pitch)
	return voice
