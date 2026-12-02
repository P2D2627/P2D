class_name AmbienceLayer
extends Node2D

## One layer of a level's ambience: one-shot sounds, such as thunder, gusts of wind or whispers.

## A sound started to play from position, in the world.
signal sound_played(position: Vector2, travel: int)

## Which way the unpanned sounds travel across the screen, as their own panning carries them.
enum Travel { NONE, LEFT_TO_RIGHT, RIGHT_TO_LEFT }

## The sounds to pick from.
@export var sounds: AudioStream
@export var player: AudioStreamPlayer2D
## A placed sound keeps its place on the screen while it plays, as the camera moves on.
@export var follow_screen: bool = true
## The bus both players play on, such as one whose sound turns the beds down (the gusts'); empty.
@export var bus: StringName = &""
## Starts the countdown to the first sound on entering the tree.
@export var autostart: bool = true

@export_group("Unpanned")
## Sounds that keep their own stereo: Godot neither places them nor pans them.
@export var unpanned_sounds: AudioStream
## Plays the unpanned sounds, as they are: not a 2D player.
@export var unpanned_player: AudioStreamPlayer
## The share of the sounds that come from Unpanned Sounds when there are Sounds too.
@export_range(0.0, 0.5, 0.01) var unpanned_share: float = 0.33
## Which way the unpanned sounds travel across the screen, told with sound_played.
@export var unpanned_travel: Travel = Travel.NONE
## Pans each unpanned sound to a side picked at random, as far as a pan picked between x and y.
@export var side_pan: Vector2 = Vector2.ZERO

@export_group("Timing")
## The shortest wait from the start of one sound to the start of the next.
@export_range(0.5, 300.0, 0.5, "suffix:s") var min_gap: float = 8.0
## The longest wait from the start of one sound to the start of the next.
@export_range(0.5, 300.0, 0.5, "suffix:s") var max_gap: float = 25.0

@export_group("Placement")
## How far to either side of the centre of the screen a sound can come from.
@export_range(0.0, 3000.0, 10.0, "suffix:px") var horizontal_spread: float = 900.0
## How far above or below the centre of the screen a sound can come from.
@export_range(0.0, 3000.0, 10.0, "suffix:px") var vertical_spread: float = 300.0

## Seconds until the next sound plays.
var _time_left: float = 0.0
## Whether the last sound was an unpanned one, so the next is not.
var _last_unpanned: bool = false
## Whether the countdown runs, and whether a placed sound playing keeps Offset from the centre of.
var _running: bool = false
var _following: bool = false
var _offset: Vector2 = Vector2.ZERO


func _ready() -> void:
	set_process(false)
	if player != null and sounds != null:
		player.stream = sounds
	if unpanned_player != null and unpanned_sounds != null:
		unpanned_player.stream = unpanned_sounds
	if bus != &"" and player != null:
		player.bus = bus
	if bus != &"" and unpanned_player != null:
		unpanned_player.bus = bus
	if not _has_placed() and not _has_unpanned():
		push_warning("AmbienceLayer %s: no Sounds or Unpanned Sounds, with their player, to play."
				% name)
	if _side_panned() and BusPan.panner_of(unpanned_player.bus) == null:
		push_warning("AmbienceLayer %s: Side Pan is set, but the bus %s has no Panner."
				% [name, unpanned_player.bus])
	if autostart:
		start()


func _process(delta: float) -> void:
	# Before the countdown: a sound started on this frame is not playing yet.
	if _following:
		if player.playing:
			player.global_position = _screen_centre() + _offset
		else:
			_following = false
	if _running:
		_time_left -= delta
		if _time_left <= 0.0:
			_play_one()
			_time_left = _next_gap()
	if not _running and not _following:
		set_process(false)


## Starts the countdown to the next sound, from a whole gap.
func start() -> void:
	_time_left = _next_gap()
	_running = true
	set_process(true)


## Stops new sounds; the one playing ends on its own.
func stop() -> void:
	_running = false


func is_running() -> bool:
	return _running


func _play_one() -> void:
	if _next_is_unpanned():
		_last_unpanned = true
		var travel: int = _unpanned_travel_sign()
		if _side_panned():
			var side: float = -1.0 if randf() < 0.5 else 1.0
			BusPan.set_pan(unpanned_player.bus, side * randf_range(minf(side_pan.x, side_pan.y),
					maxf(side_pan.x, side_pan.y)))
			# From its side towards the other, as a placed sound.
			travel = -int(side)
		unpanned_player.play()
		sound_played.emit(_screen_centre(), travel)
		return
	if not _has_placed():
		return
	_last_unpanned = false
	var offset := Vector2(randf_range(-horizontal_spread, horizontal_spread),
			randf_range(-vertical_spread, vertical_spread))
	player.global_position = _screen_centre() + offset
	player.play()
	_offset = offset
	_following = follow_screen
	# From its side towards the other: heard on the left (offset below 0), it travels to the right.
	sound_played.emit(player.global_position, -int(signf(offset.x)))


## Whether the next sound comes from Unpanned Sounds.
func _next_is_unpanned() -> bool:
	if not _has_unpanned():
		return false
	if not _has_placed():
		return true
	if _last_unpanned:
		return false
	var share: float = clampf(unpanned_share, 0.0, 0.5)
	return randf() < share / (1.0 - share)


func _has_placed() -> bool:
	return player != null and sounds != null


func _has_unpanned() -> bool:
	return unpanned_player != null and unpanned_sounds != null


## Whether the unpanned sounds are panned to a side: Side Pan is not 0 and 0.
func _side_panned() -> bool:
	return _has_unpanned() and maxf(side_pan.x, side_pan.y) > 0.0


func _unpanned_travel_sign() -> int:
	match unpanned_travel:
		Travel.LEFT_TO_RIGHT:
			return 1
		Travel.RIGHT_TO_LEFT:
			return -1
	return 0


func _next_gap() -> float:
	return randf_range(minf(min_gap, max_gap), maxf(min_gap, max_gap))


## The centre of what the camera shows, where the sounds are heard from; without a camera.
func _screen_centre() -> Vector2:
	var camera: Camera2D = get_viewport().get_camera_2d()
	if camera == null:
		return global_position
	return camera.get_screen_center_position()
