class_name RumblePulse
extends Resource

## One vibration of the controller for a moment: how hard each of its two motors runs, from 0 to 1.

## The small fast motor: a sharp buzz.
@export_range(0.0, 1.0, 0.05) var weak: float = 0.0
## The big slow motor: a heavy thud.
@export_range(0.0, 1.0, 0.05) var strong: float = 0.0
## How long it lasts.
@export_range(0.0, 1.0, 0.01, "suffix:s") var duration: float = 0.0
## The share of its time, at the end, over which it fades to nothing, in a straight line.
@export_range(0.0, 1.0, 0.05) var fade: float = 0.0


func _init(pulse_weak: float = 0.0, pulse_strong: float = 0.0, pulse_duration: float = 0.0,
		pulse_fade: float = 0.0) -> void:
	weak = pulse_weak
	strong = pulse_strong
	duration = pulse_duration
	fade = pulse_fade


## A new pulse weight of the way from this one to other, each value in a straight line.
func blended_with(other: RumblePulse, weight: float) -> RumblePulse:
	var kept: float = 0.0 if is_nan(weight) else clampf(weight, 0.0, 1.0)
	return RumblePulse.new(lerpf(weak, other.weak, kept), lerpf(strong, other.strong, kept),
			lerpf(duration, other.duration, kept), lerpf(fade, other.fade, kept))
