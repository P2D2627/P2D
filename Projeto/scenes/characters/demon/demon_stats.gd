class_name DemonStats
extends Resource

## What a kind of demon is: how far it sees, how fast it chases, and its attacks.

## The shortest Back Bite Interval, in seconds, whatever the field says.
const MIN_BACK_BITE_INTERVAL: float = 0.34

@export_group("Senses")
## How near, in px, the man has to come for the demon to see him, with no wall in between.
@export_range(0.0, 2000.0, 10.0, "suffix:px") var sight_distance: float = 480.0:
	set(value):
		sight_distance = value
		emit_changed()
## How far, in px, the man has to get for the demon to stop chasing him at once.
@export_range(0.0, 3000.0, 10.0, "suffix:px") var lose_distance: float = 720.0
## Seconds the demon keeps chasing a man it cannot see, behind a wall, before it gives up.
@export_range(0.0, 10.0, 0.1, "suffix:s") var give_up_time: float = 1.5
## Whether the demon, once it chases the man, never gives up on him (#271).
@export var never_gives_up: bool = false
## Whether the demon goes after the man by his trail (#271), as a dog by his scent.
@export var follows_trail: bool = false
## Seconds a demon with Follows Trail lets go of the man's trail for, once a step of it stops it.
@export_range(0.1, 10.0, 0.1, "suffix:s") var trail_retry_time: float = 1.5
## Seconds the demon stands, turned to the man, once it notices him and before it chases him.
@export_range(0.0, 2.0, 0.05, "suffix:s") var alert_time: float = 0.0
## Seconds the demon sniffs where it last saw the man, turning round halfway.
@export_range(0.0, 10.0, 0.1, "suffix:s") var search_time: float = 0.0
## Speed, in px/s, at which it walks to where it last saw the man: slower than the chase.
@export_range(10.0, 1000.0, 10.0, "suffix:px/s") var search_speed: float = 300.0
## Seconds a man out of the demon's reach has to stay hidden from it before it gives up.
@export_range(0.0, 10.0, 0.1, "suffix:s") var out_of_reach_wait: float = 2.0
## Width, in px, of the stretch the demon paces to and fro across at Patrol Speed.
@export_range(0.0, 1000.0, 10.0, "suffix:px") var out_of_reach_pace_width: float = 0.0
## Shortest pause, in seconds, where it stops and at each end of that stretch.
@export_range(0.0, 5.0, 0.1, "suffix:s") var out_of_reach_pause_min: float = 0.6
## Longest of those pauses, in seconds.
@export_range(0.0, 5.0, 0.1, "suffix:s") var out_of_reach_pause_max: float = 1.2
@export_range(0.0, 1000.0, 10.0, "suffix:px") var out_of_reach_stand_off: float = 0.0
## The share of Sight Distance the demon sees behind it, the way it does not face.
@export_range(0.0, 1.0, 0.05) var sight_behind_share: float = 1.0
## On, the demon starts a chase only while its body is on the screen.
@export var chases_only_on_screen: bool = false
## With Chases Only On Screen, how far off the screen, in px.
@export_range(0.0, 960.0, 8.0, "suffix:px") var screen_margin: float = 0.0

@export_group("Post")
## Speed, in px/s, at which the demon walks back to its post, where it was put in the level.
@export_range(0.0, 1000.0, 10.0, "suffix:px/s") var return_speed: float = 0.0
## Width, in px, of the stretch of its floor the demon walks to and fro across.
@export_range(0.0, 2000.0, 10.0, "suffix:px") var patrol_width: float = 0.0
## Speed, in px/s, at which it walks its patrol: a walk, slower than the chase.
@export_range(10.0, 1000.0, 10.0, "suffix:px/s") var patrol_speed: float = 150.0
## Shortest and longest pause, in seconds, before each walk across its patrol.
@export_range(0.0, 10.0, 0.1, "suffix:s") var patrol_pause_min: float = 0.8
@export_range(0.0, 10.0, 0.1, "suffix:s") var patrol_pause_max: float = 2.0

@export_group("Chase")
## Speed, in px/s, at which the demon drags itself towards the man.
@export_range(0.0, 2000.0, 10.0, "suffix:px/s") var chase_speed: float = 510.0

@export_group("Jump")
## Height, in px, of the highest step the demon jumps up onto after a man out of its reach above.
@export_range(0.0, 480.0, 1.0, "suffix:px") var jump_height: float = 0.0
## Height, in px, of the deepest drop the demon leaps down off the end of its floor after a man.
@export_range(0.0, 960.0, 1.0, "or_greater", "suffix:px") var max_drop: float = 0.0
## With it, a leap down whose arc meets a wall slides down that wall, as the demon's body does.
@export var drops_down_shafts: bool = false

@export_group("Attacks")
## The demon's attacks, in order: of those it can start at the man, it starts the first in the list.
@export var attacks: Array[DemonAttack] = []
## Whether the demon goes on attacking the man while he blinks after a hit, invulnerable.
@export var attacks_invulnerable_man: bool = false

@export_group("Back Bite")
## Whether the demon bites whoever stands on it, as in an attack, so the man can't ride a pack.
@export var bites_who_lands_on_it: bool = false:
	set(value):
		bites_who_lands_on_it = value
		emit_changed()
## On, the crucifix does not reach the demon (#284): its Repellable is on no layer.
@export var ignores_crucifix: bool = false
## How far, in px along the floor away from the demon.
@export_range(0.0, 1000.0, 10.0, "suffix:px") var back_bite_knockback_distance: float = 0.0
@export_range(1.0, 400.0, 1.0, "suffix:px") var back_bite_knockback_height: float = 48.0
## Seconds between two bites on a back, of this demon or any other, while the man stays on backs.
@export_range(MIN_BACK_BITE_INTERVAL, 2.0, 0.01, "suffix:s") var back_bite_interval: float = 0.4

@export_group("Retreat")
## How far from the man, in px, the demon backs off after each attack, landed or not.
@export_range(0.0, 1000.0, 10.0, "suffix:px") var retreat_distance: float = 0.0
## Speed, in px/s, at which it backs off, facing the man.
@export_range(10.0, 2000.0, 10.0, "suffix:px/s") var retreat_speed: float = 400.0
## With Retreat Distance, whether the demon waits that far from the man, and not by his side.
@export var waits_at_retreat_distance: bool = false
## With Retreat Distance, how far past it, in px, the demon paces while it keeps back from the man.
@export_range(0.0, 500.0, 10.0, "suffix:px") var retreat_pace_width: float = 0.0
## Speed, in px/s, at which it paces: well below Chase Speed.
@export_range(10.0, 1000.0, 10.0, "suffix:px/s") var retreat_pace_speed: float = 180.0

@export_group("Pack")
## How far, in px, the demon keeps its body from the body of another demon that stands between it.
@export_range(0.0, 500.0, 2.0, "suffix:px") var pack_spacing: float = 0.0:
	set(value):
		pack_spacing = value
		emit_changed()
## Speed, in px/s, at which the demon steps away from another demon nearer to it than Pack Spacing.
@export_range(10.0, 1000.0, 10.0, "suffix:px/s") var pack_push_speed: float = 150.0
## Least seconds between two turns back along the floor while the man stays on the same side of.
@export_range(0.0, 1.0, 0.01, "suffix:s") var min_turn_time: float = 0.15
## Speed, in px/s, at which the demon is shoved sideways off the man's head, never up (ADR 0047).
@export_range(10.0, 2000.0, 10.0, "suffix:px/s") var knock_off_speed: float = 600.0
## How much, as a share of each, a demon's Chase Speed.
@export_range(0.0, 0.5, 0.01) var pack_variation: float = 0.0
## How much faster or slower than its own Retreat Pace Speed, as a share of it.
@export_range(0.0, 0.75, 0.05) var pace_spread: float = 0.0
## Most seconds a demon waits, once it can attack, before it may: each time it becomes able to.
@export_range(0.0, 2.0, 0.05, "suffix:s") var max_hesitation: float = 0.0
## Whether the demon also draws its wait of Max Hesitation before its first attack after it.
@export var hesitates_before_first_attack: bool = true
## How many demons may attack one man at once from each side of him.
@export_range(0, 6) var attackers_per_side: int = 0

@export_group("Crucifix")
## Seconds the demon stays still once it lands from the crucifix's throw, before it can chase again.
@export_range(0.0, 5.0, 0.05, "suffix:s") var repelled_time: float = 0.3

@export_group("Thrown")
## How far, in px along the floor, the man throws the demon off when he breaks free of its grab.
@export_range(0.0, 1000.0, 10.0, "suffix:px") var throw_distance: float = 200.0
## Highest point of the throw, in px above where it was.
@export_range(1.0, 200.0, 1.0, "suffix:px") var throw_height: float = 40.0
## Seconds from the throw to its highest point; on flat floor, the way down takes as long.
@export_range(0.05, 1.0, 0.01, "suffix:s") var throw_time_to_peak: float = 0.15
## Seconds the demon lies stunned once it lands from the man's throw, still and with no attack.
@export_range(0.0, 5.0, 0.05, "suffix:s") var stunned_time: float = 0.0


## Downward acceleration while the demon is thrown, in px/s².
func get_throw_gravity() -> float:
	return 2.0 * throw_height / (throw_time_to_peak * throw_time_to_peak)


## The velocity of a throw going right.
func get_throw_velocity() -> Vector2:
	var frame_time: float = 1.0 / Engine.physics_ticks_per_second
	var time_across: float = 2.0 * throw_time_to_peak + frame_time / 2.0
	return Vector2(throw_distance / time_across,
			-get_throw_gravity() * (throw_time_to_peak - frame_time / 2.0))


## give_up_time in whole physics frames, rounded to the nearest one.
func get_give_up_frames() -> int:
	return _to_frames(give_up_time)


## alert_time in whole physics frames, rounded to the nearest one.
func get_alert_frames() -> int:
	return _to_frames(alert_time)


## search_time in whole physics frames, rounded to the nearest one.
func get_search_frames() -> int:
	return _to_frames(search_time)


## out_of_reach_wait in whole physics frames, rounded to the nearest one.
func get_out_of_reach_frames() -> int:
	return _to_frames(out_of_reach_wait)


## trail_retry_time in whole physics frames, rounded to the nearest one.
func get_trail_retry_frames() -> int:
	return _to_frames(trail_retry_time)


## A pause of share of the way from Out Of Reach Pause Min to Max, share from 0 to 1.
func get_out_of_reach_pause_frames(share: float) -> int:
	return maxi(_to_frames(lerpf(out_of_reach_pause_min, out_of_reach_pause_max, share)), 1)


## How far above or below the demon's floor, in px, the man is still in its reach.
func get_reach_height() -> float:
	var reach: float = 0.0
	for attack: DemonAttack in attacks:
		reach = maxf(reach, attack.max_height_difference)
	return reach


## back_bite_interval, never under Min Back Bite Interval, in whole physics frames.
func get_back_bite_interval_frames() -> int:
	return _to_frames(maxf(back_bite_interval, MIN_BACK_BITE_INTERVAL))


## SP the bite on its back takes: the damage of the first bite in Attacks.
func get_back_bite_damage() -> float:
	for attack: DemonAttack in attacks:
		if attack.animation == &"bite":
			return attack.damage
	return 0.0


## A pause of share of the way from Patrol Pause Min to Max, share from 0 to 1.
func get_patrol_pause_frames(share: float) -> int:
	return _to_frames(lerpf(patrol_pause_min, patrol_pause_max, share))


## repelled_time in whole physics frames, rounded to the nearest one.
func get_repelled_frames() -> int:
	return _to_frames(repelled_time)


## stunned_time in whole physics frames, rounded to the nearest one.
func get_stunned_frames() -> int:
	return _to_frames(stunned_time)


## The most physics frames a retreat lasts: the time Retreat Distance takes at Retreat Speed.
func get_retreat_max_frames(distance_scale: float = 1.0, speed_scale: float = 1.0) -> int:
	return _to_frames(retreat_distance * distance_scale / (retreat_speed * speed_scale))


## A wait of share of Max Hesitation, share from 0 to 1, in whole physics frames.
func get_hesitation_frames(share: float) -> int:
	return _to_frames(max_hesitation * share)


## Downward acceleration, in px/s², of a jump up a step or a leap down off a ledge.
func get_jump_gravity() -> float:
	if jump_height <= 0.0 and max_drop <= 0.0:
		return 0.0
	for attack: DemonAttack in attacks:
		if attack.animation == &"lunge":
			return attack.get_lunge_gravity()
	return 0.0


## Upward speed, in px/s, that takes a jump height px up at the jump's gravity.
func get_jump_velocity(height: float) -> float:
	return sqrt(2.0 * get_jump_gravity() * height)


func _to_frames(seconds: float) -> int:
	return roundi(seconds * Engine.physics_ticks_per_second)
