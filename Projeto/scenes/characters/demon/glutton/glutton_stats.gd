class_name GluttonStats
extends Resource

## What a glutton is (S3.27, S3.28): how it walks, how it vomits, how long the crucifix stops it and
## how high it throws the man who touches it. The gluttons of level 2 share one file,
## glutton_stats.tres; where each is put and which way it faces are not here. Every value is read
## each time it is used, so it can be tuned in the Remote tab while the game runs; Sight Distance
## says when it changes, so the glutton resizes its sight at once.

## How far, in px, a stream with no Pour Max Length falls over a pit with no floor before it ends:
## past the bottom of any level.
const ENDLESS_FALL: float = 20000.0

@export_group("Patrol")
## Width, in px, of the stretch of its floor the glutton walks to and fro across, centred on where
## the level put it. At 0 it stands there. The end of its floor and a wall turn it back sooner.
@export_range(0.0, 2000.0, 10.0, "suffix:px") var patrol_width: float = 400.0
## Speed, in px/s, of its walk: slow, well under the man's run (600) and a dog's walk (150).
@export_range(10.0, 1000.0, 10.0, "suffix:px/s") var patrol_speed: float = 90.0
## Shortest and longest pause, in seconds, at each end of its walk: each glutton draws its own every
## time, so two put together soon drift apart.
@export_range(0.0, 10.0, 0.1, "suffix:s") var patrol_pause_min: float = 0.8
@export_range(0.0, 10.0, 0.1, "suffix:s") var patrol_pause_max: float = 2.0

@export_group("Sight")
## How near, in px, the man has to be, any way round, for the glutton to spit at him. It does not
## look for walls: one between them stops the spit, not the glutton. The pour needs no man.
@export_range(1.0, 3000.0, 10.0, "suffix:px") var sight_distance: float = 900.0:
	set(value):
		sight_distance = value
		emit_changed()

@export_group("Vomit")
## Seconds the glutton stands before it vomits, the warning the art shows: turned to the man before
## it spits, and facing off the edge before it pours.
@export_range(0.0, 3.0, 0.05, "suffix:s") var warning_time: float = 0.5
## Seconds it stands once the spit has left its mouth, before it walks on.
@export_range(0.0, 3.0, 0.05, "suffix:s") var recover_time: float = 0.4

@export_group("Spit")
## Shortest and longest wait, in seconds, from one spit to the next, drawn anew each time. It only
## runs down while the glutton walks or pauses. Its first wait is drawn from 0 to the longest, so a
## row of gluttons never starts in step. With the man out of its sight when a wait ends, it draws
## another, so he never meets them all spitting at once as he comes near.
@export_range(0.05, 30.0, 0.05, "suffix:s") var spit_interval_min: float = 2.0
@export_range(0.05, 30.0, 0.05, "suffix:s") var spit_interval_max: float = 4.0
## SP the spit takes from the man it hits. Hitting him, it leaves no puddle.
@export_range(0.0, 100.0, 0.5, "suffix:SP") var spit_damage: float = 20.0
## How high, in px, the spit's arc rises over the higher of its mouth and the man's feet.
@export_range(1.0, 1000.0, 1.0, "suffix:px") var spit_arc_height: float = 160.0
## Downward acceleration of the spit, in px/s².
@export_range(100.0, 10000.0, 10.0, "suffix:px/s²") var spit_gravity: float = 2400.0

@export_group("Pour")
## Shortest and longest wait, in seconds, from one pour to the next, drawn anew each time; the
## first from 0 to the longest. It runs down while the glutton walks or pauses, with or without the
## man about; once it is over, the glutton pours the next time it pauses at the edge of its floor,
## facing off it.
@export_range(0.05, 30.0, 0.05, "suffix:s") var pour_interval_min: float = 3.0
@export_range(0.05, 30.0, 0.05, "suffix:s") var pour_interval_max: float = 6.0
## Seconds its mouth pours. The stream lasts longer: it takes a while to fall to the floor, and
## so does its last drop once the mouth stops.
@export_range(0.05, 10.0, 0.05, "suffix:s") var pour_time: float = 2.5
## SP the stream takes each second from the man in it.
@export_range(0.0, 200.0, 0.5, "suffix:SP/s") var pour_sp_per_second: float = 10.0
## Width of the stream, in px: how thick it is, ahead of the mouth and falling.
@export_range(4.0, 400.0, 1.0, "suffix:px") var pour_width: float = 28.0
## How far ahead of its mouth, in px, the stream goes before it falls: the foot of the L.
@export_range(0.0, 400.0, 1.0, "suffix:px") var pour_reach: float = 28.0
## Speed, in px/s, at which the stream leaves its mouth and runs along the foot of the L.
@export_range(10.0, 2000.0, 10.0, "suffix:px/s") var pour_speed: float = 240.0
## Downward acceleration, in px/s², of the stream once it falls, from no speed down.
@export_range(100.0, 10000.0, 10.0, "suffix:px/s²") var pour_gravity: float = 2400.0
## Longest the stream falls, in px down from its mouth's height, when it finds no floor sooner. At
## 0 it has no limit: it falls to the first floor under it, however far, and over a pit with no
## floor at all it ends ENDLESS_FALL down, past any level.
@export_range(0.0, 3000.0, 10.0, "or_greater", "suffix:px") var pour_max_length: float = 0.0

@export_group("Puddle")
## SP the puddle a spit leaves on a floor takes each second from the man standing in it.
@export_range(0.0, 200.0, 0.5, "suffix:SP/s") var puddle_sp_per_second: float = 5.0
## Seconds the puddle lasts, its fade included.
@export_range(0.05, 30.0, 0.05, "suffix:s") var puddle_time: float = 4.0
## Width of the puddle, in px.
@export_range(4.0, 600.0, 1.0, "suffix:px") var puddle_width: float = 120.0
## Last seconds of the puddle, in which it fades out; it still takes SP until it is gone.
@export_range(0.0, 5.0, 0.05, "suffix:s") var puddle_fade_time: float = 0.5

@export_group("Crucifix")
## Seconds the glutton stays still where it is once the crucifix no longer reaches it.
@export_range(0.0, 10.0, 0.05, "suffix:s") var stun_time: float = 1.5

@export_group("Bounce")
## How high it throws the man who lands on it, as a share of his own Jump
## Height: a jump with a boost and no press, so 1.75 throws him 420 px with his 240 px jump, Jump
## held or not. Never 0: the throw always lifts him.
@export_range(0.1, 5.0, 0.05) var bounce_jump_share: float = 1.75
## From how high up its body, as a share of its height counted from its feet, the man falling or
## standing on it is thrown: 1/6 throws him from the bottom sixth up; lower, his feet against its
## side on the floor still never are.
@export_range(0.0, 1.0, 0.01) var bounce_from_share: float = 0.17


## How far, in px, the stream may fall at most: Pour Max Length, or with none, ENDLESS_FALL.
func get_pour_fall_limit() -> float:
	return pour_max_length if pour_max_length > 0.0 else ENDLESS_FALL


## A pause of share of the way from Patrol Pause Min to Max, share from 0 to 1, in whole physics
## frames.
func get_patrol_pause_frames(share: float) -> int:
	return _to_frames(lerpf(patrol_pause_min, patrol_pause_max, share))


## A wait to spit of share of the way from Spit Interval Min to Max, share from 0 to 1, in whole
## physics frames; the first, share of Spit Interval Max.
func get_spit_wait_frames(share: float, first: bool = false) -> int:
	if first:
		return _to_frames(spit_interval_max * share)
	return _to_frames(lerpf(spit_interval_min, spit_interval_max, share))


## A wait to pour of share of the way from Pour Interval Min to Max, share from 0 to 1, in whole
## physics frames; the first, share of Pour Interval Max.
func get_pour_wait_frames(share: float, first: bool = false) -> int:
	if first:
		return _to_frames(pour_interval_max * share)
	return _to_frames(lerpf(pour_interval_min, pour_interval_max, share))


## warning_time in whole physics frames, rounded to the nearest one.
func get_warning_frames() -> int:
	return _to_frames(warning_time)


## recover_time in whole physics frames, rounded to the nearest one.
func get_recover_frames() -> int:
	return _to_frames(recover_time)


## pour_time in whole physics frames, rounded to the nearest one.
func get_pour_frames() -> int:
	return _to_frames(pour_time)


## stun_time in whole physics frames, rounded to the nearest one.
func get_stun_frames() -> int:
	return _to_frames(stun_time)


## puddle_time in whole physics frames, rounded to the nearest one, and never under one.
func get_puddle_frames() -> int:
	return maxi(_to_frames(puddle_time), 1)


## puddle_fade_time in whole physics frames, rounded to the nearest one, and never over the
## puddle's whole time.
func get_puddle_fade_frames() -> int:
	return mini(_to_frames(puddle_fade_time), get_puddle_frames())


func _to_frames(seconds: float) -> int:
	return roundi(seconds * Engine.physics_ticks_per_second)
