@tool
class_name FloorWindCannon
extends WindVent

## A wind cannon as wide as a floor that blows up all the time, with no rest and no warning, as an updraft.

## Taken off the man's top fall speed (1400) while he is in it: 10 barely slows his fall, 1000 holds it at 400, over 1400 lifts him.
@export_range(0.0, 3000.0, 10.0, "suffix:px/s") var wind_speed: float = 150.0


func _ready() -> void:
	super._ready()
	if Engine.is_editor_hint():
		return
	# One gust with no end: it ramps up once, as the level starts, and never stops.
	_phase = Phase.BLOW
	_phase_elapsed = 0.0
	_phase_length = INF


func get_strength() -> float:
	return wind_speed


# An updraft, not a wind: it lowers his top fall speed instead of holding his fall at his weight.
func _push_the_man(wind: Vector2) -> void:
	player.clear_wind(_source)
	player.set_updraft(_source, -wind.y)


func _stop_pushing_the_man() -> void:
	player.clear_updraft(_source)
