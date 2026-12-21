class_name VomitPourSound
extends Node2D

## The glutton's pour heard: its stream at the mouth, and its splash where it lands.
## It reads the pour each frame, as the Art does, so the splash is heard on the frame it is drawn.
## Its slots take SoundEmitter scenes, as fire_sound.tscn; an empty slot plays nothing.
## As the pour starts it moves out of it, beside it, so its loops fade out after the pour is gone.

## Each time the stream hits what it lands on: where, in the world, and what that is.
signal splashed(at: Vector2, surface: Surface)

## What the stream lands on: a floor; the man, or nothing within its fall limit; the crucifix's reach.
enum Surface { FLOOR, MAN, CRUCIFIX }

## The gain a loop is set to at its quietest, as a share of its volume; at 0 its emitter is off.
const SILENT_GAIN: float = 0.001

## The pour it hears.
@export var pour: VomitPour
## A SoundEmitter scene: its Loop plays while the mouth pours, its One Shots once as it starts.
@export var pour_sound: PackedScene
## A SoundEmitter scene: its Loop plays from the first landing until the stream is gone, and its
## One Shots each time the stream hits what it lands on.
@export var splash_sound: PackedScene

@export_group("Timing")
## How long a loop takes to come in, and to go, in s.
@export_range(0.0, 1.0, 0.01, "suffix:s") var fade_in: float = 0.05
@export_range(0.0, 3.0, 0.01, "suffix:s") var fade_out: float = 0.3
## The shortest wait from one hit to the next, in s, as when the man jumps in the stream.
@export_range(0.0, 1.0, 0.01, "suffix:s") var min_hit_gap: float = 0.15

var _pour_emitter: SoundEmitter = null
var _splash_emitter: SoundEmitter = null
## Each loop's volume as set in its scene, in dB, and its gain now, from 0 to 1.
var _pour_volume_db: float = 0.0
var _splash_volume_db: float = 0.0
var _pour_gain: float = 0.0
var _splash_gain: float = 0.0
## True once the mouth has started, and once the stream has first landed.
var _started: bool = false
var _has_landed: bool = false
## Whether its front was down on what it lands on last frame, and what that was.
var _landed: bool = false
var _surface: Surface = Surface.FLOOR
## Seconds since the last hit.
var _since_hit: float = INF


func _ready() -> void:
	assert(pour != null, "VomitPourSound: assign its Pour.")
	_pour_emitter = _make_emitter(pour_sound)
	_splash_emitter = _make_emitter(splash_sound)
	if _pour_emitter != null:
		_pour_volume_db = _pour_emitter.loop_volume_db
	if _splash_emitter != null:
		_splash_volume_db = _splash_emitter.loop_volume_db
	_fade(0.0, false, false)
	_leave_the_pour.call_deferred()


func _physics_process(delta: float) -> void:
	_since_hit += delta
	if not is_instance_valid(pour) or pour.is_queued_for_deletion():
		_fade(delta, false, false)
		if _is_quiet():
			queue_free()
		return
	if not pour.is_started():
		return
	if not _started:
		_started = true
		_start_the_mouth()
	_follow_the_landing()
	_fade(delta, not pour.is_stopped(), _has_landed)


## Where the stream lands now, in the world: on top of what it lands on, under the end of its foot.
func get_landing_point() -> Vector2:
	return pour.global_position + Vector2(pour.get_way() * pour.get_reach(),
			pour.get_length() - pour.get_reach() - VomitPour.CONTACT_DEPTH)


## The emitter scene's own, as a child, told when to play by this; null for an empty slot.
func _make_emitter(scene: PackedScene) -> SoundEmitter:
	if scene == null:
		return null
	var emitter: SoundEmitter = scene.instantiate() as SoundEmitter
	if emitter == null:
		push_warning("VomitPourSound %s: its scenes must be SoundEmitters." % name)
		return null
	emitter.plays_on_its_own = false
	emitter.enabled = false
	add_child(emitter)
	return emitter


## Out of the pour, beside it, so it outlives it.
func _leave_the_pour() -> void:
	if not is_instance_valid(pour) or get_parent() != pour or pour.get_parent() == null:
		return
	reparent(pour.get_parent())


func _start_the_mouth() -> void:
	if _pour_emitter == null:
		return
	_pour_emitter.global_position = pour.global_position
	_pour_emitter.enabled = true
	_pour_emitter.play_one_shot(0.0)


## Keeps the splash on the landing point, and hits as the front comes down or what it lands on changes.
## A hit within Min Hit Gap of the last is held back, and comes once the gap is over if it still lands.
func _follow_the_landing() -> void:
	var at: Vector2 = get_landing_point()
	if _splash_emitter != null:
		_splash_emitter.global_position = at
	var landed: bool = pour.get_front() >= pour.get_length()
	var surface: Surface = _surface_now()
	_has_landed = _has_landed or landed
	if not landed:
		_landed = false
		return
	if (_landed and surface == _surface) or _since_hit < min_hit_gap:
		return
	_landed = true
	_surface = surface
	_since_hit = 0.0
	if _splash_emitter != null:
		_splash_emitter.enabled = true
		_splash_emitter.play_one_shot(0.0)
	splashed.emit(at, surface)


func _surface_now() -> Surface:
	if pour.is_held_off():
		return Surface.CRUCIFIX
	return Surface.FLOOR if pour.is_landing_on_floor() else Surface.MAN


## Moves each loop's gain towards on or off, Fade In or Fade Out long.
func _fade(delta: float, pour_on: bool, splash_on: bool) -> void:
	_pour_gain = _fade_one(_pour_emitter, _pour_volume_db, _pour_gain, pour_on, delta)
	_splash_gain = _fade_one(_splash_emitter, _splash_volume_db, _splash_gain, splash_on, delta)


## One loop's next gain: its emitter is on while it fades in or sounds, off once silent.
func _fade_one(emitter: SoundEmitter, volume_db: float, gain: float, on: bool, delta: float) -> float:
	if emitter == null:
		return 0.0
	var time: float = fade_in if on else fade_out
	var target: float = 1.0 if on else 0.0
	var next: float = target if time <= 0.0 else move_toward(gain, target, delta / time)
	if on:
		emitter.enabled = true
	elif next <= 0.0:
		emitter.enabled = false
	emitter.loop_volume_db = volume_db + linear_to_db(maxf(next, SILENT_GAIN))
	return next


## True once both loops are off and no one-shot still rings.
func _is_quiet() -> bool:
	for emitter: SoundEmitter in [_pour_emitter, _splash_emitter]:
		if emitter == null:
			continue
		if emitter.enabled:
			return false
		if emitter.one_shot_player != null and emitter.one_shot_player.playing:
			return false
	return true
