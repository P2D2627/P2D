class_name GluttonSounds
extends Node2D

## The glutton heard: the man bouncing on it, its pour, its spit and where the spit lands.
## Each sound is a SoundEmitter child that plays only when told, heard from the man, as the dogs'.
## The pour's splash is the pour's own: its Sound node, in vomit_pour.tscn.

## The quietest a one-shot is faded to before it stops, in dB.
const FADED_DB: float = -60.0

@export var glutton: Glutton
@export var bounce_pad: BouncePad
## Plays as the man bounces off its top.
@export var bounce: SoundEmitter
## Plays once for each pour, from Pour Lead before the stream starts: the warning at its head, then
## the gush.
@export var pour: SoundEmitter
## Plays from its mouth as it flings a spit.
@export var spit: SoundEmitter
## Plays where each of its spits lands: on a floor, a wall or the man. Top Level, so it stays where
## the spit landed as the glutton walks on.
@export var spit_splash: SoundEmitter

@export_group("Timing")
## How long before the stream starts the pour's sound starts, in s: the warning at its head.
@export_range(0.0, 3.0, 0.01, "suffix:s") var pour_lead: float = 0.5
## How long the pour's sound takes to fade out when the crucifix charms the glutton before its stream
## is over, in s.
@export_range(0.0, 1.0, 0.01, "suffix:s") var cut_fade: float = 0.15

## Physics frames left before the pour's sound starts; -1 while none is coming.
var _pour_frames_left: int = -1
## The pour emitter's one-shot volume as set in its scene, in dB, which a cut fades from.
var _pour_volume_db: float = 0.0
## The fade of a pour cut short, while it runs.
var _cut: Tween = null


func _ready() -> void:
	assert(glutton != null, "GluttonSounds: assign its Glutton.")
	glutton.state_changed.connect(_on_glutton_state_changed)
	glutton.spat.connect(_on_glutton_spat)
	if bounce_pad != null:
		bounce_pad.touched.connect(_on_bounce_pad_touched)
	if pour != null:
		_pour_volume_db = pour.one_shot_volume_db


# After the glutton's own physics, its parent's, which changes its state.
func _physics_process(_delta: float) -> void:
	if _pour_frames_left < 0:
		return
	if _pour_frames_left > 0:
		_pour_frames_left -= 1
		return
	_pour_frames_left = -1
	_play_pour(0.0)


## Physics frames from the warning of a pour to its sound: the stream starts Warning Time and a frame
## after the warning does. Zero or less, the sound starts at once, that many frames into it.
func get_pour_wait_frames() -> int:
	return glutton.stats.get_warning_frames() + 1 - roundi(pour_lead * Engine.physics_ticks_per_second)


func _play_pour(from: float) -> void:
	if pour == null:
		return
	_stop_the_cut()
	pour.global_position = glutton.get_mouth_position()
	pour.play_one_shot(0.0, from)


## Fades the pour's sound out, Cut Fade long, and stops it.
func _cut_the_pour() -> void:
	_pour_frames_left = -1
	if pour == null or pour.one_shot_player == null or not pour.one_shot_player.playing:
		return
	_stop_the_cut()
	_cut = create_tween()
	_cut.tween_property(pour, "one_shot_volume_db", FADED_DB, cut_fade)
	_cut.tween_callback(_end_the_cut)


func _end_the_cut() -> void:
	pour.one_shot_player.stop()
	pour.one_shot_volume_db = _pour_volume_db
	_cut = null


func _stop_the_cut() -> void:
	if _cut != null and _cut.is_valid():
		_cut.kill()
	_cut = null
	pour.one_shot_volume_db = _pour_volume_db


func _on_glutton_state_changed(previous: Glutton.State, current: Glutton.State) -> void:
	if current == Glutton.State.WARNING and glutton.get_coming_vomit() == Glutton.Vomit.POUR:
		var wait: int = get_pour_wait_frames()
		if wait > 0:
			_pour_frames_left = wait
		else:
			_play_pour(-wait / float(Engine.physics_ticks_per_second))
	elif current == Glutton.State.CHARMED \
			and (previous == Glutton.State.WARNING or previous == Glutton.State.POUR):
		_cut_the_pour()


func _on_glutton_spat(lump: VomitSpit) -> void:
	lump.landed.connect(_on_spit_landed)
	if spit == null:
		return
	spit.global_position = glutton.get_mouth_position()
	spit.play_one_shot(0.0)


func _on_spit_landed(at: Vector2, _on_man: bool) -> void:
	if spit_splash == null:
		return
	spit_splash.global_position = at
	spit_splash.play_one_shot(0.0)


func _on_bounce_pad_touched(_man: Player) -> void:
	if bounce != null:
		bounce.play_one_shot(0.0)
