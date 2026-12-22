class_name CrucifixSounds
extends Node2D


## The crucifix whose sounds these are.
@export var crucifix: Crucifix
## How far each one-off sound's pitch can move from the normal, either way, each time it plays.
@export_range(0.0, 0.5, 0.005) var pitch_variation: float = 0.0015
## Plays the one-off sounds.
@export var cue: AudioStreamPlayer2D
## Plays its stream over and over while the crucifix is up, from the end of Raise Sound.
@export var hold: AudioStreamPlayer2D

@export_group("Sounds")
## The crucifix going up.
@export var raise_sound: AudioStream
## How far into its file the raise starts.
@export_range(0.0, 0.3, 0.005, "suffix:s") var raise_start: float = 0.07
## The crucifix going down when Crucifix is let go or the player leaves the floor.
@export var holster_sound: AudioStream
## How far into its file the holster starts.
@export_range(0.0, 0.3, 0.005, "suffix:s") var holster_start: float = 0.03
## The crucifix going down because its charge ran out, instead of Holster Sound.
@export var cooldown_sound: AudioStream
## The cooldown ending: the crucifix can go up again.
@export var available_sound: AudioStream
## How far into its file the available sound starts.
@export_range(0.0, 0.3, 0.005, "suffix:s") var available_start: float = 0.1
## A press of Crucifix during the cooldown.
@export var unavailable_sound: AudioStream

## True from the raise until its sound ends, or the crucifix goes down first.
var _raise_playing: bool = false
## True from ran_out until the lowered that follows it on the same frame.
var _ran_out: bool = false
## The hold's volume as the crucifix went up, which the warning wavers down from and goes back to.
var _hold_volume_db: float = 0.0


func _ready() -> void:
	assert(crucifix != null, "CrucifixSounds: assign the Crucifix to Crucifix.")
	assert(cue != null, "CrucifixSounds: assign an AudioStreamPlayer2D to Cue.")
	assert(hold != null, "CrucifixSounds: assign an AudioStreamPlayer2D to Hold.")
	set_process(false)
	crucifix.raised.connect(_on_raised)
	crucifix.ran_out.connect(_on_ran_out)
	crucifix.lowered.connect(_on_lowered)
	crucifix.cooldown_finished.connect(_on_cooldown_finished)
	crucifix.refused.connect(_on_refused)
	cue.finished.connect(_on_cue_finished)
	hold.finished.connect(_on_hold_finished)


## While the crucifix is up, the hold's volume follows its light: all of it until the warning.
func _process(_delta: float) -> void:
	hold.volume_db = _hold_volume_db + linear_to_db(crucifix.get_warning_pulse())


## Plays sound on the cue from from_position s into its file.
func _play_cue(sound: AudioStream, from_position: float = 0.0) -> void:
	if sound == null:
		return
	cue.stream = sound
	cue.pitch_scale = 1.0 + randf_range(-pitch_variation, pitch_variation)
	cue.play(from_position)


## The hold starts with no raise sound at once; otherwise when the raise ends.
func _on_raised() -> void:
	_hold_volume_db = hold.volume_db
	set_process(true)
	hold.stop()
	_raise_playing = raise_sound != null
	if _raise_playing:
		_play_cue(raise_sound, raise_start)
	else:
		hold.play()


func _on_ran_out() -> void:
	_ran_out = true


## Going down cuts the raise and the hold off, then plays the holster.
func _on_lowered() -> void:
	set_process(false)
	hold.volume_db = _hold_volume_db
	_raise_playing = false
	cue.stop()
	hold.stop()
	if _ran_out:
		_play_cue(cooldown_sound)
	else:
		_play_cue(holster_sound, holster_start)
	_ran_out = false


func _on_cooldown_finished() -> void:
	_play_cue(available_sound, available_start)


func _on_refused() -> void:
	_play_cue(unavailable_sound)


func _on_cue_finished() -> void:
	if _raise_playing:
		_raise_playing = false
		if crucifix.is_raised():
			hold.play()


## Only called when the file is not imported as a loop.
func _on_hold_finished() -> void:
	if crucifix.is_raised():
		hold.play()
