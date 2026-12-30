class_name ImpStats
extends Resource

## What a greed imp is, one per phase: how long it counts its bag and how far it sees.

@export_group("Count")
## Shortest and longest count, in seconds, with its back to one side, drawn anew each time.
@export_range(0.1, 20.0, 0.1, "suffix:s") var count_time_min: float = 3.0
@export_range(0.1, 20.0, 0.1, "suffix:s") var count_time_max: float = 5.0
## Seconds it warns before turning round: the man's time to get away from its back.
@export_range(0.0, 3.0, 0.05, "suffix:s") var look_time: float = 0.5

@export_group("Patrol")
## How wide, in px, it walks around its post between two counts; 0 stands still at its post.
@export_range(0.0, 2000.0, 10.0, "suffix:px") var patrol_width: float = 0.0
## How fast, in px/s, it walks its patrol, its bag out.
@export_range(10.0, 1000.0, 10.0, "suffix:px/s") var patrol_speed: float = 100.0

@export_group("Sight")
## How far, in px, it sees ahead of its middle; never behind.
@export_range(1.0, 2000.0, 10.0, "suffix:px") var sight_distance: float = 420.0:
	set(value):
		sight_distance = value
		emit_changed()
## How tall, in px, its sight is, from its feet up.
@export_range(1.0, 1000.0, 10.0, "suffix:px") var sight_height: float = 160.0:
	set(value):
		sight_height = value
		emit_changed()
## Seconds it keeps its bag hidden after it lost sight of the man.
@export_range(0.0, 10.0, 0.1, "suffix:s") var guard_linger: float = 1.5

@export_group("Bag")
## What its bag holds at first: with the other imp's, its phase's toll.
@export_range(0, 1000000, 500) var bag: int = 5000
## How far behind its back, in px, the man reaches its bag with the Use key.
@export_range(1.0, 300.0, 1.0, "suffix:px") var steal_reach: float = 72.0:
	set(value):
		steal_reach = value
		emit_changed()
## Seconds it squeals once robbed, before it looks for the thief.
@export_range(0.0, 3.0, 0.05, "suffix:s") var robbed_time: float = 0.6
## How near, in px, the other imps hear its squeal and turn to the man.
@export_range(0.0, 3000.0, 10.0, "suffix:px") var alarm_radius: float = 600.0
## Coins of its phase (Snatch Value each) in its belly, which only eating it gives.
@export_range(0, 20, 1) var belly_coins: int = 3
## Gap, in px, between the coins it drops when eaten, side by side at its feet.
@export_range(0.0, 200.0, 1.0, "suffix:px") var drop_gap: float = 40.0

@export_group("Chase")
## How fast, in px/s, it runs after the man who robbed it; he runs at 600.
@export_range(0.0, 2000.0, 10.0, "suffix:px/s") var chase_speed: float = 480.0
## How far from its post, in px, it goes after him.
@export_range(0.0, 5000.0, 10.0, "suffix:px") var leash: float = 700.0
## Seconds without seeing him within its Leash before it gives up.
@export_range(0.0, 10.0, 0.1, "suffix:s") var give_up_time: float = 1.5
## How fast, in px/s, it walks back to its post.
@export_range(0.0, 2000.0, 10.0, "suffix:px/s") var return_speed: float = 250.0

@export_group("Snatch")
## How far ahead of its middle, in px, its hand reaches the man.
@export_range(1.0, 300.0, 1.0, "suffix:px") var snatch_reach: float = 58.0:
	set(value):
		snatch_reach = value
		emit_changed()
## What one snatch takes from him into its bag: a coin of its phase.
@export_range(0, 100000, 500) var snatch_value: int = 1000
## SP one snatch takes; it never grabs him.
@export_range(0.0, 100.0, 0.5, "suffix:SP") var snatch_damage: float = 5.0
## How far and how high, in px, a snatch throws him.
@export_range(0.0, 1000.0, 10.0, "suffix:px") var snatch_knockback_distance: float = 300.0
@export_range(1.0, 400.0, 1.0, "suffix:px") var snatch_knockback_height: float = 150.0
## Seconds it stops to pocket the coin.
@export_range(0.0, 3.0, 0.05, "suffix:s") var snatch_time: float = 0.5

@export_group("Fury")
## Seconds a robbed imp stays furious: it hounds the man, money or not, harder and further; 0 never.
@export_range(0.0, 30.0, 0.5, "suffix:s") var fury_time: float = 8.0
## Its Snatch Damage, Chase Speed, Leash, Give Up Time and Snatch Time while furious.
@export_range(0.0, 100.0, 0.5, "suffix:SP") var fury_snatch_damage: float = 20.0
@export_range(0.0, 2000.0, 10.0, "suffix:px/s") var fury_chase_speed: float = 560.0
@export_range(0.0, 5000.0, 10.0, "suffix:px") var fury_leash: float = 1200.0
@export_range(0.0, 10.0, 0.1, "suffix:s") var fury_give_up_time: float = 4.0
@export_range(0.0, 3.0, 0.05, "suffix:s") var fury_snatch_time: float = 0.2
## How far, in px, it sees its thief while furious: all around, not only ahead.
@export_range(0.0, 2000.0, 10.0, "suffix:px") var fury_sight_radius: float = 420.0

@export_group("Rivals")
## Share of its looks in which it goes after a neighbour's bag it sees, the neighbour's back to it, 0 to 1.
@export_range(0.0, 1.0, 0.05) var rob_chance: float = 0.5
## How fast, in px/s, it tiptoes to that back, and runs back to its post with the loot.
@export_range(0.0, 2000.0, 10.0, "suffix:px/s") var sneak_speed: float = 120.0
@export_range(0.0, 2000.0, 10.0, "suffix:px/s") var flee_speed: float = 300.0
## Share of the neighbour's bag it takes, 0 to 1.
@export_range(0.0, 1.0, 0.05) var rob_share: float = 0.5
## Seconds it freezes and looks away when the neighbour turns round on it.
@export_range(0.0, 5.0, 0.1, "suffix:s") var feign_time: float = 1.0
## Seconds two imps argue face to face, blind to the man, once the robbed one finds out.
@export_range(0.0, 20.0, 0.5, "suffix:s") var argue_time: float = 4.0
## How near, in px between their middles, the robbed one comes to argue.
@export_range(0.0, 500.0, 4.0, "suffix:px") var argue_gap: float = 124.0

@export_group("Crucifix")
## How it is thrown off, the same arc as the dogs', only further for its lighter Weight.
@export var throw: ThrowStats = preload("res://scenes/characters/components/throw_stats.tres")
## Seconds it lies still once it lands, before it counts with its back to the man.
@export_range(0.0, 3.0, 0.05, "suffix:s") var stunned_time: float = 0.5


@export_group("On The Man")
## How fast, in px/s, it is shoved off the man when it lands on his head, as a dog.
@export_range(10.0, 2000.0, 10.0, "suffix:px/s") var knock_off_speed: float = 600.0


## A count of share of the way from Count Time Min to Max, share from 0 to 1.
func get_count_frames(share: float) -> int:
	return _to_frames(lerpf(count_time_min, count_time_max, share))


func get_look_frames() -> int:
	return _to_frames(look_time)


func get_guard_frames() -> int:
	return _to_frames(guard_linger)


func get_robbed_frames() -> int:
	return _to_frames(robbed_time)


func get_give_up_frames() -> int:
	return _to_frames(give_up_time)


func get_snatch_frames() -> int:
	return _to_frames(snatch_time)


func get_fury_frames() -> int:
	return _to_frames(fury_time)


func get_fury_give_up_frames() -> int:
	return _to_frames(fury_give_up_time)


func get_fury_snatch_frames() -> int:
	return _to_frames(fury_snatch_time)


func get_stunned_frames() -> int:
	return _to_frames(stunned_time)


func get_feign_frames() -> int:
	return _to_frames(feign_time)


func get_argue_frames() -> int:
	return _to_frames(argue_time)


func _to_frames(seconds: float) -> int:
	return roundi(seconds * Engine.physics_ticks_per_second)
