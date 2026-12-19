class_name BrambleRattle
extends Node

## The brambles rattle as a passing gust reaches them: the strip nearest the man, once per gust.
## Every strip within hearing shakes with it.

## The ambience layer whose sounds are the gusts: each one rattles the brambles.
@export var wind_layer: AmbienceLayer
## Plays the rattle where the nearest strip is, heard from the man.
@export var emitter: SoundEmitter
## When the rattle starts after the gust's sound, in s: as the embers come onto the screen.
@export_range(0.0, 3.0, 0.01, "suffix:s") var delay: float = 0.49

## Seconds until the rattle of the gust blowing now; below 0, no gust waits.
var _time_left: float = -1.0


func _ready() -> void:
	set_process(false)
	if emitter == null:
		push_warning("BrambleRattle %s: no Emitter to play the rattle." % name)
	if wind_layer != null:
		wind_layer.sound_played.connect(_on_wind_layer_sound_played)


func _process(delta: float) -> void:
	_time_left -= delta
	if _time_left <= 0.0:
		set_process(false)
		_time_left = -1.0
		rattle()


## Rattles the strip nearest the man now, if one is within the Emitter's hearing, and shakes every
## strip within hearing; true if it did.
func rattle() -> bool:
	if emitter == null:
		return false
	var ear: Vector2 = emitter.get_ear_position()
	var nearest: Vector2 = Vector2.ZERO
	var nearest_distance: float = INF
	var heard: Array[LethalSpikes] = []
	for node: Node in get_tree().get_nodes_in_group(LethalSpikes.GROUP):
		var strip: LethalSpikes = node as LethalSpikes
		if strip == null or not strip.is_visible_in_tree():
			continue
		var point: Vector2 = strip.get_nearest_point(ear)
		var distance: float = point.distance_to(ear)
		if distance <= emitter.hearing_distance:
			heard.append(strip)
		if distance < nearest_distance:
			nearest_distance = distance
			nearest = point
	if nearest_distance > emitter.hearing_distance:
		return false
	emitter.global_position = nearest
	emitter.play_one_shot(0.0)
	for strip: LethalSpikes in heard:
		strip.gust()
	return true


func _on_wind_layer_sound_played(_position: Vector2, _travel: int) -> void:
	_time_left = delay
	set_process(true)
