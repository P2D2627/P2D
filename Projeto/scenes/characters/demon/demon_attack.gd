class_name DemonAttack
extends Resource

## One of a demon's attacks (ADR 0020): when the demon starts it, how long it warns.

## The animations the demon's art is to have for its attacks.
const ANIMATIONS: Array[StringName] = [&"bite", &"lunge"]
## The fewest physics frames a warning lasts: the demon shows one even at a Warning Time of 0.
const LEAST_WARNING_FRAMES: int = 1

## The animation the art plays while the demon warns of this attack and lunges in it.
@export var animation: StringName = &"lunge"
## On, the demon keeps chasing the man while it warns, and then bites where it is, with no lunge.
@export var keeps_chasing: bool = false
## Distance, in px along the floor, under which the demon starts its warning before this attack.
@export_range(0.0, 1000.0, 10.0, "suffix:px") var attack_range: float = 360.0
## Most height difference, in px, between the demon's feet and the man's for it to attack.
@export_range(0.0, 200.0, 1.0, "suffix:px") var max_height_difference: float = 24.0
## Seconds the demon shows its warning before it attacks.
@export_range(0.0, 3.0, 0.05, "suffix:s") var warning_time: float = 0.35
## Most distance, in px, the lunge covers from take-off to landing on flat floor.
@export_range(0.0, 1000.0, 10.0, "suffix:px") var lunge_distance: float = 420.0
## Least distance, in px, the lunge covers, so it is never a little hop.
@export_range(0.0, 1000.0, 10.0, "suffix:px") var lunge_min_distance: float = 200.0
## How much of the man's going the lunge's aim takes in, from 0 to 1.
@export_range(0.0, 1.0, 0.05) var lead: float = 1.0
## Highest point, in px above take-off, of a lunge of Lunge Distance; a shorter one rises less.
@export_range(1.0, 200.0, 1.0, "suffix:px") var lunge_height: float = 32.0
## Seconds from take-off to the highest point of a lunge of Lunge Distance; on flat floor.
@export_range(0.05, 1.0, 0.01, "suffix:s") var lunge_time_to_peak: float = 0.15
## Seconds the demon stays still after landing the lunge, before it can chase again.
@export_range(0.0, 3.0, 0.05, "suffix:s") var recover_time: float = 0.35
## Chance, from 0 to 1, that the demon starts this attack within any one second the man stays.
@export_range(0.0, 1.0, 0.05) var chance_per_second: float = 1.0

## On, a lunge also goes at a man on another floor.
@export var leaps_to_other_floors: bool = false

@export_group("Hit")
## SP the attack takes from the man when it lands (ADR 0021).
@export_range(0.0, 100.0, 0.5, "suffix:SP") var damage: float = 10.0
## On, the hit kills the man at once, whatever his SP, and takes no Damage (#284).
@export var kills: bool = false
## How far, in px along the floor away from the demon, the attack throws the man when it lands.
@export_range(0.0, 1000.0, 10.0, "suffix:px") var knockback_distance: float = 150.0
## How high, in px, the attack throws the man when it lands.
@export_range(1.0, 200.0, 1.0, "suffix:px") var knockback_height: float = 40.0
## With Keeps Chasing, seconds the bite can land, from the end of its warning: the moment it bites.
@export_range(0.0, 1.0, 0.01, "suffix:s") var bite_time: float = 0.1


## warning_time in whole physics frames, rounded to the nearest one.
func get_warning_frames() -> int:
	return maxi(roundi(warning_time * Engine.physics_ticks_per_second), LEAST_WARNING_FRAMES)


## The chance the demon starts this attack on one physics frame of delta seconds.
func get_chance_in(delta: float) -> float:
	return 1.0 - pow(1.0 - chance_per_second, delta)


## recover_time in whole physics frames, rounded to the nearest one.
func get_recover_frames() -> int:
	return roundi(recover_time * Engine.physics_ticks_per_second)


## bite_time in whole physics frames, rounded to the nearest one.
func get_bite_frames() -> int:
	return roundi(bite_time * Engine.physics_ticks_per_second)


## Downward acceleration during the lunge, in px/s², the same for every lunge of the attack.
func get_lunge_gravity() -> float:
	assert(lunge_time_to_peak > 0.0, "DemonAttack: Lunge Time To Peak must be above 0.")
	return 2.0 * lunge_height / (lunge_time_to_peak * lunge_time_to_peak)


## How far the lunge goes, in px, to land where the man will be.
func get_lunge_distance_to(ahead: float, speed: float) -> float:
	if lunge_distance <= 0.0:
		return 0.0
	var going: float = speed * lead
	var soonest: float = ahead + going * get_time_to_landing(0.0)
	var per_root: float = going * 2.0 * lunge_time_to_peak / sqrt(lunge_distance)
	var discriminant: float = per_root * per_root + 4.0 * soonest
	if discriminant < 0.0:
		return 0.0
	var root: float = (per_root + sqrt(discriminant)) / 2.0
	var distance: float = clampf(root * root, minf(lunge_min_distance, lunge_distance),
			lunge_distance)
	if ahead + going * get_time_to_landing(distance) <= 0.0:
		return 0.0
	return distance


## Seconds from the start of the warning to landing on flat floor after a lunge of distance px.
func get_time_to_landing(distance: float) -> float:
	return float(get_warning_frames()) / Engine.physics_ticks_per_second + get_lunge_time(distance)


## Seconds across, take-off to landing on flat floor.
func get_lunge_time(distance: float) -> float:
	return 2.0 * get_lunge_time_to_peak(distance) + 0.5 / Engine.physics_ticks_per_second


## Seconds from take-off to the highest point of a lunge of distance px.
func get_lunge_time_to_peak(distance: float) -> float:
	return lunge_time_to_peak * sqrt(distance / lunge_distance)


## Highest point, in px above take-off, of a lunge of distance px.
func get_lunge_height(distance: float) -> float:
	return lunge_height * distance / lunge_distance


## The take-off velocity of a lunge of distance px, going right.
func get_lunge_velocity(distance: float) -> Vector2:
	var frame_time: float = 1.0 / Engine.physics_ticks_per_second
	return Vector2(distance / get_lunge_time(distance),
			-get_lunge_gravity() * (get_lunge_time_to_peak(distance) - frame_time / 2.0))


## The farthest, in px from take-off.
func get_lunge_reach(distance: float) -> float:
	return distance + get_lunge_velocity(distance).x / (2.0 * Engine.physics_ticks_per_second)
